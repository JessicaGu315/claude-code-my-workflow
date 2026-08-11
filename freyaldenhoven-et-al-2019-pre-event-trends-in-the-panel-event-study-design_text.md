# Freyaldenhoven, Hansen, Shapiro (2019). "Pre-Event Trends in the Panel Event-Study Design." American Economic Review 109(9): 3307-3338.

Structured extraction. Source: user-provided published AER typeset PDF (32 pp), read in full via split-pdf protocol (3 batches of PDFs, pp1-12 / pp13-24 / pp25-32).

---

## THE TWO LOAD-BEARING QUESTIONS (answered first, since these gate the Reddit-project decision)

### Q1. Exact identifying assumption on the auxiliary covariate x ("z" in the user's notation is this paper's policy variable z; the auxiliary covariate is called **x**)

**Directly from the text, p.3313 (Section I.B), with equation numbers:**

Two assumptions identify β:

- **ASSUMPTION 1 (Orthogonality/Exclusion):** for a set of nonnegative integers L={0,1,...,L}:
  - (i) E[z̃_{i,t+l} ε̃_it] = 0, ∀l∈L — strict exogeneity of the policy z (and its leads) w.r.t. the outcome equation's structural error. This is implied by the standard strict-exogeneity assumption already common in panel event studies.
  - (ii) E[z̃_{i,t+l} ũ_it] = 0, ∀l∈L — strict exogeneity of z (and its leads) w.r.t. the **covariate equation's** measurement error. The authors flag this as "the more controversial component" (Remark 9, p.3315): it rules out any *direct* causal effect of z on x, and any correlation between z and x's idiosyncratic noise.
  - Crucially, they do **not** require ε̃_it ⊥ ũ_it — x may correlate with y through channels other than the shared confound η.

- **ASSUMPTION 2 (Rank/Relevance):** with w_it=(z̃_it,...,z̃_{i,t+L})′ and H=E(w_it[z̃_it, x̃_it′]):
  - (i) rank(Λ) = R — the covariate(s) x must collectively span all R latent confound factors (Λ is the loading matrix in x_it = q_it′ψ + Λη_it + ν_i + u_it, eq. 5).
  - (ii) rank(H) = R+1 — the standard IV relevance condition. Operationally this **requires a nonzero correlation between x and the leads of z — i.e., literally requires a detectable pre-trend in the covariate x** (not necessarily in y).

**Does x need to share the SAME confound process as y (e.g., proportional loading on a common factor)?**
Formally, with R possibly >1, the requirement is only that x's systematic component spans the *same* latent factor space η that also enters y (via η_it′γ in eq. 6) — not that x and y load identically. But the authors are explicit (Remark 6, p.3314) that in **all of their simulations and all three empirical applications they restrict to R=1** (a single confound), and describe R=1 as "an approximation to a model with R>1 in which the different suspected confounds have similar dynamics around the event time." They state directly: "we think our proposed approach will be most useful in settings in which the confound can be well approximated by a small number of economic factors." **So in the practically-relevant, validated case, yes — x's confound-driven component must move (proportionally, via a scalar loading λ) with the SAME single latent factor η driving y's confound.** x need not be a *perfect* proxy (it can carry its own idiosyncratic noise u_it), but its *systematic* part must track the same underlying process as the outcome's confound.

**Must x be a PANEL variable (varying by unit AND time), or can it be a single time series?**
The model is written entirely with i,t subscripts (x_it, eq. 5/7/11) — x is explicitly unit-and-time-varying throughout the theory, all simulations, and all three applications (household income for SNAP; log voting-eligible population by county-year for newspapers; log prime-age employment by state-quarter for minimum wage). **The paper never discusses or validates a single aggregate time-series covariate** (i.e., x_t with no i subscript) as a substitute. Nothing in the identification argument formally rules this out — rank/relevance is about correlation between x and leads of z, both of which are themselves panel objects — but a unit-invariant x_t would be perfectly collinear with time fixed effects ω_t after the within-transformation used throughout (eq. 6/7), and thus could not be separately identified as an instrument-relevant covariate in this setup. **Practically, x needs to be a genuine panel variable with unit-level (or at least unit-group-level, e.g. county) variation**, not a pure macro time series.

