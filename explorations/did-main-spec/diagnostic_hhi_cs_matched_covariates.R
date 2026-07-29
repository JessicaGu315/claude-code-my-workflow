# =============================================================================
# diagnostic_hhi_cs_matched_covariates.R
#
# Tests the third candidate explanation for the HHI_ct CS/Gardner divergence:
# CS (did::att_gt) has been run with xformla = NULL (no covariates) in every
# prior diagnostic, while did2s's first stage has always included 12
# demographic/economic covariates. Re-runs CS with the SAME 12 covariates
# (did::att_gt handles time-varying covariates via base-period values
# internally per its DR-DiD construction -- no manual baseline-extraction
# needed), control_group = "notyettreated" (matches did2s's implicit pool,
# per the prior comparison-group diagnostic).
#
# Reports:
#   1. Whether the CS Overall ATT sign/magnitude/significance shifts.
#   2. Whether the CS/Gardner divergence narrows, closes, or persists.
#   3. Whether the 2014-2015 / 2017-2019 negative cohort block persists,
#      attenuates, or disappears in the covariate-matched cohort breakdown.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(did2s)
  library(did)
})

set.seed(20260727)

data_path <- here::here("Data", "regdata0626_variety.csv")
cols_needed <- c(
  "uid_clean", "ym", "COUNTY_GEOID_2020", "HHI_ct", "V_ct", "n_restaurants",
  "yelp_penetration",
  "income_avg_new", "pop_total_new", "pop_white_new", "pop_black_new",
  "pop_native_new", "pop_asian_new", "pop_other_new", "pop_hisp_new",
  "pop_under15_new", "pop_15to34_new", "pop_35to65_new", "pop_over65_new"
)
raw <- fread(data_path, select = cols_needed, showProgress = FALSE, data.table = FALSE)
raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw <- raw[!(is.na(raw$V_ct) | is.na(raw$HHI_ct) | is.na(raw$n_restaurants)), ]

county_month <- raw |>
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(
    HHI_ct = first(HHI_ct), yelp_penetration_county = first(yelp_penetration),
    income_avg_new = first(income_avg_new), pop_total_new = first(pop_total_new),
    pop_white_new = first(pop_white_new), pop_black_new = first(pop_black_new),
    pop_native_new = first(pop_native_new), pop_asian_new = first(pop_asian_new),
    pop_other_new = first(pop_other_new), pop_hisp_new = first(pop_hisp_new),
    pop_under15_new = first(pop_under15_new), pop_15to34_new = first(pop_15to34_new),
    pop_35to65_new = first(pop_35to65_new), pop_over65_new = first(pop_over65_new),
    .groups = "drop"
  ) |>
  arrange(COUNTY_GEOID_2020, ym_date)

# ---- Rebuild threshold+persistence treatment (identical to prior scripts) -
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
    currently_treated = as.integer(ever_treated & period_idx >= first_treat_idx),
    first_treat_date = if (ever_treated[1]) ym_date[first_treat_idx[1]] else as.Date(NA)
  ) |>
  ungroup() |>
  mutate(
    t_num = year(ym_date) * 12 + month(ym_date),
    g_num = ifelse(ever_treated, year(first_treat_date) * 12 + month(first_treat_date), 0L)
  )

message(sprintf("Threshold = %.4f. %d counties, %d ever-treated.",
                threshold, n_distinct(county_month$COUNTY_GEOID_2020),
                n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated])))

demo_xformla <- ~ income_avg_new + pop_total_new + pop_white_new + pop_black_new +
  pop_native_new + pop_asian_new + pop_other_new + pop_hisp_new +
  pop_under15_new + pop_15to34_new + pop_35to65_new + pop_over65_new

# =============================================================================
# CS with matched covariates (xformla = demo_xformla), notyettreated
# =============================================================================
message("\n----- CS att_gt (HHI_ct), xformla = 12 demographic covariates, notyettreated -----")
out_cov <- did::att_gt(
  yname = "HHI_ct", tname = "t_num", idname = "COUNTY_GEOID_2020", gname = "g_num",
  xformla = demo_xformla,
  data = county_month, panel = TRUE, allow_unbalanced_panel = TRUE,
  control_group = "notyettreated", base_period = "universal",
  est_method = "dr", bstrap = TRUE, cband = TRUE, biters = 1000,
  clustervars = "COUNTY_GEOID_2020"
)
agg_cov <- did::aggte(out_cov, type = "group", na.rm = TRUE)
message(sprintf(
  "CS Overall ATT (HHI_ct, covariate-matched, notyettreated): %.4f (SE %.4f), 95%% CI [%.4f, %.4f]",
  agg_cov$overall.att, agg_cov$overall.se,
  agg_cov$overall.att - 1.96 * agg_cov$overall.se, agg_cov$overall.att + 1.96 * agg_cov$overall.se
))

message("\n===== COMPARISON (HHI_ct) =====")
message("CS, no covariates, notyettreated (prior run):        -0.0470 (SE 0.0253)")
message(sprintf("CS, 12 covariates,  notyettreated (this run):        %.4f (SE %.4f)",
                agg_cov$overall.att, agg_cov$overall.se))
message("Gardner binary ATT (12 covariates, always):           +0.4302 (SE 0.1467)")

# ---- Cohort-level breakdown, covariate-matched -----------------------------
cohort_att_cov <- tibble(
  group_t_num = agg_cov$egt, att = agg_cov$att.egt, se = agg_cov$se.egt
) |>
  mutate(
    t_stat = att / se, sig_5pct = abs(t_stat) > 1.96,
    group_year = group_t_num %/% 12, group_month = group_t_num %% 12,
    sign = ifelse(att > 0, "positive", "negative")
  ) |>
  arrange(group_t_num)

message(sprintf(
  "\nCovariate-matched cohort sign tally: %d negative, %d positive (all %d cohorts); %d neg / %d pos among significant.",
  sum(cohort_att_cov$sign == "negative"), sum(cohort_att_cov$sign == "positive"), nrow(cohort_att_cov),
  sum(cohort_att_cov$sign == "negative" & cohort_att_cov$sig_5pct),
  sum(cohort_att_cov$sign == "positive" & cohort_att_cov$sig_5pct)
))

message("\n----- Covariate-matched cohort-level ATT(g) breakdown, focus on 2014-2015 / 2017-2019 -----")
print(as.data.frame(
  cohort_att_cov[cohort_att_cov$group_year %in% c(2014, 2015, 2017, 2018, 2019),
                 c("group_year", "group_month", "att", "se", "t_stat", "sig_5pct")]
), row.names = FALSE)

message("\n----- Full covariate-matched cohort-level ATT(g) breakdown -----")
print(as.data.frame(cohort_att_cov[, c("group_year", "group_month", "att", "se", "t_stat", "sig_5pct")]),
      row.names = FALSE)

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(threshold = threshold, out_cov = out_cov, agg_cov = agg_cov,
             cohort_att_cov = cohort_att_cov),
        file.path(out_dir, "diagnostic_hhi_cs_matched_covariates.rds"))
message("\nSaved: ", file.path(out_dir, "diagnostic_hhi_cs_matched_covariates.rds"))
