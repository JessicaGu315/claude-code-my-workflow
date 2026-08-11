# Generative AI, Platform Stances, and Content Creator Behavior

**Authors:** Hongxian Huang, Runshan Fu, Anindya Ghose
**Source:** SSRN Working Paper 4670714 (53 pages, read in full)

---

## 1. Research Question

How do content creators respond to the **AI stance** signaled by a platform's *focal policy decision* about Generative AI — as distinct from the mechanical availability of an AI tool or the formal enforcement of a rule? The paper defines "stance" as operational shorthand for what a focal policy signals about AI's role on the platform (on a pro-AI ↔ anti-AI spectrum), drawing on institutional signaling theory (Spence 1973, Connelly et al. 2011) and platform psychological-contract theory (Rousseau 1989). Three research questions: (1) how do creators respond to AI stances signaled by platform policy; (2) what drives these responses (mechanisms — tool-specific reaction vs. stance-signal interpretation); (3) how do responses vary across creator segments (heterogeneity). This matters because Generative AI systems depend on human-created content for training, so understanding what drives creators away (or retains them) has both platform-design and AI-supply-chain implications.

## 2. Audience

Marketing / Information Systems / platform-economics scholars working on the creator economy, platform governance, and the economic impact of generative AI. Cites and positions itself relative to *Marketing Science*, *Information Systems Research*, *Management Science* literatures (creator economy: Bleier et al. 2024, Peres et al. 2024; AI governance: Hanisch et al. 2023, Kathuria et al. 2026; AI-content platform policy: Lloyd et al. 2025 on Reddit AI-content community rules, Wittenberg et al. 2025 on AI-labeling). Likely targeting a top marketing/IS journal.

## 3. Method / Identification Strategy

**Setting — two separate natural experiments on Chinese visual-arts platforms, analyzed independently (never pooled):**
- **Lofter** (NetEase, est. 2011; painting-community subsample used): launched a full-featured AI image generator ("Profile Picture Generator," Midjourney-like) on **March 6, 2023** → signals a **pro-AI stance**. The tool was withdrawn within **one week** (by March 8), yet the treatment analyzed is the launch/signal itself, not continued tool access.
- **Graffiti Kingdom** (~20-year-old illustrator platform): announced a **prohibition** of AI-generated artwork on **February 22, 2023**, reviewed all prior uploads, banned violators (fewer than 0.05% of users actually restricted) → signals an **anti-AI stance**.

**Core identification challenge:** Both policies were rolled out platform-wide and simultaneously to all users — there is no naturally untreated cross-sectional control group in calendar time.

