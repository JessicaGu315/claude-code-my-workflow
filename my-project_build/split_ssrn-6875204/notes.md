# Reading Notes: ssrn-6875204.pdf — "Reviving Durable Digital Goods"

**Authors:** Zi Yang Chen, Olivia R. Natan, Mingduo Zhao (UC Berkeley). Dated June 3, 2026.

**IMPORTANT FLAG:** This paper is NOT about Reddit, AI content bans, or shift-share/Bartik IV
design. It is a marketing/IO paper about video game DLC (downloadable content) on Steam and
its effect on base-game sales, engagement, and publisher maintenance behavior. Topic mismatch
with the five stated "worries" is expected to be near-total, but the paper does use staggered-adoption
panel causal inference (imputation estimator) and matched control-group construction with explicit
pre-trend/anticipation robustness checks, which are tangentially relevant to worry (e) — general
control-group-selection / pre-trend credibility in staggered DiD. No shift-share/Bartik IV, no
GPSS/BHJ shares- or shock-exogeneity checks, no Adao-Kolesar-Morales SEs, no diffusion instrument,
and no platform-ban/content-moderation setting have appeared through p.12.

## 1. Research question
How does downloadable content (DLC) — a post-launch product-line extension — affect (i) a video
game's core/base-game sales and engagement, and (ii) publisher incentives for ongoing quality
maintenance? Frames DLC as solving "depreciation of consumer interest" in a durable digital good,
functioning as both price discrimination and a demand-revival / quality-signaling device.

## 2. Audience
Marketing strategy / quantitative marketing and applied IO researchers studying product-line design,
add-on pricing, digital platforms, and reputation/quality-investment models. Target journals implied:
marketing science-style outlets (given tied-goods/product-line-design literature framing: Orhun 2009,
Board & Meyer-ter Vehn 2013, Hartmann & Nair 2010, Chintagunta et al. 2018).

## 3. Method — identification strategy
- **Design:** Staggered-adoption panel causal inference, NOT an instrumental-variables design.
  Potential-outcomes framework; treatment Dit = 1 for dates on/after a game's first "substantive" DLC
  release (music/art-only DLC excluded from treatment definition).
- **Estimand:** ATT, τ_it = E[Yit(1) − Yit(0) | Dit=1, Si=1] (eq. 1), Si = eventually-treated indicator.
- **Baseline OLS/TWFE spec** (eq. 2): Yit = δit·Dit + Xit'β + αi + ξt + εit, game FE αi + time FE ξt,
  covariates Xit = post-discount price, discount rate, increase in Steam announcements. Authors flag
  post-discount price as a potentially endogenous control (cite Jeziorski et al. 2025) and report
  results with/without price & discount controls.
