# Structured Extraction: ssrn-6875204.pdf

**Title:** Reviving Durable Digital Goods
**Authors:** Zi Yang Chen, Olivia R. Natan, Mingduo Zhao (UC Berkeley)
**Date:** June 3, 2026
**Length:** 59 pages (20-page main text + references + Appendix A/B + Online Appendix OA1-OA3)

**IMPORTANT PRE-NOTE FOR THE READING TEAM:** This paper is unrelated in topic to the Reddit AI-ban
project. It studies video-game downloadable content (DLC) on Steam, not content moderation, AI bans,
or social media. It contains **no shift-share/Bartik instrument, no IV of any kind, no
GPSS/BHJ validity checks, and no Reddit/platform-governance application**. Its relevance to the
Reddit project is entirely methodological — specifically, its handling of staggered-adoption panel
identification, matched control-group construction, and (most usefully) a formal, reusable
pre-trend/placebo credibility framework (F-test + two-one-sided equivalence test) built on the
Liu-Wang-Xu (2024) imputation estimator. See "Relevance to our identification strategy" below.

---

## 1. Research question
Does releasing downloadable content (DLC) — a post-launch product-line extension — causally (a)
revive a video game's base-game sales/engagement and (b) increase publisher incentives for ongoing
quality maintenance (bug fixes)? Frames the base game as a "durable digital good" subject to
depreciation of consumer interest (not physical depreciation), and DLC as serving dual roles:
price discrimination and demand/quality-signal revival.

## 2. Audience
Quantitative marketing / applied IO researchers studying product-line design, add-on/aftermarket
pricing, digital-platform economics, and reputation/quality-investment theory (target-journal
literature is Marketing Science / Management Science style: Orhun 2009, Board & Meyer-ter Vehn 2013,
Hartmann & Nair 2010, Chintagunta et al. 2018, Nair 2007, Harutyunyan & Koca 2025).

## 3. Method — identification strategy
**Design:** Staggered-adoption panel causal inference using an **imputation-based counterfactual
estimator**, NOT Callaway-Sant'Anna ATT(g,t), and NOT an instrumental-variables design of any kind.

- **Treatment:** Dit=1 for dates on/after a game's first "substantive" (non-music/art) DLC release.
  Treated games: first DLC released after Jan 1, 2023 and after base-game launch (so a pre-period
  exists); ≥20 pre-treatment observations required.
- **Estimand:** ATT = E[Yit(1)−Yit(0) | Dit=1, Si=1] (Si = eventually-treated indicator), plus
  dynamic/event-time ATTs.
- **Primary estimator — Liu, Wang & Xu (2024) "fect" family** (also Borusyak, Jaravel & Spiess 2024;
  Athey et al. 2021 matrix completion): Yit(0) = f(Xit) + h(Uit) + εit, where f(Xit)=Xit'β and h(Uit)
  is, depending on sub-estimator: αi+ξt (FEct/plain TWFE-style FE), αi+ξt+λi'ft (IFEct,
  interactive/factor-augmented), or a general low-rank Lit (MC, matrix completion, Athey et al. 2021).
  Mechanics: fit f,h on untreated (Dit=0) observations only → impute counterfactual Ŷit(0) for treated
  obs → δ̂it = Yit − Ŷit(0) → average for ATT. This ELIMINATES negative weighting (never uses treated
  obs to fit the counterfactual), which the authors argue plain TWFE would suffer from under
  staggered timing + dynamic heterogeneous effects (citing Callaway & Sant'Anna 2021; Roth et al.
  2023 for the TWFE-bias motivation — C&S is cited only as a foil, not implemented).
  Three formal identifying assumptions: (1) known parametric functional form for f,h; (2) **strict
  exogeneity**, εit ⊥⊥ {Djs,Xjs,Ujs} ∀i,j,s,t — explicitly rules out anticipation, carryover, feedback,
  lagged-DV effects; (3) low-rank/low-dimensional decomposition of h(Uit).
  **Notable candid admission:** the authors state anticipation-effect exclusion "might be the [as-
  sumption] hardest to justify in our setting" because publishers pre-announce DLC and consumers may
  buy early — an unresolved tension they mitigate but do not fully close (see robustness below).
