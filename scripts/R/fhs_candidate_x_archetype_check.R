# =============================================================================
# fhs_candidate_x_archetype_check.R — Same diagnostic as
# fhs_candidate_x_relevance_check.R's unit-level pre-period correlation
# (unique_active_users vs. post_removal_rate, own pre-ban months, treated
# units only), split by Prinster et al. archetype instead of pooled.
#
# Question (user, 2026-08-06): does any single archetype show a clean,
# CONSISTENT-SIGN correlation (>70% one direction), as opposed to the pooled
# result's near-symmetric spread around zero (median r=-0.113, 62.5%
# negative)? If so, that archetype is a candidate scope restriction for the
# FHS auxiliary-covariate design (apply within-archetype only, not pooled).
# If not, this closes out the removal-rate candidate entirely -- no further
# slicing (topic cuts, window changes) per explicit instruction.
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(ggplot2)
})

PROJECT_SEED <- 20260806L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "fhs_candidate_x_relevance")
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"
message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

analysis$post_removal_rate <- ifelse(analysis$n_posts == 0, 0, analysis$n_posts_removed / analysis$n_posts)
analysis$comment_removal_rate <- ifelse(analysis$n_comments == 0, 0, analysis$n_comments_removed / analysis$n_comments)
analysis$e <- analysis$t - analysis$g

unit_corr <- analysis %>%
  filter(group == "treated", e < 0) %>%
  group_by(subreddit_id, dominant_archetype) %>%
  filter(n() >= 6, sd(unique_active_users) > 0, sd(post_removal_rate) > 0) %>%
  summarise(pre_n_months = n(),
            corr_users_removalrate = cor(unique_active_users, post_removal_rate),
            .groups = "drop")

write.csv(unit_corr, file.path(OUT_DIR, "unit_level_pretrend_correlation_by_archetype.csv"), row.names = FALSE)

archetype_summary <- unit_corr %>%
  group_by(dominant_archetype) %>%
  summarise(n_units = n(),
            median_r = median(corr_users_removalrate),
            q25 = quantile(corr_users_removalrate, 0.25),
            q75 = quantile(corr_users_removalrate, 0.75),
            pct_negative = 100 * mean(corr_users_removalrate < 0),
            pct_positive = 100 * mean(corr_users_removalrate > 0),
            majority_share = pmax(pct_negative, pct_positive),
            majority_sign = ifelse(pct_negative >= pct_positive, "negative", "positive"),
            consistent_70 = majority_share > 70,
            .groups = "drop") %>%
  arrange(desc(majority_share))

write.csv(archetype_summary, file.path(OUT_DIR, "archetype_summary.csv"), row.names = FALSE)
message("\nUnit-level pre-period correlation (engagement vs. post_removal_rate), by archetype:")
print(archetype_summary, row.names = FALSE)

any_consistent <- any(archetype_summary$consistent_70, na.rm = TRUE)
message("\n>70% same-sign in any archetype? ", any_consistent)

# Visual backup -- faceted distribution, same style as the pooled histogram
palette_categorical <- c("#2a78d6", "#eb6834", "#1baf7a")
ink_primary <- "#0b0b0b"; ink_secondary <- "#52514e"; gridline <- "#e1e0d9"
theme_custom <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(plot.title = element_text(face = "bold", color = ink_primary),
          plot.subtitle = element_text(color = ink_secondary),
          axis.text = element_text(color = ink_secondary),
          panel.grid = element_line(color = gridline), legend.position = "none")
}

median_labels <- archetype_summary %>%
  mutate(label = sprintf("n=%d | med=%.3f | %.0f%% %s", n_units, median_r, majority_share, majority_sign))

p_archetype <- ggplot(unit_corr, aes(x = corr_users_removalrate)) +
  geom_histogram(bins = 25, fill = palette_categorical[1], alpha = 0.75, color = "white") +
  geom_vline(xintercept = 0, color = ink_secondary, linewidth = 0.5, linetype = "dashed") +
  geom_vline(data = archetype_summary, aes(xintercept = median_r), color = palette_categorical[2], linewidth = 0.7) +
  geom_text(data = median_labels, aes(x = -Inf, y = Inf, label = label),
            hjust = -0.02, vjust = 1.5, size = 3, color = ink_primary, inherit.aes = FALSE) +
  facet_wrap(~dominant_archetype, ncol = 3, scales = "free_y") +
  labs(title = "Unit-level pre-period correlation (engagement, removal rate), by archetype",
       subtitle = "Treated units only, own pre-ban months (>=6) -- orange line = archetype median",
       x = "Pearson r (unique_active_users, post_removal_rate) within unit's pre-period", y = "Count") +
  theme_custom()
ggsave(file.path(fig_dir, "unit_level_correlation_by_archetype.png"), p_archetype, width = 12, height = 7, bg = "white")

message("\nDone. Outputs in ", OUT_DIR)
