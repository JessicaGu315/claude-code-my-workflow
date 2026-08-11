# =============================================================================
# extended_window_overall_att.R — Overall ATT (pooled + all 5 archetypes x 3
# outcomes), same spec as the primary pipeline's att_summary_table.csv, but
# on the EXTENDED window (2022-06 start) instead of the primary window
# (2022-12 start) -- to check whether the descriptive point-estimate pattern
# already on file (content_generation consistently positive, topical_qa/
# learning_perspective_broadening consistently negative, opposite the
# original hypothesis) holds up under the longer pre-period, or was an
# artifact of the shorter window.
#
# Deliberately NO HonestDiD, NO near/far Wald decomposition -- point
# estimates only, per user's explicit request to skip the pre-trends/
# sensitivity machinery this pass and just look at the pattern.
#
# overall_att/overall_se sourced from aggte(type="group")$overall.att/.se,
# identical definition to 04_tables.R's att_summary_table.csv (res$agg_group),
# so the two tables are directly comparable.
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R via
# a pre-set WINDOW_START, same convention as every other diagnostic script
# today.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(did)
})

PROJECT_SEED <- 20260804L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "extended_window_overall_att")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

XFORMLA <- ~ age_years + over18
BITERS <- 1000L
OUTCOMES <- c("unique_active_users", "n_posts", "n_comments")

groups <- c(list(pooled = analysis), archetype_subsets)

run_one <- function(label, data, yname) {
  message(sprintf("[%s / %s] att_gt (extended window, overall ATT only)...", label, yname))
  out <- tryCatch(did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id"
  ), error = function(e) { message("  ERROR: ", conditionMessage(e)); NULL })
  if (is.null(out)) return(list(label = label, yname = yname, ok = FALSE))

  agg_group <- tryCatch(aggte(out, type = "group", bstrap = TRUE, biters = BITERS, na.rm = TRUE),
                         error = function(e) { message("  aggte ERROR: ", conditionMessage(e)); NULL })
  if (is.null(agg_group)) return(list(label = label, yname = yname, ok = FALSE))

  list(label = label, yname = yname, ok = TRUE,
       overall_att = agg_group$overall.att, overall_se = agg_group$overall.se)
}

results <- list()
for (label in names(groups)) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    results[[key]] <- run_one(label, groups[[label]], yname)
    saveRDS(results[[key]], file.path(OUT_DIR, paste0("overall_att_", key, ".rds")))
  }
}

summary_rows <- lapply(results, function(r) {
  if (isTRUE(r$ok)) {
    data.frame(label = r$label, yname = r$yname,
               overall_att = r$overall_att, overall_se = r$overall_se,
               overall_cil = r$overall_att - 1.96 * r$overall_se,
               overall_ciu = r$overall_att + 1.96 * r$overall_se)
  } else {
    data.frame(label = r$label, yname = r$yname,
               overall_att = NA_real_, overall_se = NA_real_,
               overall_cil = NA_real_, overall_ciu = NA_real_)
  }
})
summary_table <- do.call(rbind, summary_rows)
summary_table[, sapply(summary_table, is.numeric)] <- round(summary_table[, sapply(summary_table, is.numeric)], 3)
write.csv(summary_table, file.path(OUT_DIR, "extended_window_overall_att_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table)

message("\nDone. Outputs in ", OUT_DIR)
