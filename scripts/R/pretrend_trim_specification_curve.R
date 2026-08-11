# =============================================================================
# pretrend_trim_specification_curve.R — Specification curve over event-time
# trim points: for every e_min in -31..-2, does the joint pre-trend Wald test
# on (g,t) cells with e = t-g in [e_min, -2] still reject?
#
# Motivated by a user question after the TOST-band check: is there a
# principled ex-ante justification for trimming the pre-treatment window to
# e.g. e=-12? Checked: no pre-committed window length exists in any ADR
# (2022-12 sample-window-start and the Sep-Nov-2022 baseline-covariate window
# are the only two on record, both justified independent of any pre-trend
# result). So the only honest way to look at this is the WHOLE curve, not a
# single cutoff -- reporting one passing point would repeat the
# aggregation-hides-the-problem trap already caught twice (trajectory-
# matching, donut-design), just moved from the control-selection axis to the
# event-time axis.
#
# IMPORTANT METHODOLOGICAL CORRECTION (caught during this script's first
# draft): an initial version built this curve on the DYNAMIC, e-aggregated
# att_gt object (aggte(type="dynamic")), the same object near/far testing
# used. That version showed ~0% rejection almost everywhere -- inconsistent
# with att_gt's own full-window Wpval~0. This is the SAME aggregation
# artifact decompose_narrow_window_wald.R already diagnosed once: averaging
# att.egt across cohorts at each relative time e can cancel out real,
# cohort-specific violations. Fixed by testing at the raw (g,t)-CELL level
# instead (out$att, out$se, out$inffunc), exactly like
# decompose_narrow_window_wald.R -- this is the same level att_gt's own
# internal Wpval operates on, so it doesn't inherit the dynamic-aggregation
# blind spot.
#
# Reuses the already-saved extended_pretrends att_gt objects (r$att_gt) --
# no re-estimation. Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({ library(here); library(Matrix) })

OUT_DIR <- here("scripts", "R", "_outputs", "pretrend_trim_spec_curve")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

EXT_DIR <- here("scripts", "R", "_outputs", "extended_pretrends")
GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
OUTCOMES <- c("unique_active_users", "n_posts")

# Identical logic to decompose_narrow_window_wald.R's wald_test_cells() --
# quadratic form on the influence-function-based covariance, (g,t)-cell level.
wald_test_cells <- function(out, idx, n_units) {
  if (length(idx) < 1) return(list(p = NA_real_, W = NA_real_, df = 0L))
  IF <- as.matrix(out$inffunc[, idx, drop = FALSE])
  sigma <- as.matrix(crossprod(IF) / n_units^2)
  beta <- out$att[idx]
  tryCatch({
    W <- as.numeric(t(beta) %*% solve(sigma) %*% beta)
    list(p = 1 - pchisq(W, df = length(idx)), W = W, df = length(idx))
  }, error = function(e) list(p = NA_real_, W = NA_real_, df = length(idx)))
}

E_MIN_GRID <- -31:-2  # trim point: keep (g,t) cells with e_min <= (t-g) <= -2; t=g-1 (ref) always excluded
ALPHA <- 0.05

curve_rows <- list()

for (label in GROUPS) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    rds_path <- file.path(EXT_DIR, paste0("extended_", key, ".rds"))
    if (!file.exists(rds_path)) { message("skip (missing): ", key); next }
    r <- readRDS(rds_path)
    out <- r$att_gt
    n_units <- r$n_units

    e_all <- out$t - out$group
    pre_idx_all <- which(out$t < out$group & out$t != out$group - 1)  # exclude ref period t=g-1

    for (e_min in E_MIN_GRID) {
      idx <- pre_idx_all[e_all[pre_idx_all] >= e_min & e_all[pre_idx_all] <= -2]
      if (length(idx) < 1) next
      w <- wald_test_cells(out, idx, n_units)
      curve_rows[[length(curve_rows) + 1]] <- data.frame(
        label = label, yname = yname, e_min = e_min,
        n_cells = length(idx), W = w$W, p = w$p,
        reject_05 = ifelse(is.na(w$p), NA, w$p < ALPHA)
      )
    }
    # Sanity check: e_min = -31 (essentially all pre-cells) should closely
    # track att_gt's own full-window Wpval, since it's the same cell-level test.
    full_idx <- pre_idx_all[e_all[pre_idx_all] <= -2]
    full_w <- wald_test_cells(out, full_idx, n_units)
    message(sprintf("[%s / %s] curve computed | full-pre-cells p=%.4f (n_cells=%d) vs att_gt$Wpval=%.4f",
                     label, yname, full_w$p, length(full_idx), as.numeric(out$Wpval)))
  }
}

