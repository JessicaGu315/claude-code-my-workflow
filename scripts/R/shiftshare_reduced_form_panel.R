# =============================================================================
# shiftshare_reduced_form_panel.R — Reduced-form Bartik/shift-share panel
# regression: does (pre-existing AI-content exposure) x (aggregate AI-salience
# shock) predict engagement DIRECTLY, using the full monthly panel?
#
# Motivation (user, 2026-08-10): the prior shift-share IV work (first-stage
# hazard specs + cross-sectional 2SLS second stage, see did_credibility_
# verdict.md addenda 2026-08-05/06) found a first stage only in a narrow
# single-shock window, which mechanically produced a thin complier group
# (93/3,571) once collapsed to a two-period cross-section -- and that thin
# margin drove an implausible, sign-flipped, uncorroborated 2SLS estimate.
# This script sidesteps that specific failure mode by never collapsing the
# panel at all: regress the outcome directly on Exposure_i x Shock_t with
# unit + month FE, using every unit-month (no first-stage/second-stage split,
# no cross-sectional collapse). Standard Bartik/shift-share panel practice --
# the reduced form IS the estimate of interest here, not a diagnostic for a
# later 2SLS step.
#
# Explicitly NOT a full "IV + Callaway-Sant'Anna" integration -- see
# quality_reports/plans/lively-sparking-squirrel.md (2026-08-10) for why that
# is out of scope for this pass (no established estimator; a naive panel-FE
# 2SLS on a staggered banned_it indicator would reintroduce the exact TWFE
# forbidden-comparison bias this project uses att_gt to avoid everywhere
# else). This script estimates a DIFFERENT, well-identified estimand: the
# effect of AI-salience-weighted-by-exposure on engagement, regardless of
# ban status -- connecting it back to "the effect of banning" requires an
# additional exclusion-restriction argument, stated not assumed (see verdict
# addendum).
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(fixest)
})

PROJECT_SEED <- 20260810L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "shiftshare_reduced_form_panel")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

stopifnot("sim_ai_reliant missing from analysis" = "sim_ai_reliant" %in% names(analysis),
          "sim_ai_reliant has NAs" = !anyNA(analysis$sim_ai_reliant))

# ---- Shock_t: continuous (Google Trends composite) + discrete (calendar) ----
trends <- read.csv(here("data", "processed", "ai_salience_trends_monthly.csv"),
                    stringsAsFactors = FALSE)
stopifnot("trends file missing composite_index" = "composite_index" %in% names(trends))

panel <- analysis %>% left_join(trends %>% select(month, composite_index), by = "month")
stopifnot("composite_index missing after merge -- month format mismatch?" = !anyNA(panel$composite_index))
panel$shock_continuous <- panel$composite_index
# Same 2-step calendar shock as shiftshare_first_stage.R (t=6 -> ChatGPT, t=10 -> GPT-4).
panel$shock_discrete <- findInterval(panel$t, c(6, 10))

message("Full panel: ", nrow(panel), " unit-months, ",
        length(unique(panel$subreddit_id)), " subreddits x ",
        length(unique(panel$t)), " months")
message("shock_continuous summary:"); print(summary(panel$shock_continuous))
message("shock_discrete distribution:"); print(table(panel$shock_discrete))

OUTCOMES <- c("unique_active_users", "n_posts")
SHOCKS <- c(continuous = "shock_continuous", discrete = "shock_discrete")

# ---- 1. Main reduced-form regressions ---------------------------------------
# Unit + month FE absorb sim_ai_reliant's and shock_t's own main effects
# (standard Bartik-panel practice) -- only the interaction is estimated. No
# control for banned_it: it is a post-exposure mediator, not a confounder: the
# whole point of the reduced form is to capture any effect operating through
# the ban decision, not condition it away.
run_reduced_form <- function(yname, shock_var) {
  f <- as.formula(paste0(yname, " ~ sim_ai_reliant:", shock_var, " | subreddit_id + t"))
  feols(f, data = panel, cluster = ~subreddit_id)
}

