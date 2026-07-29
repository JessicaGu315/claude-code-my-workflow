# =============================================================================
# diagnostic_hhi_cohort_heterogeneity.R
#
# Tests the remaining live hypothesis for the HHI_ct CS/Gardner divergence:
# does the CS group-time ATT(g,t) breakdown show systematic (not noise)
# sign heterogeneity across treatment cohorts, and does it correlate with
# each cohort's own baseline/post-treatment penetration level (consistent
# with different cohorts sitting at different points on the theorized
# U-shape)? Reports only -- no respecification.
#
# Reuses the already-computed CS (notyettreated) att_gt object from
# diagnostic_hhi_comparison_group_check.rds (no re-estimation / bootstrap
# needed) and rebuilds county_month (cheap, no estimation) to compute each
# cohort's own post-treatment penetration level.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(did)
})

res <- readRDS(here::here("explorations", "did-main-spec", "diagnostic_hhi_comparison_group_check.rds"))
agg <- res$cs_notyettreated$agg   # aggte(type = "group") -- already CS-weighted per-cohort ATT

cohort_att <- tibble(
  group_t_num = agg$egt,
  att         = agg$att.egt,
  se          = agg$se.egt
) |>
  mutate(
    t_stat = att / se,
    sig_5pct = abs(t_stat) > 1.96,
    group_year  = group_t_num %/% 12,
    group_month = group_t_num %% 12,
    sign = ifelse(att > 0, "positive", "negative")
  ) |>
  arrange(group_t_num)

message(sprintf("Number of treatment cohorts (groups) in the CS breakdown: %d", nrow(cohort_att)))
message(sprintf(
  "Sign tally: %d negative, %d positive (all cohorts); %d negative, %d positive among the %d significant at 5%%.",
  sum(cohort_att$sign == "negative"), sum(cohort_att$sign == "positive"),
  sum(cohort_att$sign == "negative" & cohort_att$sig_5pct),
  sum(cohort_att$sign == "positive" & cohort_att$sig_5pct),
  sum(cohort_att$sig_5pct)
))

message("\n----- Full cohort-level ATT(g) breakdown (chronological) -----")
print(as.data.frame(cohort_att[, c("group_year", "group_month", "att", "se", "t_stat", "sig_5pct")]),
      row.names = FALSE)

# ---- Simple trend check: does cohort ATT vary systematically with
# calendar treatment timing? (linear + quadratic in group_t_num) -----------
trend_fit <- lm(att ~ poly(group_t_num, 2), data = cohort_att)
message("\n----- ATT(g) ~ poly(treatment-cohort calendar time, 2) -----")
print(summary(trend_fit))

# =============================================================================
# Cohort-level baseline/post-treatment penetration (rebuild county_month,
# no estimation needed -- fast)
# =============================================================================
data_path <- here::here("Data", "regdata0626_variety.csv")
cols_needed <- c("uid_clean", "ym", "COUNTY_GEOID_2020", "HHI_ct", "V_ct",
                  "n_restaurants", "yelp_penetration")
raw <- fread(data_path, select = cols_needed, showProgress = FALSE, data.table = FALSE)
raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw <- raw[!(is.na(raw$V_ct) | is.na(raw$HHI_ct) | is.na(raw$n_restaurants)), ]

county_month <- raw |>
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(yelp_penetration_county = first(yelp_penetration), .groups = "drop") |>
  arrange(COUNTY_GEOID_2020, ym_date)

county_means <- county_month |>
  group_by(COUNTY_GEOID_2020) |>
  summarise(mean_penetration = mean(yelp_penetration_county, na.rm = TRUE), .groups = "drop")
threshold <- median(county_means$mean_penetration, na.rm = TRUE)

find_first_treat_idx <- function(penetration_vec, thr) {
  n <- length(penetration_vec)
  above <- penetration_vec > thr
  for (t in seq_len(n)) {
    if (above[t] && mean(above[t:n]) >= 0.5) return(t)
  }
  NA_integer_
}

county_month <- county_month |>
  group_by(COUNTY_GEOID_2020) |>
  mutate(
    period_idx      = row_number(),
    first_treat_idx = find_first_treat_idx(yelp_penetration_county, threshold),
    ever_treated    = !is.na(first_treat_idx),
    first_treat_date = if (ever_treated[1]) ym_date[first_treat_idx[1]] else as.Date(NA)
  ) |>
  ungroup() |>
  mutate(g_num = ifelse(ever_treated, year(first_treat_date) * 12 + month(first_treat_date), 0L))

# Each cohort's post-treatment penetration: for each ever-treated county,
# mean penetration over its OWN post-treatment observed rows; then averaged
# across counties within the same cohort (g_num).
county_post_treat_penetration <- county_month |>
  filter(ever_treated, period_idx >= first_treat_idx) |>
  group_by(COUNTY_GEOID_2020, g_num) |>
  summarise(mean_post_penetration = mean(yelp_penetration_county, na.rm = TRUE), .groups = "drop")

cohort_penetration <- county_post_treat_penetration |>
  group_by(g_num) |>
  summarise(
    n_counties = n(),
    cohort_mean_post_penetration = mean(mean_post_penetration, na.rm = TRUE),
    .groups = "drop"
  )

message(sprintf("\nGlobal threshold used for treatment definition: %.4f", threshold))

# ---- Merge and correlate -----------------------------------------------
merged <- cohort_att |>
  inner_join(cohort_penetration, by = c("group_t_num" = "g_num"))

message(sprintf(
  "\nCohorts matched between CS breakdown and penetration data: %d of %d.",
  nrow(merged), nrow(cohort_att)
))

message("\n----- Merged: cohort ATT vs cohort post-treatment penetration -----")
print(as.data.frame(merged[, c("group_year", "group_month", "att", "se", "n_counties",
                                "cohort_mean_post_penetration")]), row.names = FALSE)

cor_test <- cor.test(merged$att, merged$cohort_mean_post_penetration, method = "pearson")
message(sprintf(
  "\nPearson correlation (cohort ATT, cohort mean post-treatment penetration): r = %.4f, p = %.4f, N = %d",
  cor_test$estimate, cor_test$p.value, nrow(merged)
))

# ---- Two-group comparison: negative-ATT cohorts vs positive-ATT cohorts --
neg <- merged |> filter(att < 0)
pos <- merged |> filter(att > 0)
message(sprintf(
  "\nNegative-ATT cohorts (n=%d): mean post-treatment penetration = %.4f (sd %.4f)",
  nrow(neg), mean(neg$cohort_mean_post_penetration), sd(neg$cohort_mean_post_penetration)
))
message(sprintf(
  "Positive-ATT cohorts (n=%d): mean post-treatment penetration = %.4f (sd %.4f)",
  nrow(pos), mean(pos$cohort_mean_post_penetration), sd(pos$cohort_mean_post_penetration)
))
t_test <- t.test(pos$cohort_mean_post_penetration, neg$cohort_mean_post_penetration)
message(sprintf(
  "Difference (positive-ATT minus negative-ATT cohorts) = %.4f, t = %.3f, p = %.4f",
  mean(pos$cohort_mean_post_penetration) - mean(neg$cohort_mean_post_penetration),
  t_test$statistic, t_test$p.value
))

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(cohort_att = cohort_att, trend_fit = trend_fit, merged = merged,
             cor_test = cor_test, t_test = t_test, threshold = threshold),
        file.path(out_dir, "diagnostic_hhi_cohort_heterogeneity.rds"))
message("\nSaved: ", file.path(out_dir, "diagnostic_hhi_cohort_heterogeneity.rds"))
