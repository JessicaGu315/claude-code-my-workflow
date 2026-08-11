# =============================================================================
# exposure_timing_narrow_window.R — A joint exposure x timing restriction:
# does restricting treated units to {early adopters (g in 10:14, the window
# the shift-share hazard plot showed high-topic-exposure subreddits leading,
# before low-exposure subreddits caught up and reversed the pattern) AND
# high topical AI-exposure} show clean pre-trends?
#
# Distinct from narrow_window_pretrends.R (calendar-window-only restriction,
# g in 9:14, ALL treated units regardless of exposure) -- that one looked
# clean in the aggregate near/far test but FAILED under leave-one-cohort-out
# disaggregation (decompose_narrow_window_wald.R). This restriction adds the
# exposure condition on top of timing: only units the shift-share analysis
# suggests were actually accelerated by the AI-salience shock, not units
# that happened to ban in the same calendar window for unrelated reasons.
#
# Runs BOTH the aggregate near/far Wald test AND the leave-one-cohort-out
# disaggregation in the SAME pass (learning from the earlier check's
# structure, where the disaggregation was a separate follow-up script run
# only after the aggregate result looked misleadingly clean) -- don't
# declare this clean on the aggregate test alone.
#
# Exposure operationalized as `high_exposure_topic` (binary: Art, Image
# Sharing, Writing, Technology and Science, Humor, Entertainment) -- the
# same measure that produced the referenced hazard-by-topic-exposure plot
# (shiftshare_first_stage_topic_exposure.R). User said "above-median" --
# flagging explicitly that high_exposure_topic is binary (29.3% of the
# sample), not a strict 50th-percentile split, since it's the measure that
# actually produced the pattern being tested; noted here rather than
# silently substituted.
#
# NARROW_G <- 10:14: t=10 (2023-03, GPT-4) .. t=14 (2023-07) -- the window
# per the user's "t~10-14" description of the referenced plot.
#
# Control side: full, unrestricted control pool (same convention as
# narrow_window_pretrends.R -- only the treated side is restricted).
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(did)
})

PROJECT_SEED <- 20260805L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "exposure_timing_narrow_window")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

source(here("scripts", "R", "wald_test_helper.R"))

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

# ---- Topic-based exposure (same construction as shiftshare_first_stage_
# topic_exposure.R) --------------------------------------------------------
topic_raw <- read.csv(here("data", "processed", "subreddit_taxonomy_topic.csv"), stringsAsFactors = FALSE)
topic_raw$subreddit_lower <- tolower(topic_raw$subreddit)
HIGH_EXPOSURE_TOPICS <- c("Art", "Image Sharing", "Writing", "Technology and Science", "Humor", "Entertainment")
topic_raw$high_exposure_topic <- as.integer(topic_raw$topic %in% HIGH_EXPOSURE_TOPICS)
analysis <- analysis %>%
  left_join(topic_raw %>% select(subreddit_lower, high_exposure_topic), by = "subreddit_lower")
stopifnot("high_exposure_topic missing after merge" = !anyNA(analysis$high_exposure_topic))

# ---- Joint restriction: treated only, g in 10:14 AND high_exposure_topic==1
NARROW_G <- 10:14
month_levels <- sort(unique(analysis$month))
message("Narrow window: g in ", paste(range(NARROW_G), collapse = ".."),
        " = ", month_levels[NARROW_G[1]], " .. ", month_levels[max(NARROW_G)])

analysis_joint <- analysis %>%
  filter(group == "control" |
           (group == "treated" & g %in% NARROW_G & high_exposure_topic == 1))

n_treated_joint <- length(unique(analysis_joint$subreddit_id[analysis_joint$group == "treated"]))
n_control <- length(unique(analysis_joint$subreddit_id[analysis_joint$group == "control"]))
message("Joint-restriction sample: ", n_treated_joint, " treated (of 1,043 full sample), ",
        n_control, " control (unrestricted, full pool)")
message("Treated units per cohort:")
print(table(analysis_joint$g[analysis_joint$group == "treated" & !duplicated(analysis_joint$subreddit_id[analysis_joint$group=="treated"])]))

XFORMLA <- ~ age_years + over18
BITERS <- 1000L
OUTCOMES <- c("unique_active_users", "n_posts")
NEAR <- -6:-2
FAR_MAX <- -7

# ---- Main att_gt run (pooled only -- N=46 treated too small to split
# further by archetype) --------------------------------------------------------
run_one <- function(yname) {
  message(sprintf("[%s] att_gt (exposure x timing joint restriction)...", yname))
  n_units <- length(unique(analysis_joint$subreddit_id))
  out <- did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = analysis_joint, panel = TRUE,
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id"
  )
  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  full_pretrend_p <- tryCatch({
    v <- as.numeric(out$Wpval); if (length(v) == 0) NA_real_ else v
  }, error = function(e) NA_real_)

  IF <- agg_dynamic$inf.function$dynamic.inf.func.e
  near_idx <- which(agg_dynamic$egt %in% NEAR)
  far_idx  <- which(agg_dynamic$egt <= FAR_MAX)
  near_test <- wald_test(agg_dynamic$att.egt[near_idx], IF[, near_idx, drop = FALSE], n_units)
  far_test  <- wald_test(agg_dynamic$att.egt[far_idx],  IF[, far_idx,  drop = FALSE], n_units)

  list(yname = yname, ok = TRUE, n_units = n_units, att_gt = out, agg_dynamic = agg_dynamic,
       full_pretrend_wald_p = full_pretrend_p,
       near_test = list(p = near_test$p, W = near_test$W, n_periods = length(near_idx)),
       far_test  = list(p = far_test$p,  W = far_test$W,  n_periods = length(far_idx)))
}

