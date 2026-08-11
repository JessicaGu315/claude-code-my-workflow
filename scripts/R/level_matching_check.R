# =============================================================================
# level_matching_check.R — Does richer, multi-dimensional pre-treatment LEVEL
# matching (closer to Ma, He, Li & Wu 2026's design: 8 covariates including
# pre-treatment activity levels, kernel-PS-matched) resolve the pre-trends
# problem, where a single linear pre-trend SLOPE (identification_fixes_check.R
# Fix C) did not?
#
# xformla = age_years + over18 + baseline levels of (n_posts, n_comments,
# unique_active_users), per user's explicit spec (2026-08-04 follow-up to the
# /interview-me session on covariate-set adequacy).
#
# DESIGN CHOICE flagged explicitly (left open by the user -- "pick whatever's
# the cleanest analog"): Ma et al.'s pre-window (Nov1-Dec5 2022) is fixed in
# calendar time but close to EVERY unit's own ban date, because their
# treatment is clustered within ~4 months. Our treatment is staggered over
# 2+ years, so a single fixed calendar window would be "just before
# treatment" for early cohorts but 2+ years stale for late ones. Instead:
#   - TREATED units: baseline = mean over the 6 months immediately preceding
#     THEIR OWN g (t = g-6 .. g-1) -- the direct per-cohort analog.
#   - CONTROL units: no ban date to anchor from. Assigned the group's median
#     treated g as a common reference point, so ALL units in a given group
#     (pooled or a specific archetype) share the SAME calendar window for
#     their baseline -- avoids introducing a NEW calendar-confound (treated
#     units' baselines skewing toward later calendar periods than controls'
#     would, if controls used an arbitrary fixed early window instead).
# This is a pragmatic diagnostic choice, not a final design -- flagged as
# such in the report.
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(did)
})

PROJECT_SEED <- 20260804L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "level_matching")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"
BASELINE_MONTHS <- 6L  # matches Ma et al.'s ~5-week window in spirit; 6 months
                        # is the finest granularity available given our
                        # monthly panel (see prior session's monthly-vs-weekly
                        # discussion -- this is the acknowledged limitation)

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

# ---- Compute per-unit, per-group baseline activity levels -------------------
# Must be recomputed per group (pooled vs. each archetype) since the control
# reference window (group median treated g) differs by group.
add_baseline_levels <- function(unit_data, panel_data) {
  g_ref <- as.integer(round(median(unit_data$g[unit_data$group == "treated"])))
  message("    control reference window: g_ref=", g_ref,
          " (months ", g_ref - BASELINE_MONTHS, "..", g_ref - 1, ")")

  unit_data$window_end <- ifelse(unit_data$group == "treated", unit_data$g - 1L, g_ref - 1L)
  unit_data$window_start <- unit_data$window_end - BASELINE_MONTHS + 1L
  stopifnot("baseline window goes negative -- BASELINE_MONTHS too large for shortest cohort" =
              all(unit_data$window_start >= 1))

  base_rows <- panel_data %>%
    select(subreddit_id, t, n_posts, n_comments, unique_active_users) %>%
    inner_join(unit_data %>% select(subreddit_id, window_start, window_end), by = "subreddit_id") %>%
    filter(t >= window_start, t <= window_end) %>%
    group_by(subreddit_id) %>%
    summarise(
      baseline_log_posts = log1p(mean(n_posts)),
      baseline_log_comments = log1p(mean(n_comments)),
      baseline_log_active = log1p(mean(unique_active_users)),
      .groups = "drop"
    )

  unit_data %>% select(-window_start, -window_end) %>% left_join(base_rows, by = "subreddit_id")
}

message("\n=== Computing baseline activity-level covariates per group ===")
message("  pooled:")
analysis_lvl <- add_baseline_levels(analysis %>% distinct(subreddit_id, .keep_all = TRUE), analysis) %>%
  select(subreddit_id, baseline_log_posts, baseline_log_comments, baseline_log_active) %>%
  right_join(analysis, by = "subreddit_id")

