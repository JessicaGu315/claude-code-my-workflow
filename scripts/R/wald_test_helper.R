# =============================================================================
# wald_test_helper.R — shared Wald-test-on-a-period-subset helper.
#
# The same quadratic-form Wald test (beta' Sigma^-1 beta, chi-sq df) has been
# independently reimplemented twice already in this project's diagnostic
# scripts, over two different input shapes:
#   - extended_pretrends_check.R:60-72 (wald_test_subset), on an
#     aggte(type="dynamic") object.
#   - decompose_narrow_window_wald.R:32-41 (wald_test_cells), on the raw
#     att_gt ("MP") object.
# Both scripts are already run and cited in did_credibility_verdict.md and are
# left untouched (no reason to edit working, cited code for a pure refactor).
# This is the common core, taking pre-extracted vectors so any future caller
# can share it regardless of which object shape it started from.
# =============================================================================

#' Quadratic-form Wald test on a subset of periods.
#'
#' @param beta Numeric vector of point estimates for the periods under test.
#' @param IF Influence-function matrix (n_units x n_periods_full) -- the
#'   SAME columns `beta` was drawn from, already subset to match `beta`'s
#'   length/order before calling.
#' @param n_units Number of clustering units (for the sigma = crossprod(IF)/n^2
#'   sandwich).
#' @return list(p, W, df).
wald_test <- function(beta, IF, n_units) {
  if (length(beta) < 1) return(list(p = NA_real_, W = NA_real_, df = 0L))
  sigma <- crossprod(IF) / n_units^2
  out <- tryCatch({
    W <- as.numeric(t(beta) %*% solve(sigma) %*% beta)
    list(p = 1 - pchisq(W, df = length(beta)), W = W, df = length(beta))
  }, error = function(e) list(p = NA_real_, W = NA_real_, df = length(beta)))
  out
}