- **Primary estimator:** NOT plain TWFE. They explicitly invoke Callaway & Sant'Anna (2021) and Roth
  et al. (2023) to motivate avoiding TWFE bias under staggered timing + dynamic/heterogeneous effects
  (sales spike then decay), citing "forbidden comparisons" and negative weighting from using
  early-adopting (already-spiked) treated units as controls for newly treated units.
  Instead they use an **imputation-based counterfactual estimator** (Borusyak et al., 2024; Liu et al.,
  2024 — i.e., Liu-Wang-Xu `fect`/gsynth-style imputation, NOT Callaway-Sant'Anna cohort ATT(g,t)).
  Mechanics: (1) estimate baseline FE parameters (αi, ξt, β) using ONLY untreated obs (Dit=0);
  (2) impute counterfactual Ŷit(0) for treated obs using those uncontaminated parameters;
  (3) τ̂it = Yit − Ŷit(0), averaged for ATT.
  Stated advantages: (a) eliminates negative weighting entirely (treated obs never used to fit
  counterfactual params), (b) accommodates highly dynamic treatment-effect paths without bias,
  (c) matrix-completion logic handles unbalanced/missing-at-random panels without dropping units.
- **Control group construction (relevant to worry e):** Controls = games with NO DLC releases at all,
  matched to each treated game on: ≥1 overlapping genre tag, same single-player/multiplayer status,
  release date within 30 days of treated unit, list price within 20%. Explicit rationale: compare
  games at similar life-cycle points/positioning. One treated game can pair with multiple controls;
  one control can serve multiple treated units.
- **Endogeneity/anticipation discussion:** Authors argue DLC *daily timing* is predetermined months in
  advance, unlikely to react to idiosyncratic demand shocks — but flag anticipation risk (publishers
  pre-announce DLC, consumers may buy base game in anticipation, contaminating pre-trend). Mitigation:
  restrict pre-treatment event window to 50 days before release ("localizing the counterfactual") +
  formal pre-trend/anticipation tests in robustness section (not yet read in detail — Section 5.1,
  pages not yet covered).
- **Discount endogeneity robustness:** separate robustness subsample restricted to DLC releases NOT
  accompanied by discount events.
- No IV, no shift-share/Bartik construction, no instrument exclusion-restriction discussion anywhere
  in pp.1-12.

## 4. Data
- **Sources:** Steam public API (product metadata, DLC listings, announcement/patch feeds) +
  Gamalytic (2024) third-party market-intelligence estimates (price, reviews, review score, daily
  CCU, playtime, cumulative units sold/revenue, sales rank).
- **Sample:** Top 10,000 base games by Gamalytic revenue ranking (measured 2024/09/11), ~22,000
  associated DLC items (undercount possible — Gamalytic caps at 200 DLC/game). Period: Jan 1, 2023 –
  Sep 8, 2024 (daily panel), chosen because Gamalytic daily coverage is materially better post-2023.
  Gamalytic itself covers 50,000+ titles but authors restrict to top 10,000 for data-quality reasons.
- **Final matched estimation sample:** 179 treated games, 1,233 matched control games. Treated
  observations centered on first focal DLC release, event window −50 to +30 days (≤81 event-time obs
  per treated title). Controls contribute broader calendar spans; a game can be control for multiple
  treated units.
- **DLC classification:** OpenAI GPT-4o-mini used to classify DLC into economically meaningful
  categories (expansions/substantial content, cosmetic, ancillary [soundtracks/art books]) via a
  supervised classification prompt; music/art DLC excluded from focal treatment. Category
  definitions/keyword guidance in Online Appendix OA1.2.
- **Maintenance/bug-fix measure:** multilingual keyword dictionary applied to Steam announcement
  titles/text to flag bug-fix/maintenance updates (construction/validation in Appendix OA1.1).
- **Discount measure:** inferred from within-title price trajectories; distinguishes temporary
  promo discounts (≤14 days, per Steam policy) from permanent list-price/versioning changes
  (Online Appendix OA1.3).
- **Multiple-same-day DLC handling:** when >1 eligible DLC released same day, highest-revenue/sales
  non-music/art item is the "focal" release; only 8/179 treated cases had >1 same-day release (max 2).

## 5. Statistical methods
- TWFE OLS baseline (eq. 2) — presented mainly as a foil/naive benchmark given known staggered-timing
  bias.
- Primary: imputation/matrix-completion counterfactual estimator (Borusyak et al. 2024; Liu et al.
  2024) fit only on untreated obs, used to impute treated counterfactuals — event-study style dynamic
  ATT by day-since-release.
- Two covariate specifications reported: with and without {post-discount price, discount rate,
  announcement-count increase} controls, because post-discount price may be endogenous (cite
  Jeziorski et al. 2025).
- Descriptive/balance table (Table 6) comparing treated vs. matched-control time-invariant
  characteristics: price distributions (median $19.99 both groups; mean $22.34 treated vs $20.38
  control), publisher scope (~70% multi-game publishers both groups), genre/feature balance mostly
  comparable EXCEPT treated more likely Strategy (43% vs 28%) and less likely Early Access (8.9% vs
  17%) — authors interpret as informative about selection into DLC (more "established" games) rather
  than fundamental incomparability; motivates matched design + unit/time FE, but they explicitly note
  identification still rests on counterfactual-trend assumptions tested in event-study/robustness
  (Section 5.1, not yet read).
- Not yet reached: formal pre-trend test details, standard-error clustering approach (not specified
  in pp.1-12), robustness checks list beyond what's summarized in intro (Section 5.1 promises
  pre-trends + discount-endogeneity checks).

