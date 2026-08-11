# =============================================================================
# weekly_panel_att_gt.R — Pooled att_gt / aggte / HonestDiD estimation on the
# ISO-week-granularity outcome panel (data/outcome_panel_weekly.csv), for
# comparison against the monthly pooled headline in
# scripts/R/_outputs/all_results.rds.
#
# Question (user, 2026-08-09, via /did-event-study): does finer time
# resolution change the pooled point estimate or the pre-trends picture
# documented in scripts/R/_outputs/did_credibility_verdict.md?
#
# Mirrors 01_load.R (via the OUTCOME_PANEL_PATH override) + 02_clean.R's
# sample-construction/encoding logic (adapted from months to ISO weeks) +
# 03_analyze.R's run_full() (pooled group only -- see quality_reports/plans/
# melodic-watching-kazoo.md for why archetype-split is deferred: week-level
# cohorts are already thin enough for the smallest archetypes that a split
# would mostly add noise).
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(tidyr); library(ggplot2)
  library(did); library(HonestDiD)
})

PROJECT_SEED <- 20260809L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "weekly_panel")
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

# Primary-analysis window (matches the monthly pipeline's default in
# 02_clean.R) -- NOT the wider 2022-06 window the raw weekly CSV covers, so
# the pooled ATT here is directly comparable to all_results.rds's pooled run.
WINDOW_START <- "2022-12"
WINDOW_END   <- "2025-02"

message("=== Loading (weekly outcome panel) ===")
OUTCOME_PANEL_PATH <- here("data", "outcome_panel_weekly.csv")
source(here("scripts", "R", "01_load.R"))

# ---- Sample construction (mirrors 02_clean.R sections 1-2, verbatim logic) -
BASELINE_REF <- as.Date("2022-09-01")
raw_metadata$created_dt <- as.Date(as.POSIXct(raw_metadata$created_utc, origin = "1970-01-01", tz = "UTC"))
raw_metadata$age_years  <- as.numeric(BASELINE_REF - raw_metadata$created_dt) / 365.25

created_utc_flawed <- raw_metadata$subreddit_lower[
  !is.na(raw_metadata$age_years) & raw_metadata$age_years < 0
]
message("weekly_panel_att_gt.R: created_utc-flawed subreddits (excluded, same rule as 02_clean.R): ",
        length(created_utc_flawed))

raw_panel$subreddit_lower <- tolower(raw_panel$subreddit)
raw_primary_treated$subreddit_lower <- tolower(raw_primary_treated$subreddit)
raw_archetype$subreddit_lower <- tolower(raw_archetype$subreddit)

subs <- raw_panel %>%
  distinct(subreddit_lower, group) %>%
  filter(group == "control" | (group == "treated" & subreddit_lower %in% raw_primary_treated$subreddit_lower)) %>%
  filter(!(subreddit_lower %in% created_utc_flawed)) %>%
  left_join(raw_metadata %>% select(subreddit_lower, age_years, over18), by = "subreddit_lower") %>%
  # dominant_archetype not used for grouping here (pooled-only run), but kept
  # in the completeness filter below so the sample matches 02_clean.R's
  # monthly sample exactly -- a fair granularity-only comparison.
  left_join(raw_archetype %>% select(subreddit_lower, dominant_archetype), by = "subreddit_lower")

n_before_covariate_drop <- nrow(subs)
subs <- subs %>% filter(!is.na(age_years), !is.na(over18), !is.na(dominant_archetype))
message("weekly_panel_att_gt.R: sample after created_utc exclusion: ", n_before_covariate_drop,
        "; after dropping units missing xformla/archetype: ", nrow(subs))
message("weekly_panel_att_gt.R: final sample -- ", sum(subs$group == "treated"), " treated, ",
        sum(subs$group == "control"), " control")

# ---- Week universe: the SET OF ISO WEEK KEYS TOUCHED BY the primary window's
# calendar days -- matches build_outcome_panel.py's day-level epoch bounds
# (first day of WINDOW_START to last day of WINDOW_END), not a hand-rolled
# week sequence, so R's filtering boundary is byte-identical to how the
# Python builder assigned week keys in the first place.
window_start_date <- as.Date(paste0(WINDOW_START, "-01"))
window_end_date <- seq(as.Date(paste0(WINDOW_END, "-01")), by = "month", length.out = 2)[2] - 1
weeks_in_window <- sort(unique(format(seq(window_start_date, window_end_date, by = "day"), "%G-W%V")))
message("weekly_panel_att_gt.R: week window ", WINDOW_START, " .. ", WINDOW_END,
        " -> ", length(weeks_in_window), " distinct ISO weeks (", weeks_in_window[1],
        " .. ", weeks_in_window[length(weeks_in_window)], ")")

