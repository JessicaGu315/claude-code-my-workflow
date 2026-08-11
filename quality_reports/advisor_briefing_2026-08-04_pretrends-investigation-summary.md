# Advisor Briefing: Pre-Trends Investigation — Summary of Findings

**Date:** 2026-08-04
**Purpose:** Summary of the design-credibility investigation for discussion with Ybao. Full technical log with every number and script: `scripts/R/_outputs/did_credibility_verdict.md`. Companion document on the IV option specifically: `advisor_briefing_2026-08-04_iv-exposure-instrument-proposal.md`.

---

## The problem

The first full pipeline run (2026-08-03) found that the Callaway–Sant'Anna pre-trends Wald test **rejects joint parallel trends at p≈0** for the pooled sample and 3 of 5 Community Archetypes (the other 2 are too small to test). This is not a null result about the research question — it's a design-credibility problem that has to be resolved *before* any point estimate can be trusted.

## What's been tested — eight methods, one conclusion

Every method below was chosen to be **mechanically distinct** from the others, so that agreement across them is real evidence, not one method's blind spot repeating. All eight leave the pooled and `affiliation_with_entity` far-period violation intact.

| # | Method | What it tests | Result |
|---|---|---|---|
| 1 | Doubly-robust covariates (`age_years + over18`) | Baseline spec | Rejects, p≈0 |
| 2 | 6-month anticipation window | Is it a last-minute anticipation effect? | Still rejects — violation lives too deep in the pre-period |
| 3 | Linear baseline-slope covariate | Does conditioning on each unit's own pre-trend fix it? | Still rejects |
| 4 | `gsynth` (interactive fixed-effects factor model) | Is there a common-factor structure a smarter model could absorb? | CV selects **zero** factors — no exploitable structure found |
| 5 | HonestDiD Δ^RM (relative magnitudes) | Does the one naively-significant cell survive a sensitivity bound? | No — breaks at the mildest possible setting |
| 6 | HonestDiD Δ^SD (smoothness) | Same question, different restriction family | No — same verdict, independently |
| 7 | Trajectory-shape control re-matching | Are we comparing treated units to the wrong controls (by outcome path)? | No change — re-matching by pre-period trajectory shape moves p-values by <10x, no qualitative change |
| 8 | Donut design (semantic near-neighbor exclusion) | Is a **different** mechanism — spillover contamination of the control pool — responsible instead? | No — survives even the most aggressive exclusion (76% of controls removed) |

**Where the violation lives:** extending the panel 6 months earlier (to 2022-06) showed the divergence is concentrated in the *far* pre-period — opening up 25+ months before treatment and closing gradually as the ban approaches — not a sharp move in the final months. That rules out anticipation as the mechanism. Five different outcome variables (posting, commenting, combined engagement, and two moderation/removal rates) all show the identical pattern, ruling out "it's specific to what we measure." Disaggregating a promising-looking narrow calendar window (Feb–Jul 2023, chosen to mimic a cleaner Stack Exchange comparison study) into individual monthly cohorts showed the apparent cleanliness was an averaging artifact — the violation is broad, not one bad cohort.

## Leading interpretation

**Reverse causality / selection into treatment timing** — moderators plausibly banned AI content *because* engagement was already declining, not the other way around. This was flagged as a live threat in the original 2026-07-25 research spec before any data existed. Methods #1–#6 above test and rule out explanations *within* the covariate-adjustment/factor-model family; #7–#8 specifically test and rule out *control-pool* explanations (general composition and spillover-specific contamination, respectively). Ruling out both directions of "maybe it's about which controls we picked" sharpens the case toward something about **which subreddits chose to adopt the ban**, not the comparison group.

## The descriptive pattern (not a causal claim)

Setting the design problem aside, the raw point-estimate pattern is worth reporting as a *pattern*, not a finding: **`content_generation` is positive across all three outcomes** (the only naively-significant cell in the whole study, `n_posts` ATT=178, CI [50, 306]), while **`topical_qa` and `learning_perspective_broadening` (the "knowledge/help"-type archetypes) are negative across all three** — the *opposite* direction from the original hypothesis (which predicted engagement up for knowledge/help, down for creative content). This pattern is **stable under a 6-month change in window start** (2022-12 vs. 2022-06) — every sign matches, magnitudes shift only modestly. Given the design problem above, this should not be reported as a causal result, but it is a consistent signal sitting underneath the identification problem, worth having in mind if the design gets fixed later.

## Still open

- **IV / diffusion-exposure instrument** — proposed as a structurally different identification strategy (doesn't require parallel trends at all, unlike everything above). Exclusion-restriction concern not yet resolved. Full proposal in the companion briefing — this is the one item explicitly meant for your input before any implementation time goes into it.
- **Synthetic DiD (`synthdid`)** — attempted today, not completed. The R package's core estimator only supports a single common adoption date, not our 27-cohort staggered design; a per-cohort-aggregated workaround was scoped, but the jackknife standard-error step proved too slow to even finish a single cohort in a reasonable time and was stopped. Not counted among the 8 methods above — genuinely unresolved, not a ninth confirmation.
- **AI-mention keyword-mining** (tests the reverse-causality mechanism directly, rather than its symptom) — script built and validated locally, blocked on you running the queued job on the Illinois Campus Cluster.
- **Publication-readiness gaps**, once/if the design problem is resolved: `biters` needs to go from 1,000 to 25,000; propensity-score overlap diagnostics haven't been run yet.

## For discussion

1. Is the evidence above (8 convergent methods) sufficient to treat reverse-causality/selection as established enough to warrant a design response, rather than further robustness checks in the same family?
2. Reaction to the IV proposal (separate document) as that design response — worth the exclusion-restriction risk, or is there a preferred alternative (e.g., an honest reframing of the paper's causal claims to something weaker but defensible)?
3. Priority on the AI-mention cluster job, given it tests the mechanism directly rather than another symptom of it.