**Observed pre-AND-post-treatment, or only pre-treatment?**
Explicit data requirement, p.3312: "{y_it, q_it, x_it}_{i=1,t=1}^{N,T} and {z_it}_{i=1,t=1-m}^{N,T+ℓ} for m≥0 and ℓ≥R." **x is observed for the full estimation window t=1,...,T — i.e., contemporaneously with y throughout, spanning both pre- and post-event periods within that panel** (it is not restricted to a pre-treatment-only window). What must additionally be observed are **leads of z** (up to T+ℓ, ℓ≥R) — future/forthcoming treatment status — since those leads serve as the excluded instruments. So the extra data requirement beyond a standard event study is: (a) x, a panel covariate, observed across the same pre/post window as y; (b) enough leads of z (future treatment indicators) to construct R instruments.

**Confound structure the method targets (Remark 4, p.3313):** z_it = 1(∃t*≤t: η_{it*}>η*) — treatment switches on when a latent, autocorrelated state variable η crosses a threshold. Listed canonical settings: means-tested program eligibility (income crosses a poverty threshold), firm entry (expected profitability crosses an entry threshold), state law passage (economic "strength" crosses a threshold). **This selection-on-a-latent-threshold-crossing story is structurally the same shape as the Reddit hypothesis** (moderators ban when perceived community decline η crosses some tolerance threshold).

**When the method's relevance condition fails (Remark 5, p.3314, and demonstrated empirically in III.C):** (a) if z is truly randomly assigned (RCT), there's no pre-trend in η and Assumption 2(ii) fails — instrument is irrelevant (but then the underlying pre-trend problem doesn't exist either); (b) if x is a "poor covariate" unrelated to η (Λ=0) or nearly rank-deficient, the model is only weakly identified. **The minimum-wage application (Section III.C) is exactly this failure mode in practice:** the candidate covariate (log prime-age employment) shows only a weak, statistically insignificant pre-trend, so the Anderson-Rubin-based confidence interval for the 2SLS estimate is the entire real line (−∞,∞) — the method honestly reports "cannot learn about β" rather than producing a falsely-precise number. Authors' own words (p.3333-3334): *"Instrument relevance requires a strong pre-trend in the covariate x_it. Absent such a pre-trend, our proposed estimator is not strongly identified... Arguably, however, that is a valid conclusion if we are concerned about a confound η_it and are not confident that x_it is a perfect proxy for that confound."*

---

### Q2. Single common event date, or does the baseline design accommodate STAGGERED adoption?

**Direct answer: the baseline model already accommodates staggered, unit-specific adoption timing by construction — it is not an extension, and all three empirical applications use staggered timing.**

- The general model (eq. 4-13, Section I) is written with z_it (unit i, time t) as an arbitrary (not-necessarily-binary — "We do not require that z_it is binary," p.3312) treatment path, and "event time" is explicitly defined *per unit*: p_it = (t+1) − min{t′: z_it′=1} (the paragraph preceding eq. 14, p.3319). This is exactly the standard relative-event-time construction used in staggered-adoption event studies — each unit i has its own calendar adoption date, and t is re-centered around that unit-specific date.
- **All three empirical applications (Section III) are staggered by construction:**
  - **III.A SNAP (Hastings & Shapiro 2018):** i = households, each household enters SNAP at its own calendar quarter. Household-level staggered timing.
  - **III.B Newspaper entry/exit (Gentzkow, Shapiro & Sinkinson 2011):** i = US counties, t = presidential election years; z_it = number of daily newspapers (continuous, not binary), entries/exits happen in different counties in different years. County-level staggered timing.
  - **III.C Minimum wage (Neumark-Salas-Wascher 2014 / Allegretto et al. 2017 data):** i = US states, t = quarters 1985-2014; z_it = log(state minimum wage), a continuous policy variable that states change at different calendar times. State-level staggered timing.
- Even the **Monte Carlo simulations** (Section II) have per-unit staggered event timing by construction, since each unit's threshold-crossing time t* depends on its own stochastic η_it path (Definition 1, p.3316) — roughly 200 of 1,000 units experience an "event," each at its own simulated date.

**What Section IV's "extension" actually is (and is NOT about staggered adoption):**
- Remark 1 (p.3312) flags that the baseline model (eq. 6) is "static... featuring neither anticipatory effects nor dynamic treatment effects," and Section IV.A extends it to a **dynamic-treatment-effect / anticipation** specification: ỹ_it = Σ_{m=-G}^{M} β_m z̃_{i,t-m} + η̃_it′γ + ε̃_it (eq. 23), with new Assumptions 1′/2′ (p.3335) and a corresponding 2SLS-with-leads-beyond-G estimator. **This extension is about modeling the *shape* of the treatment-effect path over event time (lags and anticipation) for a given unit's own event — it is orthogonal to the question of whether different units are treated at different calendar dates**, which (per above) is already built into the baseline setup.
- Section IV.B is about **overidentification / instrument selection** (more leads than confounds, or more covariates than confounds) — also unrelated to staggered timing across units.

**What the paper explicitly does NOT resolve, and flags as a separate, open issue:** **Remark 2 (p.3312)** — directly on the topic of staggered-adoption / heterogeneous-effects TWFE bias: *"We assume throughout that the causal effect β of the policy on the outcome is homogeneous across units i. A recent literature explores properties (and failures) of the two-way fixed effects estimator under heterogeneous causal effects (Abraham and Sun 2018, Athey and Imbens 2018, de Chaisemartin and D'Haultfoeuille 2018, Goodman-Bacon 2018). **We expect similar issues to arise in our setting.**"* This is the *Sun-Abraham / Goodman-Bacon / de Chaisemartin-D'Haultfoeuille* "forbidden comparisons"/negative-weighting critique of two-way-fixed-effects estimators under staggered adoption with **treatment-effect heterogeneity across cohorts**. The authors cite this literature and explicitly say they expect the same problem could arise in their estimator, but they do not attempt to fix it, extend their estimator to be robust to it (e.g., à la Callaway-Sant'Anna, Sun-Abraham, or Gardner 2SDiD), or revisit it anywhere else in the paper (checked: not mentioned again in Sections II-V or the appendix material read).

