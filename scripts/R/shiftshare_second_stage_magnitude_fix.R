# =============================================================================
# shiftshare_second_stage_magnitude_fix.R — Fix the implausible second-stage
# magnitude found in shiftshare_second_stage_ar_test.R (unique_active_users:
# 2SLS est=-11,995, ~4.3x the outcome's own baseline mean of 2,689 -- a
# textbook weak-instrument LATE amplification symptom given the thin
# complier group, 93 of 3,571 units). Same winning first-stage spec
# throughout (discrete post_chatgpt_only, t=6-9 window, D_i=1{g in [7,9]}
# instrumented by sim_ai_reliant, comparison = never-treated g==0) -- ONLY
# the second-stage OUTCOME construction changes here, per the user's explicit
# request. No exclusion-restriction validity battery in this script (a
# separate, later task).
#
# Two candidate fixes, both applied to the SAME cross-sectional sample
# (N=3,571) and long-difference windows (pre t=1-5, post t=10-15) as the
# original AR-test script:
#
#   (A) IHS-transformed long difference: asinh(Y_post) - asinh(Y_pre).
#       Compresses the heavy right tail (unique_active_users max > 1M vs.
#       mean 2,689) the same way a log difference would, but handles the
#       zero-valued unit-months a raw log(Y) cannot. Approximately
#       interpretable as a percentage change for values away from zero
#       (same log-difference-to-percent convention used throughout this
#       project's did pipeline, e.g. the SSRN 4670714 paper's log(Y+1)
#       outcomes read earlier this project).
#   (B) Winsorized raw long difference: delta_y capped at its own 1st/99th
#       percentile (computed on the pooled N=3,571 sample, not separately by
#       D group, to avoid a differential-rule bias) before the same 2SLS/AR
#       pipeline. Keeps the outcome in original (interpretable) units,
#       unlike (A), at the cost of a less principled transformation.
#
# For each outcome, whichever fix brings the point estimate to a plausible
# magnitude (heuristic: |raw-units estimate| less than the outcome's own
# baseline mean; for the IHS version, an implied percentage change under
# roughly 100%) is carried forward to a full AR-robust report. Both primary
# outcomes are run and reported regardless of result, per project convention
# (inference-robustness.md: never cherry-pick which outcome survives).
#
# Anderson-Rubin implementation identical to shiftshare_second_stage_ar_test.R
# (closed-form, single instrument/single endogenous regressor) -- reused
# verbatim, not reimplemented.
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(fixest); library(ggplot2)
})

PROJECT_SEED <- 20260806L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "shiftshare_second_stage_magnitude_fix")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"
PRE_T  <- 1:5
POST_T <- 10:15
OUTCOMES <- c("unique_active_users", "n_posts")
WINSOR_PROBS <- c(0.01, 0.99)

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

stopifnot("sim_ai_reliant missing from analysis" = "sim_ai_reliant" %in% names(analysis),
          "sim_ai_reliant has NAs" = !anyNA(analysis$sim_ai_reliant))

# ---- Cross-sectional sample: identical construction to shiftshare_second_stage_ar_test.R ---
g_by_unit <- analysis %>% distinct(subreddit_id, g, sim_ai_reliant, age_years, over18)
stopifnot("expected no units with 0 < g < 7 (window starts at t=6, observed g_min=7)" =
            !any(g_by_unit$g > 0 & g_by_unit$g < 7))
g_by_unit <- g_by_unit %>%
  mutate(D = case_when(g >= 7 & g <= 9 ~ 1L, g == 0 ~ 0L, TRUE ~ NA_integer_)) %>%
  filter(!is.na(D))
message("Cross-sectional IV sample: ", nrow(g_by_unit), " units (",
        sum(g_by_unit$D == 1), " D=1, ", sum(g_by_unit$D == 0), " D=0)")

