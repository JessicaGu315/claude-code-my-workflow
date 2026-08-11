# =============================================================================
# donut_design_pretrends.R — Does excluding CONTROL subreddits that are
# semantic near-neighbors of a treated unit (a spillover-contamination
# "donut" design) shrink or resolve the persistent far-period pre-trends
# violation? Distinct from today's trajectory-matching check, which tested
# whether control-pool SELECTION (by outcome-path shape) explains the
# pattern -- this tests whether control-pool CONTAMINATION (a treated unit's
# eventual ban indirectly affecting a semantically-adjacent "control" via
# user migration/spillover) does.
#
# Per the original research spec (research_spec_reddit_ai_ban.md:42), this is
# the planned-but-never-implemented spillover/SUTVA robustness check.
#
# Three donut variants (per user decision, 2026-08-04, after spot-checking
# revealed blind top-K forces low-similarity "nearest available" matches that
# aren't real contamination risk):
#   - sim050: exclude any control with cosine similarity >= 0.50 to some
#     treated unit (2,892 of 3,978 controls remain)
#   - sim060: >= 0.60 (3,695 remain) -- conservative
#   - k10: top-10 nearest controls per treated unit, regardless of absolute
#     similarity (936 remain) -- the original blind design, kept for
#     comparison/completeness even though it's now known to over-exclude
# All three from scripts/python/flag_semantic_near_neighbors.py.
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R via
# a pre-set WINDOW_START, same convention as extended_pretrends_check.R and
# today's trajectory_matching_pretrends.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(did); library(dplyr)
})

PROJECT_SEED <- 20260804L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "donut_design")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

source(here("scripts", "R", "wald_test_helper.R"))

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

analysis_full <- analysis  # covariate-matched version, kept for comparison messages

DONUT_VARIANTS <- list(
  sim050 = here("data", "processed", "control_pool_donut_sim050.csv"),
  sim060 = here("data", "processed", "control_pool_donut_sim060.csv"),
  k10    = here("data", "processed", "control_pool_donut_k10.csv")
)

XFORMLA <- ~ age_years + over18
BITERS <- 1000L
OUTCOMES <- c("unique_active_users", "n_posts")
GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
NEAR <- -6:-2
FAR_MAX <- -7

run_one <- function(label, data, yname, variant) {
  message(sprintf("[%s / %s / %s] att_gt (donut)...", variant, label, yname))
  n_units <- length(unique(data$subreddit_id))
  n_treated <- length(unique(data$subreddit_id[data$group == "treated"]))
  n_control <- length(unique(data$subreddit_id[data$group == "control"]))
  if (n_control < 10) {
    message("  SKIPPED: control pool too small (", n_control, ")")
    return(list(label = label, yname = yname, variant = variant, ok = FALSE,
                n_units = n_units, n_treated = n_treated, n_control = n_control))
  }
  out <- tryCatch(did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id"
  ), error = function(e) { message("  ERROR: ", conditionMessage(e)); NULL })
  if (is.null(out)) {
    return(list(label = label, yname = yname, variant = variant, ok = FALSE,
                n_units = n_units, n_treated = n_treated, n_control = n_control))
  }
  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  full_pretrend_p <- tryCatch({
    v <- as.numeric(out$Wpval)
    if (length(v) == 0) NA_real_ else v
  }, error = function(e) NA_real_)

  IF <- agg_dynamic$inf.function$dynamic.inf.func.e
  near_idx <- which(agg_dynamic$egt %in% NEAR)
  far_idx  <- which(agg_dynamic$egt <= FAR_MAX)
  near_test <- wald_test(agg_dynamic$att.egt[near_idx], IF[, near_idx, drop = FALSE], n_units)
  far_test  <- wald_test(agg_dynamic$att.egt[far_idx],  IF[, far_idx,  drop = FALSE], n_units)

  list(label = label, yname = yname, variant = variant, ok = TRUE,
       n_units = n_units, n_treated = n_treated, n_control = n_control,
       att_gt = out, agg_dynamic = agg_dynamic,
       full_pretrend_wald_p = full_pretrend_p,
       near_test = list(p = near_test$p, W = near_test$W, n_periods = length(near_idx)),
       far_test  = list(p = far_test$p,  W = far_test$W,  n_periods = length(far_idx)))
}

results <- list()
for (variant in names(DONUT_VARIANTS)) {
  donut_controls_df <- read.csv(DONUT_VARIANTS[[variant]], stringsAsFactors = FALSE)
  donut_controls <- unique(tolower(donut_controls_df$subreddit))

  analysis <- analysis_full %>% filter(group == "treated" | subreddit_lower %in% donut_controls)
  message("\n--- Donut variant '", variant, "': ", length(donut_controls),
          " donut controls -- sample ",
          length(unique(analysis$subreddit_id[analysis$group == "treated"])), " treated, ",
          length(unique(analysis$subreddit_id[analysis$group == "control"])), " control ---")

  archetype_levels <- sort(unique(analysis$dominant_archetype))
  archetype_subsets <- setNames(
    lapply(archetype_levels, function(a) analysis %>% filter(dominant_archetype == a)),
    archetype_levels
  )
  group_data <- c(list(pooled = analysis), archetype_subsets[intersect(names(archetype_subsets), GROUPS)])
  group_data <- group_data[GROUPS]

  for (g in GROUPS) {
    d <- group_data[[g]]
    message("  [", g, "] treated=", length(unique(d$subreddit_id[d$group == "treated"])),
            " control=", length(unique(d$subreddit_id[d$group == "control"])))
  }

  for (label in names(group_data)) {
    for (yname in OUTCOMES) {
      key <- paste(variant, label, yname, sep = "__")
      results[[key]] <- run_one(label, group_data[[label]], yname, variant)
      saveRDS(results[[key]], file.path(OUT_DIR, paste0("donut_", key, ".rds")))
    }
  }
}

# ---- Summary table ------------------------------------------------------------
summary_rows <- lapply(results, function(r) {
  if (isTRUE(r$ok)) {
    data.frame(variant = r$variant, label = r$label, yname = r$yname,
               n_treated = r$n_treated, n_control = r$n_control,
               full_pretrend_wald_p = r$full_pretrend_wald_p,
               near_n_periods = r$near_test$n_periods, near_wald_p = r$near_test$p,
               far_n_periods = r$far_test$n_periods, far_wald_p = r$far_test$p)
  } else {
    data.frame(variant = r$variant, label = r$label, yname = r$yname,
               n_treated = r$n_treated, n_control = r$n_control,
               full_pretrend_wald_p = NA_real_,
               near_n_periods = NA_integer_, near_wald_p = NA_real_,
               far_n_periods = NA_integer_, far_wald_p = NA_real_)
  }
})
summary_table <- do.call(rbind, summary_rows)
num_cols <- c("full_pretrend_wald_p", "near_wald_p", "far_wald_p")
summary_table[, num_cols] <- round(summary_table[, num_cols], 4)
write.csv(summary_table, file.path(OUT_DIR, "donut_design_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table)

message("\nDone. Outputs in ", OUT_DIR)
