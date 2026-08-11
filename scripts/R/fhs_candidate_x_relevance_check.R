# =============================================================================
# fhs_candidate_x_relevance_check.R — Does post/comment removal RATE qualify
# as the auxiliary covariate x_it in Freyaldenhoven-Hansen-Shapiro (2019)'s
# pre-event-trends 2SLS correction?
#
# FHS require (see quality_reports/... and freyaldenhoven-et-al-2019-...
# _text.md, Q1): x_it must (a) be a genuine panel covariate (unit x time),
# (b) track the SAME single latent confound (R=1, validated case) driving
# the outcome's own pre-trend -- not just "some correlated bad signal" --
# and (c) show a STRONG, statistically detectable pre-trend itself
# (Assumption 2(ii), the binding relevance condition; their own minimum-wage
# application shows what happens when this fails -- an uninformative
# (-inf, inf) AR-CI).
#
# This script checks candidate x = post_removal_rate / comment_removal_rate
# against (b) and (c), in that priority order per user instruction
# (2026-08-06): relevance (c) gates everything -- no point refining the
# same-confound story in (b) if there's no detectable pre-trend at all.
#
# Reuses TWO existing runs rather than re-fitting att_gt:
#   - scripts/R/extended_pretrends_check.R  -> engagement (y) dynamic ATT(e),
#     extended window (2022-06..2025-02), pooled group
#   - scripts/R/removal_rate_pretrends.R    -> removal rate (candidate x)
#     dynamic ATT(e), SAME extended window, SAME pooled group
# Both already share the identical g/t encoding (egt range -32..26), so the
# ATT(e) paths are directly comparable without re-estimating anything.
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(ggplot2)
})

PROJECT_SEED <- 20260806L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "fhs_candidate_x_relevance")
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

palette_categorical <- c("#2a78d6", "#eb6834", "#1baf7a")
ink_primary <- "#0b0b0b"; ink_secondary <- "#52514e"; ink_muted <- "#898781"; gridline <- "#e1e0d9"
theme_custom <- function(base_size = 13) {
  theme_minimal(base_size = base_size) +
    theme(plot.title = element_text(face = "bold", color = ink_primary),
          plot.subtitle = element_text(color = ink_secondary),
          axis.text = element_text(color = ink_secondary),
          panel.grid = element_line(color = gridline), legend.position = "bottom")
}

# ---- Part A: aggregate ATT(e) shape comparison (pre-period only) ----------
message("=== Part A: aggregate pre-period ATT(e) shape comparison ===")

eng_users <- readRDS(here("scripts", "R", "_outputs", "extended_pretrends", "extended_pooled__unique_active_users.rds"))
eng_posts <- readRDS(here("scripts", "R", "_outputs", "extended_pretrends", "extended_pooled__n_posts.rds"))
rr_post   <- readRDS(here("scripts", "R", "_outputs", "removal_rate", "rr_pooled__post_removal_rate.rds"))
rr_comment <- readRDS(here("scripts", "R", "_outputs", "removal_rate", "rr_pooled__comment_removal_rate.rds"))

extract_pre <- function(r, series_label) {
  d <- data.frame(e = r$agg_dynamic$egt, att = r$agg_dynamic$att.egt, se = r$agg_dynamic$se.egt)
  d <- d[d$e < 0, ]
  d$series <- series_label
  d$z <- (d$att - mean(d$att)) / sd(d$att)   # shape-only comparison, scale-free
  d
}

shape_data <- bind_rows(
  extract_pre(eng_users, "unique_active_users (y)"),
  extract_pre(eng_posts, "n_posts (y)"),
  extract_pre(rr_post, "post_removal_rate (candidate x)"),
  extract_pre(rr_comment, "comment_removal_rate (candidate x)")
)