**Bottom line distinction for your project:** the paper's method (1) directly handles the fact that different units adopt treatment at *different calendar dates* (staggered timing, in the "different event dates" sense) — this is baked into the panel event-study machinery from the start and used in every application; but it (2) assumes a single **homogeneous** treatment effect β across all units and time, and does **not** solve — and flags but does not address — the *heterogeneous-treatment-effects-under-staggered-adoption* bias that Callaway-Sant'Anna/Goodman-Bacon/de Chaisemartin-D'Haultfoeuille address. Those are two different senses of "staggered DiD problem," and this paper only tackles the confounding/pre-trends problem, cleanly orthogonal to (and not a substitute for) a Callaway-Sant'Anna-style staggered-adoption-with-heterogeneity estimator.

---

## 1. Research Question

How can a researcher draw valid causal inference on the effect β of a policy/treatment z on an outcome y in a linear panel event-study, when a time-varying unobserved confound η may drive *both* the timing/level of the policy and the outcome — producing spurious pre-event trends? The paper reframes the standard binary "is there a pre-trend?" diagnostic into a **magnitude** problem: given an observed pre-trend, how much of the apparent policy effect is confound versus true causal effect?

## 2. Audience

Applied microeconometrics / panel event-study practitioners (labor, public finance, IO, political economy) using two-way fixed-effects event-study designs — the AER's core applied empirical readership. Also directly engages the methodological pre-trends/DiD econometric-theory literature (Roth 2018; Borusyak-Jaravel; Sun-Abraham; Goodman-Bacon; de Chaisemartin-D'Haultfoeuille; Kahn-Lang & Lang).

## 3. Method — Full Mechanics

**Motivating simplified model (eq. 1-3):** y_it = βz_it + γη_it + ε_it; E(ε_it|η_it,{z_it})=0; E(x_it|η_it,{z_it})=λη_it.

**General model (Section I.A, eq. 4-5):**
- y_it = βz_it + q_it′θ + η_it′γ + α_i + ε_it (outcome eq.)
- x_it = q_it′ψ + Λη_it + ν_i + u_it (covariate eq.)
- η_it is R×1 (possibly multiple confounds), x_it is K×1 (K≥R). After partialling out exogenous controls q and within-transforming to remove unit fixed effects α_i, ν_i: ỹ_it = βz̃_it + η̃_it′γ + ε̃_it (eq.6); x̃_it = Λη̃_it + ũ_it (eq.7).
- **Key conceptual move relative to classical factor/measurement-error models** (Aigner et al. 1984): instead of imposing cross-equation covariance restrictions across *multiple* imperfect proxies (the standard way such models are identified), the authors impose **strict exogeneity of the policy z with respect to the covariate's measurement error** — this buys identification off a *single* covariate.

**Identifying assumptions:** see Q1 above (Assumptions 1-2, p.3313).

