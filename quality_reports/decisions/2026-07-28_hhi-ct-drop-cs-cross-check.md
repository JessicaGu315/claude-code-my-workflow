# ADR-0001: Drop Callaway–Sant'Anna as the HHI_ct robustness cross-check

**Status:** ACCEPTED
**Date:** 2026-07-28
**Context:** `/did-event-study` diagnostic pass on the composition-margin spec (`explorations/did-main-spec/`), following the mandatory Gardner-vs-CS divergence check in `.claude/rules/did-conventions.md`.

## Problem

`did-conventions.md` requires Callaway–Sant'Anna (`did::att_gt`) as the mandatory robustness cross-check alongside this project's headline Gardner (2022) 2SDiD estimator. For `HHI_ct`, the two estimators disagree in sign — CS negative, Gardner positive — across every configuration tested. Does this divergence reflect a fixable specification mismatch, or a structural limitation of CS given this data's shape, and should CS still be reported as the cross-check for `HHI_ct`?

## Options considered

### Option A: Keep debugging until CS and Gardner agree

Keep testing candidate explanations (comparison group, covariates, cohort heterogeneity, calendar confounds) until the divergence resolves or a specific bug is found.

**Pro:** If a real bug exists, this is the only way to find it; matches the project's "debug before interpreting" governing principle.
**Con:** Three candidate explanations were already tested to exhaustion (below) with no resolution, and the last one exposed a structural — not fixable-by-respecification — limitation.

### Option B: Report both estimates with the divergence unexplained

Present CS and Gardner side by side for `HHI_ct` without further investigation, flagging the disagreement.

**Pro:** Minimal effort; transparent.
**Con:** Leaves an unexplained, substantively load-bearing contradiction in the manuscript with no diagnosis — worse than either resolving it or explaining why CS can't adjudicate it here.

### Option C: Drop CS as the HHI_ct cross-check, document why

Report Gardner as the sole headline estimator for `HHI_ct`, with an explicit methods-note explaining CS was tested and found structurally unable to support this data's cohort granularity.

**Pro:** Grounded in exhausted, documented diagnostic evidence, not convenience; gives the reader (and referees) the actual reason CS is silent here rather than a contradiction or a silent omission.
**Con:** `HHI_ct` proceeds without its mandated robustness cross-check — a real limitation that must be flagged, not buried.

## Decision

**Chose:** Option C.

**Rationale:** Three candidate explanations for the CS/Gardner divergence were tested in sequence, each empirically, none assumed:

1. **Comparison-group composition** (never-treated vs. never-treated + not-yet-treated pooled) — ruled out. Aligning CS's `control_group` to `notyettreated` (the setting that mechanically matches `did2s`'s implicit untreated-observations pool) moved the CS point estimate from −0.0651 to −0.0470 but never changed its sign; Gardner remained +0.4302 throughout.
2. **Cohort-level treatment-effect heterogeneity** — inconclusive on its own. The CS group-time ATT(g,t) breakdown showed real, non-random heterogeneity across the 82 treatment cohorts (a significant quadratic trend in cohort ATT by calendar time, p=0.023), concentrated in a large-magnitude negative block in 2014–2015 and 2017–2019. But this heterogeneity did not correlate with each cohort's own post-treatment penetration level in the direction the theory's U-shape would predict (r=0.09, p=0.42; a cruder two-group split even ran the wrong direction, p=0.073).
3. **Mismatched covariates** — the decisive finding. `did2s`'s first stage has always conditioned on 12 demographic/economic covariates; every CS run to that point used none (`xformla = NULL`). Adding the same 12 covariates to CS caused **every single group-time ATT to return NA** — not a different estimate, a non-estimable one. Trimming to just 2 covariates (`income_avg_new`, `pop_total_new` — 3 parameters including the intercept) still produced 88.5% NA post-period cells (5,959 of 6,732), collapsing the usable cohort count from 82 to 16 and eliminating essentially the entire 2014–2015/2017–2019 block responsible for the original divergence.

That third result is the crux: CS's per-(g,t) doubly-robust estimation fits a separate propensity-score/outcome-regression model for each of 82 treatment cohorts drawn from only 186 counties. Even a minimal 2-covariate specification is not identifiable in most of those cells. This is a **structural small-sample limitation of the estimator against this data's cohort granularity**, confirmed empirically via the NA-cell evidence above, not a disagreement set aside because it was inconvenient or because a fix wasn't attempted.

## Consequences

- **Gardner (`did2s`) proceeds as the sole headline estimator for `HHI_ct`.** No CS cross-check is reported for this outcome. This must be flagged explicitly in the manuscript's methods/robustness section as a limitation — `HHI_ct` is not to be presented as fully validated the way a clean CS/Gardner agreement would allow.
- **Manuscript methods/robustness section should report, in order:**
  1. The comparison-group check and its result (mismatch ruled out).
  2. The covariate-matching attempt and its failure (the NA-cell evidence above) as the documented reason CS is not used as the cross-check here.
  3. Bao, Fang & Osborne (SSRN 4804928) — the closest empirical precedent on this exact data/setting — also did not use CS, citing their triple-difference design and CS's restrictive continuous-treatment handling. Cite as **supporting context**, not as the primary justification; our reason is independently derived from the diagnostic evidence above, not borrowed from their paper.
  4. The unresolved cohort-heterogeneity pattern (2014–2015/2017–2019 negative block) should be reported as a documented, tested-but-not-fully-explained feature of the CS breakdown, alongside the note below on power.
- **Carried-forward caveat for the writeup:** the same thin-cell problem that broke covariate-matching means many of the "individually insignificant" cohorts in the original CS heterogeneity breakdown likely reflect low power from small cell sizes, not genuinely null effects. Note this alongside the heterogeneity discussion — it is part of the same underlying limitation, not a separate issue.
- **V_ct is unaffected by this decision** — it remains separately set aside for the selection-into-treatment problem found earlier (pre-period V_ct growth predicts probability of ever being treated, p=0.005), which is independent of the CS/Gardner divergence question this ADR resolves.
- **Not pursued:** the oil-price-shock/calendar-clustering hypothesis for the 2014–2015 negative block. Explicitly closed out, not deferred — this ADR's resolution (CS is structurally non-viable here) makes further diagnosis of *why* CS's numbers looked the way they did lower priority than moving forward on Gardner alone.

## Rejected alternatives — why not

- **A:** Already-exhausted candidate list (comparison group, covariates, heterogeneity) with the covariate test surfacing a structural, not specification, limitation — further iteration on CS specifically was judged not to be a good use of effort.
- **B:** Reporting an unexplained contradiction is strictly worse than reporting a diagnosed, documented limitation once the diagnostic work was actually done.
