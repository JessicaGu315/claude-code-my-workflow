# Extraction Notes: ssrn-4670714 "Generative AI, Platform Stances, and Content Creator Behavior"

Authors: Hongxian Huang, Runshan Fu, Anindya Ghose
Batches read so far: pp1-4, pp5-8, pp9-12, pp13-16, pp17-20, pp21-24 (pages 1-24, through Conclusion + start of References)

## 1. Research Question
How do content creators respond to the AI *stance* signaled by a platform's focal AI policy decision (as opposed to the mechanical tool/enforcement itself)? Three RQs: (1) how do creators respond to AI stances signaled by platform policy; (2) what drives these responses (mechanisms); (3) how do responses vary across creator segments (heterogeneity). "Stance" = operational shorthand for what a focal policy signals about AI's role on the platform (pro-AI vs anti-AI), drawing on institutional signaling theory (Spence 1973) and platform psychological contracts (Rousseau 1989).

## 2. Audience
Marketing / Information Systems / platform economics — creator economy, platform governance, generative AI economic-impact literature. Likely targets Marketing Science / Info Systems Research / Management Science-tier journal (SSRN working paper).

## 3. Method / Identification Strategy (KEY SECTION — high relevance to comparison project)

**Setting:** Two separate natural experiments on Chinese visual-arts platforms:
- **Lofter** (NetEase, founded 2011): launched a full-featured AI image generator ("Profile Picture Generator," Midjourney-like) on March 6, 2023 — signals PRO-AI stance. Tool was withdrawn within ONE WEEK, but treatment analyzed is the launch/signal itself.
- **Graffiti Kingdom** (~20 yrs old, illustrator platform): announced AI-generated artwork PROHIBITION on Feb 22, 2023, reviewed all prior uploads, banned violators (<0.05% of users actually restricted) — signals ANTI-AI stance.

Each platform analyzed SEPARATELY with an identical empirical framework (not pooled).

**Core identification challenge:** platform-wide policy changes hit ALL users simultaneously → no naturally untreated control group in calendar time.

