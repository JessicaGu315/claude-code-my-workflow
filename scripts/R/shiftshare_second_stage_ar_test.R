# =============================================================================
# shiftshare_second_stage_ar_test.R — Weak-instrument-robust (Anderson-Rubin)
# inference on the shift-share second stage, gating step 1 of the user's
# explicit three-step plan (2026-08-06): re-estimate the second stage under
# AR-robust inference given t^2 ~= 9.30 on the ChatGPT-only first stage sits
# just UNDER the conventional Staiger-Stock F>10 weak-instrument threshold
# (shiftshare_first_stage_event_dummies.R; did_credibility_verdict.md
# addendum, 2026-08-06). If the effect does not survive AR-robust inference,
# steps 2-3 (exclusion-restriction battery, staggered-timing/CS integration)
# are not worth the further investment -- this script's verdict is the gate.
#
# Second-stage simplification (deliberate, and DEFERRED from the harder
# staggered-timing/CS-integration problem per the design sketch's own path
# (b) and the user's explicit step-3 ordering -- NOT an attempt to solve that
# problem here):
#   - Sample: {g in [7,9]} (banned during the ChatGPT-only window -- g's
#     observed minimum is 7, so this is the full "banned during window" set)
#     UNION {g == 0} (never-treated). Units with g >= 10 (banned later) are
#     EXCLUDED from this specific check -- mixing them into the D=0 group
#     would muddy whether the fixed post-window outcome is pre- or
#     post-their-own-treatment; never-treated as the sole comparison group
#     matches this project's own `nevertreated` convention
#     (did-conventions.md) for a clean 2xT-style design.
#   - D_i = 1{g in [7,9]}   (banned during the window the first stage found
#     power in), instrumented by Z_i = sim_ai_reliant_i (continuous,
#     time-invariant -- the same exposure measure the first stage used).
#   - Outcome: a long difference, mean(Y_it, t=10..15) - mean(Y_it, t=1..5)
#     -- a FIXED calendar pre/post window applied identically to every unit
#     (not event-time-aligned per unit), which is the standard collapse for
#     a Bartik/shift-share cross-sectional design where the shock is
#     calendar-dated, not unit-specific. t=1..5 = pre-ChatGPT (matches the
#     first stage's own pre-shock boundary); t=10..15 = the 6 months
#     immediately following the ChatGPT-only window's end (t=9).
#   - Controls: age_years, over18 -- same set as every other spec in this
#     project (XFORMLA, 03_analyze.R), included in both stages.
#
# Anderson-Rubin test (exact, closed-form for 1 instrument / 1 endogenous
# regressor -- no ivmodel/AER/ivreg package installed in this environment,
# and none needed): AR(beta0) tests whether R_i(beta0) = Y_i - beta0*D_i is
# uncorrelated with Z_i, after partialling out controls -- i.e., an F-test on
# Z's coefficient in OLS of R(beta0) ~ Z + controls. This test's validity
# does NOT depend on instrument strength (unlike the 2SLS t-test), which is
# exactly why it's the right tool here. At beta0=0, R(0) = Y, so the AR test
# of H0: beta=0 collapses to the REDUCED-FORM regression Y ~ Z + controls --
# reported directly, plus a full grid-inversion AR-robust 95% CI.
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(fixest); library(ggplot2)
})

PROJECT_SEED <- 20260806L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "shiftshare_second_stage_ar_test")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"
PRE_T  <- 1:5    # pre-ChatGPT baseline window (matches shock boundary, t<6)
POST_T <- 10:15  # 6 months immediately after the ChatGPT-only window (t=9) ends
OUTCOMES <- c("unique_active_users", "n_posts")

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

stopifnot("sim_ai_reliant missing from analysis" = "sim_ai_reliant" %in% names(analysis),
          "sim_ai_reliant has NAs" = !anyNA(analysis$sim_ai_reliant))

# ---- Cross-sectional sample: {g in [7,9]} union {g == 0} --------------------
g_by_unit <- analysis %>% distinct(subreddit_id, g, sim_ai_reliant, age_years, over18)
stopifnot("expected no units with 0 < g < 7 (window starts at t=6, observed g_min=7)" =
            !any(g_by_unit$g > 0 & g_by_unit$g < 7))

