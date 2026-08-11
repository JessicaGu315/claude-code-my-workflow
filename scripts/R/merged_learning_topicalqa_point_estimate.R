# =============================================================================
# merged_learning_topicalqa_point_estimate.R — Does merging the two smallest,
# lowest-consistency archetypes (learning_perspective_broadening, topical_qa)
# into one group change the headline point estimate (Overall ATT), not just
# the pretrend-correlation diagnostic already checked in
# fhs_candidate_x_archetype_check.R?
#
# Question (user, 2026-08-08): combine learning_perspective_broadening and
# topical_qa, check point estimate.
#
# Same att_gt spec as 03_analyze.R's run_full() (XFORMLA = ~ age_years +
# over18, control_group="notyettreated", est_method="dr", biters=1000),
# applied to the union of the two archetypes' units (treated AND control,
# consistent with 02_clean.R's within-archetype-controls design). Compared
# against the two archetypes' already-saved individual Overall ATTs in
# scripts/R/_outputs/all_results.rds.
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(did)
})

PROJECT_SEED <- 20260808L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "merged_learning_topicalqa")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)

message("=== Loading + building analysis panel ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

MERGE_ARCHETYPES <- c("learning_perspective_broadening", "topical_qa")
PRIMARY_OUTCOMES <- c("unique_active_users", "n_posts")
BITERS <- 1000L
XFORMLA <- ~ age_years + over18  # matches 03_analyze.R (is_restricted dropped project-wide)

merged_data <- analysis %>% filter(dominant_archetype %in% MERGE_ARCHETYPES)
message("Merged group -- ",
        length(unique(merged_data$subreddit_id[merged_data$group == "treated"])), " treated, ",
        length(unique(merged_data$subreddit_id[merged_data$group == "control"])), " control")

run_att_gt <- function(data, yname) {
  did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr",
    base_period = "universal", bstrap = TRUE, cband = TRUE, biters = BITERS,
    clustervars = "subreddit_id"
  )
}

merged_results <- list()
for (yname in PRIMARY_OUTCOMES) {
  message(sprintf("[merged / %s] att_gt (dr)...", yname))
  out <- tryCatch(run_att_gt(merged_data, yname), error = function(e) {
    message("  ERROR: ", conditionMessage(e)); NULL
  })
  if (is.null(out)) {
    merged_results[[yname]] <- list(yname = yname, ok = FALSE)
    next
  }
  agg_group <- aggte(out, type = "group", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  # out$Wpval does not reliably dispatch through summary(out)$Wpval in all
  # calling contexts (falls back to summary.default) -- read directly off the
  # att_gt object instead, same fix as 03_analyze.R. Wpval is NULL (not an
  # error) when too few pre-periods exist for a joint Wald test -- as.numeric()
  # of NULL is a length-0 vector, not NA, so guard explicitly (topical_qa
  # hits this in the already-saved all_results.rds).
  pretrend_p <- tryCatch({
    p <- as.numeric(out$Wpval)
    if (length(p) == 0) NA_real_ else p
  }, error = function(e) NA_real_)
  merged_results[[yname]] <- list(
    yname = yname, ok = TRUE, att_gt = out, agg_group = agg_group,
    pretrend_wald_p = pretrend_p
  )
}
saveRDS(merged_results, file.path(OUT_DIR, "merged_att_gt.rds"))

# ---- Comparison against the already-saved individual-archetype results -----
all_results_path <- here("scripts", "R", "_outputs", "all_results.rds")
if (!file.exists(all_results_path)) {
  stop("merged_learning_topicalqa_point_estimate.R: ", all_results_path,
       " missing -- run 00_run_all.R first so individual-archetype results exist to compare against.")
}
all_results <- readRDS(all_results_path)

comparison_rows <- list()
for (yname in PRIMARY_OUTCOMES) {
  for (label in c(MERGE_ARCHETYPES, "pooled")) {
    key <- paste(label, yname, sep = "__")
    res <- all_results$full_results[[key]]
    if (is.null(res) || !isTRUE(res$ok)) next
    wald_p <- res$pretrend_wald_p
    if (length(wald_p) == 0) wald_p <- NA_real_  # topical_qa: too few pre-periods for a joint Wald test
    comparison_rows[[paste(label, yname)]] <- data.frame(
      group = label, yname = yname,
      overall_att = res$agg_group$overall.att, overall_se = res$agg_group$overall.se,
      pretrend_wald_p = wald_p
    )
  }
  res_m <- merged_results[[yname]]
  if (isTRUE(res_m$ok)) {
    comparison_rows[[paste("merged", yname)]] <- data.frame(
      group = "merged (learning_broadening + topical_qa)", yname = yname,
      overall_att = res_m$agg_group$overall.att, overall_se = res_m$agg_group$overall.se,
      pretrend_wald_p = res_m$pretrend_wald_p
    )
  }
}
comparison <- do.call(rbind, comparison_rows)
rownames(comparison) <- NULL
write.csv(comparison, file.path(OUT_DIR, "point_estimate_comparison.csv"), row.names = FALSE)

message("\n=== Overall ATT comparison (headline = aggte(type='group')) ===")
print(comparison, row.names = FALSE)
message("\nDone. Outputs in ", OUT_DIR)