reduced_form_rows <- list()
reduced_form_models <- list()
for (yname in OUTCOMES) {
  for (shock_label in names(SHOCKS)) {
    shock_var <- SHOCKS[[shock_label]]
    message(sprintf("[%s / %s shock] reduced-form regression...", yname, shock_label))
    mod <- run_reduced_form(yname, shock_var)
    key <- paste(yname, shock_label, sep = "__")
    reduced_form_models[[key]] <- mod
    ct <- as.data.frame(summary(mod)$coeftable)
    ct$term <- rownames(ct)
    interaction_row <- ct[grepl(":", ct$term), ]
    reduced_form_rows[[key]] <- data.frame(
      yname = yname, shock = shock_label,
      estimate = interaction_row$Estimate, se = interaction_row$`Std. Error`,
      t = interaction_row$`t value`, p = interaction_row$`Pr(>|t|)`,
      outcome_mean = mean(panel[[yname]], na.rm = TRUE),
      outcome_sd = sd(panel[[yname]], na.rm = TRUE)
    )
  }
}
reduced_form_summary <- do.call(rbind, reduced_form_rows)
write.csv(reduced_form_summary, file.path(OUT_DIR, "reduced_form_coefs.csv"), row.names = FALSE)
saveRDS(reduced_form_models, file.path(OUT_DIR, "reduced_form_models.rds"))
message("\n--- Reduced-form coefficients (sim_ai_reliant x shock) ---")
print(reduced_form_summary, row.names = FALSE)

# ---- 2. Randomization inference (addresses the "too few shocks for cluster-
# robust asymptotics" concern from BHJ -- permute sim_ai_reliant across units,
# holding shock_t fixed, and build an empirical null for the interaction
# coefficient) -------------------------------------------------------------
N_PERM <- 999L
unit_exposure <- panel %>% distinct(subreddit_id, sim_ai_reliant)

permute_test <- function(yname, shock_var, observed_estimate) {
  perm_estimates <- numeric(N_PERM)
  for (b in seq_len(N_PERM)) {
    permuted <- unit_exposure
    permuted$sim_ai_reliant <- sample(permuted$sim_ai_reliant)
    names(permuted)[names(permuted) == "sim_ai_reliant"] <- "sim_ai_reliant_perm"
    perm_panel <- panel %>%
      select(subreddit_id, t, all_of(yname), all_of(shock_var)) %>%
      left_join(permuted, by = "subreddit_id")
    f <- as.formula(paste0(yname, " ~ sim_ai_reliant_perm:", shock_var, " | subreddit_id + t"))
    mod <- tryCatch(feols(f, data = perm_panel, notes = FALSE), error = function(e) NULL)
    perm_estimates[b] <- if (is.null(mod)) NA_real_ else coef(mod)[1]
  }
  perm_estimates <- perm_estimates[!is.na(perm_estimates)]
  p_perm <- mean(abs(perm_estimates) >= abs(observed_estimate))
  list(p_perm = p_perm, n_valid = length(perm_estimates),
       perm_sd = sd(perm_estimates))
}

message("\n=== Randomization inference (", N_PERM, " permutations per cell) ===")
perm_rows <- list()
for (yname in OUTCOMES) {
  for (shock_label in names(SHOCKS)) {
    shock_var <- SHOCKS[[shock_label]]
    key <- paste(yname, shock_label, sep = "__")
    observed <- reduced_form_summary$estimate[reduced_form_summary$yname == yname &
                                                  reduced_form_summary$shock == shock_label]
    message(sprintf("[%s / %s shock] permuting...", yname, shock_label))
    res <- permute_test(yname, shock_var, observed)
    perm_rows[[key]] <- data.frame(yname = yname, shock = shock_label,
                                    observed_estimate = observed,
                                    permutation_sd = res$perm_sd,
                                    p_permutation = res$p_perm,
                                    n_valid_permutations = res$n_valid)
  }
}
perm_summary <- do.call(rbind, perm_rows)
write.csv(perm_summary, file.path(OUT_DIR, "randomization_inference_pvalues.csv"), row.names = FALSE)
message("\n--- Randomization-inference p-values ---")
print(perm_summary, row.names = FALSE)

