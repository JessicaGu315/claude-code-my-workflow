# =============================================================================
# entropy_balance_pretrends.R — A genuinely different control-weighting
# paradigm: entropy balancing (Hainmueller 2012, via WeightIt::weightit,
# method="ebal") instead of another K-nearest-neighbor variant.
#
# Three K-NN-family control-selection approaches have already been tried and
# all left the pre-trend intact: covariate/topic K-NN (original pool),
# trajectory-shape K-NN (match_control_trajectory.py), and donut/semantic
# exclusion (flag_semantic_near_neighbors.py) -- see did_credibility_verdict.md
# addenda. All three make a DISCRETE choice (include/exclude specific
# controls) based on DISTANCE to individual treated units.
#
# Entropy balancing is mechanically different: every control gets a
# CONTINUOUS weight, chosen so the WEIGHTED control sample's covariate means
# exactly match the treated sample's means (maximum-entropy reweighting --
# stays as close to uniform weights as the exact-balance constraint allows,
# unlike raw IPW which can concentrate weight on a few controls). No
# nearest-neighbor distance metric, no discrete inclusion/exclusion.
#
# Balance targets: the same 6-month (Jun-Nov 2022) pre-treatment trajectory
# already used for trajectory-matching (log1p(unique_active_users) per
# month, guaranteed pre-treatment for the whole primary sample) + age_years
# + over18 (the project's standard xformla covariates) -- so this tests
# whether EXACT moment-balance on the pre-period trajectory (not just
# nearest-neighbor proximity to it) changes the pre-trends result.
#
# Weights computed ONCE per subreddit (cross-sectional, ATT estimand:
# treated weight=1, controls entropy-balanced to match treated means) and
# passed to att_gt() via weightsname -- same DR xformla spec as every other
# check today, entropy weights are an ADDITIONAL layer on top, not a
# replacement.
#
# Standalone -- NOT wired into 00_run_all.R.
# =============================================================================

suppressPackageStartupMessages({
  library(here); library(dplyr); library(did); library(WeightIt)
})

PROJECT_SEED <- 20260805L
set.seed(PROJECT_SEED)

OUT_DIR <- here("scripts", "R", "_outputs", "entropy_balance")
dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)
fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

source(here("scripts", "R", "wald_test_helper.R"))

WINDOW_START <- "2022-06"
WINDOW_END   <- "2025-02"

message("=== Loading + building extended panel (", WINDOW_START, " .. ", WINDOW_END, ") ===")
source(here("scripts", "R", "01_load.R"))
source(here("scripts", "R", "02_clean.R"))

# ---- Build cross-sectional balance dataset (one row per subreddit) ---------
baseline_months <- 1:6  # t=1..6 = 2022-06..2022-11, pre-treatment for the whole sample
baseline_wide <- analysis %>%
  filter(t %in% baseline_months) %>%
  mutate(log_uau = log1p(unique_active_users)) %>%
  select(subreddit_id, t, log_uau) %>%
  tidyr::pivot_wider(names_from = t, values_from = log_uau, names_prefix = "baseline_m")

cross_sec <- analysis %>%
  distinct(subreddit_id, group, age_years, over18, dominant_archetype) %>%
  left_join(baseline_wide, by = "subreddit_id") %>%
  mutate(treat = as.integer(group == "treated"))
stopifnot("missing baseline months after pivot" = !anyNA(cross_sec %>% select(starts_with("baseline_m"))))

message("Cross-sectional balance dataset: ", nrow(cross_sec), " subreddits (",
        sum(cross_sec$treat), " treated, ", sum(1 - cross_sec$treat), " control)")

# ---- Entropy balancing (WeightIt, method="ebal", ATT estimand: controls
# reweighted to match treated on the balance formula; treated weight=1) ------
balance_formula <- as.formula(
  paste("treat ~", paste(c(paste0("baseline_m", baseline_months), "age_years", "over18"), collapse = " + "))
)
message("\nBalance formula: ", deparse(balance_formula))

t0 <- Sys.time()
w_out <- weightit(balance_formula, data = cross_sec, method = "ebal", estimand = "ATT")
message("weightit() elapsed: ", round(as.numeric(Sys.time() - t0, units = "secs"), 1), " sec")
saveRDS(w_out, file.path(OUT_DIR, "weightit_object.rds"))

cross_sec$ebal_weight <- w_out$weights
message("\nWeight summary (controls only -- treated weight is fixed at 1):")
print(summary(cross_sec$ebal_weight[cross_sec$treat == 0]))

