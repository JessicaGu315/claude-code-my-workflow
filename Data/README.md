# Data

**This directory's contents are gitignored** (except this file) — `regdata0626_variety.csv` is a ~1.6M-row panel and is not tracked in git. Keep the file here locally; the pipeline (`scripts/R/01_load.R`) reads it via `here::here("Data", "regdata0626_variety.csv")`.

## `regdata0626_variety.csv`

Restaurant-level panel combining Texas alcohol tax-license (TABC) records with Yelp and Google Places data. Unit of observation is roughly restaurant-location × period; long format.

**Column groups (108 columns total):**

- **Business identity / license:** `tax_number`, `tax_name`, `tax_address`/`tax_city`/`tax_state`/`tax_zip`, `location_name`, `location_number`, `location_address`/`location_city`/`location_state`/`location_zip`, `tabc_permit_number`, `chain`.
- **License spell / panel timing:** `respond_begin`, `respond_end`, `obligation_end`, `obligation_end_dt`, `ym` (year-month), `after2015`, `semi_year`, `entry_month`, `exit_month`, `entry_time_overlap`, `exit_time_overlap`, `entry_month_uidlocation`, `exit_month_uidlocation`.
- **Revenue / license type:** `liquor`, `wine`, `beer`, `total_revenue`, `revenue_adjust`, `full_service`.
- **Geography:** `latitude`, `longitude`, `downtown`, `near_highway_unadj`/`hwy_rest`, `CBSA2020`/`CBSANAME_2020`, `COUNTY_NAME_2020`/`COUNTY_GEOID_2020`, `ZCTA_2020`, `market`.
- **Unit identifiers:** `uid_clean`, `uid_clean_new`, `uid_location`, `uid_location_old`.
- **Yelp platform variables:** `yelp_biz_id`, `on_Yelp_2016`, `on_Yelp_2020`, `sample_1strvw`, `cum_num_review`, `yelp_num_review`, `yelp_review_count_overall`(`_cmbnd`), `yelp_rating2020`(`_cmbnd`/`_fit`/`_imp`), `yelp_sentiment_2020`/`yelp_sentiment_2019_fit`/`_imp*`, `yelp_penetration`, `yelp_penetration_mkt`.
- **Google platform variables:** `gmap_id`, `gmap_review_count_overall`, `google_review_number_month`, `gmap_penetration`(`_mkt`), `google_rating2016`/`google_rating2020`(`_cmbnd`/`_fit`/`_imp`), `google_sentiment_2020`/`google_sentiment_2019_fit`/`_imp*`, `google_category`.
- **Combined/market penetration:** `total_reviews`, `penetration_cmbnd_mkt`.
- **Tier / fixed-effect groupings:** `tier_index_fe`, `tier_index_reg`, `Tier_1`..`Tier_4`.
- **Local demographics & economy (Census-based):** `pop_total_new`, `pop_white_new`/`pop_black_new`/`pop_native_new`/`pop_asian_new`/`pop_other_new`/`pop_hisp_new`, `pop_under15_new`/`pop_15to34_new`/`pop_35to65_new`/`pop_over65_new`, `income_avg_new`, `interpolated_emp`.
- **Political geography (context/controls):** `Year`, `quad_year`, `RaceDate`, `RepVotesMajorPercent`, `DemVotesMajorPercent`, `swing`.
- **Outcome variables (product variety):** `variety`, `cuisine_final`, `cuisine_source`, `cuisine_confidence`, `low_confidence`, `V_ct` (variety count), `HHI_ct` (Herfindahl concentration), `n_restaurants`.
- **Other:** `Airport`, `address_number`.

## Provenance

Restaurant entry/exit and revenue come from Texas Alcoholic Beverage Commission (TABC) tax-license records; platform variables are matched from Yelp and Google Places; demographic/political controls are Census- and election-record-derived, interpolated to monthly/semi-annual frequency. Filename `regdata0626_variety.csv` reflects the build date (2026-06-26).

## Handling

Not currently flagged as confidential/restricted (TABC license records and platform review data are public/licensed, not human-subjects microdata) — see [`.claude/rules/confidential-data.md`](../.claude/rules/confidential-data.md) if that changes (e.g. a future data source arrives under a DUA). Regardless, the file stays out of git purely for size; do not commit it even accidentally (`Data/*` is gitignored except this README).