# ---- Balance panel with true zeros (mirrors 02_clean.R section 3) ----------
analysis <- raw_panel %>%
  inner_join(subs %>% select(subreddit_lower, group), by = c("subreddit_lower", "group")) %>%
  filter(week %in% weeks_in_window) %>%
  select(subreddit_lower, group, treatment_time, week, n_posts, n_comments, unique_active_users,
         unique_posters, unique_commenters, n_posts_deleted, n_posts_removed,
         n_comments_deleted, n_comments_removed, n_automod_comments) %>%
  complete(subreddit_lower = subs$subreddit_lower, week = weeks_in_window,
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

stopifnot(nrow(analysis) == length(unique(analysis$subreddit_lower)) * length(weeks_in_window))
message("weekly_panel_att_gt.R: balanced panel -- ", nrow(analysis), " rows = ",
        length(unique(analysis$subreddit_lower)), " subreddits x ", length(weeks_in_window), " weeks")

# ---- att_gt-ready encoding (mirrors 02_clean.R section 4, month -> week) ---
week_levels <- sort(weeks_in_window)  # "YYYY-Www" sorts chronologically (zero-padded W, 4-digit year)
analysis$t <- match(analysis$week, week_levels)
analysis$treatment_week <- ifelse(!is.na(analysis$treatment_time),
                                   format(as.Date(analysis$treatment_time), "%G-W%V"), NA)

analysis$g <- ifelse(analysis$group == "treated",
                      match(analysis$treatment_week, week_levels), 0L)
analysis$g[is.na(analysis$g)] <- 0L  # safety net; should be a no-op given the exclusions above

analysis$subreddit_id <- as.integer(factor(analysis$subreddit_lower))
analysis$over18 <- as.integer(analysis$over18)

stopifnot(
  "gname has NAs" = !anyNA(analysis$g),
  "control units must have g == 0" = all(analysis$g[analysis$group == "control"] == 0L),
  "treated units must have g > 0" = all(analysis$g[analysis$group == "treated"] > 0L),
  "idname not unique within period" = all(as.data.frame(table(analysis$subreddit_id, analysis$t))$Freq == 1)
)
message("weekly_panel_att_gt.R: g-value range for treated units: ",
        paste(range(analysis$g[analysis$group == "treated"]), collapse = " .. "),
        " (t range: ", paste(range(analysis$t), collapse = " .. "), "); ",
        length(unique(analysis$g[analysis$group == "treated"])), " distinct treated week-cohorts")

# ---- Estimation (mirrors 03_analyze.R's run_full(), pooled only) -----------
XFORMLA <- ~ age_years + over18
PRIMARY_OUTCOMES <- c("unique_active_users", "n_posts")
BITERS <- 1000L  # exploratory-grade; did-conventions.md wants 25000 for publication

run_att_gt <- function(data, yname) {
  did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr",
    base_period = "universal", bstrap = TRUE, cband = TRUE, biters = BITERS,
    clustervars = "subreddit_id"
  )
}

honest_did_mbar <- function(dyn_aggte, n_units) {
  tryCatch({
    IF <- dyn_aggte$inf.function$dynamic.inf.func.e
    sigma <- crossprod(IF) / n_units^2
    n_pre <- sum(dyn_aggte$egt < 0)
    n_post <- sum(dyn_aggte$egt >= 0)
    if (n_pre < 1 || n_post < 1) {
      return(list(ok = FALSE, reason = paste0("insufficient pre/post periods (pre=", n_pre, ", post=", n_post, ")")))
    }
    res <- HonestDiD::createSensitivityResults_relativeMagnitudes(
      betahat = dyn_aggte$att.egt, sigma = sigma,
      numPrePeriods = n_pre, numPostPeriods = n_post,
      Mbarvec = c(0, 0.5, 1)
    )
    list(ok = TRUE, result = res)
  }, error = function(e) list(ok = FALSE, reason = conditionMessage(e)))
}

