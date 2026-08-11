# Advisor Briefing: Shift-Share IV Design Sketch

**Date:** 2026-08-04
**Purpose:** Detailed sketch of the shift-share (Bartik-style) instrument for discussion with Ybao — the strongest of the IV candidates surfaced today. Supersedes the diffusion/exposure instrument (`advisor_briefing_2026-08-04_iv-exposure-instrument-proposal.md`) in emphasis; that document is kept as-is and summarized below so the comparison is visible, not just asserted.

---

## 0. Why we moved away from the diffusion instrument

The originally-proposed instrument — share of topically/archetype-similar subreddits already banned by month *t* — has two problems that a shift-share design avoids:

1. **Exclusion restriction is structurally shaky.** Peer-ban exposure plausibly affects a subreddit's own engagement *directly* (platform-wide AI-content salience, or users migrating from banned peer subreddits into topically-adjacent ones), not just through that subreddit's own ban decision. This is exactly the spillover/SUTVA channel — and it's worth being precise about a subtlety: today's donut-design check *ruled out spillover as an explanation for the pre-trend itself*, but that does **not** clear the diffusion instrument's exclusion restriction. Those are related but distinct claims — "spillover doesn't explain why treated-vs-control pre-trends diverge" says nothing about "peer-ban exposure affects engagement only through a subreddit's own timing decision." The second claim is still untested and still the weak point.
2. **Needs new data.** Peer-ban-share-over-time is a real computation (nearest-neighbor definitions, cumulative peer adoption by month) that doesn't exist yet.

The shift-share design fixes both: the exclusion argument rests on a global product-launch date being exogenous to any single subreddit (a much easier sell than "peer bans don't spill over"), and the primary version needs **zero new data** — it's built entirely from files already on disk.

---

## 1. Exposure weight: two versions, both already in hand

**Primary — continuous, `sim_ai_reliant`.** Every subreddit already has a cosine-similarity score to the project's "AI-reliant" prototype description (`data/processed/subreddit_taxonomy_archetype_scores.csv`, computed 2026-07-27 for the taxonomy work, unrelated to any ban/engagement outcome). Distribution across all 35,578 classified subreddits: mean 0.188, SD 0.101, range [−0.155, 0.679]. This is a continuous, already-computed, independently-motivated exposure measure — not something hand-picked for this IV, which matters for the researcher-degrees-of-freedom objection a referee will raise first.

**Secondary/robustness — binary, Topic (28-cat Fiesler).** A priori high-AI-exposure topics (`Art`, `Image Sharing`, `Writing`, `Technology and Science`, `Humor`, `Entertainment` — chosen on mechanical grounds: image/text generation tools map onto these topics directly) vs. everything else. Coarser and requires a defensible a priori call, but useful as a robustness check that doesn't depend on the embedding-similarity methodology at all.

**One thing to flag to Ybao directly, not paper over:** `sim_ai_reliant` is computed from *current* (2025-02-retrieval-window) title/description text, not a true pre-treatment snapshot. The defense is that subreddit topical identity (r/Art is about art) is a slow-moving structural characteristic essentially unaffected by a content-moderation rule change, not a time-varying outcome — but this is an assumption, not a guarantee, and should be stated as one.

## 2. First-stage relevance check

