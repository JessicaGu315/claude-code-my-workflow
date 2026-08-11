# =============================================================================
# pretrend_tost_check.R — Does our pre-trend pass a TOST equivalence band?
#
# Ad hoc diagnostic, NOT wired into 00_run_all.R. Adapts the "F-test + TOST
# equivalence test" pre-trend credibility framework from Chen, Natan & Zhao
# (2026, "Reviving Durable Digital Goods," ssrn-6875204.pdf, Appendix B) to
# our own Callaway-Sant'Anna pre-treatment ATT(g,t) estimates. Their band is
# +/-0.36*sigma_eps around the imputation model's fitted residuals; we adapt
# sigma_eps as the two-way (unit + month) demeaned residual SD of the outcome
# among control units over the same extended window, since we don't have an
# imputation-model residual to reuse directly.
#
# Reuses the already-saved extended_pretrends att_gt/aggte objects (no
# re-estimation) for the ATT(e)/SE(e) side. Only re-derives sigma_eps, which
# requires the cleaned panel.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr)
})

PROJECT_SEED <- 20260805L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "pretrend_tost")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") for sigma_eps ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
OUTCOMES <- c("unique_active_users", "n_posts")
group_data <- c(list(pooled = analysis), archetype_subsets[intersect(names(archetype_subsets), GROUPS)])
group_data <- group_data[GROUPS]

EXT_DIR <- here("scripts", "R", "_outputs", "extended_pretrends")

# ---- sigma_eps: two-way (unit + month) demeaned residual SD of the outcome,
# CONTROL units only, same window used by extended_pretrends_check.R ----------
compute_sigma_eps <- function(data, yname) {
  d <- data %>% filter(group == "control") %>% select(subreddit_id, t, all_of(yname))
  names(d)[3] <- "y"
  grand_mean <- mean(d$y, na.rm = TRUE)
  unit_mean  <- d %>% group_by(subreddit_id) %>% summarise(um = mean(y, na.rm = TRUE), .groups = "drop")
  time_mean  <- d %>% group_by(t) %>% summarise(tm = mean(y, na.rm = TRUE), .groups = "drop")
  d <- d %>% left_join(unit_mean, by = "subreddit_id") %>% left_join(time_mean, by = "t")
  d$resid <- d$y - d$um - d$tm + grand_mean
  sd(d$resid, na.rm = TRUE)
}

# ---- TOST on a single pre-period ATT(e), SE(e) -------------------------------
# H0 (non-equivalence): true bias <= -band OR true bias >= band
# H1 (equivalence):      -band < true bias < band
# Two one-sided tests; equivalence concluded at level alpha if max(p1,p2) < alpha.
tost_pvalue <- function(att, se, band) {
  if (is.na(att) || is.na(se) || se <= 0) return(NA_real_)
  z1 <- (att - (-band)) / se
  z2 <- (att - band) / se
  p1 <- pnorm(z1, lower.tail = FALSE)  # test bias > -band
  p2 <- pnorm(z2, lower.tail = TRUE)   # test bias < band
  max(p1, p2)
}

BAND_MULT <- 0.36  # paper's default multiplier (Appendix B); a modeling choice, not derived for our setting
ALPHA <- 0.05

all_rows <- list()

for (label in GROUPS) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    rds_path <- file.path(EXT_DIR, paste0("extended_", key, ".rds"))
    if (!file.exists(rds_path)) {
      message("skip (no saved extended_pretrends object): ", key)
      next
    }
    r <- readRDS(rds_path)
    ad <- r$agg_dynamic

    sigma_eps <- compute_sigma_eps(group_data[[label]], yname)
    band <- BAND_MULT * sigma_eps

    pre_idx <- which(ad$egt <= -2)  # exclude e=-1 (reference period, att=0 by construction)
    pre <- data.frame(
      label = label, yname = yname, e = ad$egt[pre_idx],
      att = ad$att.egt[pre_idx], se = ad$se.egt[pre_idx]
    )
    pre$sigma_eps <- sigma_eps
    pre$band <- band
    pre$att_over_band <- pre$att / band
    pre$tost_p <- mapply(tost_pvalue, pre$att, pre$se, MoreArgs = list(band = band))
    pre$equivalent_at_05 <- pre$tost_p < ALPHA

    all_rows[[key]] <- pre

    message(sprintf(
      "[%s / %s] sigma_eps=%.2f  band=+/-%.2f | pre-periods n=%d | within band: %d/%d (%.0f%%) | TOST-equivalent @0.05: %d/%d (%.0f%%)",
      label, yname, sigma_eps, band, nrow(pre),
      sum(abs(pre$att) <= band, na.rm = TRUE), nrow(pre),
      100 * mean(abs(pre$att) <= band, na.rm = TRUE),
      sum(pre$equivalent_at_05, na.rm = TRUE), nrow(pre),
      100 * mean(pre$equivalent_at_05, na.rm = TRUE)
    ))
  }
}

detail <- do.call(rbind, all_rows)
detail[, sapply(detail, is.numeric)] <- round(detail[, sapply(detail, is.numeric)], 4)
write.csv(detail, file.path(OUT_DIR, "pretrend_tost_detail.csv"), row.names = FALSE)

summary_table <- detail %>%
  group_by(label, yname) %>%
  summarise(
    sigma_eps = first(sigma_eps), band = first(band),
    n_pre_periods = n(),
    pct_within_band = round(100 * mean(abs(att) <= band), 1),
    pct_tost_equivalent_05 = round(100 * mean(equivalent_at_05, na.rm = TRUE), 1),
    max_abs_att = round(max(abs(att)), 2),
    max_abs_att_over_band = round(max(abs(att_over_band)), 2),
    .groups = "drop"
  )
write.csv(summary_table, file.path(OUT_DIR, "pretrend_tost_summary.csv"), row.names = FALSE)

message("\n=== Summary ===")
print(as.data.frame(summary_table))
message("\nDone. Outputs in ", OUT_DIR)
