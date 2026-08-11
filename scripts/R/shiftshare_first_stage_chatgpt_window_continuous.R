# =============================================================================
# shiftshare_first_stage_chatgpt_window_continuous.R — Continuous within-window
# intensity version of the winning ChatGPT-only-window spec from
# shiftshare_first_stage_event_dummies.R (t=3.05, p=0.0023 on
# sim_ai_reliant:post_chatgpt_only; did_credibility_verdict.md addendum,
# 2026-08-06), applying that script's own lesson (don't force a shared slope
# across qualitatively different shock events) to the CONTINUOUS shock
# design too: instead of a single scalar Google Trends index spanning the
# full panel (shiftshare_first_stage_continuous.R, which pools the
# ChatGPT and GPT-4 windows into one slope and found nothing, t=-0.65), this
# script uses the continuous Google Trends "ChatGPT" search-interest series
# (its own term, NOT the 3-term composite_index -- Midjourney/generic-"AI"
# search interest has no reason to track exposure-specific timing WITHIN
# this narrow window and would only add noise) but TRUNCATES THE SAMPLE
# itself to the ChatGPT-adjacent window, t=3..9 (2022-08 .. 2023-02) --
# excluding the GPT-4 window (t>=10) from the regression entirely, not just
# zeroing the shock there. This is the same discipline as the event-dummies
# script, just applied to a continuous rather than binary shock.
#
# Motivation for widening the lower bound to t=3 (vs. the discrete version's
# t=6 start): the discrete dummy could only mark "before/after launch";
# a continuous index can use the pre-launch RAMP-UP in search interest
# (anticipation/rumor coverage before the 2022-11-30 launch) as additional
# within-window identifying variation, which a hard 0/1 cutoff at t=6
# necessarily discards.
#
# Hypothesis being tested: if the within-window relationship is really about
# EXPOSURE-WEIGHTED INTENSITY tracking search-interest intensity (not just a
# before/after step), the continuous version should show comparable or
# BETTER first-stage power than the discrete dummy, using a narrower,
# better-targeted sample -- and, per the user's stated rationale, may also
# ease the thin-complier-group problem found in the AR-robust second-stage
# check (shiftshare_second_stage_ar_test.R) by not forcing a hard in/out
# cutoff at the window boundary.
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(fixest); library(ggplot2)
})

PROJECT_SEED <- 20260806L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "shiftshare_first_stage_chatgpt_window_continuous")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"
T_LO <- 3L  # 2022-08 -- ramp-up window start
T_HI <- 9L  # 2023-02 -- last month before GPT-4 (t=10 = 2023-03, launch date, excluded)

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

stopifnot("sim_ai_reliant missing from analysis" = "sim_ai_reliant" %in% names(analysis),
          "sim_ai_reliant has NAs" = !anyNA(analysis$sim_ai_reliant))

# ---- Risk-set construction (identical to shiftshare_first_stage.R) ---------
risk_panel_full <- analysis %>%
  filter(group == "control" | (group == "treated" & t <= g)) %>%
  mutate(banned_it = as.integer(group == "treated" & t == g))

n_months <- length(unique(analysis$t))
check <- risk_panel_full %>%
  group_by(subreddit_id, group) %>%
  summarise(n_rows = n(), n_events = sum(banned_it), g = first(g), .groups = "drop")
stopifnot(
  "treated row count != g" = all(check$n_rows[check$group == "treated"] == check$g[check$group == "treated"]),
  "control row count != n_months" = all(check$n_rows[check$group == "control"] == n_months),
  "treated units must have exactly 1 event" = all(check$n_events[check$group == "treated"] == 1),
  "control units must have 0 events" = all(check$n_events[check$group == "control"] == 0)
)

# ---- Truncate to the ChatGPT-adjacent window, t=3..9 -- NOT a zeroed shock,
# the GPT-4 window's rows are dropped from the sample entirely. -----------------
risk_panel <- risk_panel_full %>% filter(t >= T_LO, t <= T_HI)
message("Risk-set panel truncated to t=", T_LO, "..", T_HI, ": ", nrow(risk_panel), " unit-months, ",
        sum(risk_panel$banned_it), " ban events (full-panel comparison script used ",
        nrow(risk_panel_full), " unit-months, ", sum(risk_panel_full$banned_it), " events)")

# ---- Shock_t: continuous Google Trends "ChatGPT" term series (NOT the
# 3-term composite -- see header) -----------------------------------------------
trends <- read.csv(here("data", "processed", "ai_salience_trends_monthly.csv"),
                    stringsAsFactors = FALSE)
stopifnot("trends file missing chatgpt_trend" = "chatgpt_trend" %in% names(trends))
risk_panel <- risk_panel %>% left_join(trends %>% select(month, chatgpt_trend), by = "month")
stopifnot("chatgpt_trend missing after merge -- month format mismatch?" = !anyNA(risk_panel$chatgpt_trend))
message("chatgpt_trend within t=", T_LO, "..", T_HI, ":")
print(risk_panel %>% distinct(t, chatgpt_trend) %>% arrange(t))