**Design:** a discrete-time hazard specification on the risk set (subreddit-months where the unit hasn't banned yet, i.e. `t < g` or never-treated):

```
1(ban_it) = β · (Exposure_i × Shock_t) + subreddit or archetype FE + month FE + ε_it
```

estimated by OLS (linear probability) or logit, restricted to units still at risk at *t*.

- **Exposure_i** = `sim_ai_reliant_i` (or the Topic dummy, robustness).
- **Shock_t**: two versions worth running — (a) a step function from the known calendar-clustering dates already established today (0 before 2022-11-30 / ChatGPT launch, step up at GPT-4 2023-03-14, step up again at Midjourney v5 ~2023-04/05), or (b) a continuous monthly AI-salience index (Google Trends "ChatGPT"/"AI art" search volume — needs a fetch, no cluster required, feasible this session if wanted).
- **Diagnostics:** first-stage F-stat / partial R² (standard weak-instrument check — target >10 per Staiger-Stock rule of thumb, though shift-share literature has its own refinements here); sign check (higher exposure × higher shock should predict *higher* hazard of banning, consistent with the mechanism); a hazard-by-exposure-quartile plot over calendar time as the visual analogue of an event-study plot — does the *timing* of adoption visibly shift earlier for high-exposure subreddits once the shock hits, the same way our event-study plots show ATT shifting by event-time?

**Real complexity to flag, not hand-wave:** combining an instrument for *staggered adoption timing* with a Callaway-Sant'Anna-style *staggered-timing outcome model* is not an off-the-shelf textbook recipe — the standard 2SLS/control-function toolkit is built for a single treatment indicator, not a `(g,t)`-indexed cohort structure. Two paths, neither trivial: (a) use the instrument to predict a propensity/hazard of adoption per unit and reweight cohorts by predicted-vs-actual timing, or (b) simplify the outcome side to a binary "banned by mid-2023 vs. not" design, sacrificing the staggered richness for a cleaner just-identified 2SLS setup. This needs its own design discussion before implementation — flagging now rather than picking silently.

## 3. What a referee needs to see: GPI/BHJ-style validity checks, mapped to our setup

Shift-share instruments have two complementary modern validity frameworks — Goldsmith-Pinkham, Sorkin & Swift (2020, *AER*, "shares must be as-good-as-random") and Borusyak, Hull & Jaravel (2022, *ReStud*, "shocks must be as-good-as-random"). Both should be addressed; they fail in different ways.

**Goldsmith-Pinkham et al. (shares-exogeneity) checks:**

1. **Balance table**: does `sim_ai_reliant` (or the Topic dummy) correlate with predetermined covariates — `age_years`, `over18`, `is_restricted`, subreddit size — that could independently drive engagement trends? Directly reuses the infrastructure already built in `scripts/python/covariate_balance.ipynb`, just with exposure as the grouping variable instead of treatment status.
2. **Pre-shock placebo/pre-trend test**: does the *pre-ChatGPT* period (2022-06 to 2022-11, before the shock exists at all) already show differential trends by exposure level? If high-`sim_ai_reliant` subreddits were already trending differently before any AI product existed, the exposure measure is proxying for something else. This directly reuses today's near/far Wald-test machinery (`wald_test_helper.R`) — same mechanics, just splitting on exposure quartile instead of treatment status, restricted to the pre-shock window.
3. **Rotemberg weight decomposition**: identify which exposure categories are doing the most identifying work in the overall estimate, and specifically sanity-check that those categories (likely `Art`/`Image Sharing`) don't have a known idiosyncratic secular trend unrelated to AI (e.g., a documented Reddit-wide art-community controversy in the same window — worth cross-checking against the r/Art incident already noted in `did_credibility_verdict.md`, which could cut either way and needs to be addressed explicitly, not ignored).
4. **Leave-one-shock-out robustness**: does the estimate survive dropping any single product-launch event? Mirrors the leave-one-cohort-out decomposition already run today (`decompose_narrow_window_wald.R`) — same diagnostic logic, applied to shocks instead of treatment cohorts.

**Borusyak, Hull & Jaravel (shock-exogeneity) checks:**

5. **Quasi-random shock timing argument**: comparatively easy for us to argue — ChatGPT/GPT-4/Midjourney launch dates are global tech-industry product decisions, not responses to Reddit-specific dynamics. State this explicitly rather than assuming it's obvious.
6. **"Many shocks" requirement — an honest limitation, not a checkbox.** BHJ's asymptotic justification wants many quasi-random shocks; we credibly have only ~3-5 distinct, dateable AI-product events. A continuous shock (Google Trends index) manufactures more time-series variation but weakens the "sharp, clearly-exogenous event" argument that makes the discrete version credible in the first place — there's a real tension here between the two checks that should be presented to Ybao as a tradeoff, not resolved unilaterally.
7. **Inference**: shift-share designs need shock-level-clustered or shift-share-robust standard errors (Adão, Kolesár & Morales 2019) rather than the unit-clustered SEs used everywhere else in this project's `did` pipeline, since shared exposure to the same few shocks induces correlation across units. Flagged for implementation, not resolved here.

## 4. Net recommendation for the advisor conversation

Lead with GPI's share-exogeneity argument as the primary defense (our strongest card — `sim_ai_reliant` is a structural, pre-existing, independently-motivated measure) and treat BHJ's many-shocks requirement as an acknowledged limitation to discuss openly rather than paper over. The combination of a real, novel identification strategy and a genuinely thin number of shocks is exactly the kind of tradeoff worth Ybao's judgment before any implementation time goes in — same reasoning as why the IV question was raised before exhausting the cheaper diagnostic options earlier today.

## 5. Not yet done

No code written. No first-stage regression run. No Google Trends data pulled. No decision on the staggered-timing-outcome-model complexity in §2. All of the above is a design sketch for discussion, not a implementation plan awaiting execution.
