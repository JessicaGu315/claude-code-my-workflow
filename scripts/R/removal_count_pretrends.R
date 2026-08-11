# =============================================================================
# removal_count_pretrends.R — Does the persistent far-period pre-trend problem
# also show up in RAW moderation-action counts (posts/comments removed), or
# only in rate-normalized/engagement-volume outcomes?
#
# Rationale (user question, 2026-08-10): removal_rate_pretrends.R already
# checked removal RATE (n_posts_removed / n_posts) and found the same far-
# period rejection as the primary engagement outcomes. This script checks the
# raw counts directly -- n_posts_removed / n_comments_removed used as-is, no
# rate transform -- to see whether the violation is a volume-scale artifact
# (rates might behave differently from counts if pre-period post volume is
# also drifting) or a genuinely general moderation signal.
#
# Same near/far Wald methodology as extended_pretrends_check.R /
# removal_rate_pretrends.R. Pooled + the 3 archetypes whose original test
# rejected.
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(did)
})

PROJECT_SEED <- 20260810L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "removal_count")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

message("n_posts_removed summary:"); print(summary(analysis$n_posts_removed))
message("n_comments_removed summary:"); print(summary(analysis$n_comments_removed))

XFORMLA <- ~ age_years + over18
BITERS <- 1000L
OUTCOMES <- c("n_posts_removed", "n_comments_removed")

GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
group_data <- c(list(pooled = analysis), archetype_subsets[intersect(names(archetype_subsets), GROUPS)])
group_data <- group_data[GROUPS]

wald_test_subset <- function(agg_dynamic, e_values, n_units) {
  idx <- which(agg_dynamic$egt %in% e_values)
  if (length(idx) < 1) return(list(p = NA_real_, W = NA_real_, df = 0L, n_periods = 0L))
  IF <- agg_dynamic$inf.function$dynamic.inf.func.e
  sigma_full <- crossprod(IF) / n_units^2
  beta <- agg_dynamic$att.egt[idx]
  sigma_sub <- sigma_full[idx, idx, drop = FALSE]
  tryCatch({
    W <- as.numeric(t(beta) %*% solve(sigma_sub) %*% beta)
    list(p = 1 - pchisq(W, df = length(idx)), W = W, df = length(idx), n_periods = length(idx))
  }, error = function(e) list(p = NA_real_, W = NA_real_, df = length(idx), n_periods = length(idx)))
}

NEAR <- -6:-2   # e=-1 excluded -- reference period, exactly-zero variance, singular if included
FAR_MAX <- -7
NEAR_LO <- NEAR[1]; NEAR_HI <- max(NEAR)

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
  p <- as.numeric(out$Wpval)
  full_pretrend_p <- if (length(p) == 0) NA_real_ else p
  near_test <- wald_test_subset(agg_dynamic, NEAR, n_units)
  far_e <- agg_dynamic$egt[agg_dynamic$egt <= FAR_MAX]
  far_test  <- wald_test_subset(agg_dynamic, far_e, n_units)
  list(label = label, yname = yname, n_units = n_units,
       att_gt = out, agg_dynamic = agg_dynamic,
       full_pretrend_wald_p = full_pretrend_p, near_test = near_test, far_test = far_test)
}

results <- list()
for (label in names(group_data)) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    results[[key]] <- run_one(label, group_data[[label]], yname)
    saveRDS(results[[key]], file.path(OUT_DIR, paste0("rc_", key, ".rds")))
  }
}

scalar_or_na <- function(x) if (length(x) == 1) x else NA_real_
summary_rows <- lapply(results, function(r) {
  data.frame(
    label = r$label, yname = r$yname,
    full_pretrend_wald_p = scalar_or_na(r$full_pretrend_wald_p),
    near_n_periods = r$near_test$n_periods, near_wald_p = scalar_or_na(r$near_test$p),
    far_n_periods = r$far_test$n_periods, far_wald_p = scalar_or_na(r$far_test$p)
  )
})
summary_table <- do.call(rbind, summary_rows)
num_cols <- sapply(summary_table, is.numeric)
summary_table[, num_cols] <- round(summary_table[, num_cols], 4)
write.csv(summary_table, file.path(OUT_DIR, "removal_count_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table, row.names = FALSE)

# ---- Comparison against primary outcomes + removal rate -------------------
primary_path <- here("scripts", "R", "_outputs", "extended_pretrends", "extended_pretrends_summary.csv")
rate_path    <- here("scripts", "R", "_outputs", "removal_rate", "removal_rate_summary.csv")
comparison <- summary_table
comparison$outcome_family <- "removal_count"
if (file.exists(primary_path)) {
  primary_table <- read.csv(primary_path, stringsAsFactors = FALSE)
  primary_table$outcome_family <- "primary_engagement"
  comparison <- rbind(comparison, primary_table[, names(comparison)])
}
if (file.exists(rate_path)) {
  rate_table <- read.csv(rate_path, stringsAsFactors = FALSE)
  rate_table$outcome_family <- "removal_rate"
  comparison <- rbind(comparison, rate_table[, names(comparison)])
}
write.csv(comparison, file.path(OUT_DIR, "removal_count_vs_primary_comparison.csv"), row.names = FALSE)
message("\nComparison table written -- ", nrow(comparison), " rows across outcome families.")

# ---- Plots --------------------------------------------------------------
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
  near_label <- sprintf("near (e in [%d,%d])", NEAR_LO, NEAR_HI)
  far_label  <- sprintf("far (e <= %d, extended)", FAR_MAX)
  d$window <- ifelse(d$e >= NEAR_LO & d$e <= NEAR_HI, near_label,
                      ifelse(d$e <= FAR_MAX, far_label, "post/other"))
  cols <- setNames(c(palette_categorical[2], palette_categorical[1], "grey70"),
                    c(near_label, far_label, "post/other"))

  p <- ggplot(d, aes(x = e, y = att, color = window)) +
    geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
    geom_vline(xintercept = -0.5, color = gridline, linewidth = 0.4, linetype = "dashed") +
    geom_vline(xintercept = NEAR_LO - 0.5, color = gridline, linewidth = 0.4, linetype = "dotted") +
    geom_ribbon(aes(ymin = lo, ymax = hi, fill = window), alpha = 0.15, color = NA) +
    geom_line(aes(group = 1), color = ink_secondary, linewidth = 0.4, alpha = 0.5) +
    geom_point(size = 1.8) +
    scale_color_manual(values = cols) + scale_fill_manual(values = cols, guide = "none") +
    labs(title = paste0("Removal-count pre-trends: ", r$label, " -- ", r$yname),
         subtitle = sprintf("Full pre-period Wald p=%s | near p=%s (n=%d) | far p=%s (n=%d)",
                             ifelse(is.na(r$full_pretrend_wald_p), "n/a (singular)", sprintf("%.4f", r$full_pretrend_wald_p)),
                             ifelse(is.na(r$near_test$p), "n/a", sprintf("%.4f", r$near_test$p)), r$near_test$n_periods,
                             ifelse(is.na(r$far_test$p), "n/a", sprintf("%.4f", r$far_test$p)), r$far_test$n_periods),
         x = "Months relative to AI-ban rule adoption (window extended to 2022-06)",
         y = "ATT(e)", color = NULL) +
    theme_custom()
  ggsave(file.path(fig_dir, paste0("rc_", key, ".png")), p, width = 11, height = 5, bg = "white")
}

message("\nDone. Outputs in ", OUT_DIR)
