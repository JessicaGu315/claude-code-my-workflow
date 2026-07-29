# =============================================================================
# diagnostic_vct_functional_form_and_breakpoint.R
#
# Same non-parametric functional-form check run on HHI_ct
# (diagnostic_hhi_functional_form_robustness{,_logspace}.R,
# diagnostic_hhi_breakpoint_estimation.R), applied to V_ct.
#
# WHY: HHI_ct showed flat-to-mildly-rising-then-sharply-rising, no
# declining segment -- the theory's discovery-effect prediction (declining
# concentration / more variety at low-to-mid penetration) is not supported
# by HHI_ct. Candidate explanation: discovery effects show up in V_ct (more
# cuisine types appearing) without moving HHI_ct, if new entrants are too
# small to shift market-share concentration. This tests that directly: does
# V_ct show a rising pattern at low-to-mid penetration where HHI_ct stayed
# flat?
#
# CAVEAT (flag prominently, not just here): V_ct still has the unresolved
# selection-into-treatment issue (pre-period V_ct growth predicts treatment
# probability, p=0.005, diagnostic_pretrend_predicts_timing.R). This run is
# EXPLORATORY/DIAGNOSTIC ONLY -- useful for understanding the discovery-
# effect question conceptually, NOT a validated causal result to cite as a
# headline until the selection issue is separately addressed.
# =============================================================================

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(fixest)
  library(ggplot2)
  library(segmented)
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
    V_ct = first(V_ct), yelp_penetration_county = first(yelp_penetration),
    income_avg_new = first(income_avg_new), pop_total_new = first(pop_total_new),
    pop_white_new = first(pop_white_new), pop_black_new = first(pop_black_new),
    pop_native_new = first(pop_native_new), pop_asian_new = first(pop_asian_new),
    pop_other_new = first(pop_other_new), pop_hisp_new = first(pop_hisp_new),
    pop_under15_new = first(pop_under15_new), pop_15to34_new = first(pop_15to34_new),
    pop_35to65_new = first(pop_35to65_new), pop_over65_new = first(pop_over65_new),
    .groups = "drop"
  ) |>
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
    currently_treated = as.integer(ever_treated & period_idx >= first_treat_idx)
  ) |>
  ungroup() |>
  mutate(t_num = year(ym_date) * 12 + month(ym_date))

message(sprintf("Threshold = %.4f. Treated obs: %d, untreated: %d.",
                threshold, sum(county_month$currently_treated == 1L), sum(county_month$currently_treated == 0L)))

# ---- Replicate did2s's stage-1 residualization for V_ct --------------------
first_stage_fit <- fixest::feols(
  V_ct ~ income_avg_new + pop_total_new + pop_white_new + pop_black_new +
    pop_native_new + pop_asian_new + pop_other_new + pop_hisp_new +
    pop_under15_new + pop_15to34_new + pop_35to65_new + pop_over65_new |
    COUNTY_GEOID_2020 + t_num,
  data = county_month |> filter(currently_treated == 0)
)
message("\n----- Stage-1 fit (V_ct, untreated observations only) -----")
print(summary(first_stage_fit))

county_month$V_fitted <- predict(first_stage_fit, newdata = county_month)
county_month$V_resid  <- county_month$V_ct - county_month$V_fitted

eps <- 0.04
treated <- county_month |>
  filter(currently_treated == 1, !is.na(V_resid)) |>
  mutate(logYelp = log(yelp_penetration_county + eps))

message(sprintf("\nTreated observations with computable residual: %d", nrow(treated)))

# ---- Binned means, both spaces ---------------------------------------------
n_bins <- 20
treated <- treated |> mutate(pen_bin = ntile(yelp_penetration_county, n_bins),
                               log_bin = ntile(logYelp, n_bins))

binned_raw <- treated |> group_by(pen_bin) |>
  summarise(mean_penetration = mean(yelp_penetration_county), n = n(),
            mean_V_resid = mean(V_resid), se_V_resid = sd(V_resid) / sqrt(n()), .groups = "drop") |>
  arrange(mean_penetration)

binned_log <- treated |> group_by(log_bin) |>
  summarise(mean_logYelp = mean(logYelp), mean_penetration = mean(yelp_penetration_county), n = n(),
            mean_V_resid = mean(V_resid), se_V_resid = sd(V_resid) / sqrt(n()), .groups = "drop") |>
  arrange(mean_logYelp)

message("\n----- Binned means, RAW-PENETRATION space -----")
print(as.data.frame(binned_raw))
message("\n----- Binned means, LOG-DOSE space -----")
print(as.data.frame(binned_log))

# ---- Loess, both spaces -----------------------------------------------------
loess_raw <- loess(V_resid ~ yelp_penetration_county, data = treated, span = 0.75)
grid_raw <- seq(quantile(treated$yelp_penetration_county, 0.01),
                quantile(treated$yelp_penetration_county, 0.99), length.out = 500)
