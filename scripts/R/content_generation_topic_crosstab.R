# =============================================================================
# content_generation_topic_crosstab.R — Does one Fiesler-taxonomy topic
# dominate the content_generation archetype, and does the raw pre/post n_posts
# signal behind the one significant archetype-level estimate (content_generation
# n_posts ATT = 178.1, CI [49.8, 306.3]) look concentrated in one topic or
# spread out?
#
# Purely descriptive -- no att_gt, no new estimation. The point is to check
# cheaply, with data that already exists, whether a topic-level split is even
# likely to be informative before considering a new sub-classifier (writing
# vs. image-generation, etc. -- explicitly on hold per user, 2026-08-10).
#
# Same pattern used earlier this session (inline) to check affiliation_with_
# entity (no topic >9%) -- now saved as a script and extended with the raw
# pre/post concentration check.
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr)
})

PROJECT_SEED <- 20260810L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "content_generation_topic_crosstab")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)

message("=== Loading + building primary-window panel ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

topic <- read.csv(here("data", "processed", "subreddit_taxonomy_topic.csv"), stringsAsFactors = FALSE)
topic$subreddit_lower <- tolower(topic$subreddit)
message("subreddit_taxonomy_topic.csv: ", nrow(topic), " rows, ",
        length(unique(topic$topic)), " distinct topics")

cg <- archetype_subsets[["content_generation"]]
stopifnot("content_generation not found in archetype_subsets" = !is.null(cg))

cg_units <- cg %>% distinct(subreddit_lower, group) %>%
  left_join(topic %>% select(subreddit_lower, topic, topic_max_sim), by = "subreddit_lower")

message("content_generation units with topic match: ", sum(!is.na(cg_units$topic)),
        " / ", nrow(cg_units))

# ---- 1. Topic distribution: all / treated / control -----------------------
dist_table <- function(d, slice_label) {
  d %>%
    filter(!is.na(topic)) %>%
    count(topic, name = "n") %>%
    mutate(pct = round(100 * n / sum(n), 2), slice = slice_label) %>%
    arrange(desc(n))
}

topic_distribution <- bind_rows(
  dist_table(cg_units, "all"),
  dist_table(cg_units %>% filter(group == "treated"), "treated"),
  dist_table(cg_units %>% filter(group == "control"), "control")
) %>% select(slice, topic, n, pct)

write.csv(topic_distribution, file.path(OUT_DIR, "topic_distribution.csv"), row.names = FALSE)
message("\n--- Topic distribution (content_generation) ---")
print(topic_distribution, row.names = FALSE)

top_treated <- topic_distribution %>% filter(slice == "treated") %>% slice(1)
message(sprintf("\nMax single-topic share within treated content_generation: %s (%.2f%%, n=%d)",
                 top_treated$topic, top_treated$pct, top_treated$n))

# ---- 2. Descriptive raw pre/post n_posts change by topic (treated only) ---
# NOT a re-estimation of the DiD effect -- a simple within-unit mean(post) -
# mean(pre) on n_posts, restricted to treated content_generation units, to see
# whether the raw signal is broadly distributed across topics or concentrated
# in a few. treatment_month / month are both "YYYY-MM" strings from 02_clean.R.
treated_cg <- cg %>% filter(group == "treated")

raw_change <- treated_cg %>%
  mutate(period = ifelse(month < treatment_month, "pre", "post")) %>%
  group_by(subreddit_lower, period) %>%
  summarise(mean_n_posts = mean(n_posts, na.rm = TRUE), .groups = "drop") %>%
  tidyr::pivot_wider(names_from = period, values_from = mean_n_posts) %>%
  mutate(raw_change = post - pre) %>%
  left_join(topic %>% select(subreddit_lower, topic), by = "subreddit_lower")

treated_raw_change_by_topic <- raw_change %>%
  filter(!is.na(topic)) %>%
  group_by(topic) %>%
  summarise(
    n_units = n(),
    mean_raw_change = round(mean(raw_change, na.rm = TRUE), 2),
    median_raw_change = round(median(raw_change, na.rm = TRUE), 2),
    .groups = "drop"
  ) %>%
  arrange(desc(n_units))

write.csv(treated_raw_change_by_topic,
          file.path(OUT_DIR, "treated_raw_change_by_topic.csv"), row.names = FALSE)
message("\n--- Descriptive raw (post - pre) n_posts change by topic, treated content_generation only ---")
print(treated_raw_change_by_topic, row.names = FALSE)

message("\nDone. Outputs in ", OUT_DIR)