**Solution — Temporal Causal Inference (TCI) framework (Turjeman and Feinberg 2023):**
- Key idea: shift analysis from calendar time to PLATFORM TENURE time (months since first post).
- Cohorts defined by first-posting time relative to treatment date: cohort i = creators whose first post was i months before treatment.
- Retain cohorts 8–55 (Lofter) and 7–42 (Graffiti Kingdom) — covers >75% of creators on each platform; excludes earliest (long-tenure) cohorts for insufficient pre-period data.
- For each TREATED cohort i, the CONTROL group = pooled cohorts that joined 3–7 months EARLIER (i+3 through i+7) — i.e., creators who reached the same tenure point before the policy went into effect, observed during their (untreated) window at matching tenure.
- Only treatment-control pairs passing BOTH a Kolmogorov–Smirnov (KS) distributional-similarity test AND a Granger-causality test (for SUTVA violations) are retained.
- Treated cohort contributes i pre-treatment tenure periods (−(i−1)...0) + 3 post-treatment periods (1,2,3). Each control cohort contributes a tenure-matched window of i+3 periods entirely pre-treatment. Each user appears in exactly one cohort (no reuse).
- This is essentially a stacked, cohort-matched DiD design where "time since treatment" is replaced by "tenure," used specifically to handle a scenario with NO cross-sectional control group (universal/simultaneous adoption) — differs fundamentally from staggered-adoption DiD (Callaway-Sant'Anna) used in the Reddit AI-ban project, since here treatment timing is NOT staggered across units — it's simultaneous for everyone, and staggering is synthetically created via tenure/cohort membership instead.

**Estimating equation (per treated cohort j):**
Y_it = μ_i + λ_t + Σ_{m=1}^{3} τ_jm (Treat_i × PostMonth_mt) + ε_it
- Y_it = log(Num of Works + 1) — creator-month level, works uploaded by creator i during tenure month t
- μ_i = creator FE, λ_t = tenure FE
- Also estimate: (a) pooled DiD (single Post indicator → canonical ATT), (b) full event-study with lead/lag indicators for pre-trend inspection.
- SEs clustered at creator level.
- **Cross-cohort aggregation:** τ̄_m,treated = Σ_j (num_j/Σnum_i) τ̂_jm — a cohort-size-weighted average across all treated-cohort-specific DiD estimates, with an analytically derived aggregated variance combining both cross-cohort dispersion and each cohort's own sampling variance. (This is conceptually similar to Callaway-Sant'Anna's cohort-specific ATT(g,t) aggregation — worth flagging as a parallel approach for combining many small cohort-pair DiDs into one overall estimate.)

**Identification assumptions & validation:**
1. KS test — treated vs. control cohorts have similar distributions (checked, all pass)
2. Granger-causality test — rules out SUTVA violations / anticipatory or feedback effects between cohorts (small number fail → dropped)
3. Parallel-trends via event-study form — pre-treatment coefficients "small and not statistically distinguishable from zero" for BOTH platforms (this is their **pre-trend validation**, directly comparable to the Reddit project's persistent pre-trend problem)
4. Policy-timing exogeneity check: hazard regression (Kooperberg et al. 1995) testing whether pre-event LEVELS, TRENDS, and VOLATILITY of creator activity metrics predict policy-adoption timing — all coefficients insignificant → policy timing plausibly exogenous. **This is a distinctive/useful falsification approach**: instead of just an event-study pre-trend check, they explicitly model the "did outcome dynamics predict treatment timing" question directly via survival/hazard analysis.
5. Multi-homing / SUTVA cross-platform contamination check: since the two treatments overlap in time, checked whether Lofter creators cross-post to Graffiti Kingdom — only 96 users (~0.05%) did (vs 16,868 who disclosed Weibo accounts) → minimal contamination risk.

**Signaling vs. direct-effect decomposition (novel identification argument):** They separate the "direct policy effect" (mechanical impact, e.g., tool availability or being banned) from the "signaling effect" (informational content of the stance) using SIGN RESTRICTIONS + TIMING logic rather than a separate estimating equation:
- Lofter: tool availability should have non-negative direct effect (free disposal / weakly more options); tool was pulled within 1 week, so any direct effect should not operate past month 1 — yet negative effects persist/grow through months 2-3 → implies negative SIGNALING effect dominates.
- Graffiti Kingdom: prohibition's direct effect is plausibly non-positive (bans <0.05% of users, doesn't change environment for non-violators); observed POSITIVE effect → implies positive signaling effect. They rule out a "reduced competition" alternative channel by checking weekly platform-level data for a "dip-and-rebound" pattern (found none).

**Robustness / alternative specifications (extensive):**
- Alternative identification strategies NOT relying on TCI: Regression Discontinuity in Time (Hausman and Rapson 2018), and a "Panel Difference Estimator" — both yield consistent results (Online Appendix G).
- Alternative estimator within TCI: Generalized Synthetic Control corroborates DiD estimates (Appendix G, Table G.1).
- log(Y+1) "log-like" transformation concerns (citing Chen and Roth 2024 — the same critique the Reddit project would know) addressed via: binary Active-indicator outcome, Poisson pseudo-maximum-likelihood (PPML) estimation, and alternative log-offset constants.
- Sample-restriction robustness: excluding super-users (top 1% of contributors), alternative control-cohort windows (nearby: i+6 to i+10; no-common-period: i+11 to i+15), and restricting to the 24 most recent cohorts (2 years pre-treatment).
- Extended post-treatment horizon to 6 months for Lofter — effect persists (Appendix F).

## 4. Data
**Lofter:** painting-community subsample only (since the AI tool mainly affects visual artists) — 197,771 artists, 10,240,721 artwork posts, covering creators active Jan 2020–Dec 2023. Also 1,518,242 non-work (text) posts used for mechanism/text analysis. Final TCI estimation sample: 5,245,026 creator-month obs, 140,061 creators (Table 1/2).

**Graffiti Kingdom:** all creators active Jan 2019–Dec 2023 — 42,418 artists, 711,381 artwork posts. No non-work-post feature (can't do text-based mechanism/heterogeneity analysis by AI sentiment here). Final TCI estimation sample: 791,737 creator-month obs, 24,178 creators.

Unit of observation: creator-month (each "month" standardized as a 28-day/4-week period, not calendar month, for consistent comparison windows).
Outcome variables: Num of Works (count uploaded per creator-month; heavily right-skewed/zero-inflated — mean 1.572, max 14,726 for Lofter); Active (binary ≥1 upload); like_avg and review_avg as time-invariant creator popularity/engagement proxies.

## 5. Statistical Methods
- Primary: two-way FE DiD (creator FE + tenure FE), SEs clustered at creator level, cohort-weighted aggregation across treatment-control cohort pairs (formula given above).
- Event-study with full lead/lag tenure-month indicators for pre-trend visualization.
- Generalized Synthetic Control (robustness).
- Regression Discontinuity in Time; Panel Difference Estimator (alternative identification, robustness).
- PPML / binary outcome models (robustness to log(Y+1) critique).
- Hazard regression (Kooperberg et al. 1995) for policy-timing exogeneity test.
- LLM-assisted text classification (gpt-4o-mini) for mechanism analysis of non-work posts: attitude detection, valence classification (anti/pro/neutral/mixed AI), primary-reason classification — validated against human-coded gold labels via majority voting (accuracy: 0.94 attitude detection, 0.92 valence, 0.81 primary-reason).
- Rule-based keyword/context classification to decompose posts into Direct Feature-Related / Platform AI-Related / General AI-Related-or-Other (objective decomposition, not LLM-based) for the "signal vs. tool" test.
- Heterogeneity: median-split subgroup DiD (popularity, tenure, multi-homing, AI-sentiment) plus popularity-quartile analysis for non-linearity/competitive-reallocation check.

## 6. Findings
- **Lofter (pro-AI signal):** Treat×Post ATT on log(Works+1) = −0.0936*** (SE 0.0056). Time-varying: Month1 −0.0520***, Month2 −0.1154***, Month3 −0.1134*** (Table 2). Effect grows from month 1 to 2, persists into month 3, and (per Appendix F) persists out to 6 months — even though the tool itself was pulled within a week.
- **Graffiti Kingdom (anti-AI signal):** Treat×Post ATT = +0.0224*** (SE 0.0041). Time-varying: Month1 +0.0267***, Month2 +0.0254***, Month3 +0.0150*** — positive but shrinking; event-study coefficients become statistically insignificant in later periods (interpreted as "positive at least in the short run").
- Pre-treatment event-study coefficients small/insignificant for both platforms → parallel trends support.
- Mechanism (text analysis of Lofter non-work posts): ~75% of AI-related posts express negative attitudes. Top 3 resistance reasons: Replacement Risk 26.19% (392 posts), Low Quality 24.65% (369), Copyright Infringement 18.90% (283) (Table 3, N=1,497 negative posts).
- Signal-vs-tool decomposition (Table 4, March 2023 posts, N=376): only 7.18% (27) target the AI feature directly; 49.73% (187) target the platform's policy/stance; 43.09% (162) are general AI anxiety. → confirms stance-signaling channel dominates over tool-specific reaction.
- Heterogeneity (Lofter): higher-popularity, multi-homing, and AI-averse (previously anti-AI-sentiment) creators show significantly LARGER activity declines; longer-tenure creators show SMALLER declines. Popularity effect is monotonic across quartiles (Q4 most popular shows largest/most persistent decline; even Q1 shows modest negative, no evidence of competitive reallocation benefiting low-popularity creators).
- Heterogeneity (Graffiti Kingdom): positive effects across all subgroups but popularity/tenure differences NOT statistically distinguishable (limited heterogeneity, likely lower power given smaller N).
- Multi-homing rate ~25% of Lofter users; only 96 (0.05%) cross-post to Graffiti Kingdom specifically.
- Hazard regression for policy-timing exogeneity: all coefficients insignificant.

## 7. Contributions
1. First causal evidence that the AI *stance signaled by* a platform policy decision (not just the tool/enforcement mechanics) shapes creator behavior — demonstrated via persistence-after-tool-removal (Lofter) and minimal-enforcement-yet-large-effect (Graffiti Kingdom), plus direct textual evidence (~50% of negative posts target the policy/stance, only ~7% target the tool).
2. First systematic taxonomy of *why* creators resist Generative AI on visual-arts platforms (replacement risk, low quality, copyright), via LLM-assisted content analysis validated against human coders.
3. Heterogeneity findings identify which creator segments are most at risk of departure after a pro-AI signal (high-popularity, multi-homing, AI-averse) — actionable for platform policy design (sentiment monitoring, phased rollout, opt-out mechanisms).
4. Methodological contribution: demonstrates/extends the Temporal Causal Inference (Turjeman & Feinberg 2023) framework as a solution to platform-wide simultaneous-adoption policies with no untreated cross-sectional control group, validated against RDiT and Panel Difference Estimator and Generalized Synthetic Control as robustness.

## 8. Replication Feasibility
No explicit data/code availability statement encountered in the main text through page 22 (Funding and Competing Interests statement present — "no funding to report," no COI — but no data/code repository or replication statement noted yet). Data are proprietary/scraped from two Chinese platforms (Lofter, Graffiti Kingdom) — likely NOT publicly available given platform ToS and creator-content privacy considerations typical of such studies; would need to check Online Appendix / final pages for a formal data-availability statement. TO BE CONFIRMED after reading remaining appendix pages (25-53).

## Relevance to Reddit AI-ban DiD project (staggered adoption, Callaway-Sant'Anna, persistent pre-trend, shift-share IV work)

**Most directly useful borrowable ideas:**
1. **TCI / tenure-time cohort-matching as an alternative control-group construction.** This paper's setting differs from the Reddit project (simultaneous universal treatment vs. staggered subreddit-level AI bans), so TCI itself isn't a drop-in substitute for Callaway-Sant'Anna. But the core idea — constructing a "not-yet-equivalently-exposed" comparison group by matching on relative-time-since-a-reference-point rather than calendar time — is conceptually adjacent to not-yet-treated / never-treated comparisons already used in CS estimation, and the "control cohorts joined k periods earlier, matched on the same relative-tenure window" logic could inspire a control-group refinement for subreddits with different post-ban compositional dynamics.
2. **Direct-effect vs. signaling-effect decomposition via sign restrictions + timing** is a clean, reusable falsification/interpretation device that does NOT require a new estimator — just an argument structure. If the Reddit project has an analogous "did users react to the ban policy itself, or specifically to enforcement/removal mechanics," this sign-restriction + timing argument (e.g., "tool removed within a week yet effect persists ⇒ must be signaling not mechanics") is directly reusable framing for interpreting an ATT that persists beyond a policy's active enforcement window.
3. **Policy-timing exogeneity via hazard regression (Kooperberg et al. 1995)** — testing whether PRE-PERIOD LEVELS, TRENDS, AND VOLATILITY of the outcome predict adoption timing is a stronger and more direct pre-trend/selection-into-treatment falsification test than a standard event-study parallel-trends check. This is highly relevant to the Reddit project's persistent pre-trend problem: instead of (or in addition to) an event-study visual check, running a hazard/duration model of "ban timing ~ pre-period subreddit activity level + trend + volatility" would directly test whether subreddits with certain pre-trends were more likely to adopt AI bans earlier — a formal test of the selection-on-trends story that's likely driving the pre-trend issue, and a natural complement to the shift-share IV approach already being explored (the hazard-regression evidence could either support using the IV, i.e., show pre-trend levels/trends DO predict timing, or could undercut the concern if they don't).
4. **Multi-homing / cross-platform contamination check** — checking for user overlap between treatment and control platforms via self-disclosed accounts is a good SUTVA-violation robustness check; analogous version for Reddit would be checking whether users of banned subreddits multi-home into control (non-banned) subreddits — if AI-ban avoidance drives migration into control subreddits, this would violate SUTVA and bias control-group counterfactuals (relevant if not already checked).
5. **Chen and Roth (2024) log(Y+1) critique** is already being addressed in this paper via PPML/binary-outcome/alternative-offset robustness — worth confirming the Reddit project's outcome-variable transformation choices are similarly stress-tested if using log(engagement+1)-style outcomes.
6. Does NOT offer a shift-share/diffusion IV design directly — no instrument construction analogous to the Reddit project's shift-share IV appears in the main text (pp1-22). Will confirm in appendix if anything IV-adjacent appears (unlikely given design is TCI/DiD not IV).

## COMPLETE: All 53 pages read (batches through pp49-52, pp53-53)

### Appendix additions (pp25-53)

**Appendix A (Platform AI Policies):** Table A.1 situates Lofter/Graffiti Kingdom on a 7-point Pro-AI→Anti-AI spectrum alongside Shutterstock, CGTrader, DeviantArt, Pixiv, Cubebrush, Dribbble. Table A.2 lists other platforms with comparable interventions (DeviantArt, Picsart, Clip Studio Paint — platform-developed AI features; Cara, Newgrounds Art Portal, INPRNT, Fur Affinity — explicit prohibitions), establishing that both intervention types are common enough to generalize from. Table A.3 gives a day-by-day chronology of Lofter's launch→restriction→withdrawal→apology sequence (March 6-16, 2023) and Graffiti Kingdom's single prohibition + maintenance (Feb 22-June 30, 2023), used to argue no other confounding AI policy occurred in-window.

**Appendix B (Data Collection):** Lofter scraped via "painting" tag (most exhaustive visual-arts tag) Jan 2020-Dec 2023, then full work history per artist homepage. Graffiti Kingdom scraped via "New Works Today" index page (~40,000 pages), near-complete from 2019. Full-sample (pre-TCI-restriction) descriptive stats: Lofter 7,510,542 creator-month obs; Graffiti Kingdom 1,822,186.

**Appendix C (TCI cohort tables, C.1/C.2):** Full per-cohort-pair KS D-statistics/p-values and Granger F-stats/p-values for all 48 Lofter and 36 Graffiti Kingdom treated cohorts — ALL cohorts pass KS (p≈1.0 throughout); a handful fail Granger (p<0.05) and are dropped (e.g., Lofter cohorts 10, 16, 22, 43; Graffiti Kingdom cohorts 10, 19, 24, 32, 34).

**Appendix D (Identification assumptions, formal):** Frames validation explicitly under the Rubin (1980) Potential Outcome Framework: A1 SUTVA (no interference/no hidden treatment versions — addressed via Granger test + confirming no confounding events on 5 competitor platforms: ZCOOL, Mihuashi, bcy.net, huaban.com, duitang.com), A2 Conditional Independence (addressed via KS test on pre-treatment cumulative-upload CDFs), A3 Overlap (trivially satisfied — every creator eventually gets treated at some tenure, propensity strictly interior). Table D.1 gives the FULL event-study coefficient table (7 pre-treatment lags, 3 post-treatment leads): all Lofter/Graffiti Kingdom pre-period coefficients are small (|coef|<0.011) and statistically insignificant — clean pre-trends. A footnote clarifies inactive users remain in-sample as zeros (not attrited), so widening post-period CIs reflect heterogeneity, not compositional change.

**Appendix E (Hazard regression, full):** Discrete-time logit hazard model, platform-month level (N=31 monthly obs per platform), regressing a policy-adoption dummy on lagged level/6-month-slope/6-month-volatility of platform-total posts, likes, and reviews + time trend. ALL coefficients statistically insignificant for both platforms (Table E.1) — directly supports exogenous/unanticipated policy timing, i.e., pre-period trends and volatility in engagement do NOT predict when the policy hit.

**Appendix F (6-month extended horizon):** Re-run with 6 post-treatment months (excluding control cohorts entering <6 months before treated, to avoid control contamination). Effects remain significant in all 6 months for both platforms: Lofter stays negative (−0.0935 to −0.0771), Graffiti Kingdom stays positive (+0.0283 to +0.0315) — undercuts a "temporary curiosity/backlash spike" story.

**Appendix G (Robustness, full detail):**
- G.1 Generalized Synthetic Control (Xu 2017, interactive fixed effects, relaxes parallel trends) — directionally consistent, though pre-treatment fit imperfect for both platforms (visible pre-period divergence noted candidly).
- G.2 Regression Discontinuity in Time (Cavusoglu et al. 2016, Hausman and Rapson 2018) — 3-month bandwidth each side, creator FE, running variable = calendar month (not tenure), essentially non-TCI-dependent identification. Lofter discontinuity −0.1144***, Graffiti Kingdom +0.0103***, consistent with main results.
- G.3 Panel Difference Estimator / "long-difference estimator" (Goldberg et al. 2024) — uses creators' OWN 2022 (pre-policy) calendar-month observations as control for their 2023 (post-policy) observations, absorbing seasonality without relying on cross-cohort tenure matching at all. Consistent signs/significance via both DiD and GSC variants.
- G.4 Outcome/functional-form robustness: log(Y+2)/(Y+3)/(Y+4) offset sensitivity (Chen and Roth 2024 critique) — signs/significance stable; binary Active outcome — consistent; PPML (Poisson pseudo-max likelihood, Gourieroux et al. 1984, Silva and Tenreyro 2006) — consistent.
- G.5 Sample-selection robustness (Table G.7): exclude super-users (top 1% by total volume — cutoff is only ~24 works/month Lofter, ~18 Graffiti Kingdom, given extreme right-skew); alternative control windows i+6→i+10 (nearby) and i+11→i+15 (no-common-calendar-period, explicitly designed to remove any possibility of contemporaneous cross-cohort interaction contaminating tenure FE); restrict to 24 most-recent pre-treatment cohorts (limits calendar-heterogeneity in norms/expectations). All qualitatively consistent.

**Appendix H (LLM text-analysis methodology):** Full GPT-4o-mini system prompts reproduced for (1) attitude/relevance + stance classification (OPINION_ON_AI_CREATION vs NON_OPINION_AI vs IRRELEVANT_OR_FICTION; stance pro/anti/neutral/mixed/n-a), (2) free-form reason extraction for anti-AI posts, (3) category-specific granular-reason extraction (used to build Figure 4's sub-bars). Human validation: 11 native-Chinese-speaking art-academy graduate students, 3 datasets of ~100 posts each, gold labels via majority vote. Inter-annotator Fleiss' κ = 0.77 (attitude-presence), 0.55 (valence — only "moderate" agreement, flagged as a genuinely hard/subjective task), 0.68 (primary-reason). LLM-vs-gold accuracy: 0.94, 0.92, 0.81 respectively — LLM matches or exceeds typical human-human reliability on this kind of task.

**No data/code availability statement found anywhere in the 53 pages.** The paper includes a "Funding and Competing Interests" statement (no funding, no COI) immediately before the References, but no data-sharing/replication-package/GitHub statement appears anywhere in the main text or the eight online appendices (A-H). Given the data are proprietary scrapes of two Chinese platforms' user-generated content (obtained via web-scraping under each platform's ToS, not an official API), and no repository/DOI is mentioned, **replication is very likely NOT publicly feasible** — this is a working paper (SSRN, no journal-mandated DCAS/data-editor requirement yet triggered). This should be treated as inferred-from-absence rather than a confirmed "no data available" statement.
