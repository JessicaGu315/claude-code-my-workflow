# =============================================================================
# 02_clean.R — Build the DiD-ready analysis panel.
#
# Takes raw_panel / raw_primary_treated / raw_archetype / raw_metadata from
# 01_load.R and produces `analysis` (the balanced, exclusion-applied,
# att_gt-ready panel) plus `archetype_subsets` (named list of per-archetype
# data frames) and `covariate_missing_report` for 03_analyze.R.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
})

for (needed in c("raw_panel", "raw_primary_treated", "raw_archetype", "raw_metadata")) {
  if (!exists(needed, inherits = FALSE)) {
    stop("02_clean.R: ", needed, " not found in the pipeline env. Run 00_run_all.R, not 02_clean.R directly.")
  }
}

BASELINE_REF <- as.Date("2022-09-01")   # same reference as covariate_balance.ipynb
# WINDOW_START/END may be pre-set in the pipeline env (e.g. by a diagnostic
# script extending the pre-period for a pre-trends check) -- default to the
# confirmed primary-analysis sample window (sample-window ADR) otherwise.
if (!exists("WINDOW_START", inherits = FALSE)) WINDOW_START <- "2022-12"
if (!exists("WINDOW_END", inherits = FALSE))   WINDOW_END   <- "2025-02"

# ---- 1. Metadata-derived covariates + created_utc-flawed exclusion list ----
raw_metadata$created_dt  <- as.Date(as.POSIXct(raw_metadata$created_utc, origin = "1970-01-01", tz = "UTC"))
raw_metadata$age_years   <- as.numeric(BASELINE_REF - raw_metadata$created_dt) / 365.25
raw_metadata$is_restricted <- raw_metadata$subreddit_type == "restricted"

created_utc_flawed <- raw_metadata$subreddit_lower[
  !is.na(raw_metadata$age_years) & raw_metadata$age_years < 0
]
message("02_clean.R: created_utc-flawed subreddits (excluded per 2026-08-03 decision): ",
        length(created_utc_flawed))

# ---- 2. Sample construction: primary-analysis units minus flawed-age units -
raw_panel$subreddit_lower <- tolower(raw_panel$subreddit)
raw_primary_treated$subreddit_lower <- tolower(raw_primary_treated$subreddit)
raw_archetype$subreddit_lower <- tolower(raw_archetype$subreddit)

subs <- raw_panel %>%
  distinct(subreddit_lower, group) %>%
  filter(group == "control" | (group == "treated" & subreddit_lower %in% raw_primary_treated$subreddit_lower)) %>%
  filter(!(subreddit_lower %in% created_utc_flawed)) %>%
  left_join(raw_metadata %>% select(subreddit_lower, age_years, over18, is_restricted),
            by = "subreddit_lower") %>%
  left_join(raw_archetype %>% select(subreddit_lower, dominant_archetype, dominant_archetype_sim, sim_ai_reliant),
            by = "subreddit_lower")

n_before_covariate_drop <- nrow(subs)
covariate_missing_report <- subs %>%
  filter(is.na(age_years) | is.na(over18) | is.na(dominant_archetype)) %>%
  select(subreddit_lower, group, age_years, over18, dominant_archetype)
subs <- subs %>% filter(!is.na(age_years), !is.na(over18), !is.na(dominant_archetype))

message("02_clean.R: sample after created_utc exclusion: ", n_before_covariate_drop,
        "; after dropping ", nrow(covariate_missing_report), " units missing xformla/archetype: ", nrow(subs))
message("02_clean.R: final sample -- ", sum(subs$group == "treated"), " treated, ",
        sum(subs$group == "control"), " control")

# ---- 3. Restrict to confirmed window + balance panel with TRUE zeros -------
# A (subreddit, month) row only exists if the subreddit had >=1 post/comment
# that month (build_outcome_panel.py) -- a silent month is a real zero, not
# missing data. Fill it in so att_gt(panel = TRUE) sees a genuinely balanced
# panel rather than dropping/misreading the imbalance.
months_in_window <- format(
  seq(as.Date(paste0(WINDOW_START, "-01")), as.Date(paste0(WINDOW_END, "-01")), by = "month"),
  "%Y-%m"
)

