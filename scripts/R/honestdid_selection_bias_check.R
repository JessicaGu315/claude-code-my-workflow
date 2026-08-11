# =============================================================================
# honestdid_selection_bias_check.R — HonestDiD Delta^RMB (relative magnitudes
# + a bias-sign restriction), the sensitivity lens motivated directly by the
# self-selection-into-treatment literature (quality_reports/lit_review_
# selection_parallel_trends_failure.md): if a subreddit's moderators adopt an
# AI ban BECAUSE of a declining engagement trajectory, the same unobserved
# force that produced the pre-trend most plausibly kept pushing in the SAME
# direction after treatment, rather than reversing or vanishing. Delta^RMB
# (Rambachan & Roth 2023, Sec. 2.3.3) formalizes exactly this: it intersects
# the unrestricted Delta^RM(Mbar) bound (already run in 03_analyze.R) with a
# sign restriction on the post-period parallel-trends violation delta_t.
#
# Under no-anticipation, the pre-period att.egt coefficients (egt < 0) ARE
# delta_t for those periods (true ATT = 0 pre-treatment), so their sign is a
# direct, mechanical read of which direction the confound was pushing before
# treatment -- biasDirection below is inferred from that sign, never chosen
# to help the headline result survive (inference-robustness.md).
#
# This is a THIRD HonestDiD lens alongside:
#   - Delta^RM  (unrestricted magnitude bound)       -- 03_analyze.R
#   - Delta^SD  (smoothness/slope-change bound)       -- honestdid_smoothness_check.R
#   - Delta^RMB (magnitude bound + persistence sign)  -- this script
# Delta^RMB is the lens most directly targeted at a selection-on-trends
# failure mode specifically (vs. Delta^SD's "erratic single outlier" framing
# or Delta^RM's agnostic "violation could go either way" framing).
#
# Cheap: reuses the att_gt/aggte objects 03_analyze.R already saved to
# scripts/R/_outputs/ (each att_gt_<label>__<outcome>.rds already contains
# $agg_dynamic, and $honest$result holding the unrestricted Delta^RM run, used
# below only for a breakdown-point comparison) -- no re-estimation, no
# cluster/pipeline re-run.
#
# Standalone -- NOT wired into 00_run_all.R (diagnostic follow-up, not the
# reported pipeline). Scope: pooled + the 3 archetypes whose pre-trends Wald
# test rejected (affiliation_with_entity, content_generation,
# learning_perspective_broadening) x {unique_active_users, n_posts} -- same
# 8 combos already run under Delta^RM and Delta^SD, for direct comparability.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(HonestDiD); library(ggplot2)
})

PROJECT_SEED <- 20260806L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "honestdid_selection_bias")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

RESULTS_DIR <- here("scripts", "R", "_outputs")
GROUPS   <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
OUTCOMES <- c("unique_active_users", "n_posts")
MBARVEC  <- c(0, 0.5, 1, 1.5, 2)  # extends 03_analyze.R's c(0, 0.5, 1); no
                                   # data-driven Mbar bound exists for the RM
                                   # family in HonestDiD (only DeltaSD has
                                   # DeltaSD_upperBound_Mpre) -- confirmed via
                                   # direct inspection of the package source
                                   # (R/ublbM_functions.R), so a fixed grid
                                   # matching Rambachan & Roth's own paper
                                   # convention (Mbar up to 2) is used here,
                                   # not a hardcoded shortcut.

# ---- Extract betahat/sigma/n_pre/n_post from a saved att_gt_<key>.rds -------
# Identical to honestdid_smoothness_check.R's extraction (and 03_analyze.R's
# honest_did_mbar()) -- same influence-function -> sigma construction.
extract_sensitivity_inputs <- function(saved) {
  dyn_aggte <- saved$agg_dynamic
  n_units <- saved$n_units
  IF <- dyn_aggte$inf.function$dynamic.inf.func.e
  sigma <- crossprod(IF) / n_units^2
  n_pre  <- sum(dyn_aggte$egt < 0)
  n_post <- sum(dyn_aggte$egt >= 0)
  list(betahat = dyn_aggte$att.egt, sigma = sigma,
       n_pre = n_pre, n_post = n_post, n_units = n_units, egt = dyn_aggte$egt)
}

# Sign of the pre-period trend in the event-study coefficients themselves
# (OLS slope of att.egt on egt, restricted to egt < 0). This is a fixed,
# mechanical rule applied identically to every combo below -- not a per-combo
# discretionary choice -- so it cannot be read as picking whichever sign
# makes the ATT survive.
infer_bias_direction <- function(betahat, egt) {
  pre_idx <- which(egt < 0)
  fit <- stats::lm(betahat[pre_idx] ~ egt[pre_idx])
  slope_sign <- sign(stats::coef(fit)[2])
  if (slope_sign == 0) return(NA_character_)  # exactly flat -- no defensible direction
  if (slope_sign > 0) "positive" else "negative"
}