## 6. Findings (partial — through p.12/Results intro)
- DLC launch effect on base-game sales: without covariate controls, ATT on log sales peaks at day 2
  post-release at **2.6 log points (~13.46x factor)**, dissipating gradually over ~20 days.
  With {discount, price, announcement} controls, effect remains significant at day 2 (magnitude cut
  off mid-sentence at end of p.12 — to be captured in next batch).
  Abstract-stated headline numbers: DLC launch raises base-game sales ~100% on average (with early
  spikes); +72.8% increase in daily active users; ~12 pp increase in patch-announcement probability,
  peaking ~day 9; treatment effect on sales persists ~2 weeks.

## 7. Contributions
Bridges product-line-design/reputation theory (Orhun 2009; Board & Meyer-ter Vehn 2013) and
tied-goods/aftermarket literature (Hartmann & Nair 2010; Chintagunta et al. 2018) into a
high-frequency digital-platform setting. Claims first causal evidence that post-launch product-line
extensions (DLC) *causally reignite* base-good demand/engagement (not just accompany lifecycle decay),
and that DLC functions as a quality-investment "focal point" (bug-fix/maintenance activity rises
post-DLC), i.e., a joint demand-spillover + quality-signaling channel. Distinguishes itself from Nair
(2007, intertemporal price discrimination), Ishihara & Ching (2019, used-goods markets), Harutyunyan
& Koca (2025, freemium incentives), Zendle et al. (2020, loot boxes), Zhu (2024, refund policy), Haviv
et al. (2020, console intertemporal spillovers), Lu et al. (2023, Steam commission structure).

## 8. Replication feasibility
Not yet addressed explicitly (watch for data/code availability statement in later sections/appendix).
Data are proprietary/commercial (Gamalytic subscription data) + Steam public API — full replication
likely requires a paid Gamalytic data license, which may limit public replicability. Online Appendix
(OA1.1–OA2.1+) referenced repeatedly for construction details; not yet clear if hosted publicly.

## Relevance tracking (running)
- No shift-share/Bartik IV content found yet (pp.1-12).
- No GPSS/BHJ exogeneity checks found yet.
- No Adao-Kolesar-Morales SE discussion found yet.
- No discrete-shock/thin-asymptotics discussion found yet.
- Control-group construction: relevant analog to worry (e) — matched control sets on genre/mode/
  release-timing/price, imputation estimator to avoid forbidden-comparison bias in staggered TWFE,
  restricted pre-treatment window (50 days) to localize/limit anticipation contamination, explicit
  plan for formal pre-trend + anticipation tests (Section 5.1, forthcoming).
- No Reddit/platform-ban/content-moderation application.

## UPDATE after pp.13-24 (main text ends p.20; References pp.20-23; Appendix A starts p.24)

### 6. Findings (complete, main text)
- **Log sales:** ATT peaks day 2 at 1.5 log points w/ covariates (3.48x); without covariates ATT
  ~2.6 log points (13.46x) at day 2. Average post-treatment (30-day) ATT = 0.710 log points = 103%
  increase. Estimator drops treated unit-days with 0 post-period sales (robust to log(Y+1) alt).
- **Level sales:** +2687 units on day 2; noisier, CI includes 0 from day 8 on; avg post-ATT = 558
  daily sales vs. pre-treatment mean of 405 for treated (>doubles base sales).
