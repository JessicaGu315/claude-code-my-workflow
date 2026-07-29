# =============================================================================
# diagnostic_burial_mechanism_test2_cuisine.R
#
# HHI_ct is concentration ACROSS cuisine types within a county-month.
# diagnostic_burial_mechanism_proxies_v2.R's Test 2 measured review share
# within the WHOLE county-month (all restaurants, any cuisine) -- so it
# couldn't distinguish "old beats new WITHIN a cuisine" (a within-niche
# competitive dynamic) from "restaurants in currently-popular cuisines pull
# ahead of restaurants in less-popular cuisines, regardless of tenure" (a
# cross-cuisine composition effect picked up by tenure as a confound).
# Only the within-cuisine version is a clean proxy for what would mechanically
# drive HHI_ct. Runs BOTH corrections requested:
#   A. Cuisine x time fixed effects added to the existing (county-wide-share)
#      spec -- nets out cuisine-level popularity trends, same outcome variable.
#   B. Review share RECOMPUTED within cuisine-county-month cells -- a
#      genuinely different, more direct outcome variable.
# Reports whether the tenure interaction survives, strengthens, or weakens
# under each. Same uid_location grain + first-observed-month tenure fix from
# _v2.R. PROXY EVIDENCE ONLY -- no click/ranking data available.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(did2s)
})

set.seed(20260727)

data_path <- here::here("Data", "regdata0626_variety.csv")
cols_needed <- c(
  "uid_clean", "uid_location", "ym", "COUNTY_GEOID_2020", "cuisine_final",
  "cum_num_review", "yelp_penetration", "V_ct", "HHI_ct", "n_restaurants",
  "income_avg_new", "pop_total_new", "pop_white_new", "pop_black_new",
  "pop_native_new", "pop_asian_new", "pop_other_new", "pop_hisp_new",
  "pop_under15_new", "pop_15to34_new", "pop_35to65_new", "pop_over65_new"
)
raw <- fread(data_path, select = cols_needed, showProgress = FALSE, data.table = FALSE)
raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw <- raw[!(is.na(raw$V_ct) | is.na(raw$HHI_ct) | is.na(raw$n_restaurants)), ]
raw$t_num <- year(raw$ym_date) * 12 + month(raw$ym_date)

message(sprintf("cuisine_final: %d distinct values, %.2f%% missing/empty.",
                n_distinct(raw$cuisine_final), 100 * mean(is.na(raw$cuisine_final) | raw$cuisine_final == "")))

# ---- Collapse to (uid_location, ym), carrying cuisine_final (one active
# uid_clean per uid_location-ym, confirmed no concurrency -- unambiguous) --
loc_month <- raw |>
  group_by(uid_location, ym_date, COUNTY_GEOID_2020) |>
  summarise(cum_num_review = sum(cum_num_review, na.rm = TRUE),
            cuisine_final = first(cuisine_final), .groups = "drop") |>
  arrange(uid_location, ym_date) |>
  group_by(uid_location) |>
  mutate(
    t_num         = year(ym_date) * 12 + month(ym_date),
    tenure_months = t_num - min(t_num)
  ) |>
  ungroup()

# ---- Rebuild county_month + threshold+persistence treatment (identical to
# _v2.R) ---------------------------------------------------------------------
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

treat_vars <- county_month |> select(COUNTY_GEOID_2020, ym_date, currently_treated, logYelp_treat, logYelp_sq_treat)

county_review_totals <- loc_month |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(total_cum_review = sum(cum_num_review, na.rm = TRUE), .groups = "drop")

# =============================================================================
# A. Cuisine x time FE added to the existing county-wide-share spec
# =============================================================================
location_panel_A <- loc_month |>
  inner_join(county_review_totals, by = c("COUNTY_GEOID_2020", "ym_date")) |>
  filter(total_cum_review > 0) |>
  mutate(review_share = cum_num_review / total_cum_review) |>
  inner_join(treat_vars, by = c("COUNTY_GEOID_2020", "ym_date")) |>
  filter(!is.na(cuisine_final) & cuisine_final != "")

message(sprintf("\nTest 2A sample: %d location-months, %d distinct cuisines.",
                nrow(location_panel_A), n_distinct(location_panel_A$cuisine_final)))

