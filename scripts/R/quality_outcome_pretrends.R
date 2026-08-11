# =============================================================================
# quality_outcome_pretrends.R — Does a resolution/quality-analog outcome
# (comments per post, log-transformed) show the same pre-trends violation as
# every volume-type outcome tested so far (unique_active_users, n_posts,
# n_comments, unique_posters, unique_commenters, removal rate)?
#
# Motivated by Ma, He, Li & Wu (2026)'s Log(NumAnswerPerQ) -- a ratio
# constructed specifically to avoid volume contamination / the "bad control"
# issue -- and Wang & Zheng's explicit volume/quality/resolution split. This
# tests the hypothesis (2026-08-04 /interview-me session): engagement/volume
# outcomes may be mechanically entangled with the selection-into-treatment
# mechanism (mods react to perceived declining engagement), while a
# quality/resolution-adjacent outcome might not be.
#
# NOTE on scope: "does a post get a substantive reply" would need post-level
# comment-to-post thread linkage from the raw Pushshift dumps -- not
# available in outcome_panel.csv, a heavier (Tier-2-style) lift. This script
# uses the comments-per-post RATIO instead, the cheap analog available from
# existing aggregate data, directly mirroring Ma et al.'s NumAnswerPerQ
# construction.
#
# Same near/far Wald methodology as every other outcome-variation check this
# session. Pooled + the 3 archetypes whose original test rejected.
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(did)
})

PROJECT_SEED <- 20260804L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "quality_outcome")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

# Comments-per-post, log-transformed -- mirrors Ma et al.'s Log(NumAnswerPerQ)
# exactly. 0 posts -> ratio defined as 0 (no content produced that month,
# same convention as removal_rate_pretrends.R), not NA, to keep the balanced
# panel att_gt needs.
analysis$comments_per_post <- ifelse(analysis$n_posts == 0, 0, analysis$n_comments / analysis$n_posts)
analysis$log_comments_per_post <- log1p(analysis$comments_per_post)
message("comments_per_post summary:"); print(summary(analysis$comments_per_post))
message("log_comments_per_post summary:"); print(summary(analysis$log_comments_per_post))

XFORMLA <- ~ age_years + over18  # baseline spec, matching every other outcome-variation check
BITERS <- 1000L
OUTCOME <- "log_comments_per_post"

GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
archetype_subsets <- lapply(archetype_subsets, function(d) {
  d$comments_per_post <- ifelse(d$n_posts == 0, 0, d$n_comments / d$n_posts)
  d$log_comments_per_post <- log1p(d$comments_per_post)
  d
})
group_data <- c(list(pooled = analysis), archetype_subsets[intersect(names(archetype_subsets), GROUPS)])
group_data <- group_data[GROUPS]

wald_test_subset <- function(agg_dynamic, e_values, n_units) {
  idx <- which(agg_dynamic$egt %in% e_values)
  if (length(idx) < 1) return(list(p = NA_real_, n_periods = 0L))
  IF <- agg_dynamic$inf.function$dynamic.inf.func.e
  sigma_full <- crossprod(IF) / n_units^2
  beta <- agg_dynamic$att.egt[idx]
  sigma_sub <- sigma_full[idx, idx, drop = FALSE]
  tryCatch({
    W <- as.numeric(t(beta) %*% solve(sigma_sub) %*% beta)
    list(p = 1 - pchisq(W, df = length(idx)), n_periods = length(idx))
  }, error = function(e) list(p = NA_real_, n_periods = length(idx)))
}
NEAR <- -6:-2; FAR_MAX <- -7  # e=-1 excluded -- reference period, singular if included
NEAR_LO <- NEAR[1]; NEAR_HI <- max(NEAR)

run_one <- function(label, data) {
  message(sprintf("[%s / %s] att_gt (extended window)...", label, OUTCOME))
  n_units <- length(unique(data$subreddit_id))
  out <- tryCatch(did::att_gt(
    yname = OUTCOME, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = data, panel = TRUE,
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id"
  ), error = function(e) { message("  ERROR: ", conditionMessage(e)); NULL })
  if (is.null(out)) return(list(label = label, ok = FALSE))

  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  full_pretrend_p <- as.numeric(out$Wpval)
  near_test <- wald_test_subset(agg_dynamic, NEAR, n_units)
  far_e <- agg_dynamic$egt[agg_dynamic$egt <= FAR_MAX]
  far_test  <- wald_test_subset(agg_dynamic, far_e, n_units)
  list(label = label, ok = TRUE, n_units = n_units,
       att_gt = out, agg_dynamic = agg_dynamic,
       full_pretrend_wald_p = full_pretrend_p, near_test = near_test, far_test = far_test)
}

results <- list()
for (label in names(group_data)) {
  results[[label]] <- run_one(label, group_data[[label]])
  saveRDS(results[[label]], file.path(OUT_DIR, paste0("qual_", label, ".rds")))
}

scalar_or_na <- function(x) if (length(x) == 1) x else NA_real_
summary_rows <- lapply(results, function(r) {
  if (!isTRUE(r$ok)) return(data.frame(label = r$label, full_pretrend_wald_p = NA,
                                        near_wald_p = NA, far_wald_p = NA))
  data.frame(
    label = r$label,
    full_pretrend_wald_p = scalar_or_na(r$full_pretrend_wald_p),
    near_wald_p = scalar_or_na(r$near_test$p),
    far_wald_p = scalar_or_na(r$far_test$p)
  )
})
summary_table <- do.call(rbind, summary_rows)
num_cols <- sapply(summary_table, is.numeric)
summary_table[, num_cols] <- round(summary_table[, num_cols], 4)
write.csv(summary_table, file.path(OUT_DIR, "quality_outcome_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table, row.names = FALSE)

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

for (label in names(results)) {
  r <- results[[label]]
  if (!isTRUE(r$ok)) next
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
    labs(title = paste0("Quality-outcome pre-trends: ", label, " -- log(comments/post)"),
         subtitle = sprintf("Full pre-period Wald p=%s | near p=%s | far p=%s",
                             ifelse(is.na(r$full_pretrend_wald_p), "n/a", sprintf("%.4f", r$full_pretrend_wald_p)),
                             ifelse(is.na(r$near_test$p), "n/a", sprintf("%.4f", r$near_test$p)),
                             ifelse(is.na(r$far_test$p), "n/a", sprintf("%.4f", r$far_test$p))),
         x = "Months relative to AI-ban rule adoption (window extended to 2022-06)",
         y = "ATT(e)", color = NULL) +
    theme_custom()
  ggsave(file.path(fig_dir, paste0("qual_", label, ".png")), p, width = 11, height = 5, bg = "white")
}

message("\nDone. Outputs in ", OUT_DIR)
