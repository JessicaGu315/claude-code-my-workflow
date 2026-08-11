# =============================================================================
# decompose_narrow_window_wald.R — Is the joint pre-trends rejection in the
# narrow-window (Feb-Jul 2023 treated) subsample driven by one cohort, or
# spread across cohorts?
#
# Follow-up to narrow_window_pretrends.R: that script's near/far AGGREGATED
# diagnostic looked clean (all p non-significant), but did::att_gt's own
# joint Wpval still rejected at p~0 for every group x outcome. This
# decomposes that discrepancy using the raw per-(g,t) cell influence
# functions (out$inffunc), via per-cohort mini Wald tests and
# leave-one-cohort-out tests, to check whether removing any single monthly
# cohort (g=9..14) resolves the rejection.
#
# Reads the already-saved .rds files from narrow_window_pretrends.R -- no
# new att_gt estimation, purely a re-analysis of existing results.
# =============================================================================

suppressPackageStartupMessages({library(here); library(Matrix)})
OUT_DIR <- here("scripts", "R", "_outputs", "narrow_window")
DECOMP_OUT <- here("scripts", "R", "_outputs", "narrow_window_decomposition")
dir.create(DECOMP_OUT, showWarnings = FALSE, recursive = TRUE)

keys <- c("pooled__unique_active_users", "pooled__n_posts",
          "affiliation_with_entity__unique_active_users", "affiliation_with_entity__n_posts",
          "content_generation__unique_active_users", "content_generation__n_posts",
          "learning_perspective_broadening__unique_active_users", "learning_perspective_broadening__n_posts")

# Mirrors did::att_gt's own internal Wald-test logic (quadratic form on the
# influence-function-based covariance), applied to an arbitrary subset of
# (g,t) cell indices -- lets "per-cohort" and "leave-one-cohort-out" tests
# be constructed directly from the raw att_gt object.
wald_test_cells <- function(out, idx, n_units) {
  if (length(idx) < 1) return(list(p = NA_real_, W = NA_real_, df = 0L))
  IF <- as.matrix(out$inffunc[, idx, drop = FALSE])
  sigma <- as.matrix(crossprod(IF) / n_units^2)
  beta <- out$att[idx]
  tryCatch({
    W <- as.numeric(t(beta) %*% solve(sigma) %*% beta)
    list(p = 1 - pchisq(W, df = length(idx)), W = W, df = length(idx))
  }, error = function(e) list(p = NA_real_, W = NA_real_, df = length(idx), err = conditionMessage(e)))
}

all_rows <- list()

for (key in keys) {
  r <- readRDS(file.path(OUT_DIR, paste0("narrow_", key, ".rds")))
  if (!isTRUE(r$ok)) { message(key, ": FAILED (not ok in source .rds)"); next }
  out <- r$att_gt
  n_units <- r$n_units

  # Exclude t == g-1: the reference/base period under base_period="universal" --
  # att is IDENTICALLY 0 with se=NA by construction (verified via direct
  # inspection: out$att[out$t == out$group - 1] are all exactly 0, se all NA).
  # Including it makes ANY subset's covariance singular regardless of size --
  # this caused an initial all-NA run before the bug was caught. Same class
  # of issue as the e=-1 exclusion in extended_pretrends_check.R, just
  # manifesting on the raw att_gt object rather than the aggregated dynamic
  # object.
  pre_idx <- which(out$t < out$group & out$t != out$group - 1)
  df <- data.frame(g = out$group[pre_idx], t = out$t[pre_idx], att = out$att[pre_idx],
                    se = out$se[pre_idx], idx = pre_idx)
  df$tstat <- df$att / df$se

  message("\n========== ", key, " ==========")
  message("Total pre-period cells: ", nrow(df))

  full <- wald_test_cells(out, pre_idx, n_units)
  message(sprintf("All-pre-cells joint Wald: W=%.2f df=%d p=%.4f", full$W, full$df, full$p))

  message("Per-cohort (g) mini joint tests:")
  for (gval in sort(unique(df$g))) {
    idx_g <- df$idx[df$g == gval]
    if (length(idx_g) < 1) next
    res_g <- wald_test_cells(out, idx_g, n_units)
    max_abs_t <- max(abs(df$tstat[df$g == gval]), na.rm = TRUE)
    message(sprintf("  g=%2d: n_cells=%2d  W=%7.2f  p=%.4f  max|tstat|=%.2f",
                     gval, length(idx_g), res_g$W, res_g$p, max_abs_t))
    all_rows[[paste(key, "percohort", gval, sep = "__")]] <- data.frame(
      key = key, test = "per_cohort", g = gval, n_cells = length(idx_g),
      W = res_g$W, p = res_g$p, max_abs_tstat = max_abs_t
    )
  }

  message("Leave-one-cohort-out joint tests (all pre-cells EXCLUDING that g):")
  for (gval in sort(unique(df$g))) {
    idx_loo <- df$idx[df$g != gval]
    res_loo <- wald_test_cells(out, idx_loo, n_units)
    message(sprintf("  excl g=%2d: n_cells=%2d  p=%.4f", gval, length(idx_loo), res_loo$p))
    all_rows[[paste(key, "leaveoneout", gval, sep = "__")]] <- data.frame(
      key = key, test = "leave_one_cohort_out", g = gval, n_cells = length(idx_loo),
      W = res_loo$W, p = res_loo$p, max_abs_tstat = NA
    )
  }
}

summary_table <- do.call(rbind, all_rows)
num_cols <- sapply(summary_table, is.numeric)
summary_table[, num_cols] <- round(summary_table[, num_cols], 4)
write.csv(summary_table, file.path(DECOMP_OUT, "cohort_decomposition_summary.csv"), row.names = FALSE)
message("\nDone. Outputs in ", DECOMP_OUT)
