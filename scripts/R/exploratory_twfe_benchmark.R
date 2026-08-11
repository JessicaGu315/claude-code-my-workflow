# ============================================================
# Exploratory TWFE Event-Study Benchmark — Reddit AI-Ban DiD
# Purpose: quick sanity-check for directional patterns before running the
#          full Callaway-Sant'Anna pipeline. Per did-event-study skill Phase 3,
#          TWFE is a BENCHMARK/SANITY-CHECK ONLY -- never the headline under
#          staggered timing + heterogeneous effects (Goodman-Bacon bias).
# Status: PRELIMINARY. Not wired into 00_run_all.R -- the eventual
#          did::att_gt() pipeline is the real analysis and belongs there.
# Inputs: data/outcome_panel.csv, data/raw/metadata_full.jsonl,
#         data/processed/treatment_timing_primary_1238.csv
# Outputs: scripts/R/_outputs/diagnostics/twfe_event_study.rds,
#          scripts/R/_outputs/diagnostics/twfe_event_study_plot.{png,pdf}
# ============================================================

# 0. Setup ----
suppressPackageStartupMessages({
  library(here)
  library(dplyr)
  library(tidyr)
  library(jsonlite)
  library(fixest)
  library(ggplot2)
})

set.seed(20260803L)  # YYYYMMDD per r-code-conventions.md (INV-9)

OUT_DIR <- here("scripts", "R", "_outputs", "diagnostics")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)

BASELINE_REF <- as.Date("2022-09-01")   # same reference used in covariate_balance.ipynb
WINDOW_START <- "2022-12"               # confirmed sample window (sample-window ADR)
WINDOW_END   <- "2025-02"

# --- Palette (colorblind-safe; r-code-conventions.md sec 4) ---
palette_categorical <- c("#2a78d6", "#eb6834", "#1baf7a")
ink_primary   <- "#0b0b0b"
ink_secondary <- "#52514e"
gridline      <- "#e1e0d9"

theme_custom <- function(base_size = 14) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title = element_text(face = "bold", color = ink_primary),
      axis.text = element_text(color = ink_secondary),
      panel.grid = element_line(color = gridline),
      legend.position = "bottom"
    )
}

# 1. Load outcome panel ----
panel <- read.csv(here("data", "outcome_panel.csv"), stringsAsFactors = FALSE)
panel$subreddit_lower <- tolower(panel$subreddit)
message("Loaded panel: ", nrow(panel), " rows, ", length(unique(panel$subreddit_lower)), " subreddits")

primary_treated <- read.csv(here("data", "processed", "treatment_timing_primary_1238.csv"),
                             stringsAsFactors = FALSE)
primary_treated$subreddit_lower <- tolower(primary_treated$subreddit)
message("Primary-analysis treated list: ", nrow(primary_treated))

# 2. Identify + exclude the 656 created_utc-flawed subreddits ----
# Same criterion as scripts/python/covariate_balance.ipynb: created_utc AFTER the
# baseline reference date is logically impossible for units with real pre-period
# activity, and suspect for all units sharing that data-quality signature.
message("Parsing metadata_full.jsonl for created_utc (this takes ~1-2 min for 40k lines)...")
lines <- readLines(here("data", "raw", "metadata_full.jsonl"))
message("  read ", length(lines), " lines")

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

meta_rows <- lapply(lines, parse_meta_line)
metadata <- bind_rows(meta_rows)
rm(lines, meta_rows)
message("Valid metadata records: ", nrow(metadata))

metadata$created_dt  <- as.Date(as.POSIXct(metadata$created_utc, origin = "1970-01-01", tz = "UTC"))
metadata$age_years   <- as.numeric(BASELINE_REF - metadata$created_dt) / 365.25
metadata$is_restricted <- metadata$subreddit_type == "restricted"

created_utc_flawed <- metadata$subreddit_lower[!is.na(metadata$age_years) & metadata$age_years < 0]
message("created_utc-flawed subreddits (negative baseline age): ", length(created_utc_flawed),
        " -- excluding per researcher instruction")

# 3. Build the analysis sample ----
# Primary-analysis sample = control (unrestricted) OR treated-in-1238-list;
# then drop the created_utc-flawed subreddits from either side.
subs <- panel %>%
  distinct(subreddit_lower, group) %>%
  filter(group == "control" | (group == "treated" & subreddit_lower %in% primary_treated$subreddit_lower)) %>%
  filter(!(subreddit_lower %in% created_utc_flawed))

message("Analysis sample after exclusions: ", nrow(subs), " subreddits (",
        sum(subs$group == "treated"), " treated, ", sum(subs$group == "control"), " control)")

# 4. Restrict to the confirmed sample window + balance the panel with TRUE zeros ----
# A (subreddit, month) row only exists in outcome_panel.csv if the subreddit had
# >=1 post or comment that month (build_outcome_panel.py). A silent month is a
# real zero, not missing data -- fill it in so TWFE isn't implicitly dropping
# legitimate zero-activity periods. (Resolves the panel-balance flag noted in
# eda_outcome_panel.ipynb.)
months_in_window <- format(seq(as.Date(paste0(WINDOW_START, "-01")),
                                as.Date(paste0(WINDOW_END, "-01")),
                                by = "month"), "%Y-%m")

