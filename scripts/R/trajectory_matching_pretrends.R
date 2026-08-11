# =============================================================================
# trajectory_matching_pretrends.R — Does re-matching controls on pre-period
# outcome-TRAJECTORY SHAPE (rather than covariates, or a low-rank factor model
# as gsynth already tried) shrink or resolve the persistent far-period
# pre-trends violation?
#
# Follow-up to did_credibility_verdict.md's Addendum series. Uses the
# trajectory-matched control pool from
# scripts/python/match_control_trajectory.py
# (data/processed/control_matches_trajectory_k3.csv) in place of the full
# covariate-matched control pool, re-runs the same att_gt spec used
# everywhere else in this project, and re-applies the near/far Wald
# decomposition from extended_pretrends_check.R.
#
# This is a diagnostic/robustness check, not a candidate primary
# specification -- matching on the outcome's own pre-period path is a
# legitimate design (same logic gsynth/synthdid use) but should be read as a
# check on control-pool composition, not a replacement for the primary
# covariate-conditional spec.
#
# Standalone -- NOT wired into 00_run_all.R (diagnostic follow-up, not the
# reported pipeline). Reuses 01_load.R/02_clean.R via a pre-set WINDOW_START,
# same convention as extended_pretrends_check.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(did); library(dplyr)
})

PROJECT_SEED <- 20260804L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "trajectory_matching")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

source(here("scripts", "R", "wald_test_helper.R"))

# Extended window, same as extended_pretrends_check.R -- needed for the
# near/far decomposition below.
WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

# ---- Swap in the trajectory-matched control pool ----------------------------
traj_matches <- read.csv(here("data", "processed", "control_matches_trajectory_k3.csv"),
                          stringsAsFactors = FALSE)
matched_controls <- unique(tolower(traj_matches$subreddit))
message("Trajectory-matched control pool: ", length(matched_controls), " unique subreddits")

analysis_full <- analysis  # keep the covariate-matched version around for comparison messages
analysis <- analysis_full %>% filter(group == "treated" | subreddit_lower %in% matched_controls)

message("Trajectory-rematched sample: ",
        length(unique(analysis$subreddit_id[analysis$group == "treated"])), " treated, ",
        length(unique(analysis$subreddit_id[analysis$group == "control"])), " control ",
        "(was ", length(unique(analysis_full$subreddit_id[analysis_full$group == "control"])),
        " control before rematching)")

archetype_levels <- sort(unique(analysis$dominant_archetype))
archetype_subsets <- setNames(
  lapply(archetype_levels, function(a) analysis %>% filter(dominant_archetype == a)),
  archetype_levels
)

XFORMLA <- ~ age_years + over18   # identical spec to the main pipeline
BITERS <- 1000L
OUTCOMES <- c("unique_active_users", "n_posts")

# Same scope as extended_pretrends_check.R -- pooled + the 3 archetypes whose
# original (2022-12-start, covariate-matched) pre-trends Wald test rejected.
GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
group_data <- c(list(pooled = analysis), archetype_subsets[intersect(names(archetype_subsets), GROUPS)])
group_data <- group_data[GROUPS]

for (g in GROUPS) {
  d <- group_data[[g]]
  message("  [", g, "] treated=", length(unique(d$subreddit_id[d$group == "treated"])),
          " control=", length(unique(d$subreddit_id[d$group == "control"])))
}

NEAR <- -6:-2    # last 5 testable months before treatment (e = -1 excluded: reference
                 # period, att identically 0 with zero variance by construction --
                 # singular covariance if included, per extended_pretrends_check.R)
FAR_MAX <- -7    # e <= -7: the extended lookback

run_one <- function(label, data, yname) {
  message(sprintf("[%s / %s] att_gt (trajectory-rematched)...", label, yname))
  n_units <- length(unique(data$subreddit_id))
  out <- did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id"
  )
  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  # out$Wpval can come back length-0 (not NA) when the full pre-period
  # covariance is near-singular -- happens for content_generation/
  # learning_perspective_broadening once pooled across all 31 extended-window
  # pre-periods (same issue extended_pretrends_check.R hit for these same two
  # archetypes). Coerce explicitly so downstream data.frame() construction
  # doesn't silently produce a 0-row column and crash the rbind.
  full_pretrend_p <- tryCatch({
    v <- as.numeric(out$Wpval)
    if (length(v) == 0) NA_real_ else v
  }, error = function(e) NA_real_)

  IF <- agg_dynamic$inf.function$dynamic.inf.func.e
  near_idx <- which(agg_dynamic$egt %in% NEAR)
  far_idx  <- which(agg_dynamic$egt <= FAR_MAX)
  near_test <- wald_test(agg_dynamic$att.egt[near_idx], IF[, near_idx, drop = FALSE], n_units)
  far_test  <- wald_test(agg_dynamic$att.egt[far_idx],  IF[, far_idx,  drop = FALSE], n_units)

  list(label = label, yname = yname, n_units = n_units,
       att_gt = out, agg_dynamic = agg_dynamic,
       full_pretrend_wald_p = full_pretrend_p,
       near_test = list(p = near_test$p, W = near_test$W, n_periods = length(near_idx)),
       far_test  = list(p = far_test$p,  W = far_test$W,  n_periods = length(far_idx)))
}

