# =============================================================================
# rebuild_treatment_threshold_persistence.R
#
# Rebuilds `currently_treated` using the threshold + persistence principle
# from Bao, Fang & Osborne (SSRN 4804928), Section 5.2 "Discretizing
# Treatment", ADAPTED per user instruction (2026-07-28):
#   - Their construction: market-TYPE-specific threshold (median of
#     within-market-type market-level mean penetration), first period after
#     which penetration stays above threshold in >=50% of subsequent periods.
#   - Our adaptation: SINGLE global threshold (median of within-county mean
#     penetration across all 186 counties, no market-type stratification --
#     we have no market-type split in the variety/HHI design). Persistence
#     rule (>=50% of subsequent observed periods) kept identical.
#   - If adopted, cite as: discretization logic (threshold + persistence)
#     adapted from Bao, Fang & Osborne; market-type stratification NOT used.
#
# Then re-runs, on this rebuilt currently_treated:
#   A. Pre-trends event study (V_ct, HHI_ct) -- does the V_ct pre-trend
#      attenuate?
#   B. CS cross-check vs Gardner binary ATT -- treated as a SEPARATE
#      question, not assumed resolved by fixing pre-trends.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(did2s)
  library(did)
  library(ggplot2)
})

set.seed(20260727)

# ---- Rebuild county_month (same construction as v2) ------------------------
data_path <- here::here("Data", "regdata0626_variety.csv")
cols_needed <- c(
  "uid_clean", "ym", "COUNTY_GEOID_2020", "COUNTY_NAME_2020",
  "CBSA2020", "CBSANAME_2020",
  "V_ct", "HHI_ct", "n_restaurants", "yelp_penetration",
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
    V_ct = first(V_ct), HHI_ct = first(HHI_ct),
    yelp_penetration_county = first(yelp_penetration),
    income_avg_new = first(income_avg_new), pop_total_new = first(pop_total_new),
    pop_white_new = first(pop_white_new), pop_black_new = first(pop_black_new),
    pop_native_new = first(pop_native_new), pop_asian_new = first(pop_asian_new),
    pop_other_new = first(pop_other_new), pop_hisp_new = first(pop_hisp_new),
    pop_under15_new = first(pop_under15_new), pop_15to34_new = first(pop_15to34_new),
    pop_35to65_new = first(pop_35to65_new), pop_over65_new = first(pop_over65_new),
    .groups = "drop"
  ) |>
  arrange(COUNTY_GEOID_2020, ym_date)

# ---- Step 1: single global threshold (median of within-county means) ------
county_means <- county_month |>
  group_by(COUNTY_GEOID_2020) |>
  summarise(mean_penetration = mean(yelp_penetration_county, na.rm = TRUE), .groups = "drop")
threshold <- median(county_means$mean_penetration, na.rm = TRUE)
message(sprintf(
  "Global threshold (median of %d within-county mean penetration levels): %.4f",
  nrow(county_means), threshold
))

# ---- Step 2: first sustained crossing, per county, over its OWN observed
# period sequence (unbalanced panel -- "subsequent periods" = subsequent
# OBSERVED rows for that county, not calendar months) ------------------------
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
    period_idx = row_number(),
    first_treat_idx = find_first_treat_idx(yelp_penetration_county, threshold),
    ever_treated = !is.na(first_treat_idx),
    currently_treated = as.integer(ever_treated & period_idx >= first_treat_idx),
    # first_treat_date for rel_time construction: the ym_date at first_treat_idx
    first_treat_date = if (ever_treated[1]) ym_date[first_treat_idx[1]] else as.Date(NA)
  ) |>
  ungroup() |>
  mutate(
    t_num    = year(ym_date) * 12 + month(ym_date),
    g_num    = ifelse(ever_treated, year(first_treat_date) * 12 + month(first_treat_date), 0L),
    rel_time = ifelse(ever_treated, t_num - g_num, NA_integer_),
    rel_time_binned = case_when(
      is.na(rel_time)  ~ NA_integer_,
      rel_time < -24L  ~ -24L,
      rel_time > 24L   ~ 24L,
      TRUE             ~ as.integer(rel_time)
    )
  )

n_counties     <- n_distinct(county_month$COUNTY_GEOID_2020)
n_ever_treated <- n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated])
message(sprintf(
  "Rebuilt county_month: %d rows, %d counties, %d ever-treated (was 166 under the naive '>0 ever' rule). currently_treated=1: %d obs, =0: %d obs.",
  nrow(county_month), n_counties, n_ever_treated,
  sum(county_month$currently_treated == 1L), sum(county_month$currently_treated == 0L)
))

first_stage_formula <- ~ income_avg_new + pop_total_new + pop_white_new + pop_black_new +
  pop_native_new + pop_asian_new + pop_other_new + pop_hisp_new +
  pop_under15_new + pop_15to34_new + pop_35to65_new + pop_over65_new |
  COUNTY_GEOID_2020 + t_num