analysis <- panel %>%
  inner_join(subs, by = c("subreddit_lower", "group")) %>%
  filter(month %in% months_in_window) %>%
  select(subreddit_lower, group, treatment_time, month, n_posts, n_comments, unique_active_users) %>%
  complete(subreddit_lower = subs$subreddit_lower, month = months_in_window,
           fill = list(n_posts = 0L, n_comments = 0L, unique_active_users = 0L)) %>%
  left_join(subs, by = "subreddit_lower") %>%
  select(-group.x) %>%
  rename(group = group.y) %>%
  left_join(primary_treated %>% select(subreddit_lower, treatment_time_ref = treatment_time),
            by = "subreddit_lower")

# treatment_time column got NA'd out by complete() for filled rows -- restore it
analysis$treatment_time <- ifelse(analysis$group == "treated", analysis$treatment_time_ref, NA)
analysis$treatment_time_ref <- NULL

message("Balanced analysis panel: ", nrow(analysis), " rows = ", length(unique(analysis$subreddit_lower)),
        " subreddits x ", length(months_in_window), " months")
stopifnot(nrow(analysis) == length(unique(analysis$subreddit_lower)) * length(months_in_window))

# 5. Build TWFE-ready variables ----
month_levels <- sort(months_in_window)  # "YYYY-MM" sorts chronologically
analysis$t <- match(analysis$month, month_levels)                        # numeric time index
analysis$treatment_month <- substr(analysis$treatment_time, 1, 7)        # "YYYY-MM-DD" -> "YYYY-MM"
analysis$g <- ifelse(analysis$group == "treated",
                      match(analysis$treatment_month, month_levels),
                      NA_integer_)
analysis$rel_time <- ifelse(analysis$group == "treated", analysis$t - analysis$g, NA_integer_)
analysis$treat <- as.integer(analysis$group == "treated")

# Cap/floor rare extreme relative-time bins so the event-study plot isn't
# dominated by near-singleton bins at the tails.
REL_MIN <- -12L; REL_MAX <- 12L
analysis$rel_time_capped <- pmin(pmax(analysis$rel_time, REL_MIN), REL_MAX)
# IMPORTANT: fixest's i(f, interaction) drops any row where f is NA, regardless
# of the interaction variable's value -- setting control rows to NA here would
# silently drop the ENTIRE control group from the regression (caught via the
# "N observations removed" note matching exactly n_control * n_months). Assign
# controls the reference level instead; treat == 0 zeroes out every dummy for
# them either way, so the value itself is inert -- this just keeps the rows in
# the estimation sample as the comparison group.
analysis$rel_time_capped[analysis$group == "control"] <- -1L

analysis$subreddit_id <- as.integer(factor(analysis$subreddit_lower))

message("Relative-time range (uncapped): ",
        paste(range(analysis$rel_time, na.rm = TRUE), collapse = " .. "))

# 6. TWFE event-study regressions (benchmark only) ----
outcomes <- c("unique_active_users", "n_posts", "n_comments")
fits <- list()
for (yname in outcomes) {
  fml <- as.formula(paste0(yname, " ~ i(rel_time_capped, treat, ref = -1) | subreddit_id + t"))
  fits[[yname]] <- feols(fml, data = analysis, cluster = ~subreddit_id)
}

print(summary(fits[["unique_active_users"]]))

# 7. Save everything ----
saveRDS(
  list(fits = fits, analysis_n_subreddits = length(unique(analysis$subreddit_lower)),
       n_created_utc_excluded = length(created_utc_flawed), window = c(WINDOW_START, WINDOW_END),
       seed = 20260803L),
  file.path(OUT_DIR, "twfe_event_study.rds")
)

# 8. Event-study plot (primary outcome: unique_active_users) ----
es <- broom::tidy(fits[["unique_active_users"]], conf.int = TRUE)
es <- es %>%
  filter(grepl("^rel_time_capped::", term)) %>%
  mutate(rel_time = as.integer(sub("rel_time_capped::(-?\\d+):treat", "\\1", term)))
es <- bind_rows(es, data.frame(term = NA, estimate = 0, std.error = 0,
                                conf.low = 0, conf.high = 0, rel_time = -1L))

p <- ggplot(es, aes(x = rel_time, y = estimate)) +
  geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
  geom_vline(xintercept = -0.5, color = gridline, linewidth = 0.4, linetype = "dashed") +
  geom_ribbon(aes(ymin = conf.low, ymax = conf.high), fill = palette_categorical[1], alpha = 0.15) +
  geom_line(color = palette_categorical[1], linewidth = 0.8) +
  geom_point(color = palette_categorical[1], size = 2) +
  labs(
    title = "TWFE event study (benchmark only): unique active users",
    subtitle = "Excludes 656 created_utc-flawed subreddits; not the headline estimator",
    x = "Months relative to AI-ban rule adoption",
    y = "Coefficient (relative to e = -1)"
  ) +
  theme_custom()

ggsave(file.path(OUT_DIR, "twfe_event_study_plot.png"), p, width = 12, height = 5, bg = "transparent")
ggsave(file.path(OUT_DIR, "twfe_event_study_plot.pdf"), p, width = 12, height = 5, bg = "transparent")

message("\nDone. Outputs in ", OUT_DIR)