build_cs_data <- function(yname) {
  pre <- analysis %>% filter(t %in% PRE_T) %>%
    group_by(subreddit_id) %>% summarise(y_pre = mean(.data[[yname]], na.rm = FALSE), .groups = "drop")
  post <- analysis %>% filter(t %in% POST_T) %>%
    group_by(subreddit_id) %>% summarise(y_post = mean(.data[[yname]], na.rm = FALSE), .groups = "drop")
  d <- g_by_unit %>% inner_join(pre, by = "subreddit_id") %>% inner_join(post, by = "subreddit_id")
  d$delta_raw <- d$y_post - d$y_pre
  d$delta_ihs <- asinh(d$y_post) - asinh(d$y_pre)
  wins_bounds <- quantile(d$delta_raw, WINSOR_PROBS, na.rm = FALSE)
  d$delta_wins <- pmin(pmax(d$delta_raw, wins_bounds[1]), wins_bounds[2])
  attr(d, "wins_bounds") <- wins_bounds
  attr(d, "y_mean") <- mean(c(d$y_pre, d$y_post))  # baseline-scale reference for plausibility checks
  d
}

# ---- Anderson-Rubin: exact closed-form, reused verbatim from
# shiftshare_second_stage_ar_test.R -----------------------------------------
ar_pvalue <- function(beta0, data, dv) {
  data$resid_dv <- data[[dv]] - beta0 * data$D
  m <- feols(resid_dv ~ sim_ai_reliant + age_years + over18, data = data, vcov = "hetero")
  summary(m)$coeftable["sim_ai_reliant", "Pr(>|t|)"]
}

run_iv_ar <- function(data, dv, label) {
  iv <- feols(as.formula(paste0(dv, " ~ age_years + over18 | D ~ sim_ai_reliant")),
              data = data, vcov = "hetero")
  iv_row <- summary(iv)$coeftable["fit_D", ]
  rf <- feols(as.formula(paste0(dv, " ~ sim_ai_reliant + age_years + over18")), data = data, vcov = "hetero")
  ar_p_at_0 <- summary(rf)$coeftable["sim_ai_reliant", "Pr(>|t|)"]

  iv_est <- iv_row["Estimate"]; iv_se <- iv_row["Std. Error"]
  grid <- seq(iv_est - 15 * iv_se, iv_est + 15 * iv_se, length.out = 401)
  grid_p <- vapply(grid, ar_pvalue, numeric(1), data = data, dv = dv)
  ar_ci <- range(grid[grid_p > 0.05])
  ar_ci_open <- (grid_p[1] > 0.05) || (grid_p[length(grid_p)] > 0.05)

  list(label = label, dv = dv, n = nrow(data),
       iv_estimate = iv_est, iv_se = iv_se, iv_t = iv_row["t value"], iv_p = iv_row["Pr(>|t|)"],
       ar_p_at_0 = ar_p_at_0, ar_ci_lb = ar_ci[1], ar_ci_ub = ar_ci[2], ar_ci_open = ar_ci_open,
       grid = grid, grid_p = grid_p)
}

results <- list()
for (yname in OUTCOMES) {
  message("\n", strrep("=", 70), "\n[", yname, "]\n", strrep("=", 70))
  cs_data <- build_cs_data(yname)
  y_mean <- attr(cs_data, "y_mean")
  wins_bounds <- attr(cs_data, "wins_bounds")
  message(sprintf("Baseline mean (pooled pre+post): %.1f | winsorize bounds [%s]: [%.1f, %.1f]",
                   y_mean, paste(WINSOR_PROBS, collapse = "/"), wins_bounds[1], wins_bounds[2]))
  message(sprintf("delta_raw distribution: mean=%.1f sd=%.1f min=%.1f max=%.1f",
                   mean(cs_data$delta_raw), sd(cs_data$delta_raw), min(cs_data$delta_raw), max(cs_data$delta_raw)))

  r_raw   <- run_iv_ar(cs_data, "delta_raw", "raw (original, for reference)")
  r_ihs   <- run_iv_ar(cs_data, "delta_ihs", "IHS-transformed")
  r_wins  <- run_iv_ar(cs_data, "delta_wins", "winsorized (1%/99%)")

  for (r in list(r_raw, r_ihs, r_wins)) {
    message(sprintf("\n--- %s ---\n2SLS: est=%.4f SE=%.4f t=%.3f p=%.5f | AR p(b0=0)=%.5f | AR-CI=[%.4f, %.4f]%s",
                     r$label, r$iv_estimate, r$iv_se, r$iv_t, r$iv_p, r$ar_p_at_0,
                     r$ar_ci_lb, r$ar_ci_ub, if (r$ar_ci_open) " (OPEN)" else ""))
  }

  # Plausibility heuristics, stated explicitly (not a formal test):
  #   raw/winsorized: |estimate| vs. the outcome's own baseline mean
  #   IHS: implied approx. percentage change, exp(estimate)-1
  raw_ratio   <- abs(r_raw$iv_estimate) / y_mean
  wins_ratio  <- abs(r_wins$iv_estimate) / y_mean
  ihs_pct     <- (exp(r_ihs$iv_estimate) - 1) * 100
  message(sprintf("\nPlausibility: raw |est|/mean=%.2fx | winsorized |est|/mean=%.2fx | IHS implied %%change=%.1f%%",
                   raw_ratio, wins_ratio, ihs_pct))

  results[[yname]] <- list(yname = yname, y_mean = y_mean, wins_bounds = wins_bounds,
                            raw = r_raw, ihs = r_ihs, wins = r_wins,
                            raw_ratio = raw_ratio, wins_ratio = wins_ratio, ihs_pct = ihs_pct,
                            cs_data = cs_data)
}
saveRDS(results, file.path(OUT_DIR, "magnitude_fix_results.rds"))