# ---- First-stage regression, truncated-window continuous shock ---------------
mod <- feols(
  banned_it ~ sim_ai_reliant + sim_ai_reliant:chatgpt_trend + age_years + over18 | month,
  data = risk_panel, cluster = ~subreddit_id
)
message("\n=== First-stage regression (continuous ChatGPT-trend shock, t=", T_LO, "..", T_HI, " only) ===")
print(summary(mod))
saveRDS(mod, file.path(OUT_DIR, "first_stage_model.rds"))

coef_tab <- as.data.frame(summary(mod)$coeftable)
coef_tab$term <- rownames(coef_tab)
write.csv(coef_tab, file.path(OUT_DIR, "first_stage_coefs.csv"), row.names = FALSE)

interaction_row <- coef_tab[coef_tab$term == "sim_ai_reliant:chatgpt_trend", ]
message("\n=== Relevance check: sim_ai_reliant:chatgpt_trend (continuous, truncated window) ===")
message("Estimate: ", round(interaction_row$Estimate, 6),
        " | SE: ", round(interaction_row$`Std. Error`, 6),
        " | t: ", round(interaction_row$`t value`, 3),
        " | p: ", round(interaction_row$`Pr(>|t|)`, 5))

# ---- Direct comparison against the discrete-window result --------------------
discrete_path <- here("scripts", "R", "_outputs", "shiftshare_first_stage_event_dummies", "first_stage_coefs.csv")
comparison <- NULL
if (file.exists(discrete_path)) {
  discrete_coefs <- read.csv(discrete_path, stringsAsFactors = FALSE)
  discrete_row <- discrete_coefs[discrete_coefs$term == "sim_ai_reliant:post_chatgpt_only", ]
  comparison <- data.frame(
    spec = c("discrete (post_chatgpt_only, full panel)", "continuous (chatgpt_trend, truncated t=3-9)"),
    estimate = c(discrete_row$Estimate, interaction_row$Estimate),
    se = c(discrete_row$Std..Error, interaction_row$`Std. Error`),
    t = c(discrete_row$t.value, interaction_row$`t value`),
    p = c(discrete_row$Pr...t.., interaction_row$`Pr(>|t|)`),
    n_obs = c(nrow(risk_panel_full), nrow(risk_panel))
  )
  comparison$F_equiv <- comparison$t^2
  write.csv(comparison, file.path(OUT_DIR, "discrete_vs_continuous_comparison.csv"), row.names = FALSE)
  message("\n=== Discrete vs. continuous first-stage comparison ===")
  print(comparison)
  message(sprintf(
    "\nStaiger-Stock F>10 rule of thumb: discrete t^2=%.2f (%s), continuous t^2=%.2f (%s)",
    comparison$F_equiv[1], if (comparison$F_equiv[1] > 10) "PASSES" else "borderline/fails",
    comparison$F_equiv[2], if (comparison$F_equiv[2] > 10) "PASSES" else "borderline/fails"
  ))
} else {
  message("\n[comparison skipped -- ", discrete_path, " not found]")
}

# ---- Hazard-by-exposure-quartile plot, truncated window, trend overlaid ------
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

shock_by_t <- risk_panel %>% distinct(t, chatgpt_trend) %>% arrange(t)
haz_range <- range(hazard_by_quartile$hazard)
shock_range <- range(shock_by_t$chatgpt_trend)
shock_by_t$shock_rescaled <- if (diff(shock_range) > 0) {
  haz_range[1] + (shock_by_t$chatgpt_trend - shock_range[1]) / diff(shock_range) * diff(haz_range)
} else {
  rep(mean(haz_range), nrow(shock_by_t))
}

p <- ggplot(hazard_by_quartile, aes(x = t, y = hazard, color = exposure_quartile)) +
  geom_vline(xintercept = 6, color = gridline, linewidth = 0.5, linetype = "dashed") +
  annotate("text", x = 6, y = max(hazard_by_quartile$hazard) * 1.05, label = "ChatGPT",
           size = 3, color = ink_secondary, hjust = -0.05) +
  geom_line(data = shock_by_t, aes(x = t, y = shock_rescaled), inherit.aes = FALSE,
            color = ink_secondary, linewidth = 0.8, linetype = "dashed", alpha = 0.6) +
  geom_line(linewidth = 0.6) +
  geom_point(size = 1.5) +
  scale_color_manual(values = palette_categorical) +
  labs(title = "Monthly ban hazard by AI-exposure quartile, t=3-9 only",
       subtitle = "Dashed grey line: Google Trends \"ChatGPT\" search interest (rescaled onto hazard's y-range)",
       x = "Month index (t)", y = "P(ban this month | at risk)", color = NULL) +
  theme_custom()
ggsave(file.path(fig_dir, "hazard_by_exposure_quartile_chatgpt_trend.png"), p, width = 11, height = 5.5, bg = "white")

message("\nDone. Outputs in ", OUT_DIR)