results <- list()
for (label in names(group_data)) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    results[[key]] <- run_one(label, group_data[[label]], yname)
    saveRDS(results[[key]], file.path(OUT_DIR, paste0("trajmatch_", key, ".rds")))
  }
}

# ---- Summary table ------------------------------------------------------------
summary_rows <- lapply(results, function(r) {
  data.frame(
    label = r$label, yname = r$yname, n_units = r$n_units,
    full_pretrend_wald_p = r$full_pretrend_wald_p,
    near_n_periods = r$near_test$n_periods, near_wald_p = r$near_test$p,
    far_n_periods = r$far_test$n_periods, far_wald_p = r$far_test$p
  )
})
summary_table <- do.call(rbind, summary_rows)
num_cols <- c("full_pretrend_wald_p", "near_wald_p", "far_wald_p")
summary_table[, num_cols] <- round(summary_table[, num_cols], 4)
write.csv(summary_table, file.path(OUT_DIR, "trajectory_matching_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table)

# ---- Event-study plots (same theme as extended_pretrends_check.R) ----------
suppressPackageStartupMessages(library(ggplot2))
palette_categorical <- c("#2a78d6", "#eb6834", "#1baf7a")
ink_primary <- "#0b0b0b"; ink_secondary <- "#52514e"; gridline <- "#e1e0d9"
theme_custom <- function(base_size = 13) {
  theme_minimal(base_size = base_size) +
    theme(plot.title = element_text(face = "bold", color = ink_primary),
          plot.subtitle = element_text(color = ink_secondary),
          axis.text = element_text(color = ink_secondary),
          panel.grid = element_line(color = gridline), legend.position = "bottom")
}

for (key in names(results)) {
  r <- results[[key]]
  d <- data.frame(e = r$agg_dynamic$egt, att = r$agg_dynamic$att.egt, se = r$agg_dynamic$se.egt)
  d$lo <- d$att - 1.96 * d$se; d$hi <- d$att + 1.96 * d$se
  d$window <- ifelse(d$e >= NEAR[1] & d$e <= -1, "near (e in [-6,-1])",
                      ifelse(d$e <= FAR_MAX, "far (e <= -7, extended)", "post/other"))

  p <- ggplot(d, aes(x = e, y = att, color = window)) +
    geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
    geom_vline(xintercept = -0.5, color = gridline, linewidth = 0.4, linetype = "dashed") +
    geom_vline(xintercept = -6.5, color = gridline, linewidth = 0.4, linetype = "dotted") +
    geom_ribbon(aes(ymin = lo, ymax = hi, fill = window), alpha = 0.15, color = NA) +
    geom_line(aes(group = 1), color = ink_secondary, linewidth = 0.4, alpha = 0.5) +
    geom_point(size = 1.8) +
    scale_color_manual(values = c("near (e in [-6,-1])" = palette_categorical[2],
                                   "far (e <= -7, extended)" = palette_categorical[1],
                                   "post/other" = "grey70")) +
    scale_fill_manual(values = c("near (e in [-6,-1])" = palette_categorical[2],
                                  "far (e <= -7, extended)" = palette_categorical[1],
                                  "post/other" = "grey70"), guide = "none") +
    labs(title = paste0("Trajectory-rematched pre-trends: ", r$label, " -- ", r$yname),
         subtitle = sprintf("Full pre-period Wald p=%.4f | near p=%.4f (n=%d) | far p=%.4f (n=%d)",
                             r$full_pretrend_wald_p, r$near_test$p, r$near_test$n_periods,
                             r$far_test$p, r$far_test$n_periods),
         x = "Months relative to AI-ban rule adoption (window extended to 2022-06)",
         y = "ATT(e)", color = NULL) +
    theme_custom()
  ggsave(file.path(fig_dir, paste0("trajmatch_", key, ".png")), p, width = 11, height = 5, bg = "white")
}

message("\nDone. Outputs in ", OUT_DIR)
