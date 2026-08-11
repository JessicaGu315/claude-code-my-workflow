# =============================================================================
# gsynth_exploration.R — Generalized synthetic control (Xu 2017) as a
# structurally different identification check, since a 6-month anticipation
# window and a linear pre-trend covariate both failed to resolve the
# persistent pre-trend found in did_credibility_verdict.md.
#
# PILOT MODE (per approved plan, quality_reports/plans/bubbly-watching-sketch.md):
# pooled + unique_active_users ONLY, se=FALSE, to confirm feasible runtime on
# our N (~4,521 units x 33 months) before committing to the full 8-combo sweep.
#
# Standalone -- NOT wired into 00_run_all.R. Reuses 01_load.R/02_clean.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(gsynth)
})

PROJECT_SEED <- 20260804L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "gsynth")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

# gsynth wants a simple absorbing 0/1 treatment indicator, not did's (g,t) pair.
analysis$D <- as.integer(analysis$group == "treated" & analysis$t >= analysis$g)
stopifnot(
  "D must be 0/1 dichotomous" = all(analysis$D %in% c(0L, 1L)),
  "control units must never have D=1" = all(analysis$D[analysis$group == "control"] == 0L),
  "no missing Y" = !anyNA(analysis$unique_active_users)
)
message("Treated-unit-periods (D=1): ", sum(analysis$D), " / ", nrow(analysis))

message("\n=== PILOT: pooled / unique_active_users, se=FALSE ===")
# r left at default (CV searches 0..5) requires min.T0 > r.max+2 = 7 for
# force="two-way" (per package docs) -- our shortest treated cohort (g=7,
# earliest possible treatment date) has only 6 pre-treatment periods, below
# that threshold, so CV degenerates to r.cv=0 (no interactive factors at
# all -- silently falls back to plain two-way FE, not actually testing
# gsynth's distinguishing feature). Constraining the search range to r=0..2
# (needs min.T0 > 4, satisfied by our shortest cohort's 6 periods) so CV can
# actually select a non-degenerate factor structure.
t0 <- Sys.time()
pilot <- gsynth(
  Y = "unique_active_users", D = "D", X = NULL,
  data = analysis, index = c("subreddit_id", "t"),
  force = "two-way", CV = TRUE, r = c(0, 2), estimator = "gsynth",
  se = FALSE, parallel = TRUE, seed = PROJECT_SEED, normalize = TRUE
)
elapsed <- as.numeric(Sys.time() - t0, units = "secs")
message(sprintf("\nPilot wall-clock time: %.1f sec (%.1f min)", elapsed, elapsed / 60))

saveRDS(list(pilot = pilot, elapsed_sec = elapsed), file.path(OUT_DIR, "pilot_pooled_unique_active_users.rds"))

# ---- Report the key diagnostics ---------------------------------------------
message("\n=== Selected number of factors (r) ===")
message("r = ", pilot$r.cv)

message("\n=== Pre-treatment fit (this is the direct analog of the Wald pre-test) ===")
# pilot$att is a plain (unnamed) vector paired POSITIONALLY with pilot$time
# (confirmed via direct object inspection -- names(pilot$att) is NULL).
# Should be ~0 across pre-treatment periods if the counterfactual fits well.
event_time <- pilot$time
pre_periods <- pilot$att[event_time < 0]
message("Pre-treatment ATT summary (should be ~0 across the board if fit is clean):")
print(summary(pre_periods))
message("\nPre-treatment RMSE (pilot$att, e<0): ", sqrt(mean(pre_periods^2, na.rm = TRUE)))
message("Pre-treatment periods available: ", length(pre_periods),
        " (range: ", paste(range(event_time[event_time < 0]), collapse = " .. "), ")")

message("\n=== Overall / average post-treatment ATT ===")
print(pilot$att.avg)

message("\nDone (pilot only, per plan). Outputs in ", OUT_DIR)
