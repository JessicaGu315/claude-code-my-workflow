# =============================================================================
# run_main_spec.R -- Gardner (2022) 2SDiD, quadratic-in-log-dose main spec
#
# Requested spec (per user, 2026-07-27 /did-event-study invocation):
#   - Grain: county x month (county_month.rds from scripts/R/02_clean.R)
#   - Treatment switch: currently_treated, absorbing, = 1 from the first
#     period a county has yelp_penetration > 0 onward.
#   - Second stage: -1 + logYelp_treat + logYelp_sq_treat
#   - Outcomes: V_ct, HHI_ct (run separately)
#
# No prior version of this pipeline existed in the repo before this run --
# see ASSUMPTIONS below for every modeling choice not fully specified by the
# request. This is a first-pass, pending-review result: lives in
# explorations/, not scripts/R/, until the spec is confirmed.
#
# ASSUMPTIONS (flag for review):
#   A1. Log offset epsilon = 0.04 -- the only precedent in this repo
#       (Data/2025_55_did2s_first_treat.R's logYelp construction). No other
#       value was specified in the request.
#   A2. First stage = ~ 0 | COUNTY_GEOID_2020 + ym  (county + calendar-month
#       FE only, no covariates) -- the canonical Gardner 2SDiD baseline.
#       The request specified the second-stage regressors and the treatment
#       switch but not first-stage covariates.
#   A3. logYelp_sq_treat = logYelp_treat^2. Since currently_treated is 0/1,
#       this equals (log(yelp_penetration+eps))^2 * currently_treated --
#       the two candidate definitions coincide.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(did2s)
})

set.seed(20260727)

county_month <- readRDS(here::here("scripts", "R", "_outputs", "county_month.rds"))

# ---- Build currently_treated (absorbing, first period yelp_penetration>0) --
eps <- 0.04

dat <- county_month |>
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020) |>
  mutate(
    first_treat_date  = suppressWarnings(min(ym_date[yelp_penetration > 0], na.rm = TRUE)),
    ever_treated      = is.finite(as.numeric(first_treat_date)),
    currently_treated = as.integer(ever_treated & ym_date >= first_treat_date)
  ) |>
  ungroup() |>
  mutate(
    logYelp_treat    = log(yelp_penetration + eps) * currently_treated,
    logYelp_sq_treat = logYelp_treat^2,
    ym_month         = factor(format(ym_date, "%Y-%m"))
  )

n_counties        <- n_distinct(dat$COUNTY_GEOID_2020)
n_ever_treated    <- n_distinct(dat$COUNTY_GEOID_2020[dat$ever_treated])
n_treated_obs     <- sum(dat$currently_treated == 1L)
n_untreated_obs   <- sum(dat$currently_treated == 0L)

message(sprintf(
  "county_month: %d rows, %d counties (%d ever-treated, %d always-untreated). currently_treated=1: %d obs, =0: %d obs.",
  nrow(dat), n_counties, n_ever_treated, n_counties - n_ever_treated,
  n_treated_obs, n_untreated_obs
))

turning_point <- function(fit, label) {
  co <- coef(fit)
  b1 <- co[["logYelp_treat"]]
  b2 <- co[["logYelp_sq_treat"]]
  if (is.na(b2) || abs(b2) < .Machine$double.eps) {
    return(list(logYelp_star = NA_real_, yelp_penetration_star = NA_real_, note = "b2 ~ 0, no interior turning point"))
  }
  logYelp_star <- -b1 / (2 * b2)
  yp_star <- exp(logYelp_star) - eps
  list(logYelp_star = logYelp_star, yelp_penetration_star = yp_star,
       shape = if (b2 < 0) "concave (interior max)" else "convex (interior min)")
}

run_one <- function(outcome) {
  message("\n===== ", outcome, " =====")
  fit <- did2s::did2s(
    data         = dat,
    yname        = outcome,
    first_stage  = ~ 0 | COUNTY_GEOID_2020 + ym_month,
    second_stage = ~ -1 + logYelp_treat + logYelp_sq_treat,
    treatment    = "currently_treated",
    cluster_var  = "COUNTY_GEOID_2020"
  )
  print(summary(fit))
  tp <- turning_point(fit, outcome)
  message(sprintf(
    "Turning point (%s): logYelp* = %.4f -> yelp_penetration* = %.4f  [%s]",
    outcome, tp$logYelp_star, tp$yelp_penetration_star, tp$shape %||% tp$note
  ))
  list(fit = fit, turning_point = tp)
}

`%||%` <- function(a, b) if (is.null(a)) b else a

res_V   <- run_one("V_ct")
res_HHI <- run_one("HHI_ct")

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(V_ct = res_V, HHI_ct = res_HHI, data_summary = list(
  n_counties = n_counties, n_ever_treated = n_ever_treated,
  n_treated_obs = n_treated_obs, n_untreated_obs = n_untreated_obs
)), file.path(out_dir, "main_spec_results.rds"))

message("\nSaved: ", file.path(out_dir, "main_spec_results.rds"))
