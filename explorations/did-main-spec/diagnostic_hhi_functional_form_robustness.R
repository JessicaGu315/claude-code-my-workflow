# =============================================================================
# diagnostic_hhi_functional_form_robustness.R
#
# Functional-form robustness check for the HHI_ct headline
# (run_hhi_headline_corrected_treatment.R: quadratic-in-log-dose, turning
# point yelp_penetration* ~ 0.187). Does the U-shape survive without
# IMPOSING a quadratic functional form?
#
# Design: replicate did2s's own stage-1 residualization manually (fit the
# same first-stage FE+covariate regression on untreated observations only,
# predict onto the full sample, residualize) so the functional-form check
# uses the EXACT SAME identification strategy as the headline -- only the
# stage-2 functional form (quadratic vs. non-parametric) changes. Restrict
# to currently_treated == 1 (where dose varies), bin + loess-smooth the
# residualized HHI_ct against raw yelp_penetration, and compare the
# non-parametric turning point to the quadratic-implied 0.187.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(fixest)
  library(ggplot2)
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

# ---- Threshold+persistence treatment (identical construction) -------------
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
    currently_treated = as.integer(ever_treated & period_idx >= first_treat_idx)
  ) |>
  ungroup() |>
  mutate(t_num = year(ym_date) * 12 + month(ym_date))

message(sprintf("Threshold = %.4f. %d counties, %d ever-treated. Treated obs: %d, untreated: %d.",
                threshold, n_distinct(county_month$COUNTY_GEOID_2020),
                n_distinct(county_month$COUNTY_GEOID_2020[county_month$ever_treated]),
                sum(county_month$currently_treated == 1L), sum(county_month$currently_treated == 0L)))

# ---- Replicate did2s's stage-1 residualization manually --------------------
first_stage_fit <- fixest::feols(
  HHI_ct ~ income_avg_new + pop_total_new + pop_white_new + pop_black_new +
    pop_native_new + pop_asian_new + pop_other_new + pop_hisp_new +
    pop_under15_new + pop_15to34_new + pop_35to65_new + pop_over65_new |
    COUNTY_GEOID_2020 + t_num,
  data = county_month |> filter(currently_treated == 0)
)
message("\n----- Stage-1 first-stage fit (untreated observations only) -----")
print(summary(first_stage_fit))

county_month$HHI_fitted <- predict(first_stage_fit, newdata = county_month)
county_month$HHI_resid  <- county_month$HHI_ct - county_month$HHI_fitted

treated <- county_month |> filter(currently_treated == 1, !is.na(HHI_resid))
message(sprintf("\nTreated observations with a computable residual: %d", nrow(treated)))
message(sprintf("yelp_penetration_county range among treated: [%.4f, %.4f], median %.4f",
                min(treated$yelp_penetration_county), max(treated$yelp_penetration_county),
                median(treated$yelp_penetration_county)))

# ---- Binned means (20 equal-N bins) ----------------------------------------
n_bins <- 20
treated <- treated |>
  mutate(pen_bin = ntile(yelp_penetration_county, n_bins))

binned <- treated |>
  group_by(pen_bin) |>
  summarise(
    mean_penetration = mean(yelp_penetration_county), n = n(),
    mean_HHI_resid = mean(HHI_resid), se_HHI_resid = sd(HHI_resid) / sqrt(n()),
    .groups = "drop"
  ) |>
  arrange(mean_penetration)

message("\n----- Binned means (20 equal-N bins) -----")
print(as.data.frame(binned))

# ---- Loess smooth + non-parametric turning point ---------------------------
loess_fit <- loess(HHI_resid ~ yelp_penetration_county, data = treated, span = 0.75)
grid <- seq(quantile(treated$yelp_penetration_county, 0.01),
            quantile(treated$yelp_penetration_county, 0.99), length.out = 500)
pred <- predict(loess_fit, newdata = data.frame(yelp_penetration_county = grid))
np_turning_point <- grid[which.min(pred)]

message(sprintf(
  "\nNon-parametric (loess) turning point: yelp_penetration* = %.4f (quadratic-implied: 0.1873)",
  np_turning_point
))
message(sprintf("Loess value at turning point: %.5f. Loess value at grid endpoints: %.5f (low) / %.5f (high).",
                min(pred), pred[1], pred[length(pred)]))
message(sprintf(
  "Shape check: is the loess minimum an INTERIOR point (not at the grid edge)? %s",
  if (np_turning_point > grid[5] && np_turning_point < grid[length(grid) - 5]) "YES -- interior minimum, consistent with U-shape" else "NO -- minimum at/near an edge, NOT consistent with an interior U-shape"
))

# ---- Plot -------------------------------------------------------------------
p <- ggplot() +
  geom_point(data = binned, aes(x = mean_penetration, y = mean_HHI_resid), color = "#2a78d6", size = 2.2) +
  geom_errorbar(data = binned, aes(x = mean_penetration, ymin = mean_HHI_resid - 1.96 * se_HHI_resid,
                                    ymax = mean_HHI_resid + 1.96 * se_HHI_resid), color = "#2a78d6", width = 0) +
  geom_smooth(data = treated, aes(x = yelp_penetration_county, y = HHI_resid),
              method = "loess", span = 0.75, color = "#0b0b0b", fill = "grey80", se = TRUE) +
  geom_vline(xintercept = 0.1873, linetype = "dashed", color = "#e34948") +
  geom_vline(xintercept = np_turning_point, linetype = "dotted", color = "#2a78d6") +
  labs(
    title = "HHI_ct functional-form check: binned means + loess vs. quadratic",
    subtitle = sprintf("Residualized HHI_ct (did2s stage-1 residuals), treated obs. only. Red dashed = quadratic turning point (0.187); blue dotted = loess turning point (%.3f).", np_turning_point),
    x = "yelp_penetration (county-month, treated obs. only)",
    y = "Residualized HHI_ct (stage-1 residual)"
  ) +
  theme_minimal(base_size = 13)
dir.create(here::here("explorations", "did-main-spec", "figures"), showWarnings = FALSE, recursive = TRUE)
ggsave(here::here("explorations", "did-main-spec", "figures", "hhi_functional_form_check.png"),
       plot = p, width = 9, height = 5.5, bg = "white")

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(threshold = threshold, first_stage_fit = first_stage_fit, binned = binned,
             loess_fit = loess_fit, np_turning_point = np_turning_point, n_treated = nrow(treated)),
        file.path(out_dir, "diagnostic_hhi_functional_form_robustness.rds"))
message("\nSaved: ", file.path(out_dir, "diagnostic_hhi_functional_form_robustness.rds"))
message("Saved figure: ", file.path(out_dir, "figures", "hhi_functional_form_check.png"))
