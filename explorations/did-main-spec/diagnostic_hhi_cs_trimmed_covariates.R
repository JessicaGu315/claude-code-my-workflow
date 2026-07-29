# =============================================================================
# diagnostic_hhi_cs_trimmed_covariates.R
#
# Follow-up to diagnostic_hhi_cs_matched_covariates.R, which failed (every
# group-time ATT missing) because CS's per-(g,t) DR estimation can't support
# 12 near-collinear covariates given only 186 counties across 82 cohorts.
# This trims to income_avg_new + pop_total_new only (3 parameters incl.
# intercept) -- not an exact match to did2s's 12 covariates, but tests
# whether ANY demographic conditioning moves CS toward Gardner, and should
# be estimable even in thin cohort cells.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(did2s)
  library(did)
})

set.seed(20260727)

data_path <- here::here("Data", "regdata0626_variety.csv")
cols_needed <- c("uid_clean", "ym", "COUNTY_GEOID_2020", "HHI_ct", "V_ct",
                  "n_restaurants", "yelp_penetration", "income_avg_new", "pop_total_new")
raw <- fread(data_path, select = cols_needed, showProgress = FALSE, data.table = FALSE)
raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw <- raw[!(is.na(raw$V_ct) | is.na(raw$HHI_ct) | is.na(raw$n_restaurants)), ]

county_month <- raw |>
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020, ym_date) |>
  summarise(HHI_ct = first(HHI_ct), yelp_penetration_county = first(yelp_penetration),
            income_avg_new = first(income_avg_new), pop_total_new = first(pop_total_new),
            .groups = "drop") |>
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
  mutate(
    t_num = year(ym_date) * 12 + month(ym_date),
    g_num = ifelse(ever_treated, year(first_treat_date) * 12 + month(first_treat_date), 0L)
  )

message(sprintf("Threshold = %.4f. %d counties, %d ever-treated.",
                threshold, n_distinct(county_month$COUNTY_GEOID_2020),
                n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated])))

message("\n----- CS att_gt (HHI_ct), xformla = income_avg_new + pop_total_new, notyettreated -----")
out_trim <- did::att_gt(
  yname = "HHI_ct", tname = "t_num", idname = "COUNTY_GEOID_2020", gname = "g_num",
  xformla = ~ income_avg_new + pop_total_new,
  data = county_month, panel = TRUE, allow_unbalanced_panel = TRUE,
  control_group = "notyettreated", base_period = "universal",
  est_method = "dr", bstrap = TRUE, cband = TRUE, biters = 1000,
  clustervars = "COUNTY_GEOID_2020"
)

n_na_postperiod <- sum(is.na(out_trim$att[out_trim$t >= out_trim$group]))
n_postperiod <- sum(out_trim$t >= out_trim$group)
message(sprintf("Post-period (g,t) cells: %d total, %d NA (%.1f%%).",
                n_postperiod, n_na_postperiod, 100 * n_na_postperiod / n_postperiod))

agg_trim <- tryCatch(did::aggte(out_trim, type = "group", na.rm = TRUE), error = function(e) e)

if (inherits(agg_trim, "error")) {
  message("\naggte(type='group') FAILED: ", conditionMessage(agg_trim))
} else {
  message(sprintf(
    "\nCS Overall ATT (HHI_ct, income+pop_total, notyettreated): %.4f (SE %.4f), 95%% CI [%.4f, %.4f]",
    agg_trim$overall.att, agg_trim$overall.se,
    agg_trim$overall.att - 1.96 * agg_trim$overall.se, agg_trim$overall.att + 1.96 * agg_trim$overall.se
  ))

  message("\n===== COMPARISON (HHI_ct) =====")
  message("CS, no covariates,        notyettreated: -0.0470 (SE 0.0253)")
  message(sprintf("CS, income+pop_total,     notyettreated: %.4f (SE %.4f)", agg_trim$overall.att, agg_trim$overall.se))
  message("CS, 12 covariates,        notyettreated: FAILED (all NA)")
  message("Gardner binary ATT (12 covariates, always): +0.4302 (SE 0.1467)")

  cohort_att_trim <- tibble(
    group_t_num = agg_trim$egt, att = agg_trim$att.egt, se = agg_trim$se.egt
  ) |>
    mutate(
      t_stat = att / se, sig_5pct = abs(t_stat) > 1.96,
      group_year = group_t_num %/% 12, group_month = group_t_num %% 12,
      sign = ifelse(att > 0, "positive", "negative"),
      n_na = is.na(att)
    ) |>
    arrange(group_t_num)

  message(sprintf(
    "\nCohorts in breakdown: %d. NA cohorts: %d. Sign tally (non-NA): %d negative, %d positive.",
    nrow(cohort_att_trim), sum(cohort_att_trim$n_na),
    sum(cohort_att_trim$sign == "negative", na.rm = TRUE), sum(cohort_att_trim$sign == "positive", na.rm = TRUE)
  ))

  message("\n----- Trimmed-covariate cohort breakdown, 2014-2015 / 2017-2019 focus -----")
  print(as.data.frame(
    cohort_att_trim[cohort_att_trim$group_year %in% c(2014, 2015, 2017, 2018, 2019),
                    c("group_year", "group_month", "att", "se", "t_stat", "sig_5pct")]
  ), row.names = FALSE)

  message("\n----- Full trimmed-covariate cohort breakdown -----")
  print(as.data.frame(cohort_att_trim[, c("group_year", "group_month", "att", "se", "t_stat", "sig_5pct")]),
        row.names = FALSE)
}

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(threshold = threshold, out_trim = out_trim, agg_trim = agg_trim),
        file.path(out_dir, "diagnostic_hhi_cs_trimmed_covariates.rds"))
message("\nSaved: ", file.path(out_dir, "diagnostic_hhi_cs_trimmed_covariates.rds"))