# ---- Summary table across all outcomes x versions ----------------------------
summary_rows <- do.call(rbind, lapply(names(results), function(nm) {
  res <- results[[nm]]
  do.call(rbind, lapply(list(res$raw, res$ihs, res$wins), function(r) {
    data.frame(yname = nm, version = r$label, n = r$n,
               iv_estimate = r$iv_estimate, iv_se = r$iv_se, iv_p = r$iv_p,
               ar_p_at_0 = r$ar_p_at_0, ar_ci_lb = r$ar_ci_lb, ar_ci_ub = r$ar_ci_ub,
               ar_survives = r$ar_p_at_0 < 0.05)
  }))
}))
rownames(summary_rows) <- NULL
num_cols <- c("iv_estimate", "iv_se", "iv_p", "ar_p_at_0", "ar_ci_lb", "ar_ci_ub")
summary_rows[, num_cols] <- round(summary_rows[, num_cols], 5)
write.csv(summary_rows, file.path(OUT_DIR, "magnitude_fix_summary.csv"), row.names = FALSE)
message("\n\n"); print(summary_rows)

# ---- AR curve plots, all three versions per outcome overlaid -----------------
palette_categorical <- c("#2a78d6", "#eb6834", "#1baf7a")
ink_primary <- "#0b0b0b"; ink_secondary <- "#52514e"; gridline <- "#e1e0d9"
theme_custom <- function(base_size = 13) {
  theme_minimal(base_size = base_size) +
    theme(plot.title = element_text(face = "bold", color = ink_primary),
          plot.subtitle = element_text(color = ink_secondary),
          axis.text = element_text(color = ink_secondary),
          panel.grid = element_line(color = gridline), legend.position = "bottom")
}

for (nm in names(results)) {
  res <- results[[nm]]
  df <- do.call(rbind, lapply(list(res$raw, res$ihs, res$wins), function(r) {
    data.frame(beta0 = r$grid, p = r$grid_p, version = r$label)
  }))
  p <- ggplot(df, aes(x = beta0, y = p, color = version)) +
    geom_hline(yintercept = 0.05, color = "#e34948", linetype = "dashed", linewidth = 0.5) +
    geom_vline(xintercept = 0, color = gridline, linewidth = 0.5) +
    geom_line(linewidth = 0.7) +
    scale_color_manual(values = palette_categorical) +
    facet_wrap(~version, scales = "free_x") +
    labs(title = paste0("Anderson-Rubin test curves: ", nm, " (raw vs. IHS vs. winsorized)"),
         subtitle = "Region above the red line = AR-robust 95% CI",
         x = expression(beta[0]), y = "AR test p-value", color = NULL) +
    theme_custom() + theme(legend.position = "none")
  ggsave(file.path(fig_dir, paste0("ar_curves_", nm, "_all_versions.png")), p, width = 13, height = 5, bg = "white")
}

message("\nDone. Outputs in ", OUT_DIR)
