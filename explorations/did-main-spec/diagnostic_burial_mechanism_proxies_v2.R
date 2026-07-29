# =============================================================================
# diagnostic_burial_mechanism_proxies_v2.R
#
# Corrects two errors found in diagnostic_burial_mechanism_proxies.R:
#   1. Restaurant unit should be uid_location, not uid_clean -- 2,782 of
#      19,193 uid_locations (14.5%) have multiple sequential uid_clean over
#      time (ownership/registration turnover), never concurrent. The
#      physical Yelp listing persists across those turnovers; uid_clean
#      resets identity at each one.
#   2. Tenure origin should NOT use entry_month/entry_month_uidlocation --
#      both fields track something tied to entry_time_overlap (a license-
#      overlap administrative event), not true operational entry; confirmed
#      via comparison to respond_begin (up to 70 months of discrepancy).
#      Fixed: tenure_months = months since uid_location's own first
#      observed row in the panel.
#
# PROXY EVIDENCE ONLY -- no click/ranking data available to test burial
# directly. Same threshold+persistence treatment definition and switch
# logic (logYelp_treat, logYelp_sq_treat) as the HHI_ct headline spec.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(did2s)
})

set.seed(20260727)

data_path <- here::here("Data", "regdata0626_variety.csv")
cols_needed <- c(
  "uid_clean", "uid_location", "ym", "COUNTY_GEOID_2020",
  "cum_num_review", "yelp_penetration", "V_ct", "HHI_ct", "n_restaurants",
  "income_avg_new", "pop_total_new", "pop_white_new", "pop_black_new",
  "pop_native_new", "pop_asian_new", "pop_other_new", "pop_hisp_new",
  "pop_under15_new", "pop_15to34_new", "pop_35to65_new", "pop_over65_new"
)
raw <- fread(data_path, select = cols_needed, showProgress = FALSE, data.table = FALSE)
raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw <- raw[!(is.na(raw$V_ct) | is.na(raw$HHI_ct) | is.na(raw$n_restaurants)), ]
raw$t_num <- year(raw$ym_date) * 12 + month(raw$ym_date)

# ---- Collapse to (uid_location, ym) -- confirmed no concurrent uid_clean
# at the same uid_location-ym, so this is a straightforward relabel/sum ----
loc_month <- raw |>
  group_by(uid_location, ym_date, COUNTY_GEOID_2020) |>
  summarise(cum_num_review = sum(cum_num_review, na.rm = TRUE), .groups = "drop") |>
  arrange(uid_location, ym_date) |>
  group_by(uid_location) |>
  mutate(
    t_num          = year(ym_date) * 12 + month(ym_date),
    first_t_num    = min(t_num),
    tenure_months  = t_num - first_t_num
  ) |>
  ungroup()

message(sprintf("Loaded %d restaurant-months (uid_clean grain), collapsed to %d location-months (uid_location grain, %d locations).",
                nrow(raw), nrow(loc_month), n_distinct(loc_month$uid_location)))
message(sprintf("Tenure range: [%d, %d] (should be >= 0 by construction).",
                min(loc_month$tenure_months), max(loc_month$tenure_months)))

# ---- Rebuild county_month + threshold+persistence treatment (identical) --
county_month <- raw |>
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(
    yelp_penetration_county = first(yelp_penetration),
    income_avg_new = first(income_avg_new), pop_total_new = first(pop_total_new),
    pop_white_new = first(pop_white_new), pop_black_new = first(pop_black_new),
    pop_native_new = first(pop_native_new), pop_asian_new = first(pop_asian_new),
    pop_other_new = first(pop_other_new), pop_hisp_new = first(pop_hisp_new),
    pop_under15_new = first(pop_under15_new), pop_15to34_new = first(pop_15to34_new),
    pop_35to65_new = first(pop_35to65_new), pop_over65_new = first(pop_over65_new),
    .groups = "drop"
  ) |>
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

message(sprintf("Threshold = %.4f. %d counties, %d ever-treated.",
                threshold, n_distinct(county_month$COUNTY_GEOID_2020),
                n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated])))

first_stage_formula <- ~ income_avg_new + pop_total_new + pop_white_new + pop_black_new +
  pop_native_new + pop_asian_new + pop_other_new + pop_hisp_new +
  pop_under15_new + pop_15to34_new + pop_35to65_new + pop_over65_new |
  COUNTY_GEOID_2020 + t_num

turning_point <- function(fit) {
  co <- coef(fit)
  b1 <- co[["logYelp_treat"]]; b2 <- co[["logYelp_sq_treat"]]
  if (is.na(b2) || abs(b2) < .Machine$double.eps) {
    return(list(logYelp_star = NA_real_, yelp_penetration_star = NA_real_, shape = "b2 ~ 0"))
  }
  logYelp_star <- -b1 / (2 * b2)
  list(logYelp_star = logYelp_star, yelp_penetration_star = exp(logYelp_star) - eps,
       shape = if (b2 < 0) "concave" else "convex")
}

