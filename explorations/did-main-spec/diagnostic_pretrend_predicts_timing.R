# =============================================================================
# diagnostic_pretrend_predicts_timing.R
#
# Tests whether the V_ct pre-trend reflects endogenous treatment targeting:
# does a county's pre-period V_ct growth predict its treatment timing/
# probability? Uses the threshold+persistence treatment definition (adapted
# from Bao, Fang & Osborne) established in rebuild_treatment_threshold_
# persistence.R, not the naive ">0 ever" rule.
#
# (a) Ever-treated counties only: time_to_treatment (periods observed before
#     first sustained threshold crossing) ~ pre-period V_ct growth slope.
#     Endogenous-targeting prediction: NEGATIVE (faster growth -> shorter
#     wait -> earlier treatment).
# (b) All 186 counties: ever_treated (0/1) ~ V_ct growth slope over a FIXED
#     early window (first up to 24 observed periods, so never-treated
#     counties have a comparable measure). Endogenous-targeting prediction:
#     POSITIVE (faster early growth -> more likely to ever cross threshold).
#
# "Growth rate" = OLS slope of V_ct on period index (a level slope, not a
# log/percentage growth rate) -- flagged for the user to redirect if a
# different growth measure was intended.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(fixest)
})

set.seed(20260727)

# ---- Rebuild county_month + threshold+persistence treatment (same as the
# prior diagnostic script) --------------------------------------------------
data_path <- here::here("Data", "regdata0626_variety.csv")
cols_needed <- c("uid_clean", "ym", "COUNTY_GEOID_2020", "V_ct", "HHI_ct",
                  "n_restaurants", "yelp_penetration")
raw <- fread(data_path, select = cols_needed, showProgress = FALSE, data.table = FALSE)
raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw <- raw[!(is.na(raw$V_ct) | is.na(raw$HHI_ct) | is.na(raw$n_restaurants)), ]

county_month <- raw |>
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(V_ct = first(V_ct), yelp_penetration_county = first(yelp_penetration),
            .groups = "drop") |>
  arrange(COUNTY_GEOID_2020, ym_date)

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

county_month <- county_month |>
  group_by(COUNTY_GEOID_2020) |>
  mutate(
    period_idx      = row_number(),
    first_treat_idx = find_first_treat_idx(yelp_penetration_county, threshold),
    ever_treated    = !is.na(first_treat_idx)
  ) |>
  ungroup()

message(sprintf("Threshold = %.4f. %d counties, %d ever-treated.",
                threshold, n_distinct(county_month$COUNTY_GEOID_2020),
                n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated])))

# ---- Helper: OLS slope of V_ct on period index over a given row subset ----
growth_slope <- function(df) {
  if (nrow(df) < 6L) return(NA_real_)
  fit <- tryCatch(lm(V_ct ~ period_idx, data = df), error = function(e) NULL)
  if (is.null(fit)) return(NA_real_)
  unname(coef(fit)["period_idx"])
}

# =============================================================================
# (a) Ever-treated: time_to_treatment ~ pre-period V_ct growth slope
# =============================================================================
pre_growth_and_timing <- county_month |>
  filter(ever_treated) |>
  group_by(COUNTY_GEOID_2020) |>
  group_modify(~ {
    pre <- .x |> filter(period_idx < first_treat_idx[1])
    tibble(
      time_to_treatment = .x$first_treat_idx[1] - 1L,   # periods observed before treatment
      n_pre             = nrow(pre),
      pre_growth_slope  = growth_slope(pre)
    )
  }) |>
  ungroup() |>
  filter(!is.na(pre_growth_slope))

message(sprintf(
  "\n(a) Ever-treated counties with a computable pre-period growth slope: %d of %d.",
  nrow(pre_growth_and_timing), n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated])
))

fit_a <- feols(time_to_treatment ~ pre_growth_slope, data = pre_growth_and_timing, vcov = "hetero")
message("\n----- (a) time_to_treatment ~ pre-period V_ct growth slope -----")
print(summary(fit_a))

# =============================================================================
# (b) All counties: ever_treated (0/1) ~ growth slope over first <=24 obs. periods
# =============================================================================
early_growth <- county_month |>
  group_by(COUNTY_GEOID_2020) |>
  group_modify(~ {
    win <- .x |> filter(period_idx <= min(24L, max(period_idx)))
    tibble(
      ever_treated       = .x$ever_treated[1],
      n_early            = nrow(win),
      early_growth_slope = growth_slope(win)
    )
  }) |>
  ungroup() |>
  filter(!is.na(early_growth_slope))

message(sprintf(
  "\n(b) Counties with a computable early-window growth slope: %d of %d.",
  nrow(early_growth), n_distinct(county_month$COUNTY_GEOID_2020)
))

fit_b <- feols(ever_treated ~ early_growth_slope, data = early_growth, vcov = "hetero")
message("\n----- (b) ever_treated ~ early-window V_ct growth slope (LPM) -----")
print(summary(fit_b))

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(
  list(threshold = threshold, timing_regression = fit_a, probability_regression = fit_b,
       pre_growth_and_timing = pre_growth_and_timing, early_growth = early_growth),
  file.path(out_dir, "diagnostic_pretrend_predicts_timing.rds")
)
message("\nSaved: ", file.path(out_dir, "diagnostic_pretrend_predicts_timing.rds"))
