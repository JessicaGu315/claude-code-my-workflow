# =============================================================================
# diagnostics_pretrends_cs.R -- mandatory diagnostics on the composition-margin
# spec (v2: county x month, absorbing currently_treated, demographic-controls
# first stage), per did-conventions.md:
#   A. Pre-trends (Gardner event-study form) -- PRE-TEST, not proof.
#   B. Callaway-Sant'Anna cross-check (this project's non-headline family).
#
# Scope note: CS's headline machinery (did::att_gt) targets a BINARY absorbing
# treatment, not the continuous logYelp_treat/logYelp_sq_treat dose. There is
# no direct CS analog of the quadratic shape short of contdid (ALPHA, not
# used here). So the cross-check compares CS's binary Overall ATT against a
# same-flavor BINARY Gardner run (second_stage = ~ currently_treated, same
# demographic first stage) -- "does the sign/significance of the plain
# treatment effect agree," not "does CS reproduce the quadratic curve."
# Flagged explicitly in the printed output, not just this comment.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(did2s)
  library(did)
  library(ggplot2)
})

set.seed(20260727)

# ---- Rebuild county_month exactly as in run_main_spec_v2.R ----------------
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
  arrange(COUNTY_GEOID_2020, ym_date) |>
  group_by(COUNTY_GEOID_2020) |>
  mutate(
    first_treat_date  = suppressWarnings(min(ym_date[yelp_penetration_county > 0], na.rm = TRUE)),
    ever_treated      = is.finite(as.numeric(first_treat_date)),
    currently_treated = as.integer(ever_treated & ym_date >= first_treat_date)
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

first_stage_formula <- ~ income_avg_new + pop_total_new + pop_white_new + pop_black_new +
  pop_native_new + pop_asian_new + pop_other_new + pop_hisp_new +
  pop_under15_new + pop_15to34_new + pop_35to65_new + pop_over65_new |
  COUNTY_GEOID_2020 + t_num

message(sprintf(
  "county_month: %d rows, %d counties, %d ever-treated. rel_time range (pre-binning): [%d, %d]",
  nrow(county_month), n_distinct(county_month$COUNTY_GEOID_2020),
  n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated]),
  min(county_month$rel_time, na.rm = TRUE), max(county_month$rel_time, na.rm = TRUE)
))

# =============================================================================
# A. PRE-TRENDS -- Gardner event-study form (PRE-TEST, not proof)
# =============================================================================
run_event_study <- function(outcome) {
  message("\n----- Pre-trends event study: ", outcome, " -----")
  fit <- did2s::did2s(
    data         = county_month,
    yname        = outcome,
    first_stage  = first_stage_formula,
    second_stage = ~ i(rel_time_binned, ref = -1),
    treatment    = "currently_treated",
    cluster_var  = "COUNTY_GEOID_2020"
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

# Event-study plot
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
      title = paste0("Event study (Gardner 2SDiD): ", outcome_label),
      subtitle = "Ref period = -1. Pre-period (<0) near zero is evidence, not proof, of parallel trends.",
      x = "Months relative to first yelp_penetration>0 (binned at +/-24)",
      y = paste0("Coefficient (", outcome_label, ")")
    ) +
    theme_minimal(base_size = 13)
  ggsave(here::here("explorations", "did-main-spec", "figures", fname),
         plot = p, width = 9, height = 5, bg = "white")
}
dir.create(here::here("explorations", "did-main-spec", "figures"), showWarnings = FALSE, recursive = TRUE)
plot_event_study(es_V$coef_table,   "V_ct",   "event_study_V_ct.png")
plot_event_study(es_HHI$coef_table, "HHI_ct", "event_study_HHI_ct.png")

# =============================================================================
# B. Callaway-Sant'Anna cross-check (binary ATT, unconditional -- see scope
# note at top of file)
# =============================================================================
run_cs <- function(outcome) {
  message("\n----- CS att_gt: ", outcome, " -----")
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
    data = county_month, yname = outcome,
    first_stage = first_stage_formula,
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

cs_V     <- run_cs("V_ct")
cs_HHI   <- run_cs("HHI_ct")
g_bin_V  <- run_gardner_binary("V_ct")
g_bin_HHI <- run_gardner_binary("HHI_ct")

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(
  list(event_study = list(V_ct = es_V, HHI_ct = es_HHI),
       cs_cross_check = list(V_ct = cs_V, HHI_ct = cs_HHI),
       gardner_binary = list(V_ct = g_bin_V, HHI_ct = g_bin_HHI)),
  file.path(out_dir, "diagnostics_results.rds")
)
message("\nSaved: ", file.path(out_dir, "diagnostics_results.rds"))
message("Saved figures to: ", file.path(out_dir, "figures"))