- **Reviews:** ATT peaks day 3 at 166% (108% w/ covariates); average ATT across post-period = 50.1%
  (44.1% w/ covariates).
- **Daily concurrent users (active players):** ATT peaks day 3 at 174% (120% w/ covariates on day 5);
  average post-period ATT = 72.8% (64.7% w/ covariates) — the headline abstract number.
  Reviews & CCU collected directly from Steam/public profiles, NOT Gamalytic-estimated.
- **Bug-fix/patch probability:** ATT peaks day 9 post-release at +18.0 pp; average post-treatment
  ATT = +11.4 pp. Slight negative pre-trend days -50 to -25 (occasionally significant) — authors
  attribute to developers delaying maintenance until "higher reward" (post-DLC) or "less capacity
  constrained" periods — i.e., an ADMITTED small pre-trend on one outcome (patch probability), not
  dismissed as identically zero, just "small relative to treatment effect."

### 5.1 Robustness checks (relevant to worry (e) — pre-trend/control-group credibility)
1. **Concurrent discount/sales-event confound:** 72.6% of treated games had a discount overlapping
   DLC release. Re-run on 49 treated games with NO discount in the DLC-release window. Table 1: log
   sales, level sales, CCU, and bug-fix ATTs remain significant (level-sales ATT ~half of full-sample);
   review-activity effect becomes insignificant in no-discount subsample.
2. **Formal pre-trend test:** Because the imputation estimator (Liu et al. 2024 `fect`) produces
   time-specific placebo/pre-treatment imputations, they explicitly test H0: average pre-treatment
   effect = 0. They REJECT the null (pre-trend effects are NOT exactly zero) but characterize them as
   "small in magnitude relative to treatment effects" — cite "Liu et al. (2024) section on 'A test for
   no pretrend'" as the specific procedure (directly reusable citation/method name). Full results
   deferred to "Appendix B" (their own appendix, to check upcoming pages).
3. **Placebo timing test:** Removed 3 days of observation before actual treatment to simulate an
   earlier fake release, re-estimated ATT on that fake pre-period — fail to reject zero effect
   (results in Online Appendix OA3.1).
4. **Full-sample placebo-period-adjusted ATT (Table 2):** A distinct formal placebo-adjustment
   procedure — define placebo window t=-14..0, post-treatment t>0, and compute
   ATT^adj = [Σ_{t>0} w_t·τ̂_t − |Σ_{t=-14}^{0} w_t·τ̂_t|] / Σ_{t>0} w_t,
   i.e., subtract the (absolute) average placebo/pre-period estimated effect from the raw post-period
   ATT, under two weighting schemes (equal per-period weights "Equal periods" vs. event-time support
   counts "FEct counts"). Applied to log sales and bug-fix outcomes; SEs/CIs/p-values via 200
   bootstrap iterations. This ATT^adj formula is a directly reusable "pre-trend-adjusted ATT" device —
   could be adapted for the Reddit project to net out a small pre-trend from the post-period effect
   estimate as a robustness/sensitivity display, though it does NOT solve identification if pre-trends
   reflect a genuinely confounded design (it is a magnitude-adjustment, not a bias-correction with
   formal justification).
5. **Anticipation-effect tests:** (a) re-estimate ATT on subsample of games with NO announcement of
   upcoming DLC ("surprise releases") — effects smaller but still significant; (b) re-estimate using
   the ANNOUNCEMENT date (not launch date) as treatment date — small but significant decline in base-
   game purchases following announcement (consistent with strategic purchase delay), but average/
   cumulative post-announcement ATT similar overall. Also check bug-fix rate between announcement and
   launch: developers reduce patch rate in this window, offered as a candidate explanation for the
   sales anticipation-decline (consumers may respond to observed slowdown in support, not to pure
   anticipation of the DLC itself) — an unresolved alternative-mechanism concern flagged by authors
   themselves, not fully adjudicated.
