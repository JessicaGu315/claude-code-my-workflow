# =============================================================================
# diagnostic_hhi_breakpoint_estimation.R
#
# Precise breakpoint (kink) location for the flat-then-rising pattern found
# in diagnostic_hhi_functional_form_robustness{,_logspace}.R -- the loess
# check showed no interior U-shape; instead HHI_ct's stage-1 residual looks
# flat through low/mid penetration then rises sharply starting near
# logYelp ~ 0 (yelp_penetration ~ 1). Uses segmented::segmented() (Muggeo)
# for a formal piecewise-linear breakpoint estimate with SE/CI, rather than
# eyeballing the loess. Reports the breakpoint only -- no changes to
# theory_model_v1.md or manuscript language per user instruction.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(fixest)
  library(segmented)
})

set.seed(20260727)

prior <- readRDS(here::here("explorations", "did-main-spec", "diagnostic_hhi_functional_form_robustness.rds"))
threshold <- prior$threshold
first_stage_fit <- prior$first_stage_fit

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
    currently_treated = as.integer(ever_treated & period_idx >= first_treat_idx)
  ) |>
  ungroup() |>
  mutate(t_num = year(ym_date) * 12 + month(ym_date))

county_month$HHI_fitted <- predict(first_stage_fit, newdata = county_month)
county_month$HHI_resid  <- county_month$HHI_ct - county_month$HHI_fitted

eps <- 0.04
treated <- county_month |>
  filter(currently_treated == 1, !is.na(HHI_resid)) |>
  mutate(logYelp = log(yelp_penetration_county + eps))

message(sprintf("Treated sample: %d obs. logYelp range: [%.3f, %.3f].",
                nrow(treated), min(treated$logYelp), max(treated$logYelp)))

fit_breakpoint <- function(data, label, start_psi = 0) {
  base_lm <- lm(HHI_resid ~ logYelp, data = data)
  seg_fit <- tryCatch(
    segmented(base_lm, seg.Z = ~logYelp, psi = list(logYelp = start_psi)),
    error = function(e) { message("segmented() failed for ", label, ": ", conditionMessage(e)); NULL }
  )
  if (is.null(seg_fit)) return(NULL)

  psi <- seg_fit$psi
  bp_logYelp <- psi[1, "Est."]
  bp_se      <- psi[1, "St.Err"]
  bp_penetration <- exp(bp_logYelp) - eps

  slopes <- slope(seg_fit)$logYelp
  message(sprintf("\n===== %s =====", label))
  message(sprintf("N = %d", nrow(data)))
  message(sprintf("Breakpoint: logYelp* = %.4f (SE %.4f, 95%% CI [%.4f, %.4f]) -> yelp_penetration* = %.4f",
                  bp_logYelp, bp_se, bp_logYelp - 1.96*bp_se, bp_logYelp + 1.96*bp_se, bp_penetration))
  message("Slopes (pre-break, post-break):")
  print(slopes)
  message(sprintf("Davies test for existence of a breakpoint: p = %.4g",
                  davies.test(base_lm, seg.Z = ~logYelp)$p.value))
  list(seg_fit = seg_fit, bp_logYelp = bp_logYelp, bp_se = bp_se, bp_penetration = bp_penetration, slopes = slopes)
}

res_full <- fit_breakpoint(treated, "Full treated sample (all penetration levels)", start_psi = 0)

# Sensitivity: different starting guess, confirm convergence isn't start-value-dependent
res_full_altstart <- fit_breakpoint(treated, "Full sample, alternate starting guess (psi=1)", start_psi = 1)

# Sensitivity: exclude the sparse high tail (>7, flagged as a loess extrapolation
# region, not evidence of a second turning point) -- confirm the breakpoint
# estimate for the flat-to-rising kink doesn't depend on those few points.
treated_trimmed <- treated |> filter(yelp_penetration_county <= 7)
message(sprintf("\nTrimmed sample (penetration <= 7): %d of %d obs excluded.",
                nrow(treated) - nrow(treated_trimmed), nrow(treated)))
res_trimmed <- fit_breakpoint(treated_trimmed, "Trimmed sample (penetration <= 7)", start_psi = 0)

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(res_full = res_full, res_full_altstart = res_full_altstart, res_trimmed = res_trimmed),
        file.path(out_dir, "diagnostic_hhi_breakpoint_estimation.rds"))
message("\nSaved: ", file.path(out_dir, "diagnostic_hhi_breakpoint_estimation.rds"))