- **Key cross-estimator note (citing Roth et al. 2023), directly relevant to any C&S-vs-imputation
  comparison:** weighted-DiD estimators (Callaway & Sant'Anna 2021) anchor comparisons on the LAST
  pre-treatment period, whereas imputation estimators (Liu et al. 2024) compare against the AVERAGE
  of ALL pre-treatment periods — a materially different requirement on the shape of the pre-period.
  Authors respond by **truncating the pre-treatment window to 50 days** ("localizing the
  counterfactual") specifically to limit bias if parallel trends fails further out — a narrow-window
  / donut-style mitigation, not a design that removes the confound.
- **Control-group construction:** Controls = games with NO DLC release at all, matched to each
  treated game on: ≥1 overlapping genre tag, same single-player/multiplayer status, release date
  within 30 days, list price within 20%. One treated game can have multiple matched controls and vice
  versa. Final sample: 179 treated, 1,233 matched controls (event window −50/+30 days, ≤81 event-time
  obs per treated title).
- **Baseline OLS/TWFE spec (eq. 2, used only as a naive benchmark, not the main estimator):**
  Yit = δit·Dit + Xit'β + αi + ξt + εit; Xit = post-discount price, discount rate, Steam-announcement
  count increase. Authors flag post-discount price as a potentially endogenous control (cite
  Jeziorski, Leng & Seiler 2025, "Causal Inference With Endogenous Price Response") and report
  results with/without these controls throughout.

## 4. Data
- **Sources:** Steam public API (product metadata, DLC listings, announcement/patch feeds, free) +
  Gamalytic (2024), a **commercial** third-party analytics subscription (price, reviews, review
  score, daily concurrent users, playtime, cumulative units sold/revenue, sales rank).
- **Sample:** Top 10,000 base games by Gamalytic revenue ranking (as of 2024/09/11) out of Gamalytic's
  50,000+ covered titles (restricted for data-quality reasons — Gamalytic estimates are less reliable
  for small/free-to-play games); ~22,000 associated DLC items collected (possible slight undercount,
  Gamalytic caps at 200 DLC/game). Daily panel, Jan 1, 2023 – Sep 8, 2024 (chosen because Gamalytic
  daily coverage improves materially after 2023).
- **Final matched estimation sample:** 179 treated games, 1,233 matched controls (a game can serve as
  control for multiple treated units). Treated observations trimmed to event window [−50,+30] days.
- **DLC classification:** GPT-4o-mini (temperature=0), given DLC title + short description, classifies
  into 9 categories (expansion pack / game pack / stuff pack / cosmetic pack / map pack / character
  pack / mission-or-quest pack / music-and-art pack / uncategorized) via a structured JSON prompt
  returning category + reasoning + confidence_breakdown (full prompt reproduced verbatim in Online
  Appendix OA1.2). Music/art DLC excluded from the focal treatment definition.
- **Maintenance/bug-fix measure:** multilingual (7-language) keyword-dictionary substring match
  against Steam announcement titles/bodies (English list in OA1.1 Table 4: "bug fix," "hotfix,"
  "patch notes," "crash fixed," etc.).
- **Discount measure:** rule-based algorithm distinguishing temporary Steam sales (≤14 days) from
  permanent list-price changes, using a reference-price sweep with $0.01 tolerance and
  full/partial/no-rebound branching logic (OA1.3).
- Panel is unbalanced (documented in OA2.1): missingness driven mainly by tracking gaps and
  zero-valued raw outcomes (log undefined), not conventional item-level NA.

## 5. Statistical methods
- Primary: FEct/IFEct/MC imputation-based counterfactual estimator (Liu, Wang & Xu 2024 `fect`
  package family; Borusyak, Jaravel & Spiess 2024; Athey, Bayati, Doudchenko, Imbens & Khosravi 2021
  matrix completion), fit on untreated obs only, event-time dynamic ATTs.
- Two covariate specifications throughout (with/without {discount rate, price, announcement count}).
- Standard errors / CIs: **200 bootstrap replications**, normal approximation around point estimates
  (this is the paper's inference method throughout the FEct results — NOT Adao-Kolesar-Morales or any
  shift-share-robust SE, since there is no shift-share design here). One place explicit
  game-level clustering is used: the baseline static TWFE covariate regression (Table 8) reports SEs
  "clustered at the game level."
- **Pre-trend/placebo credibility framework (the paper's most reusable methodological contribution)**
  — see Section "Relevance" below for full detail: (1) leave-one-period-out F-test + two-one-sided
  equivalence test (TOST) on pretreatment prediction errors (Appendix B); (2) 3-day held-out placebo
  timing test with the same F-test/TOST pair (OA3.1); (3) a placebo-period-adjusted ATT formula
  (Table 2) that nets the (absolute) average pre-period estimated effect off the post-period ATT under
  two weighting schemes; (4) a "treated-as-control" design using only ever-treated games (earliest 40%
  vs. later-treated pre-period as controls) to probe selection-into-treatment; (5) an
  announcement-date-as-placebo-treatment event study to test anticipation.
- Extensive heterogeneity/robustness cuts (Tables 1, 3, 9-19; Figures 12-18): no-discount subsample,
  multiplayer vs. single-player, multi-game vs. single-game publisher, free vs. paid DLC, cosmetic vs.
  non-cosmetic DLC, log(y) vs log(y+1) sensitivity, pre-period length sensitivity (20/30/50 days),
  pre-announcement vs. surprise-release subsamples, review-score quartiles, game-age quartiles,
  seasonal-sale overlap.

## 6. Findings
- **Log sales:** ATT peaks day 2 post-release at 1.5 log points w/ covariates (3.48×; 2.6 log points/
  13.46× without covariates). Average 30-day post-treatment ATT = 0.710 log points ≈ **103% increase**
  (headline number).
- **Level sales:** +2,687 units day 2; noisier, CI crosses 0 from day 8; average post-ATT = 558 daily
  sales vs. pre-treatment mean 405 for treated units (sales more than double).
- **Reviews:** ATT peaks day 3 at 166% (108% w/ covariates); average post-period ATT 50.1% (44.1% w/
  covariates).
- **Daily concurrent users:** ATT peaks day 3 at 174% (120% w/ covariates day 5); average post-period
  ATT **72.8%** (64.7% w/ covariates) — the other headline abstract number.
- **Bug-fix/patch probability:** peaks day 9 at +18.0 pp; average post-treatment ATT +11.4 pp.
  Authors note a slight, occasionally-significant negative pre-trend on this specific outcome (days
  −50 to −25), attributed to developers deferring maintenance until "higher reward" or "less capacity
  constrained" periods — an ADMITTED, not dismissed, pre-trend on one outcome.
- Robustness: effects survive removing discount-concurrent releases (level-sales ATT roughly halves;
  review effect becomes insignificant), survive a treated-as-control design (ATT 1.035 log points for
  sales), survive pre-trend F-test/TOST diagnostics (see below), survive a 3-day placebo timing test,
  and are directionally consistent (though smaller) for "surprise" (non-pre-announced) releases.

## 7. Contributions
Bridges product-line-design/reputation theory (Orhun 2009; Board & Meyer-ter Vehn 2013) and
tied-goods/aftermarket literature (Hartmann & Nair 2010; Chintagunta et al. 2018) into a
high-frequency digital-platform panel setting; claims first causal evidence that post-launch
product-line extensions (DLC) causally *reignite* base-good demand/engagement rather than merely
accompanying lifecycle decay, and that DLC functions as a joint demand-spillover + quality-investment
"focal point" mechanism (measurable bug-fix/maintenance increase). Distinguishes itself from Nair
(2007), Ishihara & Ching (2019), Harutyunyan & Koca (2025), Zendle et al. (2020), Zhu (2024), Haviv,
Huang & Li (2020), Lu, Goldfarb & Mehta (2023).

## 8. Replication feasibility
**No explicit data/code availability statement anywhere in the 59-page document** (checked through
the final page). Steam API data is free/public; Gamalytic is a paid commercial subscription, so full
independent replication of the outcome panel likely requires a Gamalytic license. The GPT-4o-mini
DLC-classification prompt is reproduced verbatim (a partial transparency measure), and construction
algorithms for the bug-fix keyword dictionary and the discount-inference logic are documented in
enough procedural detail (OA1.1, OA1.3) to be re-implemented from scratch. No GitHub repository or
dataset DOI is cited. Overall: **partially replicable in method, not freely replicable in data.**

---

## Relevance to our identification strategy

Assessed against the Reddit AI-ban project's five stated worries: (a) GPSS/BHJ shift-share validity
checks, (b) combining a shift-share IV with a Callaway-Sant'Anna cohort structure, (c) shift-share
inference/clustering (Adao-Kolesar-Morales), (d) thin "many shocks" asymptotics with ~3-5 discrete
shocks, (e) general control-group-selection and pre-trend credibility in staggered DiD.

**(a)-(d) Shift-share/IV worries: NOT addressed.** This paper contains no instrumental-variables
design of any kind — no shift-share/Bartik construction, no GPSS (2020) shares-exogeneity check, no
BHJ (2022) shock-exogeneity check, no Adao-Kolesar-Morales (2019) shift-share-robust standard errors,
and no discussion of discrete-shock/thin-asymptotics concerns. It is a pure staggered-adoption panel
study with a matched-control design. **It offers nothing directly reusable for worries (a)-(d).**
There is also no application to a platform-ban/content-moderation setting, and no Reddit/social-media
data.

**(e) Control-group selection and pre-trend credibility: partially useful, worth harvesting three
specific techniques.**

1. **Formal pre-trend equivalence testing (Appendix B, p.25-27; OA3.1, p.57-59).** Rather than
   eyeballing a pre-trend plot or reporting only a joint F-test (which the Reddit project has already
   run 8 checks around), this paper pairs the F-test (H0: pretreatment prediction errors are jointly
   zero) with a **two-one-sided test (TOST) of equivalence** (H0 reversed: pretreatment deviations
   exceed a prespecified band, default [−0.36·σ̂ε, +0.36·σ̂ε] where σ̂ε is the SD of the residualized
   untreated outcome). This lets the authors argue "pre-trends are statistically nonzero but
   practically negligible relative to outcome noise" — precisely the rhetorical and statistical
   position the Reddit project may want if its own pre-trend, having survived 8 diagnostics, is
   small-but-technically-nonzero. This is implemented in the R `fect` package (Liu-Wang-Xu 2024) and
   would require either (i) adopting `fect`/IFEct/MC as a secondary/robustness estimator alongside
   Callaway-Sant'Anna, or (ii) hand-implementing the same F-test+TOST logic on C&S's own
   pre-treatment ATT(g,t) estimates for pre-periods (feasible, since `did` reports pre-treatment
   group-time ATTs that could be tested the same way — this is likely the more practical path for a
   project already committed to C&S).
2. **Placebo-adjusted ATT formula (Table 2, p.18):**
   ATT^adj = [Σ_{t>0} w_t·τ̂_t − |Σ_{t=−14}^{0} w_t·τ̂_t|] / Σ_{t>0} w_t,
   under two weighting schemes (equal per-period weight vs. event-time support-count weight). This
   nets the (absolute) average pre-period/placebo estimated effect off the raw post-period ATT as a
   magnitude-adjustment display. It is a sensitivity/transparency device, not a bias-correction with
   formal identification justification — useful as an additional robustness table for the Reddit
   project's own manuscript (showing the ATT survives even after subtracting the estimated pre-trend
   magnitude) but does not resolve the underlying identification threat if the pre-trend reflects a
   genuine confound rather than noise.
3. **Treated-as-control / not-yet-treated design (Table 3, p.18-19), directly analogous to C&S's own
   control-group logic.** To probe whether DLC-releasing games differ systematically from
   never-treated games, the authors restrict to ONLY eventually-treated games: earliest 40% by release
   date = "treated," remaining 60% contribute only their pre-treatment observations as controls
   (dropped at their own treatment onset). This is conceptually identical to the not-yet-treated
   comparison group already built into Callaway-Sant'Anna — so it does not add new machinery for the
   Reddit project, but it is independent published evidence that this design choice (restricting to
   ever-treated units to rule out "maybe treated units are just different") is a standard and
   citable robustness move worth explicitly foregrounding in the manuscript's robustness section if
   not already framed that way.
4. **Narrow pre-treatment window ("localizing the counterfactual").** The 50-day pre-treatment
   truncation, explicitly justified by the Roth et al. (2023) C&S-vs-imputation distinction (last-
   period vs. average-of-all-periods comparison), is conceptually the same idea as the Reddit
   project's own `donut_design_pretrends.R` / `narrow_window_pretrends.R` scripts. This paper confirms
   narrow-window designs are a standard, publishable mitigation, but does not offer a technique beyond
   what the team has already implemented.

**Overall verdict:** this paper is off-topic for the shift-share IV design itself and contributes
nothing to worries (a)-(d) (GPSS/BHJ checks, C&S+shift-share combination, Adao-Kolesar-Morales
inference, thin-shock asymptotics). Its value is narrow but real for worry (e): the F-test + TOST
equivalence-testing pattern (Appendix B / OA3.1) is a directly portable, formally rigorous way to
argue "our pre-trend is statistically detectable but economically negligible" that the Reddit team
could adapt to its own C&S pre-treatment estimates without adopting the `fect` estimator wholesale,
and the placebo-adjusted-ATT formula (Table 2) offers a template for a supplementary sensitivity
table. Everything else in the paper (DLC classification via LLM, discount-inference logic, Steam-
specific institutional detail) is not applicable to the Reddit AI-ban setting.