6. **Selection-into-treatment / treated-as-control design (Table 3):** To address never-treated
   controls potentially differing on unobservables from ever-treated games, they restrict to ONLY
   games that eventually release DLC: earliest 40% by release date = "treated," remaining 60% supply
   only their PRE-TREATMENT observations as controls (dropped once their own treatment starts) — i.e.,
   a not-yet-treated-as-control design conceptually close to Callaway-Sant'Anna's own control-group
   logic (using not-yet-treated units, restricted here to a matched-selection subsample). Results
   qualitatively consistent: log sales ATT=1.035, log reviews=0.735, log players=0.764, bug-fix=+22.3pp
   (all significant); raw sales-level ATT loses precision (right-skewed, narrower comparison group).
   This is the paper's answer to "maybe DLC-releasing games are just different" — directly analogous
   to a control-group-selection robustness check, though it's a same-treated-cohort timing-variation
   design, not a shift-share IV.

### 8. Replication feasibility (from refs/appendix)
No explicit data/code availability statement found in main text (pp.1-24). Data sources are Steam
public API (free) + Gamalytic (2024) — a commercial third-party analytics subscription — meaning full
replication requires a paid Gamalytic data license; not obviously public/open. Online Appendix
(OA1.1–OA3.1+) is referenced extensively but not yet located within this same PDF — remaining splits
(25-59) will clarify whether it's bundled in this PDF as an appendix.

### 7. Contributions — additional citation found
Cites Athey, Bayati, Doudchenko, Imbens, Khosravi (2021) "Matrix Completion Methods for Causal Panel
Data Models," JASA — positions their imputation approach within the matrix-completion causal-panel
literature (Athey et al. 2021; Borusyak, Jaravel, Spiess 2024 "Revisiting Event-Study Designs;
Robust and Efficient Estimation," ReStud; Liu, Wang, Xu 2024 "A Practical Guide to Counterfactual
Estimators..." AJPS — this is the R `fect` package paper). NOTE: Callaway & Sant'Anna (2021) is cited
ONLY as a citation for TWFE-bias motivation, not as the estimator actually used. The paper does NOT
implement Callaway-Sant'Anna ATT(g,t) group-time estimation — it uses the Liu-Wang-Xu (fect) /
Borusyak-Jaravel-Spiess imputation estimator instead. This is an important distinction for our
project: this paper is evidence for how OTHER researchers handle staggered-adoption + pre-trend
concerns, but via a different estimator family than our C&S approach, so any adaptation would need
translation.

## UPDATE after pp.25-36 (Appendix B pretrend diagnostics; OA1.1-OA1.3; OA2 FEct details begin)

### Appendix B: Robustness to Pre-Trends — DIRECTLY REUSABLE METHOD for worry (e)
Following Liu et al. (2024), two complementary pretreatment-fit diagnostics are run on log daily
sales (with & without covariates):
1. **Conventional F-test**: H0 = average pretreatment prediction errors (i.e., δ̂_it for pre-period t)
   are jointly equal to zero.
2. **Two-One-Sided Test (TOST) of equivalence**: reverses the null — asks whether pretreatment
   residual averages are small enough in magnitude to fall inside an "equivalence band"
   [−0.36·σ̂ε, +0.36·σ̂ε], where σ̂ε = SD of the residualized UNTREATED outcome (this 0.36 constant is
   the Liu et al. 2024 default equivalence-band multiplier). Also reports a "minimum range" — the
   narrowest symmetric band within which equivalence CAN be established given sampling uncertainty
   (i.e., reports the smallest band that would still pass, not just pass/fail at the fixed 0.36 band).
   This TOST/equivalence framing is a genuinely reusable diagnostic upgrade over a naive joint F-test:
   it lets you argue "pre-trends are statistically nonzero but practically negligible relative to
   outcome noise" rather than requiring literal null pretrends — directly applicable to the Reddit
   project's pre-trend problem IF the imputation/fect-style estimator is used (Liu-Wang-Xu `fect`
   package implements this; it is a different estimator family than Callaway-Sant'Anna's `did` package
   — would need to check whether `did`/`didimputation`/`fect` combined with C&S cohort structure
   supports the same TOST-equivalence pretrend diagnostic, or whether adopting it means partially
   moving off C&S toward the Borusyak-Jaravel-Spiess/Liu-Wang-Xu imputation estimator).
   Empirical results (log sales): without covariates, F-test p=0.084 (fails to reject exact-zero
   pretrend at 5%), equivalence test p=0.008 (rejects inequivalence, i.e. passes equivalence
   criterion). With covariates: F-test p=0.039 (REJECTS exact-zero pretrend), equivalence test
   p=0.014 (still passes equivalence criterion). Authors' interpretation/framing (directly reusable
   rhetorical move for the Reddit project's own pre-trend-survives-8-checks problem): "identifying
   assumptions appear approximately valid in magnitude, even if not satisfied exactly in every
   pretreatment period" — i.e., they explicitly do NOT claim zero pre-trends, they claim
   negligible-magnitude pre-trends relative to treatment-effect scale, using a formal equivalence
   test rather than eyeballing.

