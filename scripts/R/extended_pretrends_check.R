# =============================================================================
# extended_pretrends_check.R — Is the pre-trend concentrated near treatment
# (anticipation) or spread across the full pre-period (persistent/reverse-
# causality)?
#
# Follow-up to did_credibility_verdict.md's "Weak" verdict (2026-08-03): the
# att_gt Wald pre-test rejected at p~0 for pooled + 3 archetypes over the
# confirmed 2022-12..2025-02 window. This extends the panel back to 2022-06
# (the panel's actual earliest data, six months before the window used in the
# main pipeline) for pooled + those 3 failing archetypes, on both primary
# outcomes, and formally tests "near" (e in [-6,-1]) vs "far" (e <= -7)
# pre-period sub-windows separately.
#
# Standalone -- NOT wired into 00_run_all.R (diagnostic follow-up, not the
# reported pipeline). Reuses 01_load.R/02_clean.R via a pre-set WINDOW_START.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(did)
})

PROJECT_SEED <- 20260804L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "extended_pretrends")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

# Extend the pre-period: panel's actual earliest month is 2022-06 (per
# eda_outcome_panel.ipynb); the main pipeline used 2022-12 (the confirmed
# sample-window-start ADR). WINDOW_END unchanged.
WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

XFORMLA <- ~ age_years + over18   # same as the main pipeline (is_restricted dropped, see 03_analyze.R)
BITERS <- 1000L
OUTCOMES <- c("unique_active_users", "n_posts")

# Only pooled + the 3 archetypes whose original (2022-12-start) pre-trends
# Wald test REJECTED (p~0). social_support/topical_qa were UNTESTABLE (too
# few units), not passing, so they're out of scope for "where the test
# failed" -- excluded here, not silently dropped.
GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
group_data <- c(list(pooled = analysis), archetype_subsets[intersect(names(archetype_subsets), GROUPS)])
group_data <- group_data[GROUPS]

message("\nExtended window t range: ", paste(range(analysis$t), collapse = " .. "),
        " (", length(unique(analysis$month)), " months)")

# ---- Wald test on an arbitrary subset of event-time periods -----------------
# Mirrors att_gt's own internal pre-test logic (quadratic form on the
# influence-function-based covariance), restricted to a chosen set of e
# values, so "near" and "far" can be tested separately and formally rather
# than just eyeballed off the plot.
wald_test_subset <- function(agg_dynamic, e_values, n_units) {
  idx <- which(agg_dynamic$egt %in% e_values)
  if (length(idx) < 1) return(list(p = NA_real_, W = NA_real_, df = 0L, n_periods = 0L))
  IF <- agg_dynamic$inf.function$dynamic.inf.func.e
  sigma_full <- crossprod(IF) / n_units^2
  beta <- agg_dynamic$att.egt[idx]
  sigma_sub <- sigma_full[idx, idx, drop = FALSE]
  out <- tryCatch({
    W <- as.numeric(t(beta) %*% solve(sigma_sub) %*% beta)
    list(p = 1 - pchisq(W, df = length(idx)), W = W, df = length(idx), n_periods = length(idx))
  }, error = function(e) list(p = NA_real_, W = NA_real_, df = length(idx), n_periods = length(idx)))
  out
}

# e = -1 is the reference period under base_period="universal" -- att.egt is
# IDENTICALLY 0 with exactly-zero variance by construction (not estimated),
# which makes any covariance submatrix including it exactly singular
# (confirmed via direct inspection: det() = 0, dgesv "exactly singular").
# Excluded from NEAR for that reason, not a data issue.
NEAR <- -6:-2   # last 5 testable months before treatment -- roughly the
                # pre-period every cohort in the ORIGINAL 2022-12-start window
                # actually had
FAR_MAX <- -7   # e <= -7: the newly-extended lookback, not visible to the original test

run_one <- function(label, data, yname) {
  message(sprintf("[%s / %s] att_gt (extended window)...", label, yname))
  n_units <- length(unique(data$subreddit_id))
  out <- did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id"
  )
  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  full_pretrend_p <- as.numeric(out$Wpval)

  near_test <- wald_test_subset(agg_dynamic, NEAR, n_units)
  far_e <- agg_dynamic$egt[agg_dynamic$egt <= FAR_MAX]
  far_test  <- wald_test_subset(agg_dynamic, far_e, n_units)

  list(label = label, yname = yname, n_units = n_units,
       att_gt = out, agg_dynamic = agg_dynamic,
       full_pretrend_wald_p = full_pretrend_p,
       near_test = near_test, far_test = far_test)
}

results <- list()
for (label in names(group_data)) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    results[[key]] <- run_one(label, group_data[[label]], yname)
    saveRDS(results[[key]], file.path(OUT_DIR, paste0("extended_", key, ".rds")))
  }
}

# ---- Summary table ------------------------------------------------------------
summary_rows <- lapply(results, function(r) {
  data.frame(
    label = r$label, yname = r$yname,
    full_pretrend_wald_p = r$full_pretrend_wald_p,
    near_n_periods = r$near_test$n_periods, near_wald_p = r$near_test$p,
    far_n_periods = r$far_test$n_periods, far_wald_p = r$far_test$p
  )
})
summary_table <- do.call(rbind, summary_rows)
summary_table[, sapply(summary_table, is.numeric)] <- round(summary_table[, sapply(summary_table, is.numeric)], 4)
write.csv(summary_table, file.path(OUT_DIR, "extended_pretrends_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table)

# ---- Full-range event-study plots -------------------------------------------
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
    labs(title = paste0("Extended pre-trends: ", r$label, " -- ", r$yname),
         subtitle = sprintf("Full pre-period Wald p=%.4f | near p=%.4f (n=%d) | far p=%.4f (n=%d)",
                             r$full_pretrend_wald_p, r$near_test$p, r$near_test$n_periods,
                             r$far_test$p, r$far_test$n_periods),
         x = "Months relative to AI-ban rule adoption (window extended to 2022-06)",
         y = "ATT(e)", color = NULL) +
    theme_custom()
  ggsave(file.path(fig_dir, paste0("extended_", key, ".png")), p, width = 11, height = 5, bg = "white")
}

message("\nDone. Outputs in ", OUT_DIR)
