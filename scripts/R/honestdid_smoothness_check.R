# =============================================================================
# honestdid_smoothness_check.R — HonestDiD smoothness restriction (Delta^SD),
# as a second sensitivity-analysis lens alongside the relative-magnitudes
# (Delta^RM) restriction already run in 03_analyze.R.
#
# Delta^RM (already run) bounds the post-period violation by a multiple of the
# WORST single pre-period violation. Delta^SD instead bounds how much the
# underlying trend's slope can change period-to-period -- a better match for a
# violation that looks like a smooth, gradual drift (per did_credibility_
# verdict.md's far-period-concentrated pre-trend) rather than one erratic
# pre-period outlier.
#
# Cheap: reuses the att_gt/aggte objects 03_analyze.R already saved to
# scripts/R/_outputs/ (each att_gt_<label>__<outcome>.rds already contains
# $agg_dynamic) -- no re-estimation, no cluster/pipeline re-run.
#
# Standalone -- NOT wired into 00_run_all.R (diagnostic follow-up, not the
# reported pipeline). Scope: pooled + the 3 archetypes whose pre-trends Wald
# test rejected (affiliation_with_entity, content_generation,
# learning_perspective_broadening), x {unique_active_users, n_posts} -- same
# 8 combos already run under Delta^RM.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(HonestDiD); library(ggplot2)
})

PROJECT_SEED <- 20260804L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "honestdid_smoothness")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

RESULTS_DIR <- here("scripts", "R", "_outputs")
GROUPS   <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
OUTCOMES <- c("unique_active_users", "n_posts")

# ---- Extract betahat/sigma/n_pre/n_post from a saved att_gt_<key>.rds -------
# Mirrors 03_analyze.R's honest_did_mbar() extraction (lines 49-65) exactly --
# same influence-function -> sigma construction, different HonestDiD call.
extract_sensitivity_inputs <- function(saved) {
  dyn_aggte <- saved$agg_dynamic
  n_units <- saved$n_units
  IF <- dyn_aggte$inf.function$dynamic.inf.func.e
  sigma <- crossprod(IF) / n_units^2
  n_pre  <- sum(dyn_aggte$egt < 0)
  n_post <- sum(dyn_aggte$egt >= 0)
  list(betahat = dyn_aggte$att.egt, sigma = sigma,
       n_pre = n_pre, n_post = n_post, n_units = n_units)
}

run_one <- function(label, yname) {
  key <- paste(label, yname, sep = "__")
  path <- file.path(RESULTS_DIR, paste0("att_gt_", key, ".rds"))
  if (!file.exists(path)) {
    message("[", key, "] MISSING: ", path); return(list(label = label, yname = yname, ok = FALSE))
  }
  saved <- readRDS(path)
  inputs <- extract_sensitivity_inputs(saved)
  if (inputs$n_pre < 2 || inputs$n_post < 1) {
    message("[", key, "] insufficient pre/post periods (pre=", inputs$n_pre, ", post=", inputs$n_post, ")")
    return(list(label = label, yname = yname, ok = FALSE))
  }

  message(sprintf("[%s] Delta^SD sensitivity (n_pre=%d, n_post=%d)...", key, inputs$n_pre, inputs$n_post))

  ub <- tryCatch(
    HonestDiD::DeltaSD_upperBound_Mpre(
      betahat = inputs$betahat, sigma = inputs$sigma,
      numPrePeriods = inputs$n_pre, alpha = 0.05
    ),
    error = function(e) { message("  upperBound ERROR: ", conditionMessage(e)); NA_real_ }
  )
  if (is.na(ub) || ub <= 0) {
    message("  no usable data-driven M bound -- skipping"); return(list(label = label, yname = yname, ok = FALSE))
  }
  Mvec <- seq(0, ub, length.out = 5)

  sens <- tryCatch(
    HonestDiD::createSensitivityResults(
      betahat = inputs$betahat, sigma = inputs$sigma,
      numPrePeriods = inputs$n_pre, numPostPeriods = inputs$n_post,
      Mvec = Mvec
    ),
    error = function(e) { message("  createSensitivityResults ERROR: ", conditionMessage(e)); NULL }
  )
  if (is.null(sens)) return(list(label = label, yname = yname, ok = FALSE))

  orig <- HonestDiD::constructOriginalCS(
    betahat = inputs$betahat, sigma = inputs$sigma,
    numPrePeriods = inputs$n_pre, numPostPeriods = inputs$n_post
  )

  # Breakdown M*: smallest M at which the robust CI first includes 0.
  # createSensitivityResults() returns columns lb/ub/M (confirmed via direct
  # inspection -- NOT ci.lower/ci.upper/Mvec, which don't exist on this
  # object and would silently produce NA here without this check).
  breakdown_idx <- which(sens$lb <= 0 & sens$ub >= 0)[1]
  breakdown_M <- if (is.na(breakdown_idx)) NA_real_ else sens$M[breakdown_idx]

  list(label = label, yname = yname, ok = TRUE, Mvec = Mvec, upper_bound_Mpre = ub,
       sens = sens, orig = orig, breakdown_M = breakdown_M)
}

results <- list()
for (label in GROUPS) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    results[[key]] <- run_one(label, yname)
    saveRDS(results[[key]], file.path(OUT_DIR, paste0("honestdid_sd_", key, ".rds")))
  }
}

# ---- Summary table ------------------------------------------------------------
summary_rows <- lapply(results, function(r) {
  if (isTRUE(r$ok)) {
    data.frame(label = r$label, yname = r$yname, upper_bound_Mpre = r$upper_bound_Mpre,
               breakdown_M = r$breakdown_M, n_M_grid = length(r$Mvec))
  } else {
    data.frame(label = r$label, yname = r$yname, upper_bound_Mpre = NA_real_,
               breakdown_M = NA_real_, n_M_grid = NA_integer_)
  }
})
summary_table <- do.call(rbind, summary_rows)
summary_table[, c("upper_bound_Mpre", "breakdown_M")] <-
  round(summary_table[, c("upper_bound_Mpre", "breakdown_M")], 4)
write.csv(summary_table, file.path(OUT_DIR, "honestdid_smoothness_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table)

# ---- Sensitivity plots ---------------------------------------------------------
for (key in names(results)) {
  r <- results[[key]]
  if (!isTRUE(r$ok)) next
  p <- tryCatch(
    HonestDiD::createSensitivityPlot(r$sens, r$orig),
    error = function(e) { message("  plot ERROR (", key, "): ", conditionMessage(e)); NULL }
  )
  if (!is.null(p)) {
    ggsave(file.path(fig_dir, paste0("honestdid_sd_", key, ".png")), p,
           width = 9, height = 5, bg = "white")
  }
}

message("\nDone. Outputs in ", OUT_DIR)
