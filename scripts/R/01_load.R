# =============================================================================
# 01_load.R — Load raw data. No transformations, no derivations.
#
# This script's only job is to read Data/regdata0626_variety.csv into R and
# assign it to a name 02_clean.R can pick up. It should be boring and
# idempotent.
#
# Engine choice (data.table::fread, not readr::read_csv): readr::read_csv()
# segfaults on this specific file at full size in this environment (verified
# 2026-07-27 — works fine with n_max limits, crashes silently with none;
# root cause not pinned down further since a reliable alternative exists).
# data.table::fread() reads the full 1.6M-row file in <1s with correct type
# inference and no crash. If a future R/readr upgrade fixes the segfault,
# readr can be reconsidered — this is a reliability finding, not a
# stylistic preference for data.table over tidyverse.
#
# Column selection: the source CSV has 108 columns; this pass only needs the
# subset relevant to the EDA + cleaning task (see quality_reports/plans/ and
# explorations/theory-model/data_probe_notes.md for how these were
# identified). Selecting columns at read time speeds up the read and
# documents the schema this pipeline actually depends on.
# =============================================================================

library(data.table)

# No local set.seed() here (r-reviewer C1, 2026-07-27): this script has no
# stochastic step (fread is deterministic), and it already refuses to run
# standalone (nothing downstream of the guard below needs a seed). A local
# re-seed here would be dead weight now and a footgun later — if a future
# edit adds real randomness, re-seeding here would reset the RNG stream
# independently of 00_run_all.R's PROJECT_SEED, decoupling this script's
# randomness from the rest of the pipeline. INV-9: seed set once, in
# 00_run_all.R only.

data_path <- here::here("Data", "regdata0626_variety.csv")
if (!file.exists(data_path)) {
  stop("01_load.R: ", data_path, " not found. See Data/README.md for provenance.")
}

cols_needed <- c(
  "uid_clean", "ym", "entry_month", "exit_month", "chain", "downtown",
  "near_highway_unadj", "hwy_rest", "market", "CBSA2020", "CBSANAME_2020",
  "COUNTY_NAME_2020", "COUNTY_GEOID_2020", "cuisine_final", "cuisine_source",
  "cuisine_confidence", "low_confidence", "V_ct", "HHI_ct", "n_restaurants",
  "yelp_penetration", "yelp_penetration_mkt", "yelp_num_review",
  "total_revenue", "semi_year", "after2015"
)

raw_main <- fread(
  data_path,
  select = cols_needed,
  showProgress = FALSE,
  data.table = FALSE  # plain data.frame — 02_clean.R uses dplyr, not data.table syntax
)

# ---- Post-read type validation (in place of forced col_types) --------------
# fread's type inference is fast and reliable for this file (verified), but
# we still assert the expected shape explicitly so a future upstream schema
# change fails loudly here rather than silently downstream.
expected_types <- list(
  uid_clean = "integer", ym = "character", entry_month = "character",
  exit_month = "character", chain = "integer", downtown = "integer",
  near_highway_unadj = "integer", hwy_rest = "integer", market = "integer",
  CBSA2020 = "numeric", CBSANAME_2020 = "character",
  COUNTY_NAME_2020 = "character", COUNTY_GEOID_2020 = "integer",
  cuisine_final = "character", cuisine_source = "character",
  cuisine_confidence = "numeric", low_confidence = "logical",
  V_ct = "numeric", HHI_ct = "numeric", n_restaurants = "numeric",
  yelp_penetration = "numeric", yelp_penetration_mkt = "numeric",
  yelp_num_review = "integer", total_revenue = "numeric",
  after2015 = "character"
)
mismatches <- Filter(
  function(nm) !identical(class(raw_main[[nm]])[1], expected_types[[nm]]),
  names(expected_types)
)
if (length(mismatches) > 0L) {
  stop(
    "01_load.R: unexpected column type(s): ",
    paste(sprintf("%s (got %s, expected %s)", mismatches,
                   vapply(mismatches, function(nm) class(raw_main[[nm]])[1], character(1)),
                   vapply(mismatches, function(nm) expected_types[[nm]], character(1))),
          collapse = "; ")
  )
}
# `semi_year` is read as IDate by fread (it's a full "YYYY-MM-DD" string, not
# just a year) — expected and handled explicitly in 02_clean.R, not asserted
# above since IDate has no single-string class() match to compare cleanly.

message("Loaded ", nrow(raw_main), " rows x ", ncol(raw_main), " cols into `raw_main`.")