### OA1 Data Processing (not relevant to IV/pre-trend design; brief note only)
- OA1.1: bug-fix keyword dictionary across 7 languages, substring match on title/body of Steam
  announcements (English keyword list given in Table 4).
- OA1.2: GPT-4o-mini (temperature=0) classifies each DLC into 9 categories (expansion/game/stuff/
  cosmetic/map/character/mission-quest/music-art/uncategorized pack) from title+description, JSON
  output with category + reasoning + confidence_breakdown; full verbatim prompt reproduced. Not
  relevant to our IV design but could be a reusable pattern for the Reddit project's own AI-content
  classification/taxonomy work (LLM-based labeling with confidence scores retained for sensitivity
  checks) — tangential relevance only, flagged for completeness.
- OA1.3: rule-based algorithm to separate temporary Steam discounts from permanent list-price changes
  from noisy transaction-price panels (reference-price sweep with $0.01 tolerance; full/partial/no
  rebound branching logic, formalized as a small decision-tree). Not relevant to shift-share/pre-trend
  worries; purely a Steam-specific price-cleaning routine.

### OA2 Details for FEct (estimator internals, begins p.36)
Formalizes the Liu et al. (2024) `fect` (fixed-effects counterfactual) estimator notation: N games,
T periods, potential outcomes Yit(1)/Yit(0), covariates Xit, unobserved unit/factor attributes Uit,
idiosyncratic error εit. Structural model: Yit(0) = f(Xit) + h(Uit) + εit, f(Xit)=Xit'β (eq. 3);
h(Uit) presumably an interactive/factor-model term for unobserved heterogeneity (page cuts off before
h(.) is defined — to confirm in next batch). ATT and cohort-specific ATTs (ATTs, "s periods since
treatment") defined analogously to event-study dynamic effects. This is the imputation estimator's
full derivation — confirms again this is NOT Callaway-Sant'Anna's ATT(g,t) machinery, but a
generalized synthetic-control/interactive-fixed-effects/matrix-completion approach (closer to Xu's
`gsynth` / Liu-Wang-Xu `fect`, in the same family as Borusyak-Jaravel-Spiess and Athey et al. 2021
matrix completion). Still no IV, no shift-share, no GPSS/BHJ, no discrete-shock content anywhere
through p.36.

## UPDATE after pp.37-48 (OA2 FEct assumptions; OA2.1-2.2 diagnostics; OA3 tables 5-16)

### OA2 FEct identifying assumptions — HIGH RELEVANCE to worry (e), and to C&S-vs-imputation choice
h(Uit) specializes to three nested estimator variants:
- **FEct**: h(Uit) = αi + ξt (plain TWFE-style additive FE)
- **IFEct**: h(Uit) = αi + ξt + λi'ft (interactive/factor-augmented — adds unit factor loadings λi
  interacted with common time factors ft, i.e., an interactive fixed effects / generalized synthetic
  control term)
