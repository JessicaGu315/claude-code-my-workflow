# =============================================================================
# identification_fixes_check.R — Test two candidate fixes for the persistent
# pre-trend violation found in did_credibility_verdict.md + its 2026-08-04
# addendum:
#
#   (A) anticipation=6: does granting 6 months of anticipation (did::att_gt's
#       built-in mechanism) resolve the Wald pre-test? Expectation from the
#       diagnosis: probably NOT for pooled/affiliation_with_entity, since
#       their violation is concentrated in the FAR (e<=-7) window, which
#       anticipation=6 does not touch.
#   (C) xformla + baseline_slope: add each subreddit's own pre-sample trend
#       (Jun-Nov 2022, t=1..6 -- guaranteed pre-treatment for the ENTIRE
#       primary sample since the earliest treatment is Dec 2022/g=7) as a
#       doubly-robust covariate, directly conditioning on the dimension the
#       diagnosis pointed to.
#
# Both run on pooled + the 3 archetypes whose original test rejected
# (affiliation_with_entity, content_generation, learning_perspective_
# broadening), x 2 primary outcomes = 8 runs each. Standalone, not wired
# into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(did)
})

PROJECT_SEED <- 20260804L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "identification_fixes")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"   # same extended panel as extended_pretrends_check.R
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

BITERS <- 1000L
OUTCOMES <- c("unique_active_users", "n_posts")
GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
group_data <- c(list(pooled = analysis), archetype_subsets[intersect(names(archetype_subsets), GROUPS)])
group_data <- group_data[GROUPS]

# ---- Baseline pre-sample slope covariate (for fix C) ------------------------
# t=1..6 = Jun-Nov 2022, guaranteed pre-treatment for every unit in the primary
# sample (earliest treatment g=7 = Dec 2022). Closed-form OLS slope on 6
# equally-spaced points: slope = sum((t-mean_t)*(y-mean_t)) / sum((t-mean_t)^2).
message("\n=== Computing baseline (Jun-Nov 2022) pre-sample slope per subreddit ===")
baseline_window <- raw_panel %>%
  mutate(subreddit_lower = tolower(subreddit)) %>%
  filter(month %in% c("2022-06", "2022-07", "2022-08", "2022-09", "2022-10", "2022-11")) %>%
  mutate(t6 = match(month, c("2022-06", "2022-07", "2022-08", "2022-09", "2022-10", "2022-11")))

compute_slope <- function(df, ycol) {
  df %>%
    group_by(subreddit_lower) %>%
    summarise(
      slope = {
        tt <- t6 - mean(t6)
        yy <- .data[[ycol]] - mean(.data[[ycol]])
        s <- sum(tt * tt)
        if (s == 0 || n() < 2) NA_real_ else sum(tt * yy) / s
      },
      .groups = "drop"
    )
}
slope_uau   <- compute_slope(baseline_window, "unique_active_users") %>% rename(baseline_slope_uau = slope)
slope_posts <- compute_slope(baseline_window, "n_posts") %>% rename(baseline_slope_posts = slope)

analysis <- analysis %>%
  left_join(slope_uau, by = "subreddit_lower") %>%
  left_join(slope_posts, by = "subreddit_lower")
for (a in names(group_data)) {
  if (a == "pooled") next
  group_data[[a]] <- group_data[[a]] %>%
    left_join(slope_uau, by = "subreddit_lower") %>%
    left_join(slope_posts, by = "subreddit_lower")
}
group_data[["pooled"]] <- analysis

n_missing_slope <- sum(is.na(analysis$baseline_slope_uau) | is.na(analysis$baseline_slope_posts))
message("Units missing a baseline slope (no Jun-Nov 2022 data at all): ",
        length(unique(analysis$subreddit_lower[is.na(analysis$baseline_slope_uau)])))

# ---- Fix A: anticipation = 6 -------------------------------------------------
message("\n=== FIX A: anticipation = 6 ===")
run_anticipation <- function(label, data, yname) {
  message(sprintf("[A: %s / %s] anticipation=6...", label, yname))
  out <- did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = ~ age_years + over18, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id",
    anticipation = 6
  )
  list(label = label, yname = yname, wald_p_anticipation6 = as.numeric(out$Wpval), att_gt = out)
}

fixA_results <- list()
for (label in names(group_data)) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    fixA_results[[key]] <- run_anticipation(label, group_data[[label]], yname)
    saveRDS(fixA_results[[key]], file.path(OUT_DIR, paste0("fixA_", key, ".rds")))
  }
}

# ---- Fix C: xformla + baseline_slope -----------------------------------------
message("\n=== FIX C: xformla + baseline_slope ===")
run_pretrend_covariate <- function(label, data, yname) {
  slope_col <- if (yname == "unique_active_users") "baseline_slope_uau" else "baseline_slope_posts"
  data <- data[!is.na(data[[slope_col]]), ]
  fml <- as.formula(paste("~ age_years + over18 +", slope_col))
  message(sprintf("[C: %s / %s] xformla + %s (n=%d, after dropping missing-slope units)...",
                   label, yname, slope_col, length(unique(data$subreddit_id))))
  out <- did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = fml, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id"
  )
  list(label = label, yname = yname, wald_p_pretrend_covariate = as.numeric(out$Wpval), att_gt = out)
}

fixC_results <- list()
for (label in names(group_data)) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    fixC_results[[key]] <- run_pretrend_covariate(label, group_data[[label]], yname)
    saveRDS(fixC_results[[key]], file.path(OUT_DIR, paste0("fixC_", key, ".rds")))
  }
}

# ---- Summary: baseline (original narrow-window main pipeline) vs A vs C ----
# All 8 rejected at p=0.0000 in the ORIGINAL 2022-12-start window (main
# pipeline, did_credibility_verdict.md) -- that's the finding both fixes are
# tested against. NOTE: the EXTENDED window's own no-fix baseline (a
# different, already-reported number) was singular/NA for content_generation
# and learning_perspective_broadening specifically (too many pre-periods for
# their smaller N) -- not conflated with the narrow-window baseline here.
baseline_wald <- list(
  "pooled__n_posts" = 0, "pooled__unique_active_users" = 0,
  "affiliation_with_entity__n_posts" = 0, "affiliation_with_entity__unique_active_users" = 0,
  "content_generation__n_posts" = 0, "content_generation__unique_active_users" = 0,
  "learning_perspective_broadening__n_posts" = 0, "learning_perspective_broadening__unique_active_users" = 0
)

rows <- lapply(names(fixA_results), function(key) {
  data.frame(
    key = key,
    baseline_wald_p = baseline_wald[[key]],
    fixA_anticipation6_wald_p = round(fixA_results[[key]]$wald_p_anticipation6, 4),
    fixC_pretrend_covariate_wald_p = round(fixC_results[[key]]$wald_p_pretrend_covariate, 4)
  )
})
summary_table <- do.call(rbind, rows)
write.csv(summary_table, file.path(OUT_DIR, "identification_fixes_summary.csv"), row.names = FALSE)
cat("\n")
print(summary_table, row.names = FALSE)

message("\nDone. Outputs in ", OUT_DIR)