curve <- do.call(rbind, curve_rows)
curve[, c("W", "p")] <- round(curve[, c("W", "p")], 4)
write.csv(curve, file.path(OUT_DIR, "trim_specification_curve.csv"), row.names = FALSE)

# ---- Oscillation diagnostic --------------------------------------------------
osc_summary <- do.call(rbind, lapply(split(curve, paste(curve$label, curve$yname)), function(d) {
  d <- d[order(-d$e_min), ]  # shallow (-2) to deep (-31)
  r <- d$reject_05[!is.na(d$reject_05)]
  n_flips <- if (length(r) > 1) sum(diff(as.integer(r)) != 0) else NA_integer_
  n_valid <- length(r)
  n_reject <- sum(r)
  shallowest_trim_that_still_rejects <- if (any(r)) max(d$e_min[!is.na(d$reject_05) & d$reject_05]) else NA_integer_
  deepest_trim_that_fails_to_reject <- if (any(!r)) min(d$e_min[!is.na(d$reject_05) & !d$reject_05]) else NA_integer_
  data.frame(label = d$label[1], yname = d$yname[1], n_valid_cutoffs = n_valid,
             n_reject = n_reject, pct_reject = round(100 * n_reject / n_valid, 1),
             n_flips = n_flips,
             shallowest_trim_that_still_rejects = shallowest_trim_that_still_rejects,
             deepest_trim_that_fails_to_reject = deepest_trim_that_fails_to_reject)
}))
write.csv(osc_summary, file.path(OUT_DIR, "trim_curve_oscillation_summary.csv"), row.names = FALSE)

message("\n=== Oscillation summary (fewer flips = more monotone / more defensible single-threshold story) ===")
print(osc_summary)

# ---- Plot ---------------------------------------------------------------------
suppressPackageStartupMessages(library(ggplot2))
red <- "#e34948"; blue <- "#2a78d6"
ink_primary <- "#0b0b0b"; ink_secondary <- "#52514e"; gridline <- "#e1e0d9"
theme_custom <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(plot.title = element_text(face = "bold", color = ink_primary),
          plot.subtitle = element_text(color = ink_secondary),
          axis.text = element_text(color = ink_secondary),
          panel.grid = element_line(color = gridline), legend.position = "bottom",
          strip.text = element_text(face = "bold"))
}

curve$status <- ifelse(is.na(curve$reject_05), "untestable (singular)",
                        ifelse(curve$reject_05, "REJECT (p<0.05)", "fail to reject"))
curve$group_outcome <- paste(curve$label, curve$yname, sep = " -- ")

p <- ggplot(curve, aes(x = e_min, y = group_outcome, fill = status)) +
  geom_tile(color = "white", linewidth = 0.3, height = 0.8) +
  scale_fill_manual(values = c("REJECT (p<0.05)" = red, "fail to reject" = blue,
                                "untestable (singular)" = "grey85")) +
  scale_x_continuous(breaks = seq(-30, -2, by = 4)) +
  labs(title = "Pre-trend trim specification curve ((g,t)-cell-level joint Wald test)",
       subtitle = "Swept over every trim point e_min = -31..-2 -- keep pre-period cells with e_min <= (t-g) <= -2",
       x = "e_min (trim point -- cells deeper than this are DROPPED)", y = NULL, fill = NULL) +
  theme_custom()
ggsave(file.path(fig_dir, "trim_specification_curve.png"), p, width = 12, height = 4.5, bg = "white")

message("\nDone. Outputs in ", OUT_DIR)