- **MC (matrix completion)**: h(Uit) = Lit, a general low-rank matrix (Athey et al. 2021), of which
  IFEct is a special case.
Three formal assumptions stated:
- **Assumption 1 (Functional form):** Yit(0)=f(Xit)+h(Uit)+εit with f,h known parametric functions.
- **Assumption 2 (Strict exogeneity):** εit ⊥⊥ {Djs, Xjs, Ujs} for all i,j,s,t — explicitly stated to
  rule out anticipation AND carryover effects, feedback, and lagged-dependent-variable dynamics.
  Authors explicitly ADMIT: "the elimination of anticipation effect might be the [assumption] hardest
  to justify in our setting" because publishers pre-announce DLC, so consumers may purchase early.
  This is an unusually candid admission of a potential strict-exogeneity violation, offered without
  fully resolving it (mitigated only via the smaller/still-significant "surprise release" subsample
  check reported earlier, section 5.1).
- **Assumption 3 (Low-dimensional decomposition):** h(Uit)=Lit with rank(L_{N×T}) ≪ min{N,T}, e.g.
  L=ΛF with Λ an (N×r) factor-loading matrix and F an (r×T) factor matrix, r≪min{N,T}.

**KEY METHODOLOGICAL NOTE directly citing Roth et al. (2023), high relevance to our team's C&S
choice:** "According to Roth et al. (2023), the main difference between weighted difference in
differences (such as Callaway and Sant'Anna (2021)) and imputation estimators (such as Liu et al.
(2024)) is that the former makes comparisons based on the last pre-treatment period while the latter
compares relative to the average of all pre-treatment periods." This is exactly the kind of
estimator-family distinction our project needs to keep straight when comparing C&S pre-trend
behavior to alternative imputation-based estimators — implies C&S's parallel-trends assumption is
anchored on the LAST pre-period only, whereas fect-style imputation implicitly needs the AVERAGE of
all pre-periods to be a valid counterfactual baseline, which is a different (arguably stronger, at
least differently-shaped) requirement. The authors' response: truncate the pre-treatment window to
50 days specifically "so that [observations far from the event] would not bias our data when the
parallel trends assumption fails" — i.e., a windowing/localization strategy to limit the damage from
a suspected non-flat pre-period trend, rather than a design that removes the confound. This is a
generic, reusable idea (narrow the pre-period window to reduce the influence of a slow-moving
confound) that is conceptually close to a "donut" or "narrow-window" design — cross-reference: the
Reddit project already has `donut_design_pretrends.R` and `narrow_window_pretrends.R` scripts, so
this paper's approach validates that general strategy but does not add a novel variant beyond what
the team has already implemented.

### OA2.1-2.2: Panel diagnostics, sample composition — not relevant to worry (e)/(a)-(d); pure data
description (missingness patterns, feature/genre prevalence). Skimmed for completeness; no method
content.