# =============================================================================
# A. Pre-trends event study, rebuilt currently_treated
# =============================================================================
run_event_study <- function(outcome) {
  message("\n----- [rebuilt treatment] Pre-trends event study: ", outcome, " -----")
  fit <- did2s::did2s(
    data = county_month, yname = outcome, first_stage = first_stage_formula,
    second_stage = ~ i(rel_time_binned, ref = -1),
    treatment = "currently_treated", cluster_var = "COUNTY_GEOID_2020"
  )
  co <- as.data.frame(summary(fit)$coeftable)
  co$rel_time <- as.integer(gsub("rel_time_binned::", "", rownames(co)))
  co <- co[order(co$rel_time), c("rel_time", "Estimate", "Std. Error", "t value", "Pr(>|t|)")]
  names(co) <- c("rel_time", "estimate", "se", "t", "p")
  rownames(co) <- NULL
  pre  <- co[co$rel_time < 0, ]
  post <- co[co$rel_time >= 0, ]
  n_pre_sig <- sum(pre$p < 0.05, na.rm = TRUE)
  message(sprintf(
    "Pre-period (%d coefficients, excl. ref=-1): %d significant at 5%%. Mean |pre-coef| = %.4f, mean |post-coef| = %.4f.",
    nrow(pre), n_pre_sig, mean(abs(pre$estimate), na.rm = TRUE), mean(abs(post$estimate), na.rm = TRUE)
  ))
  print(pre)
  list(fit = fit, coef_table = co, n_pre_sig = n_pre_sig)
}

es_V   <- run_event_study("V_ct")
es_HHI <- run_event_study("HHI_ct")

plot_event_study <- function(coef_table, outcome_label, fname) {
  df <- coef_table
  df$ci_lo <- df$estimate - 1.96 * df$se
  df$ci_hi <- df$estimate + 1.96 * df$se
  p <- ggplot(df, aes(x = rel_time, y = estimate)) +
    geom_hline(yintercept = 0, linetype = "dashed", color = "grey50") +
    geom_vline(xintercept = -0.5, linetype = "dotted", color = "grey50") +
    geom_errorbar(aes(ymin = ci_lo, ymax = ci_hi), width = 0.3, color = "#2a78d6") +
    geom_point(color = "#2a78d6", size = 1.8) +
    labs(
      title = paste0("Event study (rebuilt threshold+persistence treatment): ", outcome_label),
      subtitle = "Ref period = -1. Bao/Fang/Osborne-style discretization (global threshold, no market-type split).",
      x = "Months relative to first sustained threshold crossing (binned at +/-24)",
      y = paste0("Coefficient (", outcome_label, ")")
    ) +
    theme_minimal(base_size = 13)
  ggsave(here::here("explorations", "did-main-spec", "figures", fname),
         plot = p, width = 9, height = 5, bg = "white")
}
plot_event_study(es_V$coef_table,   "V_ct",   "event_study_V_ct_rebuilt.png")
plot_event_study(es_HHI$coef_table, "HHI_ct", "event_study_HHI_ct_rebuilt.png")

# =============================================================================
# B. CS cross-check vs Gardner binary ATT, rebuilt currently_treated
#    (separate question from A -- not assumed resolved by the pre-trends fix)
# =============================================================================
run_cs <- function(outcome) {
  message("\n----- [rebuilt treatment] CS att_gt: ", outcome, " -----")
  out <- did::att_gt(
    yname = outcome, tname = "t_num", idname = "COUNTY_GEOID_2020", gname = "g_num",
    data = county_month, panel = TRUE, allow_unbalanced_panel = TRUE,
    control_group = "notyettreated", base_period = "universal",
    est_method = "dr", bstrap = TRUE, cband = TRUE, biters = 1000,
    clustervars = "COUNTY_GEOID_2020"
  )
  agg <- did::aggte(out, type = "group", na.rm = TRUE)
  message(sprintf(
    "CS Overall ATT (%s): %.4f (SE %.4f), 95%% CI [%.4f, %.4f]",
    outcome, agg$overall.att, agg$overall.se,
    agg$overall.att - 1.96 * agg$overall.se, agg$overall.att + 1.96 * agg$overall.se
  ))
  list(att_gt = out, agg = agg)
}

run_gardner_binary <- function(outcome) {
  fit <- did2s::did2s(
    data = county_month, yname = outcome, first_stage = first_stage_formula,
    second_stage = ~ currently_treated,
    treatment = "currently_treated", cluster_var = "COUNTY_GEOID_2020"
  )
  co <- summary(fit)$coeftable
  message(sprintf(
    "Gardner binary ATT (%s): %.4f (SE %.4f), p = %.4f",
    outcome, co["currently_treated", "Estimate"], co["currently_treated", "Std. Error"],
    co["currently_treated", "Pr(>|t|)"]
  ))
  fit
}

cs_V      <- run_cs("V_ct")
cs_HHI    <- run_cs("HHI_ct")
g_bin_V   <- run_gardner_binary("V_ct")
g_bin_HHI <- run_gardner_binary("HHI_ct")

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(
  list(threshold = threshold, n_ever_treated = n_ever_treated,
       event_study = list(V_ct = es_V, HHI_ct = es_HHI),
       cs_cross_check = list(V_ct = cs_V, HHI_ct = cs_HHI),
       gardner_binary = list(V_ct = g_bin_V, HHI_ct = g_bin_HHI)),
  file.path(out_dir, "diagnostics_results_rebuilt_treatment.rds")
)
message("\nSaved: ", file.path(out_dir, "diagnostics_results_rebuilt_treatment.rds"))
