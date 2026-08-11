# =============================================================================
# 01_load.R — Load raw data. No transformations, no derivations.
#
# This script's only job is to read files into R objects and assign them to
# names that 02_clean.R can pick up. It should be boring and idempotent.
# =============================================================================

if (exists("PROJECT_SEED", inherits = FALSE)) {
  set.seed(PROJECT_SEED)
} else {
  set.seed(20260413L)
}

suppressPackageStartupMessages({
  library(here)
  library(jsonlite)
})

# ---- Outcome panel (subreddit x month, or x week if OUTCOME_PANEL_PATH is
# pre-set in the pipeline env -- same override pattern as 02_clean.R's
# WINDOW_START/WINDOW_END) ----------------------------------------------------
if (!exists("OUTCOME_PANEL_PATH", inherits = FALSE)) OUTCOME_PANEL_PATH <- here("data", "outcome_panel.csv")
raw_panel <- read.csv(OUTCOME_PANEL_PATH, stringsAsFactors = FALSE)
message("01_load.R: ", basename(OUTCOME_PANEL_PATH), " -> ", nrow(raw_panel), " rows, ",
        length(unique(raw_panel$subreddit)), " subreddits")

# ---- Primary-analysis treated list (1,238; early-treated already excluded) -
raw_primary_treated <- read.csv(here("data", "processed", "treatment_timing_primary_1238.csv"),
                                 stringsAsFactors = FALSE)
message("01_load.R: treatment_timing_primary_1238.csv -> ", nrow(raw_primary_treated), " rows")

# ---- Community Archetype scores + labels ------------------------------------
raw_archetype <- read.csv(here("data", "processed", "subreddit_taxonomy_archetype_scores.csv"),
                           stringsAsFactors = FALSE)
message("01_load.R: subreddit_taxonomy_archetype_scores.csv -> ", nrow(raw_archetype), " rows")

# ---- Subreddit metadata (age, over18, subreddit_type) -----------------------
# 175MB nested newline-delimited JSON; stream-extract only the fields needed.
# Same parsing logic as scripts/R/exploratory_twfe_benchmark.R (kept in sync
# manually -- both read the same file for the same fields).
message("01_load.R: parsing metadata_full.jsonl (40k lines, ~1-2 min)...")
meta_lines <- readLines(here("data", "raw", "metadata_full.jsonl"))

null_default <- function(x, default) if (is.null(x)) default else x

parse_meta_line <- function(line) {
  r <- tryCatch(fromJSON(line, simplifyVector = TRUE), error = function(e) NULL)
  if (is.null(r) || isTRUE(r$not_found) || is.null(r$data)) return(NULL)
  d <- r$data
  data.frame(
    subreddit_lower = r$query_name,
    created_utc     = as.numeric(null_default(d$created_utc, NA)),
    over18          = as.logical(null_default(d$over18, NA)),
    subreddit_type  = as.character(null_default(d$subreddit_type, NA)),
    stringsAsFactors = FALSE
  )
}

raw_metadata <- do.call(rbind, lapply(meta_lines, parse_meta_line))
rm(meta_lines)
message("01_load.R: metadata_full.jsonl -> ", nrow(raw_metadata), " valid records")
