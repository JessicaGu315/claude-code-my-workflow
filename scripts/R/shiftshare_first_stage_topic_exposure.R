# =============================================================================
# shiftshare_first_stage_topic_exposure.R — Same first-stage relevance check,
# but swapping the EXPOSURE side (sim_ai_reliant -> a binary Topic-based
# measure) after the SHOCK side was ruled out as the problem: both the 2-step
# calendar dummy (t=-0.90, p=0.37) and a continuous Google Trends composite
# index (t=-0.65, p=0.52) showed no first-stage relevance with sim_ai_reliant
# as exposure -- see did_credibility_verdict.md addenda, 2026-08-05. Per
# user's own fallback plan, this is the second (not first) exposure measure
# tried, only after the richer-shock hypothesis failed.
#
# Exposure_i: binary high-AI-exposure Topic indicator (Art, Image Sharing,
# Writing, Technology and Science, Humor, Entertainment -- the a priori list
# from the design sketch, chosen on mechanical grounds: image/text-generation
# tools map onto these topics directly), from subreddit_taxonomy_topic.csv
# (NOT currently loaded by 01_load.R/02_clean.R -- loaded fresh here, this
# script's own concern, not a pipeline change).
#
# Shock_t: the continuous Google Trends composite index (held constant from
# the previous script, changing only the exposure side, per good practice --
# one change at a time).
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(fixest)
})

PROJECT_SEED <- 20260805L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "shiftshare_first_stage_topic_exposure")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

# ---- Topic-based binary exposure (loaded fresh; not part of the shared
# pipeline env) -----------------------------------------------------------------
topic_raw <- read.csv(here("data", "processed", "subreddit_taxonomy_topic.csv"), stringsAsFactors = FALSE)
topic_raw$subreddit_lower <- tolower(topic_raw$subreddit)
HIGH_EXPOSURE_TOPICS <- c("Art", "Image Sharing", "Writing", "Technology and Science", "Humor", "Entertainment")
topic_raw$high_exposure_topic <- as.integer(topic_raw$topic %in% HIGH_EXPOSURE_TOPICS)

analysis <- analysis %>%
  left_join(topic_raw %>% select(subreddit_lower, topic, high_exposure_topic), by = "subreddit_lower")
stopifnot("high_exposure_topic missing after merge" = !anyNA(analysis$high_exposure_topic))
message("High-exposure-topic share: ", round(mean(analysis$high_exposure_topic[!duplicated(analysis$subreddit_id)]), 4),
        " (", sum(analysis$high_exposure_topic[!duplicated(analysis$subreddit_id)]), " of ",
        length(unique(analysis$subreddit_id)), " units)")

# ---- Risk-set construction (identical to prior scripts) ---------------------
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
message("Risk-set panel: ", nrow(risk_panel), " unit-months, ", sum(risk_panel$banned_it), " ban events")

# ---- Shock_t: continuous Google Trends composite index (held constant) -----
trends <- read.csv(here("data", "processed", "ai_salience_trends_monthly.csv"), stringsAsFactors = FALSE)
risk_panel <- risk_panel %>% left_join(trends %>% select(month, composite_index), by = "month")
stopifnot("composite_index missing after merge" = !anyNA(risk_panel$composite_index))
risk_panel$shock <- risk_panel$composite_index

# ---- First-stage regression ---------------------------------------------------
mod <- feols(
  banned_it ~ high_exposure_topic + high_exposure_topic:shock + age_years + over18 | month,
  data = risk_panel, cluster = ~subreddit_id
)
message("\n=== First-stage regression (topic exposure x continuous shock) ===")
print(summary(mod))
saveRDS(mod, file.path(OUT_DIR, "first_stage_model.rds"))

coef_tab <- as.data.frame(summary(mod)$coeftable)
coef_tab$term <- rownames(coef_tab)
write.csv(coef_tab, file.path(OUT_DIR, "first_stage_coefs.csv"), row.names = FALSE)

interaction_row <- coef_tab[coef_tab$term == "high_exposure_topic:shock", ]
message("\n=== Relevance check: high_exposure_topic:shock ===")
message("Estimate: ", round(interaction_row$Estimate, 5),
        " | SE: ", round(interaction_row$`Std. Error`, 5),
        " | t: ", round(interaction_row$`t value`, 3),
        " | p: ", round(interaction_row$`Pr(>|t|)`, 5))

# ---- Hazard by exposure group (binary, so 2 lines not 4) -------------------
suppressPackageStartupMessages(library(ggplot2))
palette_categorical <- c("#2a78d6", "#eb6834")
ink_primary <- "#0b0b0b"; ink_secondary <- "#52514e"; gridline <- "#e1e0d9"
theme_custom <- function(base_size = 13) {
  theme_minimal(base_size = base_size) +
    theme(plot.title = element_text(face = "bold", color = ink_primary),
          plot.subtitle = element_text(color = ink_secondary),
          axis.text = element_text(color = ink_secondary),
          panel.grid = element_line(color = gridline), legend.position = "bottom")
}

hazard_by_group <- risk_panel %>%
  group_by(high_exposure_topic, t) %>%
  summarise(hazard = mean(banned_it), n_at_risk = n(), .groups = "drop") %>%
  mutate(group_label = factor(high_exposure_topic, labels = c("Low/other-topic exposure", "High-exposure topics")))

shock_by_t <- risk_panel %>% distinct(t, shock) %>% arrange(t)
haz_range <- range(hazard_by_group$hazard)
shock_range <- range(shock_by_t$shock)
shock_by_t$shock_rescaled <- haz_range[1] +
  (shock_by_t$shock - shock_range[1]) / (shock_range[2] - shock_range[1]) * diff(haz_range)

p <- ggplot(hazard_by_group, aes(x = t, y = hazard, color = group_label)) +
  geom_line(data = shock_by_t, aes(x = t, y = shock_rescaled), inherit.aes = FALSE,
            color = ink_secondary, linewidth = 0.8, linetype = "dashed", alpha = 0.6) +
  geom_line(linewidth = 0.7) +
  geom_point(size = 1.8) +
  scale_color_manual(values = palette_categorical) +
  labs(title = "Monthly ban hazard: high-AI-exposure topics vs. everything else",
       subtitle = "Dashed grey line: Google Trends composite index (rescaled for visual comparison)",
       x = "Month index (t)", y = "P(ban this month | at risk)", color = NULL) +
  theme_custom()
ggsave(file.path(fig_dir, "hazard_by_topic_exposure_vs_shock.png"), p, width = 11, height = 5.5, bg = "white")

message("\nDone. Outputs in ", OUT_DIR)
