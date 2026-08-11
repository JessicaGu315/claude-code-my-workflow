# =============================================================================
# 03_analyze.R — att_gt / aggte / HonestDiD estimation, all groups x outcomes.
#
# Consumes `analysis`, `archetype_subsets` from 02_clean.R. Runs:
#   - Full diagnostics: pooled + 5 archetypes x {unique_active_users, n_posts}
#   - Lighter (no HonestDiD): pooled + 5 archetypes x {n_comments}
#   - Cross-check: pooled x {unique_active_users, n_posts}, est_method="reg"
# Persists one .rds per run plus a combined `all_results.rds` index.
# =============================================================================

suppressPackageStartupMessages({
  library(did)
  library(HonestDiD)
})

if (!exists("analysis", inherits = FALSE) || !exists("archetype_subsets", inherits = FALSE)) {
  stop("03_analyze.R: analysis/archetype_subsets not found. Run 00_run_all.R, not this script directly.")
}

# is_restricted DROPPED from the approved plan's xformla (age_years + over18 +
# is_restricted): it is 0/196 in topical_qa, 1/889 in learning_perspective_
# broadening, 1/360 in social_support -- a structural near-constant within
# those archetype subsets, causing "covariate matrix ... singular" for most
# (g,t) cells and aggte() to fail entirely ("No groups have non-missing
# post-treatment att_gt() estimates"). The covariate_balance.ipynb balance
# table already found it perfectly balanced UNCONDITIONALLY (SMD=-0.0138,
# "ok"), so dropping it from the DR adjustment costs ~nothing. Applied
# uniformly across pooled + all archetypes (not per-subgroup) so every run
# uses the same specification and results stay comparable across archetypes.
XFORMLA <- ~ age_years + over18
PRIMARY_OUTCOMES   <- c("unique_active_users", "n_posts")
SECONDARY_OUTCOMES <- c("n_comments")
BITERS <- 1000L

groups <- c(list(pooled = analysis), archetype_subsets)

# ---- Helpers -----------------------------------------------------------------

run_att_gt <- function(data, yname, xformla = XFORMLA, est_method = "dr") {
  did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = xformla, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = est_method,
    base_period = "universal", bstrap = TRUE, cband = TRUE, biters = BITERS,
    clustervars = "subreddit_id"
  )
}

honest_did_mbar <- function(dyn_aggte, n_units) {
  tryCatch({
    IF <- dyn_aggte$inf.function$dynamic.inf.func.e
    sigma <- crossprod(IF) / n_units^2
    n_pre <- sum(dyn_aggte$egt < 0)
    n_post <- sum(dyn_aggte$egt >= 0)
    if (n_pre < 1 || n_post < 1) {
      return(list(ok = FALSE, reason = paste0("insufficient pre/post periods (pre=", n_pre, ", post=", n_post, ")")))
    }
    res <- HonestDiD::createSensitivityResults_relativeMagnitudes(
      betahat = dyn_aggte$att.egt, sigma = sigma,
      numPrePeriods = n_pre, numPostPeriods = n_post,
      Mbarvec = c(0, 0.5, 1)
    )
    list(ok = TRUE, result = res)
  }, error = function(e) list(ok = FALSE, reason = conditionMessage(e)))
}