# =============================================================================
# TEST 1: review-count concentration, uid_location grain, PROXY EVIDENCE ONLY
# =============================================================================
county_review_totals <- loc_month |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(total_cum_review = sum(cum_num_review, na.rm = TRUE), .groups = "drop")

review_hhi <- loc_month |>
  select(COUNTY_GEOID_2020, ym_date, uid_location, cum_num_review) |>
  inner_join(county_review_totals, by = c("COUNTY_GEOID_2020", "ym_date")) |>
  filter(total_cum_review > 0) |>
  mutate(share = cum_num_review / total_cum_review) |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(review_hhi_ct = sum(share^2), n_active = n(), .groups = "drop")

county_month_t1 <- county_month |> inner_join(review_hhi, by = c("COUNTY_GEOID_2020", "ym_date"))
message(sprintf("\nTest 1 (uid_location grain) sample: %d county-months.", nrow(county_month_t1)))

message("\n===== TEST 1 (corrected): review-count HHI ~ logYelp_treat + logYelp_sq_treat (PROXY EVIDENCE ONLY) =====")
fit1 <- did2s::did2s(
  data = county_month_t1, yname = "review_hhi_ct", first_stage = first_stage_formula,
  second_stage = ~ -1 + logYelp_treat + logYelp_sq_treat,
  treatment = "currently_treated", cluster_var = "COUNTY_GEOID_2020"
)
print(summary(fit1))
tp1 <- turning_point(fit1)
co1 <- summary(fit1)$coeftable
message(sprintf(
  "logYelp_treat = %.4f (SE %.4f, p=%.4f); logYelp_sq_treat = %.4f (SE %.4f, p=%.4f); turning point yelp_penetration* = %.4f [%s]",
  co1["logYelp_treat","Estimate"], co1["logYelp_treat","Std. Error"], co1["logYelp_treat","Pr(>|t|)"],
  co1["logYelp_sq_treat","Estimate"], co1["logYelp_sq_treat","Std. Error"], co1["logYelp_sq_treat","Pr(>|t|)"],
  tp1$yelp_penetration_star, tp1$shape
))

# =============================================================================
# TEST 2: new-location review share x tenure, uid_location grain, PROXY EVIDENCE ONLY
# =============================================================================
location_panel_t2 <- loc_month |>
  inner_join(county_review_totals, by = c("COUNTY_GEOID_2020", "ym_date")) |>
  filter(total_cum_review > 0) |>
  mutate(review_share = cum_num_review / total_cum_review) |>
  inner_join(
    county_month |> select(COUNTY_GEOID_2020, ym_date, currently_treated, logYelp_treat, logYelp_sq_treat),
    by = c("COUNTY_GEOID_2020", "ym_date")
  )

message(sprintf("\nTest 2 (uid_location grain) sample: %d location-months.", nrow(location_panel_t2)))
message(sprintf("Tenure (months): median = %.0f, mean = %.1f, max = %.0f, min = %.0f",
                median(location_panel_t2$tenure_months), mean(location_panel_t2$tenure_months),
                max(location_panel_t2$tenure_months), min(location_panel_t2$tenure_months)))

message("\n===== TEST 2 (corrected): review_share ~ dose x tenure, uid_location+month FE (PROXY EVIDENCE ONLY) =====")
fit2 <- did2s::did2s(
  data = location_panel_t2, yname = "review_share",
  first_stage = ~ 0 | uid_location + t_num,
  second_stage = ~ -1 + logYelp_treat + logYelp_sq_treat + tenure_months + logYelp_treat:tenure_months,
  treatment = "currently_treated", cluster_var = "COUNTY_GEOID_2020"
)
print(summary(fit2))
co2 <- summary(fit2)$coeftable
message(sprintf(
  "logYelp_treat = %.6f (SE %.6f, p=%.4f) -- average effect at tenure=0",
  co2["logYelp_treat","Estimate"], co2["logYelp_treat","Std. Error"], co2["logYelp_treat","Pr(>|t|)"]
))
message(sprintf(
  "logYelp_treat:tenure_months = %.6f (SE %.6f, p=%.4f)",
  co2["logYelp_treat:tenure_months","Estimate"], co2["logYelp_treat:tenure_months","Std. Error"],
  co2["logYelp_treat:tenure_months","Pr(>|t|)"]
))

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(threshold = threshold, fit1 = fit1, tp1 = tp1, fit2 = fit2,
             n_test1 = nrow(county_month_t1), n_test2 = nrow(location_panel_t2)),
        file.path(out_dir, "diagnostic_burial_mechanism_proxies_v2.rds"))
message("\nSaved: ", file.path(out_dir, "diagnostic_burial_mechanism_proxies_v2.rds"))