p_shape <- ggplot(shape_data, aes(x = e, y = z, color = series)) +
  geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
  geom_line(linewidth = 0.6) +
  geom_point(size = 1.4) +
  scale_color_manual(values = c(
    "unique_active_users (y)" = palette_categorical[1],
    "n_posts (y)" = "#7fb2ea",
    "post_removal_rate (candidate x)" = palette_categorical[2],
    "comment_removal_rate (candidate x)" = "#f2a677"
  )) +
  labs(title = "Pre-period ATT(e) shape: engagement (y) vs. removal-rate candidates (x)",
       subtitle = "Each series z-scored over its own pre-period (shape comparison, not levels) -- pooled group, extended window",
       x = "Months relative to AI-ban rule adoption (e < 0)", y = "z-scored ATT(e)", color = NULL) +
  theme_custom()
ggsave(file.path(fig_dir, "shape_comparison_pooled.png"), p_shape, width = 11, height = 5.5, bg = "white")

# Correlation of ATT(e) paths over the common pre-period grid (raw, not z-scored -- sign matters)
common_e <- Reduce(intersect, list(eng_users$agg_dynamic$egt[eng_users$agg_dynamic$egt < 0],
                                    rr_post$agg_dynamic$egt[rr_post$agg_dynamic$egt < 0]))
get_att_at <- function(r, e_vals) r$agg_dynamic$att.egt[match(e_vals, r$agg_dynamic$egt)]

corr_table <- data.frame(
  x_candidate = c("post_removal_rate", "post_removal_rate", "comment_removal_rate", "comment_removal_rate"),
  y_outcome = c("unique_active_users", "n_posts", "unique_active_users", "n_posts"),
  n_common_e = length(common_e),
  pearson_r = c(
    cor(get_att_at(rr_post, common_e), get_att_at(eng_users, common_e)),
    cor(get_att_at(rr_post, common_e), get_att_at(eng_posts, common_e)),
    cor(get_att_at(rr_comment, common_e), get_att_at(eng_users, common_e)),
    cor(get_att_at(rr_comment, common_e), get_att_at(eng_posts, common_e))
  )
)
write.csv(corr_table, file.path(OUT_DIR, "aggregate_path_correlation.csv"), row.names = FALSE)
message("Aggregate ATT(e) path correlations (candidate x vs. engagement y, pre-period):")
print(corr_table, row.names = FALSE)

# Relevance test summary (already computed by removal_rate_pretrends.R / extended_pretrends_check.R --
# reproduced here side-by-side for the go/no-go read)
relevance_summary <- data.frame(
  series = c("unique_active_users (y)", "n_posts (y)", "post_removal_rate (x)", "comment_removal_rate (x)"),
  near_wald_p = c(eng_users$near_test$p, eng_posts$near_test$p, rr_post$near_test$p, rr_comment$near_test$p),
  far_wald_p = c(eng_users$far_test$p, eng_posts$far_test$p, rr_post$far_test$p, rr_comment$far_test$p)
)
write.csv(relevance_summary, file.path(OUT_DIR, "relevance_wald_summary.csv"), row.names = FALSE)
message("\nRelevance (pre-trend) Wald tests -- near [e in -6..-2] and far [e <= -7] windows:")
print(relevance_summary, row.names = FALSE)

# ---- Part B: individual-unit eyeball comparison ----------------------------
message("\n=== Part B: individual treated-unit raw trajectories ===")

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"
message("Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") for raw unit-level series...")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

analysis$post_removal_rate <- ifelse(analysis$n_posts == 0, 0, analysis$n_posts_removed / analysis$n_posts)
analysis$comment_removal_rate <- ifelse(analysis$n_comments == 0, 0, analysis$n_comments_removed / analysis$n_comments)
analysis$e <- analysis$t - analysis$g

# Sample treated units with a ban roughly mid-window, so each has a
# reasonable amount of both pre- and post-period data to eyeball.
treated_ids <- analysis %>%
  filter(group == "treated", g >= 15, g <= 25) %>%
  distinct(subreddit_id, subreddit_lower, g)
n_sample <- min(8L, nrow(treated_ids))
sample_ids <- treated_ids[sample(nrow(treated_ids), n_sample), ]
message("Sampled ", n_sample, " treated subreddits (g in [15,25]) for eyeball comparison: ",
        paste(sample_ids$subreddit_lower, collapse = ", "))

