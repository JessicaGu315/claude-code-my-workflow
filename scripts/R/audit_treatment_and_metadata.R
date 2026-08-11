# ============================================================
# Audit + clean: treatment timing vs. subreddit metadata coverage
# Author:  Jessica Gu
# Purpose: (1) audit data/raw/metadata_full.jsonl and
#              data/raw/cleantreatment_sample.csv for data-quality
#              issues before panel construction; (2) remove the
#              2022-05-19 migration-artifact rows that the prior
#              cleaning step failed to exclude; (3) cross-check
#              treated-subreddit coverage against the metadata file.
# Inputs:  data/raw/metadata_full.jsonl
#          data/raw/cleantreatment_sample.csv
# Outputs: data/processed/treatment_timing_clean.csv
#          data/processed/treatment_timing_clean.rds
#          scripts/R/_outputs/diagnostics/treatment_time_by_month.pdf
#          scripts/R/_outputs/diagnostics/metadata_audit_summary.txt
#          scripts/R/_outputs/diagnostics/coverage_summary.rds
#          scripts/R/_outputs/diagnostics/audit_counts.rds
# ============================================================

# 0. Setup ----
library(jsonlite)
library(dplyr)
library(readr)
library(ggplot2)
library(here)
library(lubridate)
library(stringr)

# No randomness used in this script -- set.seed() intentionally omitted (INV-9
# only applies to stochastic scripts).

# Null-coalescing helper, defined before first use (extract_fields() below
# relies on it). R 4.4+ ships an identical `%||%` in base; defining it
# ourselves keeps this script self-contained on older R versions too.
`%||%` <- function(a, b) if (is.null(a)) b else a

out_dir  <- here("scripts", "R", "_outputs", "diagnostics")
proc_dir <- here("data", "processed")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(proc_dir, recursive = TRUE, showWarnings = FALSE)

MIGRATION_ARTIFACT_DATE <- as.Date("2022-05-19", format = "%Y-%m-%d")

# 1. Load raw treatment timing ----
treatment_raw <- read_csv(
  here("data", "raw", "cleantreatment_sample.csv"),
  show_col_types = FALSE
) |>
  mutate(
    subreddit_lower = str_to_lower(str_trim(subreddit)),
    treatment_time  = as.Date(treatment_time, format = "%Y-%m-%d")
  )

n_raw <- nrow(treatment_raw)
n_na_treatment_time <- sum(is.na(treatment_raw$treatment_time))
if (n_na_treatment_time > 0L) {
  warning(sprintf(
    "%d rows have unparseable treatment_time (NA after as.Date()) -- these will be dropped by filter() below.",
    n_na_treatment_time
  ))
}

n_migration_artifact <- sum(treatment_raw$treatment_time == MIGRATION_ARTIFACT_DATE, na.rm = TRUE)
# Date is internally a double, but as.Date()-coerced values are exact whole-day
# counts (no sub-day component), so == carries no floating-point rounding risk
# here -- unlike POSIXct comparisons, which would.

message(sprintf(
  "Loaded %d treatment rows; %d (%.1f%%) carry the 2022-05-19 migration-artifact date.",
  n_raw, n_migration_artifact, 100 * n_migration_artifact / n_raw
))

# 2. Clean: drop migration-artifact rows ----
treatment_clean <- treatment_raw |>
  filter(treatment_time != MIGRATION_ARTIFACT_DATE)  # NA dates are also dropped here; accounted for below

n_clean <- nrow(treatment_clean)
# Sanity check: only artifact rows + unparseable-date rows should be dropped.
stopifnot(n_raw - n_clean == n_migration_artifact + n_na_treatment_time)

message(sprintf("Clean treatment sample: %d rows (dropped %d).", n_clean, n_raw - n_clean))

clean_out <- treatment_clean |> select(subreddit, treatment_time)
write_csv(clean_out, file.path(proc_dir, "treatment_timing_clean.csv"))
# RDS retains subreddit_lower (needed for the Section 5 join); CSV keeps only
# the two columns downstream/non-R consumers need.
saveRDS(treatment_clean, file.path(proc_dir, "treatment_timing_clean.rds"))