run_full <- function(label, data, yname) {
  message(sprintf("[%s / %s] att_gt (dr)...", label, yname))
  n_units <- length(unique(data$subreddit_id))
  out <- tryCatch(run_att_gt(data, yname), error = function(e) {
    message("  ERROR: ", conditionMessage(e)); NULL
  })
  if (is.null(out)) return(list(label = label, yname = yname, ok = FALSE))

  agg_group   <- aggte(out, type = "group", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  # summary(out)$Wpval does NOT reliably dispatch to did's S3 summary.MP method
  # in all calling contexts (falls back to summary.default, returning empty) --
  # out$Wpval is the same value, read directly off the att_gt ("MP") object,
  # avoiding the dispatch issue entirely. Confirmed via direct inspection:
  # out$Wpval is a 1x1 matrix, hence as.numeric().
  pretrend_p  <- tryCatch(as.numeric(out$Wpval), error = function(e) NA_real_)
  honest      <- honest_did_mbar(agg_dynamic, n_units)

  list(
    label = label, yname = yname, ok = TRUE, n_units = n_units,
    att_gt = out, agg_group = agg_group, agg_dynamic = agg_dynamic,
    pretrend_wald_p = pretrend_p, honest = honest
  )
}

run_light <- function(label, data, yname) {
  message(sprintf("[%s / %s] att_gt (dr, light)...", label, yname))
  out <- tryCatch(run_att_gt(data, yname), error = function(e) {
    message("  ERROR: ", conditionMessage(e)); NULL
  })
  if (is.null(out)) return(list(label = label, yname = yname, ok = FALSE))
  agg_group   <- aggte(out, type = "group", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  # summary(out)$Wpval does NOT reliably dispatch to did's S3 summary.MP method
  # in all calling contexts (falls back to summary.default, returning empty) --
  # out$Wpval is the same value, read directly off the att_gt ("MP") object,
  # avoiding the dispatch issue entirely. Confirmed via direct inspection:
  # out$Wpval is a 1x1 matrix, hence as.numeric().
  pretrend_p  <- tryCatch(as.numeric(out$Wpval), error = function(e) NA_real_)
  list(label = label, yname = yname, ok = TRUE, att_gt = out,
       agg_group = agg_group, agg_dynamic = agg_dynamic, pretrend_wald_p = pretrend_p)
}

# ---- Full-diagnostic runs: pooled + 5 archetypes x 2 primary outcomes -------
full_results <- list()
for (label in names(groups)) {
  for (yname in PRIMARY_OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    full_results[[key]] <- run_full(label, groups[[label]], yname)
    saveRDS(full_results[[key]], file.path(OUT_DIR, paste0("att_gt_", key, ".rds")))
  }
}

# ---- Lighter runs: pooled + 5 archetypes x n_comments -----------------------
light_results <- list()
for (label in names(groups)) {
  for (yname in SECONDARY_OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    light_results[[key]] <- run_light(label, groups[[label]], yname)
    saveRDS(light_results[[key]], file.path(OUT_DIR, paste0("att_gt_", key, ".rds")))
  }
}

# ---- Cross-check: est_method="reg", no covariates, pooled only -------------
# did-conventions.md: "Confirm att_gt(est_method='reg') matches the TWFE event
# study in simple cases, so any divergence is attributable to design (negative
# weights), not a coding bug." Compared qualitatively against
# scripts/R/_outputs/diagnostics/twfe_event_study.rds in 05_figures.R --
# the two specifications aren't numerically identical (TWFE pools all cohorts
# into one regression with capped relative-time dummies; att_gt(reg)
# aggregates per-(g,t) 2x2 regression-adjusted comparisons), so this is a
# directional/qualitative cross-check, not an exact abs_diff<1e-6 match.
reg_crosscheck <- list()
for (yname in PRIMARY_OUTCOMES) {
  message(sprintf("[reg-crosscheck / %s] att_gt (reg, no covariates)...", yname))
  out <- run_att_gt(analysis, yname, xformla = NULL, est_method = "reg")
  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  reg_crosscheck[[yname]] <- list(att_gt = out, agg_dynamic = agg_dynamic)
  saveRDS(reg_crosscheck[[yname]], file.path(OUT_DIR, paste0("att_gt_regcheck_", yname, ".rds")))
}

# ---- Combined index ----------------------------------------------------------
saveRDS(
  list(full_results = full_results, light_results = light_results,
       reg_crosscheck = reg_crosscheck, seed = PROJECT_SEED, biters = BITERS,
       archetype_n = sapply(groups, function(d) c(
         treated = length(unique(d$subreddit_id[d$group == "treated"])),
         control = length(unique(d$subreddit_id[d$group == "control"]))
       ))),
  file.path(OUT_DIR, "all_results.rds")
)

message("03_analyze.R: done. ", length(full_results), " full-diagnostic runs, ",
        length(light_results), " lighter runs, ", length(reg_crosscheck), " cross-check runs.")