g_by_unit <- g_by_unit %>%
  mutate(D = case_when(g >= 7 & g <= 9 ~ 1L, g == 0 ~ 0L, TRUE ~ NA_integer_)) %>%
  filter(!is.na(D))
message("Cross-sectional IV sample: ", nrow(g_by_unit), " units (",
        sum(g_by_unit$D == 1), " banned during window [D=1], ",
        sum(g_by_unit$D == 0), " never-treated [D=0]; ",
        "units with g>=10 excluded per design above)")

# ---- Long-difference outcomes ------------------------------------------------
build_cs_data <- function(yname) {
  pre <- analysis %>% filter(t %in% PRE_T) %>%
    group_by(subreddit_id) %>% summarise(y_pre = mean(.data[[yname]], na.rm = FALSE), .groups = "drop")
  post <- analysis %>% filter(t %in% POST_T) %>%
    group_by(subreddit_id) %>% summarise(y_post = mean(.data[[yname]], na.rm = FALSE), .groups = "drop")
  g_by_unit %>%
    inner_join(pre, by = "subreddit_id") %>%
    inner_join(post, by = "subreddit_id") %>%
    mutate(delta_y = y_post - y_pre)
}

# ---- Anderson-Rubin: exact closed-form for 1 instrument / 1 endogenous var --
# AR(beta0): F-test on Z's coefficient in OLS of (Y - beta0*D) ~ Z + controls.
ar_pvalue <- function(beta0, data) {
  data$resid_dv <- data$delta_y - beta0 * data$D
  m <- feols(resid_dv ~ sim_ai_reliant + age_years + over18, data = data, vcov = "hetero")
  ct <- summary(m)$coeftable
  ct["sim_ai_reliant", "Pr(>|t|)"]
}

run_one <- function(yname) {
  message("\n", strrep("=", 70), "\n[", yname, "]\n", strrep("=", 70))
  cs_data <- build_cs_data(yname)

  # First stage, re-confirmed on THIS cross-sectional collapse (should match
  # the sign/significance of the panel-level finding in
  # shiftshare_first_stage_event_dummies.R; if it doesn't, that is itself a
  # finding, not glossed over).
  fs <- feols(D ~ sim_ai_reliant + age_years + over18, data = cs_data, vcov = "hetero")
  message("--- First stage (cross-sectional collapse) ---")
  print(summary(fs))
  fs_row <- summary(fs)$coeftable["sim_ai_reliant", ]

  # 2SLS point estimate (standard, for reference -- NOT the robust verdict).
  iv <- feols(delta_y ~ age_years + over18 | D ~ sim_ai_reliant, data = cs_data, vcov = "hetero")
  message("\n--- 2SLS (standard, not weak-instrument-robust) ---")
  print(summary(iv))
  iv_row <- summary(iv)$coeftable["fit_D", ]
  wr <- tryCatch(fitstat(iv, "ivwald1"), error = function(e) NULL)
  if (!is.null(wr)) { message("Weak-instrument first-stage Wald/F:"); print(wr) }

  # Reduced form (= AR test at beta0 = 0 exactly, per the closed form above).
  rf <- feols(delta_y ~ sim_ai_reliant + age_years + over18, data = cs_data, vcov = "hetero")
  message("\n--- Reduced form (AR test AT beta0=0) ---")
  print(summary(rf))
  rf_row <- summary(rf)$coeftable["sim_ai_reliant", ]
  ar_p_at_0 <- rf_row["Pr(>|t|)"]

  # Full AR-robust 95% CI via grid inversion around the 2SLS estimate.
  iv_est <- iv_row["Estimate"]; iv_se <- iv_row["Std. Error"]
  grid <- seq(iv_est - 15 * iv_se, iv_est + 15 * iv_se, length.out = 401)
  grid_p <- vapply(grid, ar_pvalue, numeric(1), data = cs_data)
  ar_ci <- range(grid[grid_p > 0.05])
  ar_ci_open <- (grid_p[1] > 0.05) || (grid_p[length(grid_p)] > 0.05)  # CI may extend past grid

  message(sprintf("\n=== AR-robust 95%% CI: [%.4f, %.4f]%s ===",
                   ar_ci[1], ar_ci[2], if (ar_ci_open) " (OPEN -- extends past grid, unbounded)" else ""))
  message(sprintf("AR test p-value AT beta0=0: %.5f  (%s)", ar_p_at_0,
                   if (ar_p_at_0 < 0.05) "REJECTS beta=0 -- effect survives AR-robust inference"
                   else "FAILS TO REJECT beta=0 -- effect does NOT survive AR-robust inference"))
  message(sprintf("For comparison, standard 2SLS: est=%.4f, SE=%.4f, t=%.3f, p=%.5f",
                   iv_est, iv_se, iv_row["t value"], iv_row["Pr(>|t|)"]))

  list(yname = yname, n = nrow(cs_data),
       fs_estimate = fs_row["Estimate"], fs_t = fs_row["t value"], fs_p = fs_row["Pr(>|t|)"],
       iv_estimate = iv_est, iv_se = iv_se, iv_t = iv_row["t value"], iv_p = iv_row["Pr(>|t|)"],
       ar_p_at_0 = ar_p_at_0, ar_ci_lb = ar_ci[1], ar_ci_ub = ar_ci[2], ar_ci_open = ar_ci_open,
       grid = grid, grid_p = grid_p, cs_data = cs_data)
}

