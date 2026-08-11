# =============================================================================
# summary_statistics.R — Descriptive statistics on the PRIMARY (original)
# analysis panel: sample composition, outcome descriptives, covariate balance.
#
# Requested (2026-08-06): "back to the original panel, just run a summary
# statistics and basic regression (staggered did) first, to see the point
# estimate" -- for an advisor briefing document + slide deck. This script
# covers the summary-statistics half. The point estimate is NOT recomputed
# here -- it already exists at scripts/R/_outputs/att_summary_table.csv,
# produced by the standard 00_run_all.R pipeline on this same primary window
# (02_clean.R defaults to WINDOW_START="2022-12", WINDOW_END="2025-02" when
# neither is pre-set -- left unset here on purpose, so this script uses the
# ORIGINAL primary window, not the extended 2022-06 window used by this
# session's diagnostic scripts).
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr)
})

PROJECT_SEED <- 20260806L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "summary_stats")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)

message("=== Loading + building PRIMARY panel (default window) ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

analysis$e <- ifelse(analysis$group == "treated", analysis$t - analysis$g, NA_integer_)

# ---- 1. Sample composition --------------------------------------------------
n_treated <- length(unique(analysis$subreddit_id[analysis$group == "treated"]))
n_control <- length(unique(analysis$subreddit_id[analysis$group == "control"]))

archetype_composition <- analysis %>%
  distinct(subreddit_id, group, dominant_archetype) %>%
  group_by(dominant_archetype, group) %>%
  summarise(n_units = n(), .groups = "drop") %>%
  tidyr::pivot_wider(names_from = group, values_from = n_units, values_fill = 0)

sample_composition <- data.frame(
  quantity = c("treated_units", "control_units", "total_units",
               "subreddit_month_rows", "months_in_panel",
               "window_start", "window_end"),
  value = c(n_treated, n_control, n_treated + n_control,
            nrow(analysis), length(unique(analysis$month)),
            WINDOW_START, WINDOW_END)
)

write.csv(sample_composition, file.path(OUT_DIR, "sample_composition.csv"), row.names = FALSE)
write.csv(archetype_composition, file.path(OUT_DIR, "archetype_composition.csv"), row.names = FALSE)

message("\nSample composition:")
print(sample_composition, row.names = FALSE)
message("\nBy archetype:")
print(archetype_composition)

# ---- 2. Outcome descriptives -------------------------------------------------
outcome_vars <- c("unique_active_users", "n_posts", "n_comments")

describe_vec <- function(x) {
  data.frame(n_obs = length(x), mean = mean(x, na.rm = TRUE), median = median(x, na.rm = TRUE),
             sd = sd(x, na.rm = TRUE), min = min(x, na.rm = TRUE), max = max(x, na.rm = TRUE))
}

by_group <- bind_rows(lapply(outcome_vars, function(v) {
  analysis %>%
    group_by(group) %>%
    summarise(describe_vec(.data[[v]]), .groups = "drop") %>%
    mutate(outcome = v, split = "by_group", .before = 1)
}))

by_period <- bind_rows(lapply(outcome_vars, function(v) {
  analysis %>%
    filter(group == "treated") %>%
    mutate(period = ifelse(e < 0, "pre", "post")) %>%
    group_by(period) %>%
    summarise(describe_vec(.data[[v]]), .groups = "drop") %>%
    mutate(outcome = v, split = "treated_pre_vs_post", .before = 1)
}))

outcome_descriptives <- bind_rows(by_group %>% rename(cell = group),
                                   by_period %>% rename(cell = period)) %>%
  mutate(across(where(is.numeric), ~ round(., 2)))

write.csv(outcome_descriptives, file.path(OUT_DIR, "outcome_descriptives.csv"), row.names = FALSE)
message("\nOutcome descriptives:")
print(outcome_descriptives, row.names = FALSE)

# ---- 3. Covariate balance (treated vs. control, unconditional means) --------
covariate_vars <- c("age_years", "over18", "is_restricted")

covariate_balance <- bind_rows(lapply(covariate_vars, function(v) {
  analysis %>%
    distinct(subreddit_id, group, .data[[v]]) %>%
    group_by(group) %>%
    summarise(mean = mean(.data[[v]], na.rm = TRUE), sd = sd(.data[[v]], na.rm = TRUE),
              n_units = n(), .groups = "drop") %>%
    mutate(covariate = v, .before = 1)
})) %>%
  mutate(across(where(is.numeric), ~ round(., 4)))

write.csv(covariate_balance, file.path(OUT_DIR, "covariate_balance.csv"), row.names = FALSE)
message("\nCovariate balance (treated vs. control, unit-level, unconditional):")
print(covariate_balance, row.names = FALSE)

# ---- 4. Markdown fragment for direct inclusion in the advisor briefing ------
md <- c(
  "### Sample composition",
  "",
  sprintf("- **%s** treated subreddits, **%s** control subreddits (**%s** total)",
          n_treated, n_control, n_treated + n_control),
  sprintf("- **%s** subreddit-month rows, **%s** months (%s to %s)",
          nrow(analysis), length(unique(analysis$month)), WINDOW_START, WINDOW_END),
  "",
  "| Archetype | Control | Treated |",
  "|---|---|---|",
  sapply(seq_len(nrow(archetype_composition)), function(i) {
    r <- archetype_composition[i, ]
    sprintf("| %s | %s | %s |", r$dominant_archetype, r$control, r$treated)
  }),
  "",
  "### Outcome descriptives (treated vs. control, all panel-months)",
  "",
  "| Outcome | Group | N | Mean | Median | SD | Min | Max |",
  "|---|---|---|---|---|---|---|---|",
  {
    d <- outcome_descriptives %>% filter(split == "by_group")
    sapply(seq_len(nrow(d)), function(i) {
      r <- d[i, ]
      sprintf("| %s | %s | %s | %s | %s | %s | %s | %s |",
              r$outcome, r$cell, r$n_obs, r$mean, r$median, r$sd, r$min, r$max)
    })
  },
  "",
  "### Outcome descriptives (treated units only, own pre- vs. post-ban months)",
  "",
  "| Outcome | Period | N | Mean | Median | SD | Min | Max |",
  "|---|---|---|---|---|---|---|---|",
  {
    d <- outcome_descriptives %>% filter(split == "treated_pre_vs_post")
    sapply(seq_len(nrow(d)), function(i) {
      r <- d[i, ]
      sprintf("| %s | %s | %s | %s | %s | %s | %s | %s |",
              r$outcome, r$cell, r$n_obs, r$mean, r$median, r$sd, r$min, r$max)
    })
  },
  "",
  "### Covariate balance (unit-level, unconditional)",
  "",
  "| Covariate | Group | N units | Mean | SD |",
  "|---|---|---|---|---|",
  sapply(seq_len(nrow(covariate_balance)), function(i) {
    r <- covariate_balance[i, ]
    sprintf("| %s | %s | %s | %s | %s |", r$covariate, r$group, r$n_units, r$mean, r$sd)
  })
)
writeLines(md, file.path(OUT_DIR, "summary_stats.md"))

message("\nDone. Outputs in ", OUT_DIR)