**GMM/2SLS construction (Section I.C, p.3314-3315):** Define Γ̃=Λ(Λ′Λ)^{-1}γ; ṽ_it ≡ ε̃_it − ũ_it′Γ̃ = ỹ_it − βz̃_it − x̃_it′Γ̃ (eq.8-9). From Assumption 1: E[w_it ṽ_it]=0 (eq.10, the moment condition), where w_it=(z̃_it,z̃_{i,t+1},...,z̃_{i,t+L})′. Assumption 2(ii) makes these moments sufficient to identify β (and Γ̃).

**Practical estimator:** 2SLS regression of ỹ_it on z̃_it and x̃_it (x treated as an endogenous/mismeasured regressor), with **leads of z_it as excluded instruments**. Default choice (Remark 7): the R closest leads of z_it → exactly identified model (R=1 throughout sims/applications → a single lead, typically z_{i,t+1}). Worked example for R=K=L=1 (footnote 7): structural eq. ỹ_it=βz̃_it+Γ̃x̃_it+ṽ_it; first stage x̃_it=π₀z̃_it+π₁z̃_{i,t+1}+ς_it — i.e., the covariate is regressed on current treatment AND its lead.

If y,x are not observed in the same dataset, two-sample IV (Angrist-Krueger 1992; Inoue-Solon 2010) can be used with leads of z instrumenting x (Remark 8) — this is exactly what's done in the SNAP application, since income and spending come from different data sources.

**Dynamic extension (Section IV.A):** ỹ_it = Σ_{m=-G}^{M} β_m z̃_{i,t-m} + η̃_it′γ + ε̃_it (eq.23), with Assumptions 1′/2′ — allows anticipatory (G periods before) and lagged/dynamic (M periods after) treatment effects, identified via 2SLS with leads of z beyond period G as instruments (eq. 24).

**Overidentification (Section IV.B):** if more leads than confounds (K=R but more than R leads available) → BIC-based lead selection recommended (closer leads more informative); if more covariates than confounds (K>R) → efficient GMM weighting, or (if measurement errors are uncorrelated across covariates) an alternative identification route borrowed from the classical measurement-error literature that doesn't need leads as instruments at all. Overidentification tests exist but are subject to standard pre-test-bias caveats (Leeb-Pötscher 2005; Guggenberger 2010) — the authors explicitly note that testing for pre-trends *in the 2SLS-corrected plot* is "intuitively similar" to an overidentification test, and inherits the same pre-testing critique they level at the naive approach.

## 4. Data (per application)

| Application | Unit i | Time t | Outcome y | Policy z | Covariate x (proxy for confound η) | Source |
|---|---|---|---|---|---|---|
| SNAP (III.A) | households | calendar quarters | at-home food expenditure; store-brand share | indicator for post-SNAP-entry | household income | Hastings & Shapiro (2018) — RI administrative data (income) + grocery retailer data (spending); regression output shared by authors, underlying microdata confidential |
| Newspaper entry (III.B) | US counties | presidential election years | voter turnout | # of English-language daily newspapers (continuous) | log(voting-eligible population) | Gentzkow, Shapiro & Sinkinson (2011) public AEA replication data |
| Minimum wage (III.C) | US states | quarters, 1985-2014 | log(teen 16-19 emp/pop ratio) | log(state minimum wage) (continuous) | log(prime-age 25-55 emp/pop ratio) | CPS Outgoing Rotation Groups (public, NBER) + David Neumark's public Minimum Wage Dataset |

Simulations (Section II): N=1,000 cross-sectional units, T=10 usable time periods (after 20-period burn-in), ~200/1,000 units experience an "event" per draw; AR(1) confound η_it=ρη_{i,t-1}+ζ_it with ρ∈[0,0.9]; 2,000-5,000 replications per design point.

## 5. Statistical Methods

- Estimator: exactly-identified 2SLS (or GMM if overidentified), as detailed in §3 above.
- Standard errors clustered at the unit level (household/county/state as appropriate).
- Inference: both pointwise 95% CIs and **uniform 95% sup-t confidence bands** (Olea & Plagborg-Møller 2019) reported in every event plot — the paper explicitly critiques the field's convention of reporting only pointwise CIs (footnote 12: 7/7 AER 2016 event plots with CIs used only pointwise bands).
- Weak-identification-robust inference: Anderson-Rubin (AR) test inversion used when the first stage is weak (minimum-wage application) — yields a valid but potentially unbounded (e.g., (−∞,∞)) confidence set via a projection argument, rather than a falsely-precise conventional CI.
- Relevance/instrument-strength diagnostic: **coefficient on the excluded lead in the first stage**, reported in every application's results table (Tables 1-3) — e.g., SNAP first-stage coefficient −151.81 (SE 2.55, highly significant); newspaper 0.0128 (SE 0.0017, significant); minimum wage 0.0314 (SE 0.0136, comparatively weak, and indeed the application that fails to identify β precisely). No formal first-stage F-stat/weak-IV threshold is stated numerically, but the AR-test-based confidence interval serves as the de facto weak-instrument-robust check.
- Overidentification testing (Section IV.B) is available but explicitly not recommended as a model-selection device due to pre-test bias.