**Solution — Temporal Causal Inference (TCI) framework** (Turjeman and Feinberg 2023, originally developed for measuring behavioral change after a data breach):
- Shifts the unit of comparison from **calendar time** to **platform tenure time** (months since a creator's first post).
- Cohort *i* = creators whose first post was *i* months before the treatment date. Retained cohorts: 8–55 (Lofter), 7–42 (Graffiti Kingdom), covering >75% of each platform's creators (very early/very late cohorts excluded for insufficient pre-period).
- For each **treated** cohort *i*, the **control group** pools cohorts that joined **3–7 months earlier** (i+3 … i+7) — creators who reached the *same tenure point* before the policy took effect, observed in their own (necessarily untreated) window at matching tenure.
- Only treatment–control pairs passing **both** a Kolmogorov–Smirnov (KS) distributional-similarity test **and** a Granger-causality test (checking for SUTVA/interference violations between cohorts) are retained. All cohort pairs pass KS; a handful fail Granger and are dropped (minimal sample-size impact).
- Each treated cohort contributes *i* pre-treatment tenure periods + 3 post-treatment periods; each matched control cohort contributes a tenure-aligned window of the same length, entirely pre-dating the actual policy. Each creator belongs to exactly one cohort.

**Estimating equation** (per treated cohort *j*, aggregated across cohorts by cohort-size weighting):
```
Y_it = μ_i + λ_t + Σ_{m=1}^{3} τ_jm (Treat_i × PostMonth_mt) + ε_it
```
- Y_it = log(Num of Works + 1), creator-month level; μ_i = creator FE; λ_t = tenure FE; SEs clustered at creator level.
- Also estimated: (a) pooled DiD (single Post indicator → canonical ATT) and (b) full event-study with lead/lag indicators for every tenure period (pre-trend visualization).
- **Cross-cohort aggregation formula:** τ̄_m,treated = Σ_j (num_j / Σ num_i) τ̂_jm, a cohort-size-weighted average of cohort-specific DiD estimates, with an analytically combined variance (cross-cohort dispersion + each cohort's own sampling variance) — conceptually parallel to Callaway–Sant'Anna's ATT(g,t) aggregation, though derived independently for the TCI cohort-pair design.

**Identification assumptions, framed explicitly under the Rubin (1980) potential-outcomes framework:**
1. **SUTVA** — no interference between units, no hidden treatment versions. Addressed via the Granger-causality screen (drops cohort pairs where earlier entrants' behavior predicts later entrants' behavior) and by manually verifying no other confounding platform actions or competitor-platform AI policies occurred in the event window (checked 5 competitor platforms: ZCOOL, Mihuashi, bcy.net, huaban.com, duitang.com).
2. **Conditional independence** (treatment/control comparability) — validated via the KS test on cumulative pre-treatment upload trajectories.
3. **Overlap** — trivially satisfied since every creator in-sample is eventually treated, just at different tenures.
4. **Parallel trends** — validated via full event-study: pre-treatment coefficients are small (|coef| < 0.011) and statistically indistinguishable from zero for both platforms (Appendix Table D.1, 7 pre-treatment lags shown).
5. **Policy-timing exogeneity** — a **discrete-time hazard/logit regression** (Kooperberg et al. 1995) at the platform-month level (N=31 months per platform) regresses a policy-adoption dummy on *lagged levels, 6-month rolling trends, and 6-month rolling volatility* of platform-total posts/likes/reviews. **All coefficients statistically insignificant** for both platforms — no evidence that pre-event activity dynamics predicted adoption timing, a stronger falsification test than a visual pre-trend check alone.
6. **Cross-platform contamination / multi-homing check** — only 96 of ~197,771 Lofter creators (~0.05%) ever disclosed a Graffiti Kingdom account (vs. 16,868 disclosing Weibo), ruling out substantial SUTVA violation from users straddling both treated/control platforms during the overlapping event windows.

**Signaling-vs-direct-effect decomposition** (a sign-restriction + timing argument, not a separate estimator): 
- *Lofter:* tool availability should have a non-negative direct effect (free disposal); the tool was pulled within a week, so any direct mechanical effect should not operate past month 1 — yet the **negative effect grows** through months 2–3 → implies a negative **signaling** effect dominates.
- *Graffiti Kingdom:* the prohibition's direct effect is plausibly non-positive (bans <0.05% of users, doesn't change the environment for non-violators); observed **positive** effect → implies a positive **signaling** effect. A "reduced competition from banned users" alternative channel is ruled out by checking weekly platform-level upload data for a dip-and-rebound pattern (none found).

**Robustness (extensive, Appendix G):**
- Alternative estimator within TCI: **Generalized Synthetic Control** (Xu 2017) — directionally consistent (though pre-treatment fit imperfect, noted candidly).
- Alternative identification strategies *not relying on TCI at all*: **Regression Discontinuity in Time** (Cavusoglu et al. 2016; Hausman and Rapson 2018) using calendar time as the running variable, 3-month bandwidth — Lofter discontinuity −0.1144***, Graffiti Kingdom +0.0103***; and a **Panel Difference / long-difference estimator** (Goldberg et al. 2024) using each creator's own prior-year (2022) calendar-month observations as the control for 2023 — both corroborate main results.
- **log(Y+1) "log-like" transformation critique** (Chen and Roth 2024) addressed via: alternative log offsets (+2/+3/+4), a binary "Active" outcome, and Poisson pseudo-maximum-likelihood (PPML) estimation — all consistent.
- Sample-selection checks: excluding super-users (top 1% by volume), alternative control-cohort windows (nearby i+6→i+10; no-common-calendar-period i+11→i+15, designed to remove any possibility of contemporaneous cross-cohort spillover), and restricting to the 24 most recent pre-treatment cohorts.
- Extended post-treatment horizon to 6 months — effects remain significant and same-signed throughout for both platforms.

## 4. Data

**Lofter:** Painting-community subsample only (since the AI tool primarily affects visual artists). Final TCI estimation sample: **5,245,026 creator-month observations, 140,061 creators**; full (pre-TCI-restriction) sample: 197,771 artists, 10,240,721 artwork posts, Jan 2020–Dec 2023. Additionally, **1,518,242 non-work (text) posts** collected for the mechanism/text analysis.

**Graffiti Kingdom:** All active creators, Jan 2019–Dec 2023. Final TCI estimation sample: **791,737 creator-month observations, 24,178 creators**; full sample: 42,418 artists, 711,381 artwork posts. No non-work-post feature exists on this platform, so no analogous text-based mechanism/AI-sentiment analysis is possible here.

**Unit of observation:** creator-month, with "month" standardized as a 28-day (4-week) period rather than a calendar month, for consistent comparison windows.

**Key variables:** *Num of Works* (count of uploads per creator-month; heavily right-skewed/zero-inflated — Lofter mean 1.572, max 14,726); *Active* (binary ≥1 upload); *like_avg*, *review_avg* (time-invariant lifetime engagement/popularity proxies).

**Data collection:** Lofter scraped via the "painting" tag (most exhaustive visual-arts tag) plus each artist's full homepage history. Graffiti Kingdom scraped via its "New Works Today" index (~40,000 historical pages) plus artist homepages.

## 5. Statistical Methods

- Primary: two-way fixed-effects DiD (creator FE + tenure FE), clustered SEs at creator level, cohort-size-weighted aggregation across treatment-control cohort pairs.
- Full event-study with lead/lag tenure-month indicators for pre-trend visualization and formal parallel-trends testing.
- Generalized Synthetic Control (Xu 2017) as an alternative TCI estimator.
- Regression Discontinuity in Time and Panel Difference Estimator as alternative, non-TCI identification strategies.
- PPML and binary-outcome models as functional-form robustness (addressing Chen and Roth 2024's log(Y+1) critique).
- Discrete-time hazard/logit regression (Kooperberg et al. 1995) for a formal policy-timing-exogeneity test.
- LLM-assisted text classification (GPT-4o-mini) for the mechanism analysis: attitude/relevance detection, valence classification (pro/anti/neutral/mixed), and primary-reason extraction — validated against gold labels from 11 human annotators (art-academy graduate students) via majority vote across 3 datasets of ~100 posts each. Inter-annotator Fleiss' κ = 0.77 / 0.55 / 0.68; LLM-vs-gold accuracy = 0.94 / 0.92 / 0.81.
- Separate rule-based (keyword/context, non-LLM) classification of March-2023 posts into "targets the tool directly" / "targets the platform's policy/stance" / "general AI anxiety" categories — used as the key evidence for the signaling-vs-tool argument.
- Heterogeneity: median-split subgroup DiD (popularity, tenure, multi-homing, AI-sentiment) plus a popularity-quartile analysis to check for non-linearity/competitive-reallocation effects.

## 6. Findings

- **Lofter (pro-AI signal), canonical ATT:** Treat×Post on log(Num of Works+1) = **−0.0936*** (SE 0.0056)**. Time-varying: Month 1 −0.0520***, Month 2 −0.1154***, Month 3 −0.1134*** — effect grows from month 1 to 2 and persists at similar magnitude through month 3, and (extended-horizon check) remains significant and negative through **6 months** post-launch, even though the tool itself was withdrawn within a week.
- **Graffiti Kingdom (anti-AI signal), canonical ATT:** Treat×Post = **+0.0224*** (SE 0.0041)**. Time-varying: Month 1 +0.0267***, Month 2 +0.0254***, Month 3 +0.0150*** — positive but shrinking; event-study coefficients become statistically insignificant in later periods (interpreted as "positive, at least in the short run"), though the 6-month extended-horizon DiD specification remains significant throughout.
- Pre-treatment event-study coefficients are small and statistically insignificant for both platforms, supporting parallel trends.
- **Mechanism (Lofter non-work-post text analysis):** ~75% of AI-related posts express negative attitudes. Top 3 resistance reasons: Replacement Risk 26.19% (392 posts), Low Quality 24.65% (369), Copyright Infringement 18.90% (283), out of 1,497 negative posts.
- **Signal-vs-tool decomposition** (376 negative posts, March 2023): only **7.18%** target the AI feature itself directly; **49.73%** target the platform's policy decision or the stance it communicated; **43.09%** express general AI anxiety not specific to either. This is the paper's central evidence that stance-signaling, not the tool's mechanics, drives the effect.
- **Heterogeneity (Lofter):** higher-popularity, multi-homing, and AI-averse (previously anti-AI-sentiment) creators show significantly **larger** activity declines; longer-tenure creators show **smaller** declines. The popularity effect is monotonic across quartiles (Q4 largest/most persistent decline; even Q1 shows a modest negative effect, ruling out competitive-reallocation benefits for low-popularity creators).
- **Heterogeneity (Graffiti Kingdom):** positive effects across all subgroups, but popularity/tenure differences are not statistically distinguishable (limited heterogeneity, plausibly a power issue given the smaller sample).
- Robustness: all alternative estimators (GSC, RDiT, Panel Difference Estimator), functional forms (PPML, binary outcome, alternative log offsets), and sample restrictions (excluding super-users, alternative control-cohort windows, restricting to recent cohorts) yield qualitatively consistent results.
- Hazard regression for policy-timing exogeneity: all coefficients insignificant for both platforms — no evidence that pre-period engagement trends/volatility predicted adoption timing.

## 7. Contributions

1. First causal evidence that the **stance signaled by** a platform's AI policy decision — not just the tool's mechanical availability or the rule's enforcement — shapes creator behavior. Demonstrated via (a) effect persistence after tool removal (Lofter), (b) large effects despite minimal enforcement (<0.05% of users banned on Graffiti Kingdom), and (c) direct textual evidence that ~50% of negative reactions target the policy/stance vs. only ~7% targeting the tool itself.
2. First systematic taxonomy of *why* creators resist Generative AI on visual-arts platforms (replacement risk, low quality, copyright infringement), built via LLM-assisted content analysis validated against human coders.
3. Heterogeneity results identify which creator segments are most likely to depart after a pro-AI signal (high-popularity, multi-homing, AI-averse) — directly actionable for platform policy design (sentiment monitoring, phased rollout, opt-out mechanisms).
4. Methodological contribution: extends/validates the Temporal Causal Inference framework (Turjeman and Feinberg 2023) as a solution for platform-wide, simultaneously adopted policies with no untreated cross-sectional control group, cross-validated against RDiT, Panel Difference Estimator, and Generalized Synthetic Control.

## 8. Replication Feasibility

**No data or code availability statement appears anywhere in the 53-page document** (main text or the eight online appendices A–H). The paper does include a "Funding and Competing Interests" statement (no funding, no conflicts) immediately preceding the References, but nothing about data/code sharing. Because the underlying data are proprietary scrapes of two Chinese platforms' user-generated content — collected via direct web-scraping of platform pages rather than an official API — and no repository, DOI, or replication-package reference is mentioned, **replication is very likely not currently publicly feasible**. This is a working paper on SSRN, not yet in a journal's DCAS/data-editor pipeline that would mandate such a statement, so the absence should be read as "not yet provided" rather than a confirmed refusal.

---

## Relevance to the Reddit AI-Ban DiD Project (staggered adoption, Callaway–Sant'Anna, persistent pre-trend, shift-share IV work)

This paper's setting differs fundamentally from the Reddit project: here, treatment hits the **entire platform simultaneously** (not staggered across units), and the paper manufactures a comparison group by re-indexing time to **creator tenure** rather than exploiting staggered adoption timing across independent units the way Callaway–Sant'Anna does for the Reddit subreddit-level AI bans. So the TCI framework itself is not a drop-in substitute for CS estimation. That said, several ideas are directly borrowable:

1. **Policy-timing exogeneity via hazard/duration regression (Appendix E)** is the most valuable transferable technique. Instead of (or in addition to) a standard event-study pre-trends plot, this paper runs a discrete-time hazard model regressing the adoption/treatment indicator on **pre-period levels, trends, AND volatility** of the outcome. This is a stronger, more direct test of "did subreddits with particular pre-trends get banned earlier?" than an event-study visual check alone — and it maps directly onto the Reddit project's persistent pre-trend problem. Running "AI-ban timing ~ pre-ban subreddit activity level + trend + volatility" would formally test the selection-on-trends story suspected to be driving the pre-trend issue, complementing (or motivating) the shift-share IV work already underway.

2. **Direct-effect vs. signaling-effect decomposition via sign restrictions + timing** is a reusable interpretive/falsification device requiring no new estimator: if a policy's active/enforced window is short but the estimated effect persists well beyond it, that persistence is itself evidence the effect isn't purely mechanical. This framing (already reflected in the Reddit project's diffusion/shift-share IV framing of "signal vs. mechanism") could be strengthened by an explicit sign-restriction argument analogous to this paper's Lofter/Graffiti Kingdom logic.

3. **Multi-homing / cross-boundary contamination check** — this paper explicitly checks for user overlap between its two focal platforms via self-disclosed accounts (only 0.05% overlap) to rule out a SUTVA violation. An analogous check for the Reddit project — whether users of banned subreddits migrate into or already multi-home with control (non-banned) subreddits — would be a useful robustness cross-check if not already done, since AI-ban-driven migration into "control" subreddits would bias the control-group counterfactual.

4. **Chen and Roth (2024) log(Y+1) critique** is handled here via three complementary approaches (alternative offsets, binary outcome, PPML) — worth confirming the Reddit project's own log-transformed engagement outcomes have been stress-tested the same way if not already.

5. **Cohort-weighted aggregation formula** for combining many small treatment-control cohort-pair DiD estimates into one overall ATT (with a variance term combining cross-cohort dispersion and each cohort's own sampling variance) is conceptually adjacent to — though independently derived from — Callaway–Sant'Anna's ATT(g,t) aggregation; unlikely to be directly useful given the Reddit project already uses CS, but the explicit variance-decomposition formula could be a useful sanity-check reference.

6. **No shift-share/diffusion IV or instrument construction appears anywhere in this paper.** Its identification is entirely DiD/TCI/RDiT-based; it offers no analogous instrument design for the Reddit project's shift-share IV work.