# Balance check: weighted control means vs. treated means on every balance
# variable -- should now match closely/exactly by construction if ebal
# converged (cobalt's own diagnostic, bundled with WeightIt).
bal_tab <- cobalt::bal.tab(w_out, un = TRUE)
print(bal_tab)
write.csv(as.data.frame(bal_tab$Balance), file.path(OUT_DIR, "balance_check.csv"), row.names = TRUE)

# ---- Merge weights into the panel (constant per subreddit across all t) ----
analysis <- analysis %>% left_join(cross_sec %>% select(subreddit_id, ebal_weight), by = "subreddit_id")
stopifnot("ebal_weight has NAs after merge" = !anyNA(analysis$ebal_weight))

archetype_levels <- sort(unique(analysis$dominant_archetype))
archetype_subsets <- setNames(
  lapply(archetype_levels, function(a) analysis %>% filter(dominant_archetype == a)),
  archetype_levels
)

XFORMLA <- ~ age_years + over18
BITERS <- 1000L
OUTCOMES <- c("unique_active_users", "n_posts")
GROUPS <- c("pooled", "affiliation_with_entity", "content_generation", "learning_perspective_broadening")
group_data <- c(list(pooled = analysis), archetype_subsets[intersect(names(archetype_subsets), GROUPS)])
group_data <- group_data[GROUPS]

NEAR <- -6:-2
FAR_MAX <- -7

run_one <- function(label, data, yname) {
  message(sprintf("[%s / %s] att_gt (entropy-balanced weights)...", label, yname))
  n_units <- length(unique(data$subreddit_id))
  out <- tryCatch(did::att_gt(
    yname = yname, tname = "t", idname = "subreddit_id", gname = "g",
    xformla = XFORMLA, data = data, panel = TRUE, weightsname = "ebal_weight",
    control_group = "notyettreated", est_method = "dr", base_period = "universal",
    bstrap = TRUE, cband = TRUE, biters = BITERS, clustervars = "subreddit_id"
  ), error = function(e) { message("  ERROR: ", conditionMessage(e)); NULL })
  if (is.null(out)) return(list(label = label, yname = yname, ok = FALSE))

  agg_dynamic <- aggte(out, type = "dynamic", bstrap = TRUE, biters = BITERS, na.rm = TRUE)
  full_pretrend_p <- tryCatch({
    v <- as.numeric(out$Wpval); if (length(v) == 0) NA_real_ else v
  }, error = function(e) NA_real_)

  IF <- agg_dynamic$inf.function$dynamic.inf.func.e
  near_idx <- which(agg_dynamic$egt %in% NEAR)
  far_idx  <- which(agg_dynamic$egt <= FAR_MAX)
  near_test <- wald_test(agg_dynamic$att.egt[near_idx], IF[, near_idx, drop = FALSE], n_units)
  far_test  <- wald_test(agg_dynamic$att.egt[far_idx],  IF[, far_idx,  drop = FALSE], n_units)

  list(label = label, yname = yname, ok = TRUE, n_units = n_units,
       att_gt = out, agg_dynamic = agg_dynamic, full_pretrend_wald_p = full_pretrend_p,
       near_test = list(p = near_test$p, W = near_test$W, n_periods = length(near_idx)),
       far_test  = list(p = far_test$p,  W = far_test$W,  n_periods = length(far_idx)))
}

results <- list()
for (label in names(group_data)) {
  for (yname in OUTCOMES) {
    key <- paste(label, yname, sep = "__")
    results[[key]] <- run_one(label, group_data[[label]], yname)
    saveRDS(results[[key]], file.path(OUT_DIR, paste0("ebal_", key, ".rds")))
  }
}

summary_table <- do.call(rbind, lapply(results, function(r) {
  if (!isTRUE(r$ok)) return(data.frame(label = r$label, yname = r$yname, n_units = NA,
                                        full_pretrend_wald_p = NA, near_wald_p = NA, far_wald_p = NA))
  data.frame(label = r$label, yname = r$yname, n_units = r$n_units,
             full_pretrend_wald_p = round(r$full_pretrend_wald_p, 4),
             near_wald_p = round(r$near_test$p, 4), far_wald_p = round(r$far_test$p, 4))
}))
write.csv(summary_table, file.path(OUT_DIR, "entropy_balance_summary.csv"), row.names = FALSE)
message("\n"); print(summary_table, row.names = FALSE)

message("\nDone. Outputs in ", OUT_DIR)