### OA3 Additional Tables (5-16): Heterogeneity/robustness subgroup ATT tables — NOT shift-share/IV
Table 5: DLC characteristics by cosmetic/non-cosmetic. Table 6: treated/control balance table with
Wilcoxon/Chi-sq p-values + Benjamini-Hochberg FDR q-values (significant imbalances: Genre Strategy,
Early Access, Steam Workshop, Stats — noted in main text already). Table 7: time-variant descriptive
means (control vs. treated-pre vs. treated-post). Table 8: baseline static TWFE covariate
coefficients (discount %, price, news-post count) on log(sales) and sales levels, SEs CLUSTERED AT
THE GAME LEVEL (this is the one place clustering is explicitly specified in the paper: game-level
clustering, not game+date two-way clustering, and NOT any shift-share-robust AKM-style clustering).
Tables 9-16: further ATT heterogeneity cuts — multiplayer vs. single-player games, multi-game vs.
single-game publishers, free vs. paid DLC, cosmetic vs. non-cosmetic DLC, and a log(y) vs log(y+1)
sensitivity table. All qualitatively confirm main findings with some subgroups (free DLC, cosmetic
DLC) showing null/insignificant effects, consistent with the mechanism story (only "substantive"
gameplay content drives spillovers). None of these tables involve instruments, shocks, or shares —
purely FEct-based subgroup robustness. No new IV/shift-share content found through p.48.

## UPDATE after pp.49-59 (FINAL — end of document, p.59)

Tables 17-19, Figures 12-22: further heterogeneity/robustness cuts (pre-period length sensitivity
30/20/50 days; pre-announcement vs. no-pre-announcement subsamples; announcement-date-as-placebo-
treatment event study; heterogeneity by initial review score quartile, game age quartile, seasonal-
sale overlap). All still within the FEct/imputation framework; no IV, no shift-share, no new
pre-trend methodology beyond what's in Appendix B / OA3.1.

**OA3.1 Placebo tests (final methodological content, pp.57-59):** Following Liu et al. (2024),
reclassify the 3 days immediately preceding treatment onset as "placebo periods," omit them from
model-fitting, predict their untreated outcomes from the remaining untreated data, and compute
placebo ATTs for the held-out days (out-of-sample pretreatment prediction errors, not true effects).
Two tests reported per outcome: (1) difference-in-means t-test (H0: average placebo effect = 0),
(2) TOST equivalence test (H0: placebo effect lies OUTSIDE the same default band [−0.36σ̂ε,0.36σ̂ε]).
Explicit interpretive rule given: "Rejection of the t-test null counts against the identifying
assumptions, whereas rejection of the TOST null supports them." Results across sales/reviews/
players/bug-fix all show: fail to reject exact-zero (t-test p ranges 0.21-0.74), reject inequivalence
(TOST p≈0.000-0.001) — the "most reassuring diagnostic pattern" in their own words. Authors add an
important epistemic caveat, itself reusable framing: "these results should be interpreted as
supportive rather than definitive; they rule out economically meaningful local deviations near the
treatment threshold more than they prove exact identification." This t-test + TOST-equivalence pair,
applied both as a "leave-one-period-out" pretrend diagnostic (Appendix B) and as a "3-day held-out
placebo" diagnostic (OA3.1), is the paper's single most reusable econometric contribution for our
purposes — a general, portable pre-trend/placebo credibility framework, NOT tied to shift-share IV.

**No data/code availability statement found anywhere in the document (through p.59, the final
page).** The paper ends with Figure 22 / OA3.1 — there is no explicit replication-package,
data-availability, or code-release statement in this PDF. Given Gamalytic is a paid commercial data
subscription, full independent replication is likely NOT feasible without a Gamalytic license; Steam
API data (product metadata) is free/public. GPT-4o-mini prompts are reproduced verbatim (reusable),
which is a partial transparency measure, but no code repository (e.g., GitHub) or dataset DOI is
cited.

**CONFIRMED FINAL: no shift-share/Bartik IV construction, no GPSS (2020) shares-exogeneity check, no
BHJ (2022) shock-exogeneity check, no Adao-Kolesar-Morales (2019) shift-share-robust standard errors,
no discrete-shock/thin-asymptotics discussion, and no Reddit/platform-ban/content-moderation
application anywhere in the full 59-page document.** The paper is entirely an imputation-estimator
(fect/IFEct/MC family; Liu-Wang-Xu 2024, Borusyak-Jaravel-Spiess 2024, Athey et al. 2021) staggered-
adoption panel study of video-game DLC on Steam.