# 3. Diagnostic: treatment_time distribution before/after cleaning ----
plot_data <- bind_rows(
  treatment_raw |> mutate(stage = "Before cleaning (raw)"),
  treatment_clean |> mutate(stage = "After cleaning (migration artifact removed)")
) |>
  mutate(treatment_month = floor_date(treatment_time, "month"))

p_time <- ggplot(plot_data, aes(x = treatment_month)) +
  geom_histogram(binwidth = 30, fill = "#2a78d6") +  # palette_categorical[1], see r-code-conventions.md
  facet_wrap(~stage, ncol = 1) +
  labs(
    title = "Treatment-timing distribution before and after removing the migration artifact",
    x = "Treatment month", y = "Count of subreddits"
  ) +
  theme_minimal(base_size = 14)

ggsave(
  file.path(out_dir, "treatment_time_by_month.pdf"),
  p_time, width = 9, height = 6, bg = "transparent"
)

# 4. Load metadata_full.jsonl (streaming; extract flat fields only) ----
# The raw file has deeply nested list-columns (banner images, flair config,
# etc.) that are irrelevant here and expensive to parse; we extract only the
# fields needed for coverage-checking and covariate construction.

#' Extract flat fields from one parsed metadata_full.jsonl record
#'
#' Metadata records are deeply nested (banner images, flair config, etc.);
#' this extracts only the fields needed for coverage-checking and downstream
#' covariate construction, coalescing missing/NULL fields to NA so bind_rows()
#' produces a consistent schema regardless of record shape.
#'
#' @param rec A single record from `fromJSON(line, simplifyVector = FALSE)`,
#'   i.e. a nested list with `$query_name`, `$not_found`, and (if found) `$data`.
#' @return A one-row data.frame with columns query_name, not_found,
#'   subreddit_type, created_utc, subscribers, active_user_count,
#'   advertiser_category, content_category, retrieved_on, over18, quarantine.
extract_fields <- function(rec) {
  if (isTRUE(rec$not_found)) {
    return(data.frame(
      query_name = rec$query_name %||% NA_character_,
      not_found  = TRUE,
      subreddit_type = NA_character_,
      created_utc = NA_real_,
      subscribers = NA_real_,
      active_user_count = NA_real_,
      advertiser_category = NA_character_,
      content_category = NA_character_,
      retrieved_on = NA_real_,
      over18 = NA,
      quarantine = NA,
      stringsAsFactors = FALSE
    ))
  }
  d <- rec$data
  data.frame(
    query_name = rec$query_name %||% NA_character_,
    not_found  = FALSE,
    subreddit_type = d$subreddit_type %||% NA_character_,
    created_utc = as.numeric(d$created_utc %||% NA),
    subscribers = as.numeric(d$subscribers %||% NA),
    active_user_count = as.numeric(d$active_user_count %||% NA),
    advertiser_category = d$advertiser_category %||% NA_character_,
    content_category = d$content_category %||% NA_character_,
    retrieved_on = as.numeric(d$retrieved_on %||% NA),
    over18 = as.logical(d$over18 %||% NA),
    quarantine = as.logical(d$quarantine %||% NA),
    stringsAsFactors = FALSE
  )
}

meta_path <- here("data", "raw", "metadata_full.jsonl")
n_lines <- length(readLines(meta_path, warn = FALSE))
meta_rows <- vector("list", n_lines)  # pre-allocate; never grow via list-index assignment on an empty list
parse_errors <- vector("list", 0L)

con <- file(meta_path, open = "r")
on.exit(close(con), add = TRUE)
for (i in seq_len(n_lines)) {
  line <- readLines(con, n = 1L, warn = FALSE)
  rec <- tryCatch(fromJSON(line, simplifyVector = FALSE), error = function(e) e)
  if (inherits(rec, "error")) {
    parse_errors[[length(parse_errors) + 1L]] <- list(line_number = i, message = conditionMessage(rec))
    next
  }
  row <- tryCatch(extract_fields(rec), error = function(e) e)
  if (inherits(row, "error")) {
    parse_errors[[length(parse_errors) + 1L]] <- list(line_number = i, message = conditionMessage(row))
    next
  }
  meta_rows[[i]] <- row
}
metadata <- bind_rows(meta_rows)  # NULL entries (parse failures) are dropped by bind_rows()