# Breakdown Mbar already computed under the unrestricted Delta^RM in
# 03_analyze.R (honest_did_mbar(), Mbarvec = c(0, 0.5, 1)), read back here
# only for a side-by-side comparison against this script's Delta^RMB
# breakdown point -- shows how much the sign restriction (the selection
# story) tightens or loosens the bound relative to the agnostic baseline.
rm_breakdown_mbar <- function(saved) {
  h <- saved$honest
  if (is.null(h) || !isTRUE(h$ok)) return(NA_real_)
  res <- h$result
  idx <- which(res$lb <= 0 & res$ub >= 0)[1]
  if (is.na(idx)) NA_real_ else res$Mbar[idx]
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

  bias_dir <- infer_bias_direction(inputs$betahat, inputs$egt)
  if (is.na(bias_dir)) {
    message("[", key, "] pre-trend slope is exactly flat -- no defensible bias direction, skipping")
    return(list(label = label, yname = yname, ok = FALSE))
  }

  message(sprintf("[%s] Delta^RMB sensitivity (n_pre=%d, n_post=%d, biasDirection=%s)...",
                   key, inputs$n_pre, inputs$n_post, bias_dir))

  sens <- tryCatch(
    HonestDiD::createSensitivityResults_relativeMagnitudes(
      betahat = inputs$betahat, sigma = inputs$sigma,
      numPrePeriods = inputs$n_pre, numPostPeriods = inputs$n_post,
      Mbarvec = MBARVEC, biasDirection = bias_dir
    ),
    error = function(e) { message("  createSensitivityResults_relativeMagnitudes ERROR: ", conditionMessage(e)); NULL }
  )
  if (is.null(sens)) return(list(label = label, yname = yname, ok = FALSE, bias_direction = bias_dir))

  orig <- HonestDiD::constructOriginalCS(
    betahat = inputs$betahat, sigma = inputs$sigma,
    numPrePeriods = inputs$n_pre, numPostPeriods = inputs$n_post
  )

  # Breakdown Mbar: smallest Mbar at which the robust CI first includes 0.
  # createSensitivityResults_relativeMagnitudes() returns columns lb/ub/Mbar
  # (NOT "M" -- that column name is specific to the Delta^SD family used in
  # honestdid_smoothness_check.R; confirmed against the HonestDiD package
  # source, R/sensitivityresults.R, to avoid silently reading a nonexistent
  # column and getting NA here without this check).
  breakdown_idx <- which(sens$lb <= 0 & sens$ub >= 0)[1]
  breakdown_Mbar <- if (is.na(breakdown_idx)) NA_real_ else sens$Mbar[breakdown_idx]

  list(label = label, yname = yname, ok = TRUE, bias_direction = bias_dir,
       Mbarvec = MBARVEC, sens = sens, orig = orig, breakdown_Mbar = breakdown_Mbar,
       rm_breakdown_Mbar = rm_breakdown_mbar(saved))
}

results <- list()
for (label in GROUPS) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    results[[key]] <- run_one(label, yname)
    saveRDS(results[[key]], file.path(OUT_DIR, paste0("honestdid_rmb_", key, ".rds")))
  }
}

# ---- Summary table ------------------------------------------------------------
summary_rows <- lapply(results, function(r) {
  if (isTRUE(r$ok)) {
    data.frame(label = r$label, yname = r$yname, bias_direction = r$bias_direction,
               breakdown_Mbar = r$breakdown_Mbar, rm_breakdown_Mbar = r$rm_breakdown_Mbar,
               n_Mbar_grid = length(r$Mbarvec))
  } else {
    data.frame(label = r$label, yname = r$yname,
               bias_direction = if (!is.null(r$bias_direction)) r$bias_direction else NA_character_,
               breakdown_Mbar = NA_real_, rm_breakdown_Mbar = NA_real_, n_Mbar_grid = NA_integer_)
  }
})
summary_table <- do.call(rbind, summary_rows)
summary_table[, c("breakdown_Mbar", "rm_breakdown_Mbar")] <-
  round(summary_table[, c("breakdown_Mbar", "rm_breakdown_Mbar")], 4)
write.csv(summary_table, file.path(OUT_DIR, "honestdid_selection_bias_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table)

# ---- Sensitivity plots ---------------------------------------------------------
for (key in names(results)) {
  r <- results[[key]]
  if (!isTRUE(r$ok)) next
  p <- tryCatch(
    HonestDiD::createSensitivityPlot_relativeMagnitudes(r$sens, r$orig),
    error = function(e) { message("  plot ERROR (", key, "): ", conditionMessage(e)); NULL }
  )
  if (!is.null(p)) {
    ggsave(file.path(fig_dir, paste0("honestdid_rmb_", key, ".png")), p,
           width = 9, height = 5, bg = "white")
  }
}

message("\nDone. Outputs in ", OUT_DIR)