# ---- 3. GPI balance check: does sim_ai_reliant correlate with predetermined
# covariates that could independently drive engagement trends? -------------
unit_level <- analysis %>% distinct(subreddit_id, sim_ai_reliant, age_years, over18, is_restricted)
balance_mod <- lm(sim_ai_reliant ~ age_years + over18 + is_restricted, data = unit_level)
balance_check <- as.data.frame(summary(balance_mod)$coefficients)
balance_check$term <- rownames(balance_check)
write.csv(balance_check, file.path(OUT_DIR, "balance_check.csv"), row.names = FALSE)
message("\n--- GPI balance check: sim_ai_reliant ~ predetermined covariates ---")
print(balance_check, row.names = FALSE)
message("R-squared: ", round(summary(balance_mod)$r.squared, 5))

# ---- 4. Pre-shock placebo: 2022-06..2022-11, shock ~ 0 throughout (before
# ChatGPT existed) -- does exposure already predict a differential LINEAR
# trend before any shock exists? A nonzero interaction here would mean
# sim_ai_reliant proxies for something else. -------------------------------
preshock_panel <- panel %>% filter(t <= 6)  # t=6 is Nov 2022, ChatGPT launched 2022-11-30
message("\nPre-shock placebo window: t=1..6 (", length(unique(preshock_panel$t)), " months), shock_discrete range: ",
        paste(range(preshock_panel$shock_discrete), collapse = ".."))

preshock_rows <- list()
for (yname in OUTCOMES) {
  f <- as.formula(paste0(yname, " ~ sim_ai_reliant:t | subreddit_id + t"))
  mod <- feols(f, data = preshock_panel, cluster = ~subreddit_id)
  ct <- as.data.frame(summary(mod)$coeftable)
  ct$term <- rownames(ct)
  interaction_row <- ct[grepl(":", ct$term), ]
  preshock_rows[[yname]] <- data.frame(
    yname = yname, estimate = interaction_row$Estimate, se = interaction_row$`Std. Error`,
    t_stat = interaction_row$`t value`, p = interaction_row$`Pr(>|t|)`
  )
}
preshock_summary <- do.call(rbind, preshock_rows)
write.csv(preshock_summary, file.path(OUT_DIR, "preshock_placebo.csv"), row.names = FALSE)
message("\n--- Pre-shock placebo: sim_ai_reliant x linear trend, before any shock existed ---")
print(preshock_summary, row.names = FALSE)

# ---- Plot: binned scatter, exposure quartile x shock-period mean outcome --
suppressPackageStartupMessages(library(ggplot2))
palette_categorical <- c("#2a78d6", "#eb6834", "#1baf7a", "#8a5fc2")
ink_primary <- "#0b0b0b"; ink_secondary <- "#52514e"; gridline <- "#e1e0d9"
theme_custom <- function(base_size = 13) {
  theme_minimal(base_size = base_size) +
    theme(plot.title = element_text(face = "bold", color = ink_primary),
          plot.subtitle = element_text(color = ink_secondary),
          axis.text = element_text(color = ink_secondary),
          panel.grid = element_line(color = gridline), legend.position = "bottom")
}

panel$exposure_quartile <- ntile(panel$sim_ai_reliant, 4)
binned <- panel %>%
  group_by(exposure_quartile, t) %>%
  summarise(mean_users = mean(unique_active_users, na.rm = TRUE),
            shock = mean(shock_continuous), .groups = "drop") %>%
  mutate(exposure_quartile = factor(exposure_quartile,
                                     labels = c("Q1 (lowest exposure)", "Q2", "Q3", "Q4 (highest exposure)")))

p <- ggplot(binned, aes(x = t, y = mean_users, color = exposure_quartile)) +
  geom_vline(xintercept = c(6, 10), color = gridline, linewidth = 0.5, linetype = "dashed") +
  geom_line(linewidth = 0.6) +
  geom_point(size = 1.3) +
  scale_color_manual(values = palette_categorical) +
  labs(title = "Mean unique_active_users by AI-exposure quartile over time",
       subtitle = "Dashed lines mark ChatGPT (t=6) / GPT-4 (t=10) shock dates",
       x = "Month index (t)", y = "Mean unique_active_users", color = NULL) +
  theme_custom()
ggsave(file.path(fig_dir, "outcome_by_exposure_quartile.png"), p, width = 11, height = 5.5, bg = "white")

message("\nDone. Outputs in ", OUT_DIR)