pred_raw <- predict(loess_raw, newdata = data.frame(yelp_penetration_county = grid_raw))

loess_log <- loess(V_resid ~ logYelp, data = treated, span = 0.75)
grid_log <- seq(quantile(treated$logYelp, 0.01), quantile(treated$logYelp, 0.99), length.out = 500)
pred_log <- predict(loess_log, newdata = data.frame(logYelp = grid_log))

message(sprintf("\nLoess (raw space): min at penetration=%.4f, max at penetration=%.4f -- monotonic direction: %s",
                grid_raw[which.min(pred_raw)], grid_raw[which.max(pred_raw)],
                if (pred_raw[length(pred_raw)] > pred_raw[1]) "net rising over range" else "net falling over range"))

# ---- Formal breakpoint (segmented), full + trimmed -------------------------
fit_breakpoint <- function(data, label, start_psi = 0) {
  base_lm <- lm(V_resid ~ logYelp, data = data)
  seg_fit <- tryCatch(
    segmented(base_lm, seg.Z = ~logYelp, psi = list(logYelp = start_psi)),
    error = function(e) { message("segmented() failed for ", label, ": ", conditionMessage(e)); NULL }
  )
  if (is.null(seg_fit)) return(NULL)
  psi <- seg_fit$psi
  bp_logYelp <- psi[1, "Est."]; bp_se <- psi[1, "St.Err"]
  bp_penetration <- exp(bp_logYelp) - eps
  slopes <- slope(seg_fit)$logYelp
  message(sprintf("\n===== %s =====", label))
  message(sprintf("N = %d", nrow(data)))
  message(sprintf("Breakpoint: logYelp* = %.4f (SE %.4f, 95%% CI [%.4f, %.4f]) -> yelp_penetration* = %.4f",
                  bp_logYelp, bp_se, bp_logYelp - 1.96*bp_se, bp_logYelp + 1.96*bp_se, bp_penetration))
  message("Slopes (pre-break, post-break):"); print(slopes)
  message(sprintf("Davies test for existence of a breakpoint: p = %.4g",
                  davies.test(base_lm, seg.Z = ~logYelp)$p.value))
  list(seg_fit = seg_fit, bp_logYelp = bp_logYelp, bp_se = bp_se, bp_penetration = bp_penetration, slopes = slopes)
}

res_full <- fit_breakpoint(treated, "V_ct: full treated sample", start_psi = 0)
res_altstart <- fit_breakpoint(treated, "V_ct: full sample, alt starting guess (psi=1)", start_psi = 1)
treated_trimmed <- treated |> filter(yelp_penetration_county <= 7)
res_trimmed <- fit_breakpoint(treated_trimmed, "V_ct: trimmed sample (penetration <= 7)", start_psi = 0)

# ---- Plots ------------------------------------------------------------------
dir.create(here::here("explorations", "did-main-spec", "figures"), showWarnings = FALSE, recursive = TRUE)
bp_label <- if (!is.null(res_full)) res_full$bp_penetration else NA_real_

p_raw <- ggplot() +
  geom_point(data = binned_raw, aes(x = mean_penetration, y = mean_V_resid), color = "#2a78d6", size = 2.2) +
  geom_errorbar(data = binned_raw, aes(x = mean_penetration, ymin = mean_V_resid - 1.96*se_V_resid,
                                        ymax = mean_V_resid + 1.96*se_V_resid), color = "#2a78d6", width = 0) +
  geom_smooth(data = treated, aes(x = yelp_penetration_county, y = V_resid), method = "loess", span = 0.75,
              color = "#0b0b0b", fill = "grey80", se = TRUE) +
  { if (!is.na(bp_label)) geom_vline(xintercept = bp_label, linetype = "dotted", color = "#2a78d6") } +
  labs(title = "V_ct functional-form check (EXPLORATORY -- selection-into-treatment unresolved)",
       subtitle = "Residualized V_ct, treated obs. only, raw-penetration space",
       x = "yelp_penetration (treated obs. only)", y = "Residualized V_ct") +
  theme_minimal(base_size = 13)
ggsave(here::here("explorations", "did-main-spec", "figures", "vct_functional_form_check.png"),
       plot = p_raw, width = 9, height = 5.5, bg = "white")

out_dir <- here::here("explorations", "did-main-spec")
saveRDS(list(threshold = threshold, binned_raw = binned_raw, binned_log = binned_log,
             loess_raw = loess_raw, loess_log = loess_log,
             res_full = res_full, res_altstart = res_altstart, res_trimmed = res_trimmed),
        file.path(out_dir, "diagnostic_vct_functional_form_and_breakpoint.rds"))
message("\nSaved: ", file.path(out_dir, "diagnostic_vct_functional_form_and_breakpoint.rds"))
message("Saved figure: ", file.path(out_dir, "figures", "vct_functional_form_check.png"))
