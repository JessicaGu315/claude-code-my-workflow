# =============================================================================
# 03_analyze.R — Descriptive/diagnostic statistics ONLY this pass.
#
# Scope (per quality_reports/plans/ EDA+cleaning plan, confirmed via
# AskUserQuestion): no regression, no causal estimate. This script computes
# distributional summaries, panel-balance facts, and a purely descriptive
# tabulation of cuisine-switching frequency — grounding for the future
# repositioning-margin analysis, not a model of it.
# =============================================================================

suppressPackageStartupMessages(library(dplyr))

if (!exists("county_month", inherits = FALSE) || !exists("restaurant_panel", inherits = FALSE)) {
  stop("03_analyze.R: county_month/restaurant_panel not found. Run 00_run_all.R, not this script directly.")
}

# ---- Distributional summaries (county_month) --------------------------
summarise_var <- function(x, name) {
  data.frame(
    variable = name,
    n = sum(!is.na(x)),
    n_missing = sum(is.na(x)),
    mean = mean(x, na.rm = TRUE),
    sd = sd(x, na.rm = TRUE),
    min = min(x, na.rm = TRUE),
    p25 = quantile(x, 0.25, na.rm = TRUE, names = FALSE),
    p50 = quantile(x, 0.50, na.rm = TRUE, names = FALSE),
    p75 = quantile(x, 0.75, na.rm = TRUE, names = FALSE),
    max = max(x, na.rm = TRUE)
  )
}

dist_summary <- dplyr::bind_rows(
  summarise_var(county_month$V_ct, "V_ct"),
  summarise_var(county_month$HHI_ct, "HHI_ct"),
  summarise_var(county_month$n_restaurants, "n_restaurants"),
  summarise_var(county_month$yelp_penetration, "yelp_penetration"),
  summarise_var(county_month$share_downtown, "share_downtown"),
  summarise_var(county_month$share_near_highway, "share_near_highway"),
  summarise_var(county_month$share_chain, "share_chain")
)

# Share of yelp_penetration observations exceeding 1 (i.e., more than one new
# review per restaurant per month on average) — confirms the continuous/
# unbounded nature documented in data_probe_notes.md.
share_penetration_above_1 <- mean(county_month$yelp_penetration > 1, na.rm = TRUE)

# ---- Panel balance ------------------------------------------------------
n_counties <- n_distinct(county_month$COUNTY_GEOID_2020)
n_months   <- n_distinct(county_month$ym_date)
date_range <- range(county_month$ym_date)

months_per_county <- county_month |>
  count(COUNTY_GEOID_2020, name = "n_months_observed")
balanced_share <- mean(months_per_county$n_months_observed == n_months, na.rm = FALSE)

panel_balance <- list(
  n_counties = n_counties,
  n_months_in_sample = n_months,
  date_range = date_range,
  share_counties_fully_balanced = balanced_share,
  months_per_county_summary = summary(months_per_county$n_months_observed)
)

# ---- Entry/exit rates (restaurant_panel) --------------------------------
n_unique_restaurants <- n_distinct(restaurant_panel$uid_clean)
n_unique_entry_months <- n_distinct(restaurant_panel$entry_month)
n_unique_exit_months  <- n_distinct(restaurant_panel$exit_month)

# ---- Cuisine-switching frequency: DESCRIPTIVE ONLY -----------------------
# Purely descriptive tabulation of how often cuisine_final changes within a
# uid_clean over time. NOT a model, NOT a test of the repositioning margin
# (Proposition 2 in the theory model) — that requires defining a mainstream/
# niche typology and a causal design, both explicitly out of scope this pass.
cuisine_switches <- restaurant_panel |>
  filter(!low_confidence) |>  # exclude low-confidence cuisine assignments from this tabulation
  arrange(uid_clean, ym) |>
  group_by(uid_clean) |>
  summarise(
    n_obs = n(),
    n_distinct_cuisines = n_distinct(cuisine_final),
    ever_switched = n_distinct_cuisines > 1L,
    n_switch_events = sum(cuisine_final != dplyr::lag(cuisine_final), na.rm = TRUE),
    .groups = "drop"
  )

cuisine_switch_summary <- list(
  n_restaurants_high_confidence = nrow(cuisine_switches),
  share_ever_switched = mean(cuisine_switches$ever_switched, na.rm = FALSE),
  n_switch_events_total = sum(cuisine_switches$n_switch_events, na.rm = FALSE),
  mean_switch_events_among_switchers =
    mean(cuisine_switches$n_switch_events[cuisine_switches$ever_switched], na.rm = FALSE)
)

# ---- Persist for downstream scripts ---------------------------------------
results_path <- file.path(OUT_DIR, "eda_results.rds")
saveRDS(
  list(
    dist_summary = dist_summary,
    share_penetration_above_1 = share_penetration_above_1,
    panel_balance = panel_balance,
    n_unique_restaurants = n_unique_restaurants,
    n_unique_entry_months = n_unique_entry_months,
    n_unique_exit_months = n_unique_exit_months,
    cuisine_switch_summary = cuisine_switch_summary,
    seed = PROJECT_SEED
  ),
  file = results_path
)

message("Saved EDA results to ", results_path)
message(
  "county-months: ", nrow(county_month), " | counties: ", n_counties,
  " | restaurants: ", n_unique_restaurants,
  " | share penetration>1: ", sprintf("%.1f%%", 100 * share_penetration_above_1),
  " | share restaurants ever switch cuisine: ",
  sprintf("%.1f%%", 100 * cuisine_switch_summary$share_ever_switched)
)