message("\n===== TEST 2A: county-wide review_share ~ dose x tenure, uid_location + cuisine^t_num FE =====")
fit2A <- did2s::did2s(
  data = location_panel_A, yname = "review_share",
  first_stage = ~ 0 | uid_location + cuisine_final^t_num,
  second_stage = ~ -1 + logYelp_treat + logYelp_sq_treat + tenure_months + logYelp_treat:tenure_months,
  treatment = "currently_treated", cluster_var = "COUNTY_GEOID_2020"
)
print(summary(fit2A))
co2A <- summary(fit2A)$coeftable
message(sprintf("logYelp_treat:tenure_months = %.6f (SE %.6f, p=%.4f)",
                co2A["logYelp_treat:tenure_months","Estimate"], co2A["logYelp_treat:tenure_months","Std. Error"],
                co2A["logYelp_treat:tenure_months","Pr(>|t|)"]))

# =============================================================================
# B. Review share recomputed WITHIN cuisine-county-month cells
# =============================================================================
cuisine_review_totals <- loc_month |>
  filter(!is.na(cuisine_final) & cuisine_final != "") |>
  group_by(COUNTY_GEOID_2020, ym_date, cuisine_final) |>
  summarise(total_cuisine_review = sum(cum_num_review, na.rm = TRUE), n_in_cuisine = n(), .groups = "drop")

location_panel_B <- loc_month |>
  filter(!is.na(cuisine_final) & cuisine_final != "") |>
  inner_join(cuisine_review_totals, by = c("COUNTY_GEOID_2020", "ym_date", "cuisine_final")) |>
  filter(total_cuisine_review > 0) |>
  mutate(review_share_within_cuisine = cum_num_review / total_cuisine_review) |>
  inner_join(treat_vars, by = c("COUNTY_GEOID_2020", "ym_date"))

message(sprintf(
  "\nTest 2B sample: %d location-months. Median restaurants per cuisine-county-month cell: %.0f.",
  nrow(location_panel_B), median(cuisine_review_totals$n_in_cuisine)
))

message("\n===== TEST 2B: WITHIN-CUISINE review_share ~ dose x tenure, uid_location + cuisine^t_num FE =====")
fit2B <- did2s::did2s(
  data = location_panel_B, yname = "review_share_within_cuisine",
  first_stage = ~ 0 | uid_location + cuisine_final^t_num,
  second_stage = ~ -1 + logYelp_treat + logYelp_sq_treat + tenure_months + logYelp_treat:tenure_months,
  treatment = "currently_treated", cluster_var = "COUNTY_GEOID_2020"
)
print(summary(fit2B))
co2B <- summary(fit2B)$coeftable
message(sprintf("logYelp_treat:tenure_months = %.6f (SE %.6f, p=%.4f)",
                co2B["logYelp_treat:tenure_months","Estimate"], co2B["logYelp_treat:tenure_months","Std. Error"],
                co2B["logYelp_treat:tenure_months","Pr(>|t|)"]))

message("\n===== SUMMARY: logYelp_treat:tenure_months across specs =====")
message("_v2.R (no cuisine control):        0.000097 (SE 0.000025, p=0.0001)")
message(sprintf("2A (cuisine^t_num FE, county-wide share): %.6f (SE %.6f, p=%.4f)",
                co2A["logYelp_treat:tenure_months","Estimate"], co2A["logYelp_treat:tenure_months","Std. Error"],
                co2A["logYelp_treat:tenure_months","Pr(>|t|)"]))
message(sprintf("2B (within-cuisine share):                %.6f (SE %.6f, p=%.4f)",
                co2B["logYelp_treat:tenure_months","Estimate"], co2B["logYelp_treat:tenure_months","Std. Error"],
                co2B["logYelp_treat:tenure_months","Pr(>|t|)"]))

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(threshold = threshold, fit2A = fit2A, fit2B = fit2B,
             n_test2A = nrow(location_panel_A), n_test2B = nrow(location_panel_B)),
        file.path(out_dir, "diagnostic_burial_mechanism_test2_cuisine.rds"))
message("\nSaved: ", file.path(out_dir, "diagnostic_burial_mechanism_test2_cuisine.rds"))