analysis <- raw_panel %>%
  inner_join(subs %>% select(subreddit_lower, group), by = c("subreddit_lower", "group")) %>%
  filter(month %in% months_in_window) %>%
  select(subreddit_lower, group, treatment_time, month, n_posts, n_comments, unique_active_users,
         unique_posters, unique_commenters, n_posts_deleted, n_posts_removed,
         n_comments_deleted, n_comments_removed, n_automod_comments) %>%
  complete(subreddit_lower = subs$subreddit_lower, month = months_in_window,
           fill = list(n_posts = 0L, n_comments = 0L, unique_active_users = 0L,
                       unique_posters = 0L, unique_commenters = 0L,
                       n_posts_deleted = 0L, n_posts_removed = 0L,
                       n_comments_deleted = 0L, n_comments_removed = 0L,
                       n_automod_comments = 0L)) %>%
  select(-group, -treatment_time) %>%
  left_join(subs, by = "subreddit_lower") %>%
  left_join(raw_primary_treated %>% select(subreddit_lower, treatment_time_ref = treatment_time),
            by = "subreddit_lower")

analysis$treatment_time <- ifelse(analysis$group == "treated", analysis$treatment_time_ref, NA)
analysis$treatment_time_ref <- NULL

stopifnot(nrow(analysis) == length(unique(analysis$subreddit_lower)) * length(months_in_window))
message("02_clean.R: balanced panel -- ", nrow(analysis), " rows = ",
        length(unique(analysis$subreddit_lower)), " subreddits x ", length(months_in_window), " months")

# ---- 4. att_gt-ready encoding ------------------------------------------------
month_levels <- sort(months_in_window)  # "YYYY-MM" sorts chronologically
analysis$t <- match(analysis$month, month_levels)
analysis$treatment_month <- substr(analysis$treatment_time, 1, 7)

# gname: first-treated period on the SAME numeric scale as t; controls MUST be
# the literal integer 0 (did-conventions.md: "never-treated coded EXACTLY 0").
# The exploratory TWFE script used NA for controls here (fine for TWFE, which
# never reads gname) -- att_gt requires 0, not NA. Fixed here.
analysis$g <- ifelse(analysis$group == "treated",
                      match(analysis$treatment_month, month_levels),
                      0L)
analysis$g[is.na(analysis$g)] <- 0L  # safety net; should be a no-op given the exclusions above

analysis$subreddit_id <- as.integer(factor(analysis$subreddit_lower))
analysis$over18 <- as.integer(analysis$over18)
analysis$is_restricted <- as.integer(analysis$is_restricted)

stopifnot(
  "gname has NAs" = !anyNA(analysis$g),
  "control units must have g == 0" = all(analysis$g[analysis$group == "control"] == 0L),
  "treated units must have g > 0" = all(analysis$g[analysis$group == "treated"] > 0L),
  "idname not unique within period" = all(as.data.frame(table(analysis$subreddit_id, analysis$t))$Freq == 1)
)

message("02_clean.R: g-value range for treated units: ",
        paste(range(analysis$g[analysis$group == "treated"]), collapse = " .. "),
        " (t range: ", paste(range(analysis$t), collapse = " .. "), ")")

# ---- 5. Per-archetype subsets (within-archetype controls, per approved plan) -
archetype_levels <- sort(unique(analysis$dominant_archetype))
archetype_subsets <- setNames(
  lapply(archetype_levels, function(a) analysis %>% filter(dominant_archetype == a)),
  archetype_levels
)
for (a in archetype_levels) {
  d <- archetype_subsets[[a]]
  message("02_clean.R: archetype '", a, "' -- ",
          length(unique(d$subreddit_id[d$group == "treated"])), " treated, ",
          length(unique(d$subreddit_id[d$group == "control"])), " control")
}
