# =============================================================================
# run_hhi_headline_corrected_treatment.R
#
# HHI_ct headline quadratic-dose did2s spec, re-run under the CORRECTED
# threshold+persistence treatment definition (rebuild_treatment_threshold_
# persistence.R), superseding run_main_spec_v2.R's naive ">0 ever" version.
# Second stage: -1 + logYelp_treat + logYelp_sq_treat (unchanged).
# First stage: 12 demographic covariates + county/month FE (unchanged).
# V_ct excluded -- set aside per the selection-into-treatment finding.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(did2s)
})

set.seed(20260727)

data_path <- here::here("Data", "regdata0626_variety.csv")
cols_needed <- c(
  "uid_clean", "ym", "COUNTY_GEOID_2020", "HHI_ct", "V_ct", "n_restaurants",
  "yelp_penetration",
  "income_avg_new", "pop_total_new", "pop_white_new", "pop_black_new",
  "pop_native_new", "pop_asian_new", "pop_other_new", "pop_hisp_new",
  "pop_under15_new", "pop_15to34_new", "pop_35to65_new", "pop_over65_new"
)
raw <- fread(data_path, select = cols_needed, showProgress = FALSE, data.table = FALSE)
raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw <- raw[!(is.na(raw$V_ct) | is.na(raw$HHI_ct) | is.na(raw$n_restaurants)), ]

county_month <- raw |>
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(
    HHI_ct = first(HHI_ct), yelp_penetration_county = first(yelp_penetration),
    income_avg_new = first(income_avg_new), pop_total_new = first(pop_total_new),
    pop_white_new = first(pop_white_new), pop_black_new = first(pop_black_new),
    pop_native_new = first(pop_native_new), pop_asian_new = first(pop_asian_new),
    pop_other_new = first(pop_other_new), pop_hisp_new = first(pop_hisp_new),
    pop_under15_new = first(pop_under15_new), pop_15to34_new = first(pop_15to34_new),
    pop_35to65_new = first(pop_35to65_new), pop_over65_new = first(pop_over65_new),
    .groups = "drop"
  ) |>
  arrange(COUNTY_GEOID_2020, ym_date)

# ---- Threshold+persistence treatment (identical construction to prior
# diagnostics -- global threshold, no market-type stratification) ----------
county_means <- county_month |>
  group_by(COUNTY_GEOID_2020) |>
  summarise(mean_penetration = mean(yelp_penetration_county, na.rm = TRUE), .groups = "drop")
threshold <- median(county_means$mean_penetration, na.rm = TRUE)

find_first_treat_idx <- function(penetration_vec, thr) {
  n <- length(penetration_vec)
  above <- penetration_vec > thr
  for (t in seq_len(n)) {
    if (above[t] && mean(above[t:n]) >= 0.5) return(t)
  }
  NA_integer_
}

eps <- 0.04

county_month <- county_month |>
  group_by(COUNTY_GEOID_2020) |>
  mutate(
    period_idx      = row_number(),
    first_treat_idx = find_first_treat_idx(yelp_penetration_county, threshold),
    ever_treated    = !is.na(first_treat_idx),
    currently_treated = as.integer(ever_treated & period_idx >= first_treat_idx)
  ) |>
  ungroup() |>
  mutate(
    t_num            = year(ym_date) * 12 + month(ym_date),
    logYelp          = log(yelp_penetration_county + eps),
    logYelp_treat    = logYelp * currently_treated,
    logYelp_sq_treat = (logYelp * currently_treated)^2
  )

message(sprintf(
  "Threshold = %.4f. %d counties, %d ever-treated. currently_treated=1: %d obs, =0: %d obs.",
  threshold, n_distinct(county_month$COUNTY_GEOID_2020),
  n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated]),
  sum(county_month$currently_treated == 1L), sum(county_month$currently_treated == 0L)
))

first_stage_formula <- ~ income_avg_new + pop_total_new + pop_white_new + pop_black_new +
  pop_native_new + pop_asian_new + pop_other_new + pop_hisp_new +
  pop_under15_new + pop_15to34_new + pop_35to65_new + pop_over65_new |
  COUNTY_GEOID_2020 + t_num

turning_point <- function(fit) {
  co <- coef(fit)
  b1 <- co[["logYelp_treat"]]
  b2 <- co[["logYelp_sq_treat"]]
  if (is.na(b2) || abs(b2) < .Machine$double.eps) {
    return(list(logYelp_star = NA_real_, yelp_penetration_star = NA_real_, shape = "b2 ~ 0, no interior turning point"))
  }
  logYelp_star <- -b1 / (2 * b2)
  list(logYelp_star = logYelp_star, yelp_penetration_star = exp(logYelp_star) - eps,
       shape = if (b2 < 0) "concave (interior max)" else "convex (interior min)")
}

message("\n===== HHI_ct headline (corrected threshold+persistence treatment) =====")
fit <- did2s::did2s(
  data         = county_month,
  yname        = "HHI_ct",
  first_stage  = first_stage_formula,
  second_stage = ~ -1 + logYelp_treat + logYelp_sq_treat,
  treatment    = "currently_treated",
  cluster_var  = "COUNTY_GEOID_2020"
)
print(summary(fit))
tp <- turning_point(fit)
message(sprintf(
  "Turning point (HHI_ct, corrected treatment): logYelp* = %.4f -> yelp_penetration* = %.4f  [%s]",
  tp$logYelp_star, tp$yelp_penetration_star, tp$shape
))

message("\n----- Comparison to the naive-treatment headline (run_main_spec_v2.R) -----")
message("Naive treatment:     logYelp_treat = 2.1498 (SE 1.0296, p=0.037), logYelp_sq_treat = 0.7137 (SE 0.3415, p=0.037), turning point ~0.182")
co_new <- summary(fit)$coeftable
message(sprintf(
  "Corrected treatment:  logYelp_treat = %.4f (SE %.4f, p=%.4f), logYelp_sq_treat = %.4f (SE %.4f, p=%.4f), turning point ~%.4f",
  co_new["logYelp_treat", "Estimate"], co_new["logYelp_treat", "Std. Error"], co_new["logYelp_treat", "Pr(>|t|)"],
  co_new["logYelp_sq_treat", "Estimate"], co_new["logYelp_sq_treat", "Std. Error"], co_new["logYelp_sq_treat", "Pr(>|t|)"],
  tp$yelp_penetration_star
))

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(threshold = threshold, fit = fit, turning_point = tp),
        file.path(out_dir, "run_hhi_headline_corrected_treatment.rds"))
message("\nSaved: ", file.path(out_dir, "run_hhi_headline_corrected_treatment.rds"))