## 6. Findings — naive OLS event-study vs. corrected 2SLS

| Application | Outcome | Naive (no control) | Direct control for x | Proposed 2SLS | Comment |
|---|---|---|---|---|---|
| SNAP | monthly food expenditure | $85.97 (1.23) | infeasible (x,y not jointly observed) | $84.35 (1.11) | negligible pre-trend in y → 2SLS barely changes estimate |
| SNAP | store-brand share | −0.44 pp (0.04) | infeasible | −0.70 pp (0.04) | clear pre-trend in y → 2SLS increases magnitude ~60% |
| Newspapers | voter turnout | 0.26 pp/paper (0.09) | 0.37 pp/paper (0.10) | 0.34 pp/paper (0.13) | naive differs from both controlled estimates; 2SLS ≈ direct control here (p=0.714 for equality) |
| Minimum wage | log(teen emp/pop) elasticity | −0.0114 (0.0743), insig. | −0.0094 (0.0708), insig. | 0.0003 (0.0668), CI=(−∞,∞) via AR | weak first stage (covariate pre-trend too noisy) → method correctly reports "cannot learn about β" rather than a spuriously precise number |

Simulation results (Section II): among 5 feasible estimators (naive/no-control, x-as-direct-control, proposed 2SLS, linear-trend-extrapolation, pre-test-then-proceed-or-give-up), **only the proposed 2SLS estimator is centered near the true β and achieves ~95% CI coverage** across most of the (ρ, R²) parameter space (ρ = confound autocorrelation, R² = quality of x as a proxy for η); it degrades only in weak-identification regions (low ρ or low R²). All four alternative estimators show substantial bias and badly miscalibrated coverage throughout. The standard "pre-test for pre-trends, then proceed naively if not rejected" strategy is shown to be badly underpowered — even at ρ=0.9, the null of no pre-trend is rejected in under 30% of simulations despite a pre-trend always being present in the population by construction.

## 7. Contributions vs. Prior Event-Study/DiD Practice

