# =============================================================================
# run_main_spec_v2.R -- corrected main spec, per user-supplied code (2026-07-27)
#
# Supersedes run_main_spec.R. Differences from v1, per user clarification:
#   - currently_treated stays ABSORBING (first period yelp_penetration>0
#     onward, never reverts) -- confirmed, not the contemporaneous ">0 in
#     this month" version in the user's pasted snippet (that was flagged as
#     inconsistent with this project's did-conventions.md absorbing-treatment
#     requirement; user confirmed absorbing is correct).
#   - First stage now includes the 12 Census demographic/economic covariates
#     (income_avg_new + population by race/age group), matching the user's
#     spec, instead of v1's FE-only assumption (A2). These columns aren't in
#     county_month.rds (01_load.R's cols_needed doesn't select them), so this
#     script re-loads the raw CSV with an expanded column list rather than
#     modifying the canonical (still-placeholder-scope) pipeline.
#   - eps = 0.04 log offset: confirmed correct in v1, unchanged.
#   - "df_fixed_final" in the user's snippet = same regdata0626_variety.csv,
#     different local variable name -- not a different/corrected dataset.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(did2s)
})

set.seed(20260727)

data_path <- here::here("Data", "regdata0626_variety.csv")
if (!file.exists(data_path)) {
  stop("run_main_spec_v2.R: ", data_path, " not found. See Data/README.md.")
}

cols_needed <- c(
  "uid_clean", "ym", "COUNTY_GEOID_2020", "COUNTY_NAME_2020",
  "CBSA2020", "CBSANAME_2020",
  "V_ct", "HHI_ct", "n_restaurants", "yelp_penetration",
  "income_avg_new", "pop_total_new", "pop_white_new", "pop_black_new",
  "pop_native_new", "pop_asian_new", "pop_other_new", "pop_hisp_new",
  "pop_under15_new", "pop_15to34_new", "pop_35to65_new", "pop_over65_new"
)

raw <- fread(data_path, select = cols_needed, showProgress = FALSE, data.table = FALSE)
message("Loaded ", nrow(raw), " rows x ", ncol(raw), " cols.")

raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
if (anyNA(raw$ym_date)) stop("Unparseable ym values: ", sum(is.na(raw$ym_date)))

# Same missingness rule as 02_clean.R: drop rows missing the outcome vars,
# logged not silent.
missing_outcome <- is.na(raw$V_ct) | is.na(raw$HHI_ct) | is.na(raw$n_restaurants)
if (sum(missing_outcome) > 0L) {
  message("Dropping ", sum(missing_outcome), " rows missing V_ct/HHI_ct/n_restaurants.")
}
raw <- raw[!missing_outcome, ]

# ---- Collapse to county_month, first()-per-cell (matches 02_clean.R logic,
# extended with the demographic covariates) --------------------------------
county_month <- raw |>
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(
    V_ct                 = first(V_ct),
    HHI_ct                = first(HHI_ct),
    n_restaurants          = first(n_restaurants),
    yelp_penetration_county = first(yelp_penetration),
    income_avg_new        = first(income_avg_new),
    pop_total_new          = first(pop_total_new),
    pop_white_new          = first(pop_white_new),
    pop_black_new          = first(pop_black_new),
    pop_native_new         = first(pop_native_new),
    pop_asian_new          = first(pop_asian_new),
    pop_other_new          = first(pop_other_new),
    pop_hisp_new           = first(pop_hisp_new),
    pop_under15_new        = first(pop_under15_new),
    pop_15to34_new         = first(pop_15to34_new),
    pop_35to65_new         = first(pop_35to65_new),
    pop_over65_new         = first(pop_over65_new),
    .groups = "drop"
  )

# Sanity check: demographic covariates shouldn't be all-NA (would silently
# zero out the first stage).
demo_cols <- c("income_avg_new", "pop_total_new", "pop_white_new", "pop_black_new",
               "pop_native_new", "pop_asian_new", "pop_other_new", "pop_hisp_new",
               "pop_under15_new", "pop_15to34_new", "pop_35to65_new", "pop_over65_new")
na_shares <- sapply(county_month[demo_cols], function(x) mean(is.na(x)))
message("Demographic covariate NA shares:\n",
        paste(sprintf("  %s: %.2f%%", names(na_shares), 100 * na_shares), collapse = "\n"))

# ---- Treatment: absorbing, first period yelp_penetration_county > 0 -------
eps <- 0.04

county_month <- county_month |>
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020) |>
  mutate(
    first_treat_date  = suppressWarnings(min(ym_date[yelp_penetration_county > 0], na.rm = TRUE)),
    ever_treated      = is.finite(as.numeric(first_treat_date)),
    currently_treated = as.integer(ever_treated & ym_date >= first_treat_date)
  ) |>
  ungroup() |>
  mutate(
    t_num             = year(ym_date) * 12 + month(ym_date),
    logYelp           = log(yelp_penetration_county + eps),
    logYelp_sq        = logYelp^2,
    logYelp_treat     = logYelp * currently_treated,
    logYelp_sq_treat  = logYelp_sq * currently_treated
  )

n_counties      <- n_distinct(county_month$COUNTY_GEOID_2020)
n_ever_treated  <- n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated])
message(sprintf(
  "county_month: %d rows, %d counties (%d ever-treated). currently_treated=1: %d obs, =0: %d obs.",
  nrow(county_month), n_counties, n_ever_treated,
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

run_one <- function(outcome) {
  message("\n===== ", outcome, " =====")
  fit <- did2s::did2s(
    data         = county_month,
    yname        = outcome,
    first_stage  = first_stage_formula,
    second_stage = ~ -1 + logYelp_treat + logYelp_sq_treat,
    treatment    = "currently_treated",
    cluster_var  = "COUNTY_GEOID_2020"
  )
  print(summary(fit))
  tp <- turning_point(fit)
  message(sprintf(
    "Turning point (%s): logYelp* = %.4f -> yelp_penetration* = %.4f  [%s]",
    outcome, tp$logYelp_star, tp$yelp_penetration_star, tp$shape
  ))
  list(fit = fit, turning_point = tp)
}

res_V   <- run_one("V_ct")
res_HHI <- run_one("HHI_ct")

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(
  list(V_ct = res_V, HHI_ct = res_HHI,
       data_summary = list(n_counties = n_counties, n_ever_treated = n_ever_treated)),
  file.path(out_dir, "main_spec_results_v2.rds")
)
message("\nSaved: ", file.path(out_dir, "main_spec_results_v2.rds"))
