# =============================================================================
# shiftshare_first_stage_chatgpt_intensity_samewindow.R — True apples-to-apples
# discrete-vs-continuous comparison, fixing the confound in the previous
# attempt (shiftshare_first_stage_chatgpt_window_continuous.R): that script
# widened the window to t=3-9 AND restricted the SAMPLE to only those 7
# months, so its weaker result (t=1.83 vs the discrete t=3.05) could have
# come from either change, not cleanly from "continuous vs discrete" alone --
# and post-hoc, three of those added months (t=3,4,5) turned out to have
# chatgpt_trend == 0 (ChatGPT didn't exist yet to search for), adding pure
# noise. That comparison is not reused here.
#
# This script instead reproduces shiftshare_first_stage_event_dummies.R's
# EXACT design -- same full 33-month panel (136,476 unit-months), same two-
# term structure (a ChatGPT-window term + a separate post_gpt4_plus term,
# so the GPT-4 period is still controlled for exactly as before), same
# window boundary (t=6..9) -- and changes ONLY how the ChatGPT-window term is
# coded:
#   discrete (already run):   post_chatgpt_only = 1{t in [6,9]}, else 0
#   continuous (this script): chatgpt_window_intensity = chatgpt_trend if
#                              t in [6,9], else 0 (i.e., the shock is "off"
#                              outside its own window, exactly like the
#                              discrete dummy is "off" outside its window --
#                              only the ON state's value differs: constant 1
#                              vs. the actual rising search-interest series
#                              0.25 -> 7.25 -> 16.2 -> 29.8 across t=6..9)
#
# Everything else -- sample, controls, FE, clustering, the separate
# post_gpt4_plus term -- is held IDENTICAL to shiftshare_first_stage_event_
# dummies.R, so any difference in the ChatGPT-term's t-stat is attributable
# to the discrete/continuous encoding choice alone, not a sample or window
# change.
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(fixest); library(ggplot2)
})

PROJECT_SEED <- 20260806L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "shiftshare_first_stage_chatgpt_intensity_samewindow")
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

# ---- Risk-set construction (identical to shiftshare_first_stage.R / event_dummies.R) ---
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
        sum(risk_panel$banned_it), " ban events -- matches event_dummies.R exactly")

# ---- Continuous within-window intensity (0 outside t=6..9, same boundary as
# the discrete post_chatgpt_only) + the unchanged post_gpt4_plus dummy --------
trends <- read.csv(here("data", "processed", "ai_salience_trends_monthly.csv"),
                    stringsAsFactors = FALSE)
stopifnot("trends file missing chatgpt_trend" = "chatgpt_trend" %in% names(trends))
risk_panel <- risk_panel %>% left_join(trends %>% select(month, chatgpt_trend), by = "month")
stopifnot("chatgpt_trend missing after merge -- month format mismatch?" = !anyNA(risk_panel$chatgpt_trend))

risk_panel <- risk_panel %>%
  mutate(
    chatgpt_window_intensity = if_else(t >= 6 & t < 10, chatgpt_trend, 0),
    post_gpt4_plus            = as.integer(t >= 10)
  )
message("\nchatgpt_window_intensity by t (0 outside t=6..9, by construction):")
print(risk_panel %>% distinct(t, chatgpt_window_intensity) %>% arrange(t) %>% filter(t <= 12))

# ---- First-stage regression: continuous-in-window term + gpt4 dummy ----------
mod <- feols(
  banned_it ~ sim_ai_reliant + sim_ai_reliant:chatgpt_window_intensity + sim_ai_reliant:post_gpt4_plus +
    age_years + over18 | month,
  data = risk_panel, cluster = ~subreddit_id
)
message("\n=== First-stage regression (continuous within-window intensity, SAME window/sample as discrete) ===")
print(summary(mod))
saveRDS(mod, file.path(OUT_DIR, "first_stage_model.rds"))

coef_tab <- as.data.frame(summary(mod)$coeftable)
coef_tab$term <- rownames(coef_tab)
write.csv(coef_tab, file.path(OUT_DIR, "first_stage_coefs.csv"), row.names = FALSE)

for (nm in c("sim_ai_reliant:chatgpt_window_intensity", "sim_ai_reliant:post_gpt4_plus")) {
  row <- coef_tab[coef_tab$term == nm, ]
  message(sprintf("\n=== %s ===\nEstimate: %.6f | SE: %.6f | t: %.3f | p: %.5f",
                   nm, row$Estimate, row$`Std. Error`, row$`t value`, row$`Pr(>|t|)`))
}

# ---- Direct, truly matched comparison against the discrete-dummy result -----
discrete_path <- here("scripts", "R", "_outputs", "shiftshare_first_stage_event_dummies", "first_stage_coefs.csv")
if (file.exists(discrete_path)) {
  discrete_coefs <- read.csv(discrete_path, stringsAsFactors = FALSE)
  discrete_row <- discrete_coefs[discrete_coefs$term == "sim_ai_reliant:post_chatgpt_only", ]
  cont_row <- coef_tab[coef_tab$term == "sim_ai_reliant:chatgpt_window_intensity", ]
  comparison <- data.frame(
    spec = c("discrete (post_chatgpt_only, full panel, t=6-9 window)",
             "continuous (chatgpt_window_intensity, SAME full panel, SAME t=6-9 window)"),
    estimate = c(discrete_row$Estimate, cont_row$Estimate),
    se = c(discrete_row$Std..Error, cont_row$`Std. Error`),
    t = c(discrete_row$t.value, cont_row$`t value`),
    p = c(discrete_row$Pr...t.., cont_row$`Pr(>|t|)`),
    n_obs = nrow(risk_panel)
  )
  comparison$F_equiv <- comparison$t^2
  write.csv(comparison, file.path(OUT_DIR, "discrete_vs_continuous_samewindow_comparison.csv"), row.names = FALSE)
  message("\n=== TRUE apples-to-apples comparison (same sample, same window, only encoding differs) ===")
  print(comparison)
  message(sprintf(
    "\nStaiger-Stock F>10 rule of thumb: discrete t^2=%.2f (%s), continuous t^2=%.2f (%s)",
    comparison$F_equiv[1], if (comparison$F_equiv[1] > 10) "PASSES" else "borderline/fails",
    comparison$F_equiv[2], if (comparison$F_equiv[2] > 10) "PASSES" else "borderline/fails"
  ))
} else {
  message("\n[comparison skipped -- ", discrete_path, " not found]")
}

message("\nDone. Outputs in ", OUT_DIR)