n_meta_total <- nrow(metadata)
n_not_found <- sum(metadata$not_found)
n_parse_errors <- length(parse_errors)

if (n_parse_errors > 0L) {
  warning(sprintf(
    "%d of %d metadata_full.jsonl lines failed to parse and were excluded -- this IS a data-quality finding, reported in the audit summary.",
    n_parse_errors, n_lines
  ))
}

message(sprintf(
  "Loaded %d metadata records (%d parse failures excluded); %d (%.1f%%) not_found.",
  n_meta_total, n_parse_errors, n_not_found, 100 * n_not_found / n_meta_total
))

# 5. Cross-check: treated-subreddit coverage in metadata ----
metadata <- metadata |> mutate(query_name_lower = str_to_lower(str_trim(query_name)))

n_dup_query <- sum(duplicated(metadata$query_name_lower[!is.na(metadata$query_name_lower)]))
if (n_dup_query > 0L) {
  warning(sprintf(
    "%d duplicate query_name values in metadata_full.jsonl -- coverage counts may be inflated.",
    n_dup_query
  ))
}

coverage <- treatment_clean |>
  left_join(
    metadata,
    by = c("subreddit_lower" = "query_name_lower"),
    relationship = "many-to-one"  # fails loudly instead of silently fanning out rows
  ) |>
  mutate(
    coverage_status = case_when(
      is.na(not_found) ~ "missing_from_metadata_file",
      not_found ~ "not_found_in_metadata",
      TRUE ~ "valid_metadata"
    )
  )

stopifnot(nrow(coverage) == nrow(treatment_clean))  # join must not change row count

coverage_summary <- coverage |>
  count(coverage_status) |>
  mutate(pct = round(100 * n / sum(n), 1))

# 6. Field-level missingness / usability audit (valid metadata records only) ----
valid_meta <- metadata |> filter(!not_found)

advertiser_missing <- valid_meta$advertiser_category == "" | is.na(valid_meta$advertiser_category)

usability_summary <- valid_meta |>
  summarise(
    n_valid = n(),
    pct_advertiser_category_empty = round(100 * mean(advertiser_missing, na.rm = TRUE), 1),
    pct_content_category_missing  = round(100 * mean(is.na(content_category), na.rm = TRUE), 1),
    pct_subscribers_missing       = round(100 * mean(is.na(subscribers), na.rm = TRUE), 1)
  )

# 7. Write summary report ----
summary_lines <- c(
  "TREATMENT + METADATA AUDIT SUMMARY",
  "===================================",
  sprintf("Treatment rows (raw):    %d", n_raw),
  sprintf("Unparseable treatment_time rows: %d", n_na_treatment_time),
  sprintf("Migration-artifact rows removed (2022-05-19): %d", n_migration_artifact),
  sprintf("Treatment rows (clean):  %d", n_clean),
  "",
  sprintf("Metadata records total:  %d", n_meta_total),
  sprintf("Metadata parse failures: %d", n_parse_errors),
  sprintf("Metadata not_found:      %d (%.1f%%)", n_not_found, 100 * n_not_found / n_meta_total),
  sprintf("Duplicate query_name values: %d", n_dup_query),
  "",
  "Treated-subreddit coverage in metadata file:",
  capture.output(print(coverage_summary)),
  "",
  "Metadata field usability (valid records only):",
  capture.output(print(usability_summary))
)
writeLines(summary_lines, file.path(out_dir, "metadata_audit_summary.txt"))

# 8. Save cross-check + summary objects ----
saveRDS(coverage, file.path(out_dir, "treatment_metadata_coverage.rds"))
saveRDS(coverage_summary, file.path(out_dir, "coverage_summary.rds"))
saveRDS(usability_summary, file.path(out_dir, "metadata_field_usability.rds"))
saveRDS(
  list(
    n_raw = n_raw,
    n_na_treatment_time = n_na_treatment_time,
    n_migration_artifact = n_migration_artifact,
    n_clean = n_clean,
    n_meta_total = n_meta_total,
    n_parse_errors = n_parse_errors,
    n_not_found = n_not_found,
    n_dup_query = n_dup_query
  ),
  file.path(out_dir, "audit_counts.rds")
)

message(sprintf("Audit complete. See %s for full output.", out_dir))