- First formal proposal to use an *unaffected covariate related to the confound* to adjust causal inference for pre-trends in a linear panel model (the authors explicitly note Gentzkow-Shapiro-Sinkinson 2011's appendix used a similar-in-spirit but informally-justified estimator; this paper formalizes and generalizes it).
- Converts an ad hoc binary "eyeball the pre-trend plot" diagnostic into a formal identification strategy with testable rank/relevance conditions and a standard 2SLS estimator — directly attacking the widespread applied practice (documented via their own survey of the 2016 AER: 11/16 linear-panel papers discuss pre-trends, only 2/11 formally test them) of using significance of a pre-trend coefficient as a pass/fail gate for proceeding with a standard event-study regression.
- Formally distinguishes their approach from: control-variable approaches (requires x to be a *perfect* proxy to work); differencing y−x (requires γ=λ exactly); linear-trend extrapolation (requires η's post-event path to be inferable from its pre-event linear trend); classical measurement-error/factor-model identification (needs multiple proxies with cross-equation covariance restrictions — they get away with one, at the cost of assuming strict exogeneity of z w.r.t. x's measurement error); Griliches-Hausman-style lagged-IV approaches (needs known/serially-uncorrelated measurement-error structure); Ashenfelter-Card-style untreated-comparison-group extrapolation; synthetic control (designed for few treated units and large-T asymptotics with observable-based conditional exogeneity, vs. their large-N/fixed-T setting and latent-trend structure).
- Explicitly and repeatedly acknowledges (Remark 2, p.3312) that it does **not** address treatment-effect heterogeneity under staggered adoption (the Sun-Abraham/Goodman-Bacon/de Chaisemartin-D'Haultfoeuille TWFE critique) — an important limitation, not a contribution, but worth noting since it's explicitly flagged rather than ignored.

## 8. Replication Feasibility

- **AEA open-data archive:** dataset entry exists — Freyaldenhoven, Hansen & Shapiro (2019), "Pre-Event Trends in the Panel Event-Study Design: Dataset," AER, https://doi.org/10.1257/aer.20180609 (standard AEA replication-package DOI, per AEA data policy).
- **Newspaper application:** fully public — original Gentzkow-Shapiro-Sinkinson (2011) AEA replication data (https://www.aeaweb.org/articles?id=10.1257/aer.101.7.2980).
- **Minimum-wage application:** fully public — CPS Outgoing Rotation Groups (NBER, http://www.nber.org/data/morg.html) + David Neumark's public Minimum Wage Dataset (http://www.socsci.uci.edu/~dneumark/datasets.html).
- **SNAP application:** NOT fully public — underlying Rhode Island administrative/retailer microdata are confidential; the authors obtained and used only *regression output* shared directly by Hastings & Shapiro (URLs given for the shared output files, accessed Jan 2018). A researcher could not fully replicate this application from public data alone.
- **No dedicated software package.** The estimator is implemented as a direct 2SLS regression (covariate as an endogenous/mismeasured regressor, lead(s) of treatment as excluded instrument(s)) — any standard IV/2SLS routine (Stata `ivregress`/`ivreg2`, R `ivreg`/`AER::ivreg`, `fixest::feols` with an IV formula, etc.) suffices once the researcher has chosen the covariate x and lead(s) as instruments; no specialized estimator or package is required. Uniform confidence bands require separately implementing the Olea-Plagborg-Møller (2019) sup-t procedure (their own R package `SimInf`/`ivDiag`-type simulation-based approach is referenced but not distributed as part of this paper). This is a **low barrier to implementation** relative to, e.g., Callaway-Sant'Anna's `did` package — but the researcher must supply their own well-chosen covariate.

---

## Plain-English summary of what this means for applying the method to the Reddit AI-ban project

**On Q1 (covariate requirements):** the method needs a panel covariate x_it — varying by subreddit *and* time, observed across the same pre/post-ban window as the outcome — that (a) is plausibly moved by the *same* latent confound driving both the ban decision and engagement decline (i.e., something that tracks "community health/decline" the way household income tracks SNAP eligibility or prime-age employment tracks labor demand), (b) is NOT itself directly affected by the ban policy, and (c) shows a **strong, clearly detectable pre-trend** ahead of the ban date — this last point is not optional window-dressing, it is the instrument-relevance condition, and the paper's own minimum-wage application shows what happens when it's violated: the corrected estimator returns an uninformative (−∞,∞) interval rather than a wrong-but-precise number. For the Reddit project this means the search should be for something like: a pre-ban trajectory in a *different, ban-immune* signal that plausibly reflects the same underlying "community is declining" process moderators are reacting to (e.g., moderator turnover/burnout signals, rule-change frequency, a different platform's engagement with the same community if available, subscriber growth rate, or some engagement measure structurally insulated from the AI-ban mechanism itself) — and that signal must itself show a visible, statistically strong pre-ban trend, not just plausibly correlate with the story.

**On Q2 (staggered timing):** good news — the paper's core machinery already handles calendar-staggered adoption dates across units natively; it is not a single-common-event-date method requiring extension, and all three of its own empirical applications (household-level, county-level, state-level) use staggered timing exactly like the ~1,043-subreddit staggered AI-ban setting. However, the authors explicitly flag — and explicitly do NOT solve — the separate problem of treatment-effect **heterogeneity** across staggered cohorts (the standard TWFE-under-staggered-adoption bias that Callaway-Sant'Anna/Goodman-Bacon/Sun-Abraham address), stating only "we expect similar issues to arise in our setting." So this method is not a substitute for (and does not obviously compose cleanly with) a Callaway-Sant'Anna-style estimator — it solves a different, complementary problem (confounding/pre-trends from selection-on-trends) and assumes a homogeneous β. Combining the two identification strategies (staggered-robust estimation AND confound-correction via an auxiliary covariate) is not something this paper attempts or discusses, and would likely require nontrivial extension work.

---

**Reading log:** all 32 pages read, in 3 batches of PDF splits (pp1-12, pp13-24, pp25-32), per the split-pdf protocol. Both Q1 and Q2 were answered directly from the text with explicit page/equation/remark citations (not inferred) — Q1 from Section I.B (p.3313, Assumptions 1-2, Remarks 3-6) plus the Section III.C minimum-wage application's demonstrated failure mode (p.3333-3334); Q2 from the model setup's per-unit event-time definition (p.3319), all three Section III applications' unit structures, and the explicit acknowledgment in Remark 2 (p.3312) regarding unresolved treatment-effect heterogeneity under staggered adoption.
