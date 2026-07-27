# =============================================================================
# 02_clean.R — Type coercion, missingness handling, derived columns.
#
# Takes `raw_main` from 01_load.R and produces two analysis-ready objects:
#   - `county_month`     — one row per COUNTY_GEOID_2020 x ym (the confirmed
#                           granularity for V_ct/HHI_ct/n_restaurants/
#                           yelp_penetration; see explorations/theory-model/
#                           data_probe_notes.md).
#   - `restaurant_panel` — the cleaned restaurant-month panel, kept for the
#                           future repositioning-margin analysis.
# =============================================================================

suppressPackageStartupMessages(library(dplyr))

if (!exists("raw_main", inherits = FALSE)) {
  stop("02_clean.R: raw_main not found in the pipeline env. Run 00_run_all.R, not 02_clean.R directly.")
}

n_raw <- nrow(raw_main)

# ---- Parse dates -------------------------------------------------------
# ym is "YYYY-MM" (first-of-month convention, matches semi_year's format).
cleaned <- raw_main
cleaned$ym_date <- as.Date(paste0(cleaned$ym, "-01"), format = "%Y-%m-%d")
if (anyNA(cleaned$ym_date)) {
  stop("02_clean.R: ", sum(is.na(cleaned$ym_date)), " unparseable `ym` values.")
}

# ---- Drop rows missing the outcome variables --------------------------
# Data probe found ~0.007% of rows missing n_restaurants/V_ct/HHI_ct — drop
# with a logged count rather than silently ignoring or imputing.
missing_outcome <- is.na(cleaned$V_ct) | is.na(cleaned$HHI_ct) | is.na(cleaned$n_restaurants)
n_dropped_missing <- sum(missing_outcome)
if (n_dropped_missing > 0L) {
  message(
    "02_clean.R: dropping ", n_dropped_missing, " rows (",
    sprintf("%.4f%%", 100 * n_dropped_missing / n_raw),
    ") missing V_ct/HHI_ct/n_restaurants."
  )
}
cleaned <- cleaned[!missing_outcome, ]

# =============================================================================
# county_month: one row per COUNTY_GEOID_2020 x ym
# =============================================================================
# V_ct/HHI_ct/n_restaurants/yelp_penetration are ~constant within this cell
# (confirmed in data_probe_notes.md: 100% for the first three, 99.89% for
# yelp_penetration). Collapsing via first-value-per-cell (not an aggregate
# like mean()) is the right operation here — these are cell-level facts
# broadcast to every restaurant-row, not restaurant-level quantities to
# summarize. Within-cell inconsistencies (the ~0.11% for yelp_penetration)
# are logged, not silently averaged over.

county_month_raw <- cleaned |>
  arrange(COUNTY_GEOID_2020, ym_date, uid_clean) |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(
    COUNTY_NAME_2020     = first(COUNTY_NAME_2020),
    CBSA2020             = first(CBSA2020),
    CBSANAME_2020        = first(CBSANAME_2020),
    n_distinct_V_ct      = n_distinct(V_ct, na.rm = TRUE),
    n_distinct_HHI_ct    = n_distinct(HHI_ct, na.rm = TRUE),
    n_distinct_n_rest    = n_distinct(n_restaurants, na.rm = TRUE),
    n_distinct_penet     = n_distinct(yelp_penetration, na.rm = TRUE),
    V_ct                 = first(V_ct),
    HHI_ct                = first(HHI_ct),
    n_restaurants         = first(n_restaurants),
    yelp_penetration       = first(yelp_penetration),
    yelp_penetration_mkt   = first(yelp_penetration_mkt),
    n_rows_in_cell        = n(),
    share_downtown         = mean(downtown == 1L, na.rm = TRUE),
    share_near_highway     = mean(near_highway_unadj == 1L, na.rm = TRUE),
    share_chain            = mean(chain == 1L, na.rm = TRUE),
    .groups = "drop"
  )

# Log (don't silently absorb) within-cell inconsistencies.
inconsistent_cells <- county_month_raw |>
  filter(n_distinct_V_ct > 1L | n_distinct_HHI_ct > 1L |
         n_distinct_n_rest > 1L | n_distinct_penet > 1L)
if (nrow(inconsistent_cells) > 0L) {
  message(
    "02_clean.R: ", nrow(inconsistent_cells), " of ", nrow(county_month_raw),
    " county-month cells (",
    sprintf("%.3f%%", 100 * nrow(inconsistent_cells) / nrow(county_month_raw)),
    ") have within-cell inconsistency in V_ct/HHI_ct/n_restaurants/",
    "yelp_penetration; first-observed value kept, count logged here for ",
    "transparency (matches the ~0.11% rate found in data_probe_notes.md)."
  )
}

county_month <- county_month_raw |>
  select(-starts_with("n_distinct_"))

# =============================================================================
# restaurant_panel: cleaned restaurant-month panel
# =============================================================================
restaurant_panel <- cleaned |>
  transmute(
    uid_clean, ym = ym_date,
    COUNTY_GEOID_2020, COUNTY_NAME_2020, CBSA2020, CBSANAME_2020,
    entry_month, exit_month,
    chain = as.logical(chain),
    downtown = as.logical(downtown),
    near_highway_unadj = as.logical(near_highway_unadj),
    cuisine_final, cuisine_source, cuisine_confidence,
    low_confidence,   # flagged, not dropped — analysis-stage decision
    yelp_penetration, yelp_num_review, total_revenue
  )

message(
  "Cleaned data: county_month = ", nrow(county_month), " rows (",
  n_distinct(county_month$COUNTY_GEOID_2020), " counties x up to ",
  n_distinct(county_month$ym_date), " months); restaurant_panel = ",
  nrow(restaurant_panel), " rows."
)

# Persist both cleaned objects (r-code-conventions.md §5: "saveRDS() for
# every computed object"). These are the expensive-to-recompute outputs
# (a full 1.6M-row read + collapse) — saving them lets 04_tables.R/
# 05_figures.R (or ad hoc exploration) iterate from disk without re-running
# 01_load.R/02_clean.R every time.
saveRDS(county_month, file.path(OUT_DIR, "county_month.rds"))
saveRDS(restaurant_panel, file.path(OUT_DIR, "restaurant_panel.rds"))
message("Saved county_month.rds and restaurant_panel.rds to ", OUT_DIR)
