# =============================================================================
# shiftshare_first_stage_continuous.R — Same first-stage relevance check as
# shiftshare_first_stage.R, but with a CONTINUOUS AI-salience shock (Google
# Trends composite index) instead of the 2-step calendar dummy (ChatGPT/GPT-4
# launch dates), which showed no first-stage relevance (interaction
# t=-0.90, p=0.37 -- see did_credibility_verdict.md addendum, 2026-08-05).
#
# User's read after seeing that null result: the two-date step function may
# be too narrow to capture the SUSTAINED AI-salience rise already documented
# in this project (Lloyd et al. 2025's platform-wide AI-rule-adoption
# doubling; the calendar-clustering finding in did_credibility_verdict.md),
# rather than sim_ai_reliant being the wrong exposure measure. This script
# tests that read before swapping the exposure side.
#
# Shock_t: composite_index from scripts/python/fetch_ai_salience_trends.py
# (Google Trends "ChatGPT"/"Midjourney"/"artificial intelligence", worldwide,
# monthly, equal-weighted mean of each term's own z-score).
#
# Everything else (risk-set construction, exposure weight, regression spec,
# covariates) is IDENTICAL to shiftshare_first_stage.R -- only the shock
# variable changes, so the two runs are a clean apples-to-apples comparison.
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(fixest)
})

PROJECT_SEED <- 20260805L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "shiftshare_first_stage_continuous")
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

# ---- Risk-set construction (identical to shiftshare_first_stage.R) ---------
risk_panel <- analysis %>%
  filter(group == "control" | (group == "treated" & t <= g)) %>%
  mutate(banned_it = as.integer(group == "treated" & t == g))

n_months <- length(unique(analysis$t))
check <- risk_panel %>%
  group_by(subreddit_id, group) %>%
  summarise(n_rows = n(), n_events = sum(banned_it), g = first(g), .groups = "drop")
stopifnot(
  "treated row count != g" = all(check$n_rows[check$group == "treated"] == check$g[check$group == "treated"]),
  "control row count != n_months" = all(check$n_rows[check$group == "control"] == n_months),
  "treated units must have exactly 1 event" = all(check$n_events[check$group == "treated"] == 1),
  "control units must have 0 events" = all(check$n_events[check$group == "control"] == 0)
)
message("Risk-set panel: ", nrow(risk_panel), " unit-months, ",
        sum(risk_panel$banned_it), " ban events")

# ---- Shock_t: continuous Google Trends composite index -----------------------
trends <- read.csv(here("data", "processed", "ai_salience_trends_monthly.csv"),
                    stringsAsFactors = FALSE)
stopifnot("trends file missing composite_index" = "composite_index" %in% names(trends))
risk_panel <- risk_panel %>% left_join(trends %>% select(month, composite_index), by = "month")
stopifnot("composite_index missing after merge -- month format mismatch?" = !anyNA(risk_panel$composite_index))
risk_panel$shock <- risk_panel$composite_index
message("Shock (composite_index) summary:")
print(summary(risk_panel$shock))

# ---- First-stage regression (identical spec to shiftshare_first_stage.R,
# only `shock`'s definition differs) -------------------------------------------
mod <- feols(
  banned_it ~ sim_ai_reliant + sim_ai_reliant:shock + age_years + over18 | month,
  data = risk_panel, cluster = ~subreddit_id
)
message("\n=== First-stage regression (continuous shock) ===")
print(summary(mod))
saveRDS(mod, file.path(OUT_DIR, "first_stage_model.rds"))

coef_tab <- as.data.frame(summary(mod)$coeftable)
coef_tab$term <- rownames(coef_tab)
write.csv(coef_tab, file.path(OUT_DIR, "first_stage_coefs.csv"), row.names = FALSE)

interaction_row <- coef_tab[coef_tab$term == "sim_ai_reliant:shock", ]
message("\n=== Relevance check: sim_ai_reliant:shock (continuous) ===")
message("Estimate: ", round(interaction_row$Estimate, 5),
        " | SE: ", round(interaction_row$`Std. Error`, 5),
        " | t: ", round(interaction_row$`t value`, 3),
        " | p: ", round(interaction_row$`Pr(>|t|)`, 5))
message("(single-regressor t^2 = F, so this t-stat doubles as the weak-instrument check)")

# ---- Hazard-by-exposure-quartile plot, with the continuous shock overlaid --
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

risk_panel$exposure_quartile <- ntile(risk_panel$sim_ai_reliant, 4)
hazard_by_quartile <- risk_panel %>%
  group_by(exposure_quartile, t) %>%
  summarise(hazard = mean(banned_it), n_at_risk = n(), .groups = "drop") %>%
  mutate(exposure_quartile = factor(exposure_quartile,
                                     labels = c("Q1 (lowest exposure)", "Q2", "Q3", "Q4 (highest exposure)")))

# Rescale the composite index onto the hazard plot's y-range for visual overlay.
shock_by_t <- risk_panel %>% distinct(t, shock) %>% arrange(t)
haz_range <- range(hazard_by_quartile$hazard)
shock_range <- range(shock_by_t$shock)
shock_by_t$shock_rescaled <- haz_range[1] +
  (shock_by_t$shock - shock_range[1]) / (shock_range[2] - shock_range[1]) * diff(haz_range)

p <- ggplot(hazard_by_quartile, aes(x = t, y = hazard, color = exposure_quartile)) +
  geom_line(data = shock_by_t, aes(x = t, y = shock_rescaled), inherit.aes = FALSE,
            color = ink_secondary, linewidth = 0.8, linetype = "dashed", alpha = 0.6) +
  geom_line(linewidth = 0.6) +
  geom_point(size = 1.5) +
  scale_color_manual(values = palette_categorical) +
  labs(title = "Monthly ban hazard by AI-exposure quartile, vs. continuous AI-salience shock",
       subtitle = "Dashed grey line: Google Trends composite index (rescaled onto hazard's y-range for visual comparison)",
       x = "Month index (t)", y = "P(ban this month | at risk)", color = NULL) +
  theme_custom()
ggsave(file.path(fig_dir, "hazard_by_exposure_quartile_vs_shock.png"), p, width = 11, height = 5.5, bg = "white")

message("\nDone. Outputs in ", OUT_DIR)
