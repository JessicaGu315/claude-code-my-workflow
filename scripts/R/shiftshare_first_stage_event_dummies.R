# =============================================================================
# shiftshare_first_stage_event_dummies.R — Re-test shift-share first-stage
# relevance with SEPARATE per-shock-event dummies, instead of the single
# ordinal Shock_t (0/1/2) used in shiftshare_first_stage.R and its
# continuous-shock sibling. Motivated by a specific pattern in the already-
# produced hazard-by-exposure-quartile plot (shiftshare_first_stage.R,
# figures/hazard_by_exposure_quartile.png): Q4 (highest sim_ai_reliant)
# shows a visibly elevated hazard right at t=6-7 (immediately post-ChatGPT)
# relative to Q1-Q3, a pattern NOT repeated at t=10 (GPT-4, where Q3 spikes
# instead). All three prior first-stage specs (did_credibility_verdict.md,
# 2026-08-05 addenda) forced a SINGLE linear slope across both the
# ChatGPT-only window and the GPT-4-onward window (an ordinal "shock" variable
# steps 0->1->2, and the continuous Google Trends index moves smoothly across
# both events) -- if the true relationship is "elevated hazard right after
# ChatGPT specifically, nothing differential at GPT-4," forcing one shared
# slope would average a real early effect against a null later one and could
# net out to the small, wrong-signed, insignificant interaction already
# found three times. This script tests that directly: it does NOT reuse a
# shock variable at all, but two separate non-overlapping post-event dummies,
# each with its OWN interaction slope.
#
# Exposure_i: sim_ai_reliant (continuous), matching the PRIMARY design (not
# the topic-based robustness measure) -- this is the specification the
# quartile plot's pattern was actually observed in.
#
# Windows (same 6/10 calendar breakpoints already established and verified
# in shiftshare_first_stage.R -- not re-derived):
#   post_chatgpt_only: t in [6, 9]   (ChatGPT launched, GPT-4 not yet)
#   post_gpt4_plus:    t >= 10       (GPT-4 onward; Midjourney v5's fuzzy
#                                      "~2023-04/05" date falls inside this
#                                      window too (t=11-12) and can't be
#                                      cleanly separated from GPT-4 at
#                                      monthly panel resolution -- the
#                                      design sketch's own reason for
#                                      excluding Midjourney from the primary
#                                      spec applies here identically, so this
#                                      window is deliberately left pooled
#                                      rather than split further)
#
# Two interaction coefficients now tested jointly (fixest::wald()), not one
# -- reported together regardless of which is larger, per
# inference-robustness.md ("never pick the family that makes the result
# survive"): both are shown even if only one is significant.
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(fixest); library(ggplot2)
})

PROJECT_SEED <- 20260806L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "shiftshare_first_stage_event_dummies")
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

# ---- Risk-set construction ---------------------------------------------------
# Identical to shiftshare_first_stage.R -- same panel, same checks.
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

# ---- Per-event dummies (replaces the ordinal Shock_t) -------------------------
risk_panel <- risk_panel %>%
  mutate(
    post_chatgpt_only = as.integer(t >= 6 & t < 10),
    post_gpt4_plus     = as.integer(t >= 10)
  )
message("Window distribution (pre / post-ChatGPT-only / post-GPT-4-plus):")
print(table(
  case_when(risk_panel$post_gpt4_plus == 1 ~ "post_gpt4_plus",
            risk_panel$post_chatgpt_only == 1 ~ "post_chatgpt_only",
            TRUE ~ "pre")
))

# ---- First-stage regression: two separate interaction slopes ------------------
mod <- feols(
  banned_it ~ sim_ai_reliant + sim_ai_reliant:post_chatgpt_only + sim_ai_reliant:post_gpt4_plus +
    age_years + over18 | month,
  data = risk_panel, cluster = ~subreddit_id
)
message("\n=== First-stage regression (per-event dummies) ===")
print(summary(mod))
saveRDS(mod, file.path(OUT_DIR, "first_stage_model.rds"))

coef_tab <- as.data.frame(summary(mod)$coeftable)
coef_tab$term <- rownames(coef_tab)
write.csv(coef_tab, file.path(OUT_DIR, "first_stage_coefs.csv"), row.names = FALSE)

for (nm in c("sim_ai_reliant:post_chatgpt_only", "sim_ai_reliant:post_gpt4_plus")) {
  row <- coef_tab[coef_tab$term == nm, ]
  message(sprintf("\n=== %s ===\nEstimate: %.5f | SE: %.5f | t: %.3f | p: %.5f",
                   nm, row$Estimate, row$`Std. Error`, row$`t value`, row$`Pr(>|t|)`))
}

# Joint relevance test: are the two interaction slopes JOINTLY different from
# zero? This is the correct weak-instrument-style check now that relevance is
# split across two coefficients instead of carried by one t-stat.
joint_test <- tryCatch(
  fixest::wald(mod, keep = "sim_ai_reliant:post"),
  error = function(e) { message("wald() ERROR: ", conditionMessage(e)); NULL }
)
if (!is.null(joint_test)) {
  message("\n=== Joint relevance test (both interaction terms) ===")
  print(joint_test)
}

# ---- Hazard-by-exposure-quartile plot, with all three shock dates -----------
# Extends shiftshare_first_stage.R's plot (same palette/theme/quartile
# construction) with a third vline for Midjourney v5's window-level date
# (t=11 = 2023-04, the fuzzy "~2023-04/05" resolved to whichever month starts
# that window -- imprecision doesn't matter at monthly panel resolution).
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

event_lines <- data.frame(t = c(6, 10, 11), label = c("ChatGPT", "GPT-4", "Midjourney v5"))

p <- ggplot(hazard_by_quartile, aes(x = t, y = hazard, color = exposure_quartile)) +
  geom_vline(data = event_lines, aes(xintercept = t), color = gridline, linewidth = 0.5, linetype = "dashed") +
  geom_text(data = event_lines, aes(x = t, y = max(hazard_by_quartile$hazard) * 1.05, label = label),
            inherit.aes = FALSE, size = 3, color = ink_secondary, hjust = -0.05) +
  annotate("rect", xmin = 6, xmax = 10, ymin = -Inf, ymax = Inf, fill = palette_categorical[4], alpha = 0.05) +
  geom_line(linewidth = 0.6) +
  geom_point(size = 1.5) +
  scale_color_manual(values = palette_categorical) +
  labs(title = "Monthly ban hazard by AI-exposure quartile",
       subtitle = "Shaded band = post-ChatGPT-only window (its own interaction slope, tested separately from post-GPT-4)",
       x = "Month index (t)", y = "P(ban this month | at risk)", color = NULL) +
  theme_custom()
ggsave(file.path(fig_dir, "hazard_by_exposure_quartile_event_windows.png"), p, width = 11, height = 5.5, bg = "white")

message("\nDone. Outputs in ", OUT_DIR)