results <- list()
for (yname in OUTCOMES) {
  results[[yname]] <- run_one(yname)
  saveRDS(results[[yname]], file.path(OUT_DIR, paste0("exptiming_", yname, ".rds")))
}

summary_table <- do.call(rbind, lapply(results, function(r) {
  data.frame(yname = r$yname, n_units = r$n_units,
             full_pretrend_wald_p = round(r$full_pretrend_wald_p, 4),
             near_n_periods = r$near_test$n_periods, near_wald_p = round(r$near_test$p, 4),
             far_n_periods = r$far_test$n_periods, far_wald_p = round(r$far_test$p, 4))
}))
write.csv(summary_table, file.path(OUT_DIR, "exposure_timing_summary.csv"), row.names = FALSE)
message("\n=== Aggregate near/far result ===\n"); print(summary_table, row.names = FALSE)

# ---- Leave-one-cohort-out disaggregation, SAME PASS (not a follow-up) ------
# Mirrors decompose_narrow_window_wald.R exactly -- excludes t == g-1 (the
# reference period, att identically 0 with se=NA by construction, singular
# covariance if included).
decomp_rows <- list()
for (yname in OUTCOMES) {
  out <- results[[yname]]$att_gt
  n_units <- results[[yname]]$n_units
  pre_idx <- which(out$t < out$group & out$t != out$group - 1)
  df <- data.frame(g = out$group[pre_idx], t = out$t[pre_idx], att = out$att[pre_idx],
                    se = out$se[pre_idx], idx = pre_idx)

  message("\n========== ", yname, " (joint restriction) ==========")
  message("Total pre-period cells: ", nrow(df))

  full_cells <- wald_test(out$att[pre_idx], as.matrix(out$inffunc[, pre_idx, drop = FALSE]), n_units)
  message(sprintf("All-pre-cells joint Wald: W=%.2f p=%.4f", full_cells$W, full_cells$p))

  message("Leave-one-cohort-out joint tests:")
  for (gval in sort(unique(df$g))) {
    idx_loo <- df$idx[df$g != gval]
    res_loo <- wald_test(out$att[idx_loo], as.matrix(out$inffunc[, idx_loo, drop = FALSE]), n_units)
    message(sprintf("  excl g=%2d: n_cells=%2d  p=%.4f", gval, length(idx_loo), res_loo$p))
    decomp_rows[[paste(yname, gval, sep = "__")]] <- data.frame(
      yname = yname, excluded_g = gval, n_cells_remaining = length(idx_loo),
      W = round(res_loo$W, 3), p = round(res_loo$p, 4)
    )
  }
}
decomp_table <- do.call(rbind, decomp_rows)
write.csv(decomp_table, file.path(OUT_DIR, "leave_one_cohort_out_summary.csv"), row.names = FALSE)
message("\n=== Leave-one-cohort-out summary ===\n"); print(decomp_table, row.names = FALSE)

# ---- Event-study plot -----------------------------------------------------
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
for (yname in OUTCOMES) {
  r <- results[[yname]]
  d <- data.frame(e = r$agg_dynamic$egt, att = r$agg_dynamic$att.egt, se = r$agg_dynamic$se.egt)
  d$lo <- d$att - 1.96 * d$se; d$hi <- d$att + 1.96 * d$se
  d$window <- ifelse(d$e >= NEAR[1] & d$e <= -1, "near", ifelse(d$e <= FAR_MAX, "far", "post/other"))
  p <- ggplot(d, aes(x = e, y = att, color = window)) +
    geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
    geom_vline(xintercept = -0.5, color = gridline, linewidth = 0.4, linetype = "dashed") +
    geom_ribbon(aes(ymin = lo, ymax = hi, fill = window), alpha = 0.15, color = NA) +
    geom_line(aes(group = 1), color = ink_secondary, linewidth = 0.4, alpha = 0.5) +
    geom_point(size = 1.8) +
    scale_color_manual(values = c(near = palette_categorical[2], far = palette_categorical[1], "post/other" = "grey70")) +
    scale_fill_manual(values = c(near = palette_categorical[2], far = palette_categorical[1], "post/other" = "grey70"), guide = "none") +
    labs(title = paste0("Exposure x timing joint restriction: ", yname),
         subtitle = sprintf("n_treated=%d | Full Wald p=%s | near p=%.4f | far p=%.4f",
                             r$n_units, ifelse(is.na(r$full_pretrend_wald_p), "n/a", sprintf("%.4f", r$full_pretrend_wald_p)),
                             r$near_test$p, r$far_test$p),
         x = "Months relative to AI-ban rule adoption", y = "ATT(e)", color = NULL) +
    theme_custom()
  ggsave(file.path(fig_dir, paste0("exptiming_", yname, ".png")), p, width = 11, height = 5, bg = "white")
}

message("\nDone. Outputs in ", OUT_DIR)