results <- lapply(OUTCOMES, run_one)
names(results) <- OUTCOMES
saveRDS(results, file.path(OUT_DIR, "ar_test_results.rds"))

summary_table <- do.call(rbind, lapply(results, function(r) {
  data.frame(yname = r$yname, n = r$n,
             fs_estimate = r$fs_estimate, fs_t = r$fs_t, fs_p = r$fs_p,
             iv_estimate = r$iv_estimate, iv_se = r$iv_se, iv_p = r$iv_p,
             ar_p_at_0 = r$ar_p_at_0, ar_ci_lb = r$ar_ci_lb, ar_ci_ub = r$ar_ci_ub,
             ar_ci_open = r$ar_ci_open,
             ar_survives = r$ar_p_at_0 < 0.05)
}))
rownames(summary_table) <- NULL
num_cols <- c("fs_estimate", "fs_t", "fs_p", "iv_estimate", "iv_se", "iv_p", "ar_p_at_0", "ar_ci_lb", "ar_ci_ub")
summary_table[, num_cols] <- round(summary_table[, num_cols], 5)
write.csv(summary_table, file.path(OUT_DIR, "ar_test_summary.csv"), row.names = FALSE)
message("\n\n"); print(summary_table)

# ---- AR test curve plot (p-value vs. candidate beta0) -----------------------
palette_categorical <- c("#2a78d6", "#eb6834")
ink_primary <- "#0b0b0b"; ink_secondary <- "#52514e"; gridline <- "#e1e0d9"
theme_custom <- function(base_size = 13) {
  theme_minimal(base_size = base_size) +
    theme(plot.title = element_text(face = "bold", color = ink_primary),
          plot.subtitle = element_text(color = ink_secondary),
          axis.text = element_text(color = ink_secondary),
          panel.grid = element_line(color = gridline), legend.position = "bottom")
}

for (nm in names(results)) {
  r <- results[[nm]]
  df <- data.frame(beta0 = r$grid, p = r$grid_p)
  p <- ggplot(df, aes(x = beta0, y = p)) +
    geom_hline(yintercept = 0.05, color = "#e34948", linetype = "dashed", linewidth = 0.5) +
    geom_vline(xintercept = 0, color = gridline, linewidth = 0.5) +
    geom_vline(xintercept = r$iv_estimate, color = palette_categorical[1], linetype = "dotted", linewidth = 0.6) +
    geom_line(color = palette_categorical[2], linewidth = 0.7) +
    annotate("text", x = 0, y = max(df$p) * 0.95, label = "beta=0", size = 3, color = ink_secondary, hjust = -0.1) +
    labs(title = paste0("Anderson-Rubin test curve: ", nm),
         subtitle = "Region above the red line = AR-robust 95% CI; dotted line = standard 2SLS point estimate",
         x = expression(beta[0]~"(candidate treatment effect)"), y = "AR test p-value") +
    theme_custom()
  ggsave(file.path(fig_dir, paste0("ar_curve_", nm, ".png")), p, width = 9, height = 5, bg = "white")
}

message("\nDone. Outputs in ", OUT_DIR)
