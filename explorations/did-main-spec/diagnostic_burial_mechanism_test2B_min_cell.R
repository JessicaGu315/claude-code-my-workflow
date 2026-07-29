# =============================================================================
# diagnostic_burial_mechanism_test2B_min_cell.R
#
# Re-runs Test 2B (within-cuisine review share) restricted to cuisine-county-
# month cells with >= 3 and >= 4 restaurants, to check whether the result is
# robust to excluding thin/mechanical cells (median was 2 restaurants/cell
# in the unrestricted 2B sample).
# PROXY EVIDENCE ONLY -- no click/ranking data available.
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

loc_month <- raw |>
  group_by(uid_location, ym_date, COUNTY_GEOID_2020) |>
  summarise(cum_num_review = sum(cum_num_review, na.rm = TRUE),
            cuisine_final = first(cuisine_final), .groups = "drop") |>
  arrange(uid_location, ym_date) |>
  group_by(uid_location) |>
  mutate(t_num = year(ym_date) * 12 + month(ym_date), tenure_months = t_num - min(t_num)) |>
  ungroup()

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

cuisine_review_totals <- loc_month |>
  filter(!is.na(cuisine_final) & cuisine_final != "") |>
  group_by(COUNTY_GEOID_2020, ym_date, cuisine_final) |>
  summarise(total_cuisine_review = sum(cum_num_review, na.rm = TRUE), n_in_cuisine = n(), .groups = "drop")

message("Cuisine-county-month cell size distribution:")
print(summary(cuisine_review_totals$n_in_cuisine))
message(sprintf("Cells with >=3 restaurants: %d of %d (%.1f%%)",
                sum(cuisine_review_totals$n_in_cuisine >= 3), nrow(cuisine_review_totals),
                100 * mean(cuisine_review_totals$n_in_cuisine >= 3)))
message(sprintf("Cells with >=4 restaurants: %d of %d (%.1f%%)",
                sum(cuisine_review_totals$n_in_cuisine >= 4), nrow(cuisine_review_totals),
                100 * mean(cuisine_review_totals$n_in_cuisine >= 4)))

run_min_cell <- function(min_n) {
  totals <- cuisine_review_totals |> filter(n_in_cuisine >= min_n, total_cuisine_review > 0)
  panel <- loc_month |>
    filter(!is.na(cuisine_final) & cuisine_final != "") |>
    inner_join(totals, by = c("COUNTY_GEOID_2020", "ym_date", "cuisine_final")) |>
    mutate(review_share_within_cuisine = cum_num_review / total_cuisine_review) |>
    inner_join(treat_vars, by = c("COUNTY_GEOID_2020", "ym_date"))

  message(sprintf("\n===== Test 2B, min %d restaurants/cell: N = %d location-months =====", min_n, nrow(panel)))
  fit <- did2s::did2s(
    data = panel, yname = "review_share_within_cuisine",
    first_stage = ~ 0 | uid_location + cuisine_final^t_num,
    second_stage = ~ -1 + logYelp_treat + logYelp_sq_treat + tenure_months + logYelp_treat:tenure_months,
    treatment = "currently_treated", cluster_var = "COUNTY_GEOID_2020"
  )
  print(summary(fit))
  co <- summary(fit)$coeftable
  message(sprintf("logYelp_treat (tenure=0)     = %.6f (SE %.6f, p=%.4f)",
                  co["logYelp_treat","Estimate"], co["logYelp_treat","Std. Error"], co["logYelp_treat","Pr(>|t|)"]))
  message(sprintf("logYelp_treat:tenure_months  = %.6f (SE %.6f, p=%.4f)",
                  co["logYelp_treat:tenure_months","Estimate"], co["logYelp_treat:tenure_months","Std. Error"],
                  co["logYelp_treat:tenure_months","Pr(>|t|)"]))
  list(fit = fit, n = nrow(panel))
}

res3 <- run_min_cell(3)
res4 <- run_min_cell(4)

message("\n===== SUMMARY: logYelp_treat:tenure_months across cell-size restrictions =====")
message("Unrestricted (median 2/cell):  0.000119 (SE 0.000029, p<0.0001)")
co3 <- summary(res3$fit)$coeftable; co4 <- summary(res4$fit)$coeftable
message(sprintf(">=3 restaurants/cell (N=%d): %.6f (SE %.6f, p=%.4f)",
                res3$n, co3["logYelp_treat:tenure_months","Estimate"], co3["logYelp_treat:tenure_months","Std. Error"],
                co3["logYelp_treat:tenure_months","Pr(>|t|)"]))
message(sprintf(">=4 restaurants/cell (N=%d): %.6f (SE %.6f, p=%.4f)",
                res4$n, co4["logYelp_treat:tenure_months","Estimate"], co4["logYelp_treat:tenure_months","Std. Error"],
                co4["logYelp_treat:tenure_months","Pr(>|t|)"]))

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(threshold = threshold, res3 = res3, res4 = res4),
        file.path(out_dir, "diagnostic_burial_mechanism_test2B_min_cell.rds"))
message("\nSaved: ", file.path(out_dir, "diagnostic_burial_mechanism_test2B_min_cell.rds"))
