# =============================================================================
# diagnostic_hhi_comparison_group_check.R
#
# HHI_ct only (V_ct set aside per user, 2026-07-28, given the selection-into-
# treatment finding). Checks whether the CS/Gardner divergence found in
# diagnostics_pretrends_cs.R and rebuild_treatment_threshold_persistence.R is
# attributable to mismatched comparison-group composition.
#
# Facts confirmed before running:
#   - did::att_gt()'s LITERAL package default is control_group="nevertreated"
#     (first element of c("nevertreated","notyettreated") -- confirmed via
#     args(did::att_gt) in this session).
#   - Both prior diagnostic scripts explicitly overrode this to
#     control_group="notyettreated" per did-conventions.md's project
#     convention -- i.e., NOT the raw package default.
#   - did2s has NO control_group switch (did-conventions.md): its first
#     stage always pools never-treated (all periods) + not-yet-treated
#     (pre-treatment periods of eventually-treated units) -- structurally
#     the notyettreated-style pool, not nevertreated-only. There is nothing
#     to "align" on the did2s side; only CS's setting can be varied.
#
# This script re-runs CS under BOTH control_group settings for HHI_ct
# (rebuilt threshold+persistence treatment), plus reconfirms the Gardner
# binary ATT, to show empirically whether the ALREADY-mechanically-matched
# comparison group (notyettreated) narrows the divergence relative to the
# package's raw default (nevertreated).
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

# ---- Rebuild threshold+persistence treatment (same as prior diagnostics) --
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

message(sprintf("Threshold = %.4f. %d counties, %d ever-treated, currently_treated=1: %d obs.",
                threshold, n_distinct(county_month$COUNTY_GEOID_2020),
                n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated]),
                sum(county_month$currently_treated)))

first_stage_formula <- ~ income_avg_new + pop_total_new + pop_white_new + pop_black_new +
  pop_native_new + pop_asian_new + pop_other_new + pop_hisp_new +
  pop_under15_new + pop_15to34_new + pop_35to65_new + pop_over65_new |
  COUNTY_GEOID_2020 + t_num

run_cs <- function(cg) {
  message("\n----- CS att_gt (HHI_ct), control_group = '", cg, "' -----")
  out <- did::att_gt(
    yname = "HHI_ct", tname = "t_num", idname = "COUNTY_GEOID_2020", gname = "g_num",
    data = county_month, panel = TRUE, allow_unbalanced_panel = TRUE,
    control_group = cg, base_period = "universal",
    est_method = "dr", bstrap = TRUE, cband = TRUE, biters = 1000,
    clustervars = "COUNTY_GEOID_2020"
  )
  agg <- did::aggte(out, type = "group", na.rm = TRUE)
  message(sprintf(
    "CS Overall ATT (HHI_ct, %s): %.4f (SE %.4f), 95%% CI [%.4f, %.4f]",
    cg, agg$overall.att, agg$overall.se,
    agg$overall.att - 1.96 * agg$overall.se, agg$overall.att + 1.96 * agg$overall.se
  ))
  list(att_gt = out, agg = agg)
}

cs_nevertreated  <- run_cs("nevertreated")
cs_notyettreated <- run_cs("notyettreated")

# ---- Reconfirm Gardner binary ATT (no control-group switch available) -----
message("\n----- Gardner binary ATT (HHI_ct) -- no control_group switch exists in did2s -----")
fit_gardner <- did2s::did2s(
  data = county_month, yname = "HHI_ct", first_stage = first_stage_formula,
  second_stage = ~ currently_treated,
  treatment = "currently_treated", cluster_var = "COUNTY_GEOID_2020"
)
co <- summary(fit_gardner)$coeftable
message(sprintf(
  "Gardner binary ATT (HHI_ct): %.4f (SE %.4f), p = %.4f",
  co["currently_treated", "Estimate"], co["currently_treated", "Std. Error"],
  co["currently_treated", "Pr(>|t|)"]
))

message("\n===== SUMMARY (HHI_ct) =====")
message(sprintf("CS (nevertreated):  %.4f (SE %.4f)", cs_nevertreated$agg$overall.att, cs_nevertreated$agg$overall.se))
message(sprintf("CS (notyettreated): %.4f (SE %.4f)  <- mechanically matches did2s's implicit pool", cs_notyettreated$agg$overall.att, cs_notyettreated$agg$overall.se))
message(sprintf("Gardner (binary):   %.4f (SE %.4f)", co["currently_treated", "Estimate"], co["currently_treated", "Std. Error"]))

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(
  list(threshold = threshold, cs_nevertreated = cs_nevertreated,
       cs_notyettreated = cs_notyettreated, gardner_binary = fit_gardner),
  file.path(out_dir, "diagnostic_hhi_comparison_group_check.rds")
)
message("\nSaved: ", file.path(out_dir, "diagnostic_hhi_comparison_group_check.rds"))