eyeball_data <- analysis %>%
  filter(subreddit_id %in% sample_ids$subreddit_id, e >= -18, e <= 12) %>%
  select(subreddit_lower, e, unique_active_users, post_removal_rate) %>%
  tidyr::pivot_longer(cols = c(unique_active_users, post_removal_rate),
                       names_to = "metric", values_to = "value") %>%
  group_by(subreddit_lower, metric) %>%
  mutate(z = (value - mean(value)) / sd(value)) %>%   # per-subreddit, per-metric z-score for shared-axis eyeballing
  ungroup()

p_eyeball <- ggplot(eyeball_data, aes(x = e, y = z, color = metric)) +
  geom_vline(xintercept = -0.5, color = gridline, linewidth = 0.4, linetype = "dashed") +
  geom_hline(yintercept = 0, color = ink_muted, linewidth = 0.3) +
  geom_line(linewidth = 0.6) +
  geom_point(size = 1.2) +
  facet_wrap(~subreddit_lower, ncol = 4, scales = "free_y") +
  scale_color_manual(values = c("unique_active_users" = palette_categorical[1],
                                 "post_removal_rate" = palette_categorical[2]),
                      labels = c("unique_active_users" = "engagement (y)",
                                 "post_removal_rate" = "removal rate (candidate x)")) +
  labs(title = "Individual treated subreddits: engagement vs. removal-rate, event time",
       subtitle = "z-scored per subreddit/metric for shared axis -- dashed line = ban month (e=0)",
       x = "Months relative to ban", y = "z-score", color = NULL) +
  theme_custom(base_size = 10)
ggsave(file.path(fig_dir, "eyeball_sample_treated_units.png"), p_eyeball, width = 13, height = 7, bg = "white")

# Unit-level pre-period correlation (raw values, own pre-period only) --
# a complementary, non-aggregated relevance/co-movement check across ALL
# treated units, not just the 8 plotted.
unit_corr <- analysis %>%
  filter(group == "treated", e < 0) %>%
  group_by(subreddit_id) %>%
  filter(n() >= 6, sd(unique_active_users) > 0, sd(post_removal_rate) > 0) %>%
  summarise(pre_n_months = n(),
            corr_users_removalrate = cor(unique_active_users, post_removal_rate),
            .groups = "drop")

write.csv(unit_corr, file.path(OUT_DIR, "unit_level_pretrend_correlation.csv"), row.names = FALSE)
message("\nUnit-level pre-period correlation (engagement vs. removal rate), n=", nrow(unit_corr), " treated units with >=6 pre-months:")
message(sprintf("  median r = %.3f | IQR = [%.3f, %.3f] | %% positive = %.1f%% | %% negative = %.1f%%",
                 median(unit_corr$corr_users_removalrate),
                 quantile(unit_corr$corr_users_removalrate, 0.25), quantile(unit_corr$corr_users_removalrate, 0.75),
                 100 * mean(unit_corr$corr_users_removalrate > 0), 100 * mean(unit_corr$corr_users_removalrate < 0)))

p_unit_corr <- ggplot(unit_corr, aes(x = corr_users_removalrate)) +
  geom_histogram(bins = 30, fill = palette_categorical[1], alpha = 0.75, color = "white") +
  geom_vline(xintercept = 0, color = ink_secondary, linewidth = 0.5, linetype = "dashed") +
  geom_vline(xintercept = median(unit_corr$corr_users_removalrate), color = palette_categorical[2], linewidth = 0.7) +
  labs(title = "Distribution of unit-level pre-period correlations: engagement vs. post_removal_rate",
       subtitle = sprintf("n=%d treated units, own pre-ban months only (>=6 months) | median = %.3f (orange line)",
                           nrow(unit_corr), median(unit_corr$corr_users_removalrate)),
       x = "Pearson r (unique_active_users, post_removal_rate) within unit's pre-period", y = "Count") +
  theme_custom()
ggsave(file.path(fig_dir, "unit_level_correlation_distribution.png"), p_unit_corr, width = 9, height = 5, bg = "white")

message("\nDone. Outputs in ", OUT_DIR)