archetype_lvl <- list()
for (a in names(archetype_subsets)) {
  message("  ", a, ":")
  ad <- archetype_subsets[[a]]
  lvl <- add_baseline_levels(ad %>% distinct(subreddit_id, .keep_all = TRUE), ad) %>%
    select(subreddit_id, baseline_log_posts, baseline_log_comments, baseline_log_active)
  archetype_lvl[[a]] <- lvl %>% right_join(ad, by = "subreddit_id")
}

stopifnot("missing baseline covariates after join" = !anyNA(analysis_lvl$baseline_log_posts))

XFORMLA <- ~ age_years + over18 + baseline_log_posts + baseline_log_comments + baseline_log_active
BITERS <- 1000L
OUTCOMES <- c("unique_active_users", "n_posts")

GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
group_data <- c(list(pooled = analysis_lvl), archetype_lvl[intersect(names(archetype_lvl), GROUPS)])
group_data <- group_data[GROUPS]

wald_test_subset <- function(agg_dynamic, e_values, n_units) {
  idx <- which(agg_dynamic$egt %in% e_values)
  if (length(idx) < 1) return(list(p = NA_real_, n_periods = 0L))
  IF <- agg_dynamic$inf.function$dynamic.inf.func.e
  sigma_full <- crossprod(IF) / n_units^2
  beta <- agg_dynamic$att.egt[idx]
  sigma_sub <- sigma_full[idx, idx, drop = FALSE]
  tryCatch({
    W <- as.numeric(t(beta) %*% solve(sigma_sub) %*% beta)
    list(p = 1 - pchisq(W, df = length(idx)), n_periods = length(idx))
  }, error = function(e) list(p = NA_real_, n_periods = length(idx)))
}
NEAR <- -6:-2; FAR_MAX <- -7

run_one <- function(label, data, yname) {
  message(sprintf("[%s / %s] att_gt (level-matching xformla)...", label, yname))
  n_units <- length(unique(data$subreddit_id))
  out <- tryCatch(did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id"
  ), error = function(e) { message("  ERROR: ", conditionMessage(e)); NULL })
  if (is.null(out)) return(list(label = label, yname = yname, ok = FALSE))

  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  full_pretrend_p <- as.numeric(out$Wpval)
  near_test <- wald_test_subset(agg_dynamic, NEAR, n_units)
  far_e <- agg_dynamic$egt[agg_dynamic$egt <= FAR_MAX]
  far_test  <- wald_test_subset(agg_dynamic, far_e, n_units)
  list(label = label, yname = yname, ok = TRUE, n_units = n_units,
       att_gt = out, agg_dynamic = agg_dynamic,
       full_pretrend_wald_p = full_pretrend_p, near_test = near_test, far_test = far_test)
}

results <- list()
for (label in names(group_data)) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    results[[key]] <- run_one(label, group_data[[label]], yname)
    saveRDS(results[[key]], file.path(OUT_DIR, paste0("lvl_", key, ".rds")))
  }
}

scalar_or_na <- function(x) if (length(x) == 1) x else NA_real_
baseline_wald <- 0  # all 8 rejected at p=0.000 in the original (no-fix) main pipeline
summary_rows <- lapply(results, function(r) {
  if (!isTRUE(r$ok)) return(data.frame(label = r$label, yname = r$yname, baseline_wald_p = baseline_wald,
                                        level_matching_wald_p = NA, near_wald_p = NA, far_wald_p = NA))
  data.frame(
    label = r$label, yname = r$yname, baseline_wald_p = baseline_wald,
    level_matching_wald_p = scalar_or_na(r$full_pretrend_wald_p),
    near_wald_p = scalar_or_na(r$near_test$p), far_wald_p = scalar_or_na(r$far_test$p)
  )
})
summary_table <- do.call(rbind, summary_rows)
num_cols <- sapply(summary_table, is.numeric)
summary_table[, num_cols] <- round(summary_table[, num_cols], 4)
write.csv(summary_table, file.path(OUT_DIR, "level_matching_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table, row.names = FALSE)
message("\nDone. Outputs in ", OUT_DIR)
