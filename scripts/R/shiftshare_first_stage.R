# =============================================================================
# shiftshare_first_stage.R — First-stage relevance check for the shift-share
# (Bartik-style) instrument: does (pre-existing AI-content exposure) x
# (aggregate AI-salience shock) predict which subreddits adopt an
# AI-content-ban rule, and when?
#
# Design sketch: quality_reports/advisor_briefing_2026-08-04_shift-share-iv-
# design-sketch.md, section 2. This is the GATING check before investing in
# the harder unresolved pieces of that sketch (staggered-timing-outcome-model
# complexity, full GPI/BHJ validity battery) -- same "test feasibility before
# scaling" discipline as gsynth_exploration.R / trajectory matching / synthdid
# earlier this project.
#
# Discrete-time hazard design: for each treated unit, t=1..g-1 are at-risk
# zero-rows, t=g is the event (banned_it=1), t>g is dropped (no longer at
# risk). Control units (g=0) contribute at-risk zero-rows for every t --
# never fail, informative the same way censored observations are in survival
# analysis.
#
# Shock_t: a 2-step calendar function on the two most confidently-dated
# global AI-product events (ChatGPT launch 2022-11-30 -> t=6; GPT-4 launch
# 2023-03-14 -> t=10). Midjourney v5's fuzzier date is deliberately left out
# of this primary spec (design sketch's own honesty about "only ~3-5
# credible shocks" -- using the two cleanest).
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R via
# a pre-set WINDOW_START, same convention as every diagnostic script today.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(fixest)
})

PROJECT_SEED <- 20260805L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "shiftshare_first_stage")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

# ---- sim_ai_reliant (exposure weight) ----------------------------------------
# Already carried into `analysis` by 02_clean.R itself (`subs` merges
# raw_archetype's dominant_archetype/dominant_archetype_sim/sim_ai_reliant --
# confirmed via direct inspection of 02_clean.R, not re-merged here).
stopifnot("sim_ai_reliant missing from analysis" = "sim_ai_reliant" %in% names(analysis),
          "sim_ai_reliant has NAs" = !anyNA(analysis$sim_ai_reliant))

# ---- Risk-set construction ---------------------------------------------------
risk_panel <- analysis %>%
  filter(group == "control" | (group == "treated" & t <= g)) %>%
  mutate(banned_it = as.integer(group == "treated" & t == g))

# Verification: treated units contribute exactly g rows (g-1 zeros + 1 one);
# control units contribute exactly 33 zero-rows.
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
        sum(risk_panel$banned_it), " ban events (should equal treated N = ",
        length(unique(analysis$subreddit_id[analysis$group == "treated"])), ")")

# ---- Shock_t: 2-step calendar function ---------------------------------------
# t=6 -> 2022-11 (ChatGPT launch, 2022-11-30); t=10 -> 2023-03 (GPT-4 launch,
# 2023-03-14). Confirmed via direct date-to-t mapping against month_levels.
risk_panel$shock <- findInterval(risk_panel$t, c(6, 10))
message("Shock distribution (0=pre-ChatGPT, 1=post-ChatGPT/pre-GPT-4, 2=post-GPT-4):")
print(table(risk_panel$shock))

# ---- First-stage regression --------------------------------------------------
# No unit FE: sim_ai_reliant is cross-sectional/time-invariant, would be
# collinear with a unit FE. Month FE absorbs shock's own main effect (a
# deterministic function of calendar month) -- the interaction term is what
# carries the actual cross-sectional-x-time identifying variation.
mod <- feols(
  banned_it ~ sim_ai_reliant + sim_ai_reliant:shock + age_years + over18 | month,
  data = risk_panel, cluster = ~subreddit_id
)
message("\n=== First-stage regression ===")
print(summary(mod))
saveRDS(mod, file.path(OUT_DIR, "first_stage_model.rds"))

coef_tab <- as.data.frame(summary(mod)$coeftable)
coef_tab$term <- rownames(coef_tab)
write.csv(coef_tab, file.path(OUT_DIR, "first_stage_coefs.csv"), row.names = FALSE)

interaction_row <- coef_tab[coef_tab$term == "sim_ai_reliant:shock", ]
message("\n=== Relevance check: sim_ai_reliant:shock ===")
message("Estimate: ", round(interaction_row$Estimate, 5),
        " | SE: ", round(interaction_row$`Std. Error`, 5),
        " | t: ", round(interaction_row$`t value`, 3),
        " | p: ", round(interaction_row$`Pr(>|t|)`, 5))
message("(single-regressor t^2 = F, so this t-stat doubles as the weak-instrument check)")

# ---- Hazard-by-exposure-quartile plot ----------------------------------------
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

p <- ggplot(hazard_by_quartile, aes(x = t, y = hazard, color = exposure_quartile)) +
  geom_vline(xintercept = c(6, 10), color = gridline, linewidth = 0.5, linetype = "dashed") +
  annotate("text", x = 6, y = max(hazard_by_quartile$hazard) * 1.05, label = "ChatGPT",
           size = 3, color = ink_secondary, hjust = -0.05) +
  annotate("text", x = 10, y = max(hazard_by_quartile$hazard) * 1.05, label = "GPT-4",
           size = 3, color = ink_secondary, hjust = -0.05) +
  geom_line(linewidth = 0.6) +
  geom_point(size = 1.5) +
  scale_color_manual(values = palette_categorical) +
  labs(title = "Monthly ban hazard by AI-exposure quartile",
       subtitle = "Dashed lines mark the two shock dates used in the first-stage regression",
       x = "Month index (t)", y = "P(ban this month | at risk)", color = NULL) +
  theme_custom()
ggsave(file.path(fig_dir, "hazard_by_exposure_quartile.png"), p, width = 11, height = 5.5, bg = "white")

message("\nDone. Outputs in ", OUT_DIR)
