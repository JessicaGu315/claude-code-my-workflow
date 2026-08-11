# Advisor Briefing: Taxonomy Status + Open Estimation-Design Questions

**Date:** 2026-07-28
**Purpose:** Summary for discussion with Ybao. No resolutions proposed below — decisions pending.

---

## A. Four open estimation-design questions

1. **How do `topic` (Fiesler, 28 categories), `dominant_archetype` (Prinster/Keegan, 5 categories), and `ai_reliant` enter `xformla`?** Not decided — options range from a full 28-level topic factor to a reduced/collapsed set; discrete archetype categories vs. their continuous similarity scores.

2. **Is `ai_reliant` pooled into the primary ATT, or stratified out?** The hypothesis predicts an opposite-signed effect for ai_reliant subreddits vs. knowledge/help-type ones. Pooling them into a single average could bias or mask both signals. Not decided.

3. **Mechanics of the heterogeneity cut.** Separate `att_gt()` calls per category subsample, vs. one call with category interaction terms. Not decided.

4. **Confidence-floor handling for ambiguous archetype assignments.** Across the 1,236 classified treated subreddits, the median gap between the top-scoring archetype and the runner-up is only 0.021 (cosine similarity); even at a generous 0.05 gap threshold, ~82% of assignments are "ambiguous" (no clear single winner). No decision on whether to exclude ambiguous units from the heterogeneity cut, weight by confidence, or use the continuous scores directly instead of the discrete `dominant_archetype` label.

---

## B. Two new findings from today's diagnostics (read-only; no design changes made)

**1. Treated vs. control-pool imbalance on Topic/Archetype — real, not noise.**
Comparing the 1,236 classified treated subreddits against the screened control pool (n=34,062; excludes `subreddit_type == "user"`, `quarantine == True`, and all 1,329 treated subreddits):

- Treated subreddits over-index sharply on **Art** (10.8% vs. 3.8% in the pool, 2.85x) and **Content Generation** archetype (23.3% vs. 14.1%, +9.2pp).
- Treated under-index on **Local, News, Sports, Business and Organizations, Health, Drugs** topics (each 0.28x–0.49x the pool rate) and on **Affiliation with an Entity** archetype (43.9% vs. 50.4%, −6.6pp).
- Both directions are substantively sensible (AI-content rules concentrate in Art/Celebrity/content-generation communities, per Lloyd et al. 2025's own finding) — this is a real compositional difference between treated and control, supporting a case for including Topic/Archetype in `xformla` rather than an artifact to explain away.
- The ambiguity issue in item A.4 is **not** treated-specific: the confidence-gap distribution is nearly identical between treated and control pool (median gap 0.021 vs. 0.023).

**2. Non-English subreddits show a real Archetype-specific score penalty, and treated/pool differ in language composition.**
- Treated subreddits are 2.5% non-English; the control pool is 8.6% non-English — a real compositional difference between the two groups.
- **Archetype** top-1 similarity is meaningfully lower for non-English text in both groups: treated English mean 0.242 vs. non-English 0.134 (−0.108); pool 0.235 vs. 0.130 (−0.105).
- **Topic** similarity is essentially unaffected: treated diff −0.001 (negligible); pool diff +0.026 (small). The 28 Topic prototypes are bare single/two-word labels; the 5 Archetype prototypes are full English paragraph definitions, which appears to be why only the Archetype axis is sensitive to non-English input.
- Full detail: `quality_reports/diagnoses/2026-07-28_taxonomy-balance-and-language.md`.

---

*No pipeline or design changes were made in producing this briefing or the underlying diagnostics.*
