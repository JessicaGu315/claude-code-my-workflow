# =============================================================================
# diagnostic_hhi_functional_form_robustness_logspace.R
#
# Same check as diagnostic_hhi_functional_form_robustness.R, but binning/
# smoothing in LOG-DOSE space (logYelp = log(yelp_penetration + 0.04)),
# matching the headline quadratic's actual fitting space, since a log-space
# quadratic can look distorted when binned in raw-penetration space.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(fixest)
  library(ggplot2)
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

n_bins <- 20
treated <- treated |> mutate(log_bin = ntile(logYelp, n_bins))
binned_log <- treated |>
  group_by(log_bin) |>
  summarise(mean_logYelp = mean(logYelp), mean_penetration = mean(yelp_penetration_county), n = n(),
            mean_HHI_resid = mean(HHI_resid), se_HHI_resid = sd(HHI_resid) / sqrt(n()), .groups = "drop") |>
  arrange(mean_logYelp)

message("----- Binned means in LOG-DOSE space (20 equal-N bins) -----")
print(as.data.frame(binned_log))

loess_fit_log <- loess(HHI_resid ~ logYelp, data = treated, span = 0.75)
grid_log <- seq(quantile(treated$logYelp, 0.01), quantile(treated$logYelp, 0.99), length.out = 500)
pred_log <- predict(loess_fit_log, newdata = data.frame(logYelp = grid_log))
np_turning_point_log <- grid_log[which.min(pred_log)]
np_turning_point_penetration <- exp(np_turning_point_log) - eps

message(sprintf(
  "\nNon-parametric (loess, log-dose space) turning point: logYelp* = %.4f -> yelp_penetration* = %.4f (quadratic-implied: 0.1873)",
  np_turning_point_log, np_turning_point_penetration
))
message(sprintf(
  "Shape check: interior minimum in log space? %s",
  if (np_turning_point_log > grid_log[5] && np_turning_point_log < grid_log[length(grid_log) - 5])
    "YES -- interior minimum, consistent with U-shape" else "NO -- minimum at/near an edge"
))

p <- ggplot() +
  geom_point(data = binned_log, aes(x = mean_logYelp, y = mean_HHI_resid), color = "#2a78d6", size = 2.2) +
  geom_errorbar(data = binned_log, aes(x = mean_logYelp, ymin = mean_HHI_resid - 1.96 * se_HHI_resid,
                                        ymax = mean_HHI_resid + 1.96 * se_HHI_resid), color = "#2a78d6", width = 0) +
  geom_smooth(data = treated, aes(x = logYelp, y = HHI_resid), method = "loess", span = 0.75,
              color = "#0b0b0b", fill = "grey80", se = TRUE) +
  geom_vline(xintercept = log(0.1873 + eps), linetype = "dashed", color = "#e34948") +
  geom_vline(xintercept = np_turning_point_log, linetype = "dotted", color = "#2a78d6") +
  labs(
    title = "HHI_ct functional-form check, LOG-DOSE space",
    subtitle = sprintf("Red dashed = quadratic turning point (logYelp = %.3f); blue dotted = loess turning point (%.3f).",
                       log(0.1873 + eps), np_turning_point_log),
    x = "log(yelp_penetration + 0.04), treated obs. only",
    y = "Residualized HHI_ct (stage-1 residual)"
  ) +
  theme_minimal(base_size = 13)
ggsave(here::here("explorations", "did-main-spec", "figures", "hhi_functional_form_check_logspace.png"),
       plot = p, width = 9, height = 5.5, bg = "white")

saveRDS(list(binned_log = binned_log, loess_fit_log = loess_fit_log,
             np_turning_point_log = np_turning_point_log,
             np_turning_point_penetration = np_turning_point_penetration),
        here::here("explorations", "did-main-spec", "diagnostic_hhi_functional_form_robustness_logspace.rds"))
message("\nSaved.")