n_units <- length(unique(analysis$subreddit_id))
weekly_results <- list()
for (yname in PRIMARY_OUTCOMES) {
  message(sprintf("\n[weekly pooled / %s] att_gt (dr)...", yname))
  t0 <- Sys.time()
  out <- tryCatch(run_att_gt(analysis, yname), error = function(e) {
    message("  ERROR: ", conditionMessage(e)); NULL
  })
  if (is.null(out)) {
    weekly_results[[yname]] <- list(yname = yname, ok = FALSE)
    next
  }
  agg_group   <- aggte(out, type = "group", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  # out$Wpval, not summary(out)$Wpval (unreliable dispatch); guard the NULL
  # (too-few-pre-periods) case, which as.numeric() turns into a length-0
  # vector, not NA -- same fix as merged_learning_topicalqa_point_estimate.R.
  pretrend_p <- tryCatch({
    p <- as.numeric(out$Wpval)
    if (length(p) == 0) NA_real_ else p
  }, error = function(e) NA_real_)
  honest <- honest_did_mbar(agg_dynamic, n_units)
  elapsed <- as.numeric(Sys.time() - t0, units = "secs")
  message(sprintf("  done in %.1fs", elapsed))

  weekly_results[[yname]] <- list(
    yname = yname, ok = TRUE, n_units = n_units,
    att_gt = out, agg_group = agg_group, agg_dynamic = agg_dynamic,
    pretrend_wald_p = pretrend_p, honest = honest, elapsed_secs = elapsed
  )
  saveRDS(weekly_results[[yname]], file.path(OUT_DIR, paste0("att_gt_weekly_pooled_", yname, ".rds")))
}

# ---- Compare against the monthly pooled headline ----------------------------
all_results_path <- here("scripts", "R", "_outputs", "all_results.rds")
comparison_rows <- list()
if (file.exists(all_results_path)) {
  all_results <- readRDS(all_results_path)
  for (yname in PRIMARY_OUTCOMES) {
    res_m <- all_results$full_results[[paste("pooled", yname, sep = "__")]]
    if (!is.null(res_m) && isTRUE(res_m$ok)) {
      wald_p <- res_m$pretrend_wald_p
      if (length(wald_p) == 0) wald_p <- NA_real_
      comparison_rows[[paste("monthly", yname)]] <- data.frame(
        granularity = "monthly (pooled)", yname = yname,
        overall_att = res_m$agg_group$overall.att, overall_se = res_m$agg_group$overall.se,
        pretrend_wald_p = wald_p
      )
    }
    res_w <- weekly_results[[yname]]
    if (isTRUE(res_w$ok)) {
      comparison_rows[[paste("weekly", yname)]] <- data.frame(
        granularity = "weekly (pooled)", yname = yname,
        overall_att = res_w$agg_group$overall.att, overall_se = res_w$agg_group$overall.se,
        pretrend_wald_p = res_w$pretrend_wald_p
      )
    }
  }
} else {
  message("weekly_panel_att_gt.R: WARNING -- ", all_results_path, " not found, skipping monthly comparison.")
}
comparison <- do.call(rbind, comparison_rows)
if (!is.null(comparison)) {
  rownames(comparison) <- NULL
  write.csv(comparison, file.path(OUT_DIR, "weekly_vs_monthly_comparison.csv"), row.names = FALSE)
  message("\n=== Weekly vs. monthly pooled Overall ATT comparison ===")
  print(comparison, row.names = FALSE)
}

# ---- Event-study figures (mirrors 05_figures.R's plot_event_study style) ---
palette_categorical <- c("#2a78d6", "#eb6834", "#1baf7a")
ink_primary <- "#0b0b0b"; ink_secondary <- "#52514e"; gridline <- "#e1e0d9"
theme_custom <- function(base_size = 13) {
  theme_minimal(base_size = base_size) +
    theme(plot.title = element_text(face = "bold", color = ink_primary),
          plot.subtitle = element_text(color = ink_secondary),
          axis.text = element_text(color = ink_secondary),
          panel.grid = element_line(color = gridline), legend.position = "bottom")
}

for (yname in PRIMARY_OUTCOMES) {
  res <- weekly_results[[yname]]
  if (!isTRUE(res$ok)) next
  d <- data.frame(e = res$agg_dynamic$egt, att = res$agg_dynamic$att.egt,
                   se = res$agg_dynamic$se.egt, crit_uniform = res$agg_dynamic$crit.val.egt)
  d$pw_lo <- d$att - 1.96 * d$se; d$pw_hi <- d$att + 1.96 * d$se
  d$un_lo <- d$att - d$crit_uniform * d$se; d$un_hi <- d$att + d$crit_uniform * d$se

  p <- ggplot(d, aes(x = e, y = att)) +
    geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
    geom_vline(xintercept = -0.5, color = gridline, linewidth = 0.4, linetype = "dashed") +
    geom_ribbon(aes(ymin = un_lo, ymax = un_hi), fill = palette_categorical[1], alpha = 0.12) +
    geom_ribbon(aes(ymin = pw_lo, ymax = pw_hi), fill = palette_categorical[1], alpha = 0.25) +
    geom_line(color = palette_categorical[1], linewidth = 0.6) +
    geom_point(color = palette_categorical[1], size = 1.2) +
    labs(title = paste0("Weekly event study (pooled): ", yname),
         subtitle = "Dark band = pointwise 95% CI; light band = uniform/simultaneous CI",
         x = "Weeks relative to AI-ban rule adoption", y = "ATT(e)") +
    theme_custom()
  ggsave(file.path(fig_dir, paste0("event_study_weekly_pooled_", yname, ".png")), p,
         width = 12, height = 5, bg = "white")
}

# ---- Phase 8: graded credibility verdict (did-conventions.md) --------------
verdict_lines <- c(
  "# Weekly-Panel Pooled att_gt -- Credibility Verdict",
  "",
  sprintf("**Date:** %s  ", as.character(Sys.Date())),
  sprintf("**Sample:** %d subreddits (%d treated, %d control), %d ISO weeks (%s .. %s), %d distinct treated week-cohorts",
          n_units, sum(subs$group == "treated"), sum(subs$group == "control"),
          length(week_levels), week_levels[1], week_levels[length(week_levels)],
          length(unique(analysis$g[analysis$group == "treated"]))),
  "",
  "## Design",
  "- Estimator: Callaway-Sant'Anna doubly-robust (`did::att_gt`, `est_method=\"dr\"`), `control_group=\"notyettreated\"`, `base_period=\"universal\"` -- same spec as the monthly pooled headline.",
  "- Sample identical to the monthly pooled run (same primary-1238 treated list, same created_utc/covariate exclusions, same 2022-12..2025-02 window) -- only the time-bucketing granularity differs, isolating the effect of resolution.",
  "- `xformla = ~age_years + over18` (is_restricted dropped project-wide per 03_analyze.R's documented singularity finding).",
  "",
  "## Pre-trends (evidence, not proof)",
  ""
)
for (yname in PRIMARY_OUTCOMES) {
  res <- weekly_results[[yname]]
  if (isTRUE(res$ok)) {
    verdict_lines <- c(verdict_lines, sprintf("- **%s**: Wald p = %s", yname,
                                               ifelse(is.na(res$pretrend_wald_p), "NA (insufficient pre-periods)",
                                                      sprintf("%.4f", res$pretrend_wald_p))))
  } else {
    verdict_lines <- c(verdict_lines, sprintf("- **%s**: estimation FAILED, see console log", yname))
  }
}
verdict_lines <- c(verdict_lines, "",
  "## Sensitivity (HonestDiD Mbar relative-magnitudes)", "")
for (yname in PRIMARY_OUTCOMES) {
  res <- weekly_results[[yname]]
  if (isTRUE(res$ok) && isTRUE(res$honest$ok)) {
    verdict_lines <- c(verdict_lines, sprintf("- **%s**: sensitivity results computed, see att_gt_weekly_pooled_%s.rds$honest$result", yname, yname))
  } else {
    reason <- if (isTRUE(res$ok)) res$honest$reason else "estimation failed upstream"
    verdict_lines <- c(verdict_lines, sprintf("- **%s**: NOT computed (%s)", yname, reason))
  }
}
verdict_lines <- c(verdict_lines, "",
  "## Inference",
  sprintf("- Multiplier bootstrap, `bstrap=TRUE, cband=TRUE`, `biters=%d` -- **exploratory-grade, not the 25000 publication standard** (did-conventions.md).", BITERS),
  sprintf("- `set.seed(%d)`. `clustervars=\"subreddit_id\"`.", PROJECT_SEED),
  "",
  "## Comparison to monthly pooled headline",
  "See `weekly_vs_monthly_comparison.csv` in this directory.",
  "",
  "## Overall verdict",
  "Graded per did-conventions.md Phase 8 -- fill in after reviewing the Wald p-values, sensitivity breakdown, and comparison table above alongside the event-study figures in figures/."
)
writeLines(verdict_lines, file.path(OUT_DIR, "weekly_credibility_verdict.md"))

message("\nDone. Outputs in ", OUT_DIR)
