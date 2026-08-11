# Imbens & Viviano (2023), "Identification and Inference for Synthetic Controls with Confounding," arXiv:2312.00955

**Read status:** COMPLETE — all 3 batches read (pp. 1-34 of 34, full paper including appendices).

## Context for this read (why we're reading this paper)

Evaluating as a candidate identification-strategy fix for a Reddit AI-content-ban staggered
DiD project. That project's Callaway-Sant'Anna DiD has a persistent, well-documented
parallel-trends violation traced to apparent selection into treatment timing (divergence
opens 25+ months pre-treatment, closes as treatment approaches). Ruled out: anticipation,
control-pool composition, spillover, outcome-choice, estimator artifact — across ~15 robustness
checks. A `gsynth` (generalized synthetic control / IFE) pilot found via cross-validation
**zero exploitable latent factors** (r*=0 selected, MSPE worsens as factors added) — i.e.
`age_years` and `over18` don't span whatever unobserved heterogeneity drives the divergence.
Central question for the notes: does IV's confounding-aware factor model relax the condition
that made gsynth fail, or does "zero factors" doom any factor-model approach equally?

---

## 1. Research question

How to do identification and *inference* for Synthetic-Control-type estimators (horizontal
regression / vertical regression aka classic SC / Synthetic DiD) in panel settings where the
**factors and loadings of the outcome-generating process are themselves random and can act as
unobserved confounders** — i.e., *who* gets treated depends on unit-level unobservables
(loadings), and *when* treatment starts depends on time-varying unobservables (factors). Prior
SC/matrix-completion literature (Abadie et al. 2010; Athey et al. 2021; Arkhangelsky et al. 2021)
largely treats factors/loadings as **fixed, low-rank, and treats counterfactual estimation as a
pure prediction problem** — assignment is non-random or matched almost surely, so inference need
only account for idiosyncratic noise. This paper instead asks: (i) what identification
restrictions on the (random) factors/loadings justify each regression strategy, and (ii) which
source of randomness must inference account for, given the confounding mechanism.

## 2. Audience

Econometric theory / panel-data causal inference sub-community: synthetic control (Abadie),
matrix completion / interactive fixed effects (Athey, Bai, Moon-Weidner), synthetic DiD
(Arkhangelsky), double-robust/semiparametric efficiency (Farrell). JEL C33. Highly technical —
identification propositions + asymptotic inference theorems, not an applied/empirical paper.

## 3. Method — THE KEY SECTION

### 3(a). The confounding model — Assumption 1 (High-dimensional factor model), p.6

```
Y_i,t(0) = (λ_t + Λ̃_t)ᵀ(γ_i + Γ̃_i) + ι0,i + ι1,t + ε_i,t
```
where `Γ̃_i, Λ̃_t ∈ R^r` are **random** factors/loadings with mean zero (in expectation,
unconditionally), `λ_t, γ_i ∈ R^r` are **fixed constants** (nonrandom parts), `r` possibly
unknown, and `ε_i,t` is idiosyncratic noise independent of everything (Assumption 2).
Confounding enters as: **loadings (Γ̃_i) confound *who* is treated** (correlated with N0, the
unit at which treatment starts), and **factors (Λ̃_t) confound *when* treatment starts**
(correlated with T0). Assumption 2 forces these two confounding channels to be *independent
processes* of each other (simplification, not required in general).

**Is this a strict generalization of the IFE model gsynth uses, or structurally different?**
The paper is explicit (p.6, "main difference..."): standard IFE/factor-model methods (Athey
et al. 2021 matrix completion; Bai 2009; Xu 2017/gsynth's underlying model) treat the factors
and loadings as **fixed, deterministic, and low-rank** — the entire estimation problem is a
prediction/interpolation problem because the researcher can consistently estimate the full
factor structure, and unconfoundedness of assignment given the *estimated* factors is assumed
by construction (assignment can depend on the factors, but since you recover the factors
exactly, this doesn't bias you). Imbens-Viviano's model makes **both Γ̃_i and Λ̃_t random
variables** that are allowed to be **correlated with the assignment mechanism (N0, T0)** —
this is a genuine structural generalization in the direction of confounding, not merely a
bigger factor space. It is NOT simply "more factors" — it's "factors that the assignment
process can depend on, and that you do NOT fully recover / control for." Critically for the
practical case: their identification results (Assumptions 4/5, Props 3.1-3.4) show that
consistent identification requires only matching a **low-dimensional / sparse subset** of the
confounding factors or loadings (whichever the researcher believes is "low-dimensional
endogenous") — they explicitly contrast this with "usual low-rank restrictions in factor
models, that instead typically assume we can consistently estimate all interactive fixed
effects" (p.8, text after Assumption 4). So structurally: gsynth assumes you can recover ALL
factors and that assignment given the factors is ignorable; IV assumes you can match/balance
only a SPARSE subset of (endogenous) factors while the rest remain unrestricted/high-
dimensional confounders whose bias cancels via careful weight construction (vertical/
horizontal) or via the double-robust product structure (Synthetic DiD, Prop 3.3).

**(b) Identification strategy.** Three regression strategies map to three different
"limited confounding" assumptions:
- **Horizontal regression** (Assumption 4, "limited confoundedness over TIME"): requires being
  able to find weights `w_h, v_h` (pre/post) that exactly match the **endogenous, low-dimensional
  factors λ_t** (`Σ w_h,s λ_s = Σ v_h,t λ_t`); the *remaining* random factors Λ̃_t must be
  exogenous (Assumption 4(A): Y_i,t(0) ⊥ [N0,T0] | Γ̃_i). This is "no high-dimensional TIME
  confounders."
- **Vertical regression / classic SC** (Assumption 5, "limited confoundedness over UNITS"):
  symmetric — requires weights `w_v, v_v` matching the endogenous, low-dimensional **loadings**
  γ_i exactly; remaining loadings Γ̃_i must be exogenous. This is "no high-dimensional UNIT
  confounders." Mirror image of the horizontal case, inverting factors ↔ loadings.
- **Synthetic DiD** (Prop 3.3, p.10): double-robust. Bias = `(Γ̄_pre(w_v) - Γ̄_post(v_v))ᵀ
  (Λ̄_pre(w_h) - Λ̄_post(v_h))` — a **product** of the unit-level mismatch and the time-level
  mismatch. Bias is zero if EITHER factor is well-matched (i.e., either no high-dim unit
  confounders OR no high-dim time confounders) — genuine double robustness, novel
  characterization (builds on Arkhangelsky et al. 2021 intuition but formalized here as a
  function of the *distributional* properties of factors/loadings, differs from prior DR
  literature like Farrell 2015 which frames DR via estimator convergence rates, not population
  mismatch).
- Table 1 (p.12) is the master summary: for each of {Horizontal, Vertical, Synthetic DiD,
  PCA/Least Squares}, it lists the Assumption, the residual "source of randomness" to use for
  inference, and the "confounding effects" (nonzero-expectation components). Notably PCA/Least
  Squares row: assumption = "No high rank confounders," source of randomness = ε_i,t only,
  confounding effects = `(Γ̃_i+γ_i, Λ̃_t+λ_t)` — i.e., **plain factor-model/PCA estimation
  requires NO high-dimensional confounding in EITHER dimension** — the strictest assumption of
  the four, consistent with gsynth-type approaches needing full recoverability.

**(c) Additional data requirements beyond standard SC/gsynth?** Nothing new so far through
p.12 in terms of extra data — no auxiliary instrument required for the basic identification
results (Props 3.1-3.4); it's an assumption on the DGP/assignment relationship, not an
additional-variable requirement. This needs re-checking once we reach Sections 4-5 (inference,
convergence rates) and any practical/estimation guidance — watch for whether *rank selection*
or factor-estimation in practice needs more pretreatment periods (T1) or covariates. Already
flagged in intro (Sec 1, p.4): "sufficiently fast convergence rates of the estimated weights
also require some restrictions on the distribution of factors **before the treatment time
occurs**" — i.e., pre-treatment period richness is load-bearing for the estimation (not just
identification) side. Need Section 5 for full comparison with factor models.

**(d) Degenerate case r=0 (zero confounding factors) — not yet directly addressed.** Not yet
covered in pp.1-12; Table 1's "PCA/Least Squares" row and the Section 5.3 promise ("extensive
discussion of theoretical comparisons of synthetic control weights and estimators for factor
models," flagged p.5) are the most likely places this gets addressed. Flagging for batch 2/3:
need to check whether their framework, when r=0 (no factors truly exist / not exploitable),
reduces to something simpler (e.g., a plain DiD/two-way-FE estimator) or whether the paper's
value-add assumes r>0 is a maintained feature of the DGP. Provisionally: since Assumptions 4/5
only require matching factors *if they are endogenous and low-dimensional*, if there are
literally zero latent factors confounding treatment timing, there's nothing to match — but the
paper's entire selling point is a way to handle the case where such factors are NOT
observable/estimable directly. If gsynth's CV already established r*=0 confounding-relevant
factors are estimable/exploitable from the given covariates, that is an *empirical estimation*
finding about gsynth's specific factor-estimation procedure on this dataset, not necessarily
proof that no such latent confounding process exists — this distinction (whether r*=0 under
gsynth's CV means "no confounding" vs. "gsynth's estimator couldn't find/estimate the
confounding factors from available data") is central to the applicability verdict and needs
resolving using Section 5.3's discussion of when SC weights remain informative vs vacuous
under weak/high-dimensional factors.

**(d) UPDATE after Section 5.3 (pp.21-22) — the degenerate/zero-factor case, and the
gsynth-vs-SC-weights distinction.** This is the single most important finding for the
applicability verdict. Key facts from Section 5.3 ("Factor models estimators"):

- The paper rewrites its model (Eq. 16, p.21) as `Y_i,t(0) = λ_t'Γ_i + Λ̃_t'Γ_i + ε_i,t`, where
  `λ_t'Γ_i` is the LOW-RANK (endogenous) piece and `Λ̃_t'Γ_i` (=η_i,t combined with ε) can be an
  arbitrarily HIGH-RANK, but EXOGENOUS, piece.
- Direct quote (p.21): "Two main differences from properties of least squares estimators as in
  Bai (2009) is that Synthetic Control does not require a (i) **low-rank assumption on the
  factors, but only a low-rank assumption on the endogenous factors**; (ii) **it does not
  require to specify or estimate the number of (endogenous) factors**."
- This is the crux: gsynth/IFE-style least-squares factor estimation (Bai 2009; Xu 2017) MUST
  estimate the full factor structure and requires knowing (or selecting via CV, as this
  project's gsynth pilot did) the number of factors r. Imbens-Viviano's SC/vertical/horizontal/
  Synthetic-DiD weight estimators (Section 5.1's penalized L2-norm optimization, which is
  literally the Arkhangelsky-et-al./Abadie-et-al. weight-fitting procedure) **never estimate r
  and never try to recover the factor matrix at all** — the weights are fit directly by
  minimizing an outcome-balancing loss (Eq. 9-10). Per the "Balancing" remark (Remark 4, p.19):
  "the Synthetic Control method averages over the component η̃ to obtain consistent weight's
  estimators **without estimating the factors directly**."
- Consequently, r*=0 from a gsynth-style CV procedure is a finding about a SPECIFIC
  factor-recovery algorithm's inability to find low-rank *predictive* structure using its
  particular estimation approach (PCA/EM on control-unit outcome trajectories, cross-validated
  for the best pre-treatment fit) — it is NOT evidence that no weight-based rebalancing could
  ever succeed. The paper's own convergence-rate result (Section 5.1, "rank(A)" discussion,
  p.19) shows that the SC weight-estimator's error depends on `rank(A)`, the rank of the
  ENDOGENOUS-factor loading matrix, which can be small "even in settings where Λ̃_t is
  high-dimensional" — i.e., precisely the situation where an omnibus factor-recovery method
  like gsynth would need to fit many factors (and might fail/find nothing informative via CV),
  while a weight-balancing method could still work IF the endogenous part is low-rank/sparse.
- HOWEVER — critical asymmetry for the applicability verdict: the paper's simulation (Table 3,
  p.22) is a placebo-style, TRUE-NULL exercise (real controls relabeled as fake-treated, true
  ATT=0) that shows SC/vertical/horizontal/Synthetic DiD achieve much lower RMSE (0.020-0.031)
  than PCA/least-squares factor regression (0.674) in a real CPS state-earnings panel. But
  this simulation does NOT test the specific failure mode the Reddit project has: a case where
  the divergence is present AND has already survived ~15 robustness checks that ruled out
  every observable-confound explanation, AND where an omnibus factor-recovery method (gsynth)
  itself found nothing. The IV paper's simulation only shows SC-style weighting is more robust
  than naive PCA regression when factors ARE somewhat present but hard to estimate — it does
  not directly speak to a setting where there may be NO low-dimensional balancing weights that
  work in either direction (i.e., neither Assumption 4 NOR Assumption 5 holds). See
  Applicability Verdict section at the end of these notes for the full reasoning.

## 4. Data — CPS state-earnings panel (Arkhangelsky et al. 2021 data), placebo Monte Carlo

**Table 3 (p.22), the paper's only empirical/simulation illustration through p.24:**
- Data: Current Population Survey (CPS) state-level earnings panel, same dataset used in
  Arkhangelsky et al. (2021)'s Synthetic DiD paper. After removing the originally-treated
  units, T0=30 (pre-periods), T1=10 (post-periods), N=42 (control states).
  Sample size/unit of observation: state x year(?) panel; N=42 states form the placebo donor
  pool.
- Design: placebo/permutation exercise — 2 or 3 (originally-control) units are artificially
  relabeled as "treated" (true treatment effect = 0 by construction), repeated over all
  pairs/triads of placebo-treated units, and RMSE of the estimated ATT is averaged across all
  placebo assignments.
- Estimators compared: Synthetic DiD, Vertical (classic SC), Horizontal, and PCA (first
  estimate principal components via PCA on all control units, then regress each
  placebo-treated unit's outcome on the PCs to get counterfactuals; **number of factors for
  PCA chosen via BIC** — this is the one place a rank-selection procedure is used in the whole
  paper, and only for the PCA benchmark, not for the paper's own preferred estimators).
- Results: RMSE for N1=3 / N1=2 treated units respectively — Synthetic DiD: 0.020/0.025;
  Vertical: 0.020/0.025 (essentially tied with Synthetic DiD here); Horizontal: 0.026/0.031;
  PCA: 0.674/0.674 (roughly 27-34x worse than the SC-style estimators).
- No other empirical application in the main text through p.24; no Monte Carlo DGP simulation
  with a known ground-truth confounding structure (the placebo design uses real data with
  effect assumed zero, not a simulated factor model with a chosen r).

## 5. Statistical methods

- **Estimators** (Eq. 5-6, p.12): three point estimators — `τ̂_h_n` (horizontal, per unit n),
  `τ̂_v_t` (vertical, per period t), `τ̂_dr` (double-robust Synthetic-DiD-style), each built from
  known/estimated weights (w_h,v_h,β_h / w_v,v_v,β_v) and then averaged across units/periods
  with additional weights q_h, q_v (recommended: uniform, q_h=1/N1·1, q_v=1/T1·1; Remark 2, p.12
  — relevant only under heterogeneous treatment effects).
- **Weight estimation in practice (Section 5.1, Eq. 9-10, p.17; Algorithm 1, p.18)**: weights
  are fit by penalized L2-norm minimization — literally the same objective as Arkhangelsky et
  al. (2021)'s Synthetic DiD / Abadie-et-al.-style SC, with weight-simplex constraints
  (`1'w=1, w≥0`), an l∞-norm cap (`||w||∞ ≤ T0^(-2/3)` etc., ruling out sparse/single-donor
  solutions), and an L2 ridge-type penalty `p_h·N(||w||²+||v||²)` for stability. This is a
  **direct outcome-balancing regression, not a factor-recovery procedure** — no PCA/EM/factor
  extraction step anywhere in the point-estimation pipeline for horizontal/vertical/Synthetic
  DiD. Framed as an error-in-variables problem (Eq. 11-14) using rate results from Hirshberg
  (2021) "Least squares with error in variables."
- **Proximal/IV-based alternative (Section 5.2, p.20)**: an alternative weight-estimation
  route using proximal-inference moment conditions (in the spirit of Shi et al. 2021, Imbens
  et al. 2021) — requires finding auxiliary variables Z_t (proxies, independent of ε_i,t)
  satisfying an orthogonality condition (Eq. 15) with the factors, or analogously an
  instrument X_i for the loadings side. **This IS an additional-data requirement**: unlike the
  main L2-penalized weight estimator, the proximal route needs the researcher to identify and
  supply valid proxy/instrument variables not otherwise used in the base model — the paper
  flags this explicitly as the "main advantage... does not impose restrictions on the
  distribution of the endogenous factors... However, it requires finding a set of proximal
  variables."
- **Rank selection**: NOT needed/used for the paper's own preferred estimators (horizontal,
  vertical, Synthetic DiD) — by design, Section 5.3 emphasizes this is a selling point ("does
  not require to specify or estimate the number of (endogenous) factors"). BIC is used ONLY
  for the PCA/least-squares comparison estimator in the Table 3 simulation (a benchmark the
  paper is arguing AGAINST), not for the paper's own methods.
- **Inference procedure (Section 4, pp.12-16)**: Purely asymptotic-normality-based, NO
  bootstrap or resampling. Two main results:
  - **Theorem 4.1** (p.13): for horizontal regression with known (oracle) weights,
    `(τ̂_h(w*,v*,β*,q_h) − τ) / V̄_h^(1/2)(N,T,q_h) →_d N(0,1)`, where the variance
    `V̄_h(N,T,q_h) = Var(Σ_n q_h,n Σ_t v*_h,t Y_n,t | N0=N,T0=T,(Γ̃_i)_i≥1)` is CONDITIONAL ON
    THE LOADINGS but not the factors — "the variance can be estimated directly using the
    empirical moments of the post-treatment outcomes." Symmetric result holds for vertical
    regression (Λ̃_t conditioned on, not Γ̃_i), stated in prose right after Corollary 1 (p.14).
  - **Corollary 1** (p.14): decomposes V̄_h into a term driven by idiosyncratic noise
    (`σ²_ε‖q_h‖²‖v*_h‖²`) plus a term `ρ_N1(q_h)‖v*_h‖²` where `ρ_N1(q_h) = ‖Σ q_h,n(Γ̃_n+γ_n)‖²`
    captures the STRENGTH of unit-level confounding; converges to zero only if there is truly
    no unit-level confounding (loadings concentrate around their unconditional mean).
  - **Corollary 2** (p.15): shows inference is unaffected by using ESTIMATED (data-dependent)
    weights instead of oracle weights, provided the estimated weights converge to the oracle
    ones at rate `o_p(N1^(-1/2) T1^(-1/2))` — i.e., standard "estimated-weights don't add extra
    variance" plug-in result, conditions on weight-estimator convergence deferred to Section 5.
  - **Theorem 4.2** (p.16): for Synthetic DiD (`τ̂_dr`), a valid (1-α) confidence interval uses
    the MAX of two variances, each conditional on one of the two confounder types (loadings or
    factors) — `max{V_h(v*_h,v*_v), V_v(v*_v,v*_h)}` — a conservative/worst-case-variance
    construction reflecting that the researcher doesn't know ex ante which of Assumption 4/5
    actually holds. This differs fundamentally from Arkhangelsky et al. (2021)'s own inference
    (built for fixed/nonrandom factors), and is the paper's distinct inference contribution.
  - **Remark 3 / Appendix A** (mentioned p.15, detailed content deferred to batch 3): extends
    to a single treated unit via connection to Abadie-et-al. placebo tests, under an additional
    condition that a donor pool of "placebo treated units" can be found whose loadings exactly
    match the remaining controls.
- **Convergence rates, full and formal (Table 2, p.17; Corollary 1 discussion, p.14-16)**:
  - Horizontal: SE bounded by `‖v*_h‖₂ · ‖Σ_n q_h,n(Γ̃_n+γ_n)‖₂` for arbitrary weights q_h
    summing to 1 — i.e., driven by the (weighted-average) magnitude of unit-level confounders.
  - Vertical: symmetric, `‖v*_v‖₂ · ‖Σ_t q_v,t(Λ̃_t+λ_t)‖₂` — driven by time-level confounders.
  - Synthetic DiD: SE bounded by the MIN (∧, "and" operator in the bound, described as
    "the minimum of...") of the pre/post MISMATCH (not just level) of unit confounders and
    time confounders — since it only needs one of the two mismatches to vanish. This is the
    formal version of the double-robustness/rate-superiority result previewed in the intro.
  - Numerically: rate is `1/√N1` under arbitrarily endogenous factors/loadings, up to
    `1/√(N1T1)` if fully exogenous (matches intro preview, p.3-4); Synthetic DiD's rate depends
    on mismatch (pre vs. post reweighted expectations), which is a strictly weaker requirement
    than the level of confounding being small.

## 6. Findings (through p.12)

- Prop 3.1 (Horizontal identification): under Assumptions 1,2,4, a weighted-average identity
  holds for E[Y_i,t(0)] relating post-period to pre-period, up to weights and intercept
  β_0,h(w_h,v_h).
- Prop 3.2 (Vertical identification): symmetric result inverting factors/loadings, under
  Assumption 5.
- Prop 3.3 (double robustness of Synthetic DiD): bias is exactly the *product* of pre/post
  loading-mismatch and pre/post factor-mismatch (Eq. 4) — zero if either mismatch term is zero.
- Prop 3.4 (Conditioning sets): formalizes exactly which variables each estimator is unbiased
  conditional on (loadings for horizontal, factors for vertical, unconditional for DR/Synthetic
  DiD, given either Assumption 4 or 5).
- Remark 1: intercept + weights-summing-to-one are necessary for unbiasedness in the presence
  of fixed effects (distinguishes from Shen et al. 2022, who show horizontal=vertical only
  absent intercept/unconstrained weights).
- Remark 2: under **heterogeneous treatment effects**, Synthetic-Control-type estimators only
  identify a *weighted combination* of unit-time treatment effects, governed by the balancing
  weights v_v,n; only recovers the simple ATT if Assumption 5 happens to hold with v_v,n=1/N1.

## 7. Contributions (relative to Abadie SC and to IFE/gsynth) — provisional through p.12

- Genuinely new vs. Abadie-style SC: formal treatment of *why* SC/vertical-regression is valid
  under a specific confounding restriction (no high-dim unit confounders) rather than assuming
  assignment is as-good-as-random / matched almost surely.
- Genuinely new vs. Athey et al. 2021 (matrix completion) / Arkhangelsky et al. 2021 (Synth
  DiD) / other IFE-style factor models: those treat factors/loadings as **fixed and low-rank**;
  this paper makes them **random and (possibly) high-dimensional**, and derives which parts of
  that high-dimensional structure must be "low-dimensional and matched" for each estimator
  (horizontal/vertical/DR) to remain valid. Also derives inference (which source of randomness
  to use per estimator) — described in intro as absent from prior literature.
- Section 5.3 delivers on the promised comparison. Contributions vs. IFE/least-squares
  factor-model estimators (Bai 2009; Moon & Weidner 2017; Xu 2017/gsynth's underlying
  approach): (i) SC/vertical/horizontal/Synthetic DiD need only a low-rank assumption on the
  ENDOGENOUS part of the factor structure, not the whole factor space; (ii) they never need to
  specify/estimate the number of factors r (Moon & Weidner 2017's results, by contrast,
  explicitly REQUIRE the number of factors to be known — with unknown r, stronger rank
  restrictions on the error term are needed per Moon & Weidner 2015); (iii) formal contrast
  with Chamberlain & Rothschild (1982) approximate factor models — the low-dimensional
  endogenous piece `λ_t'γ_i` CANNOT be cleanly separated from the exogenous high-dimensional
  piece `Γ̃_i'Λ̃_t`, unlike in Chamberlain-Rothschild's setup, and this is flagged as also
  distinguishing this framework from Athey et al. (2021)'s matrix-completion causal panel
  approach (their Section 8.2).
- Direct empirical validation (Table 3): SC-style weight estimators vastly outperform a
  PCA/least-squares factor-model estimator (with BIC-selected rank) in a real placebo
  benchmark — 20-30x lower RMSE. This is the paper's strongest concrete evidence that
  weight-balancing survives exactly the situation where naive factor-model/PCA approaches
  struggle.

## 8. Replication feasibility

No public code repository, package, or software-availability statement encountered through
p.24 (need to check References/Appendix in batch 3, but there is no footnote or explicit
"code available at..." statement in the main text). Implementing this would require, for a
team already running `did`/`DRDID`/`gsynth`:
- **Horizontal/vertical weight estimators (Eq. 9-10, Algorithm 1)**: essentially IDENTICAL in
  spirit and computational form to the existing `synthdid` R package (Arkhangelsky et al.
  2021's own implementation) — same penalized-L2 objective, same simplex + l∞-norm
  constraints. A team with `gsynth` already installed almost certainly already has (or can
  easily add) `synthdid`; horizontal regression is the same objective with roles of
  time/unit swapped, likely a small custom wrapper around `synthdid`'s internals or a
  from-scratch `optim`/quadratic-program call (small effort — likely under a day for someone
  comfortable reading the `synthdid` source, since the objective (Eq. 9) is explicit and the
  constraint set is simple: nonnegative weights, l1=1, l∞ cap).
- **Synthetic DiD component (τ̂_dr, Eq. 5)**: directly available via `synthdid` package
  (already implements Arkhangelsky et al. 2021's Synthetic DiD estimator) — likely near-zero
  marginal engineering effort beyond wiring it into the existing panel data pipeline, EXCEPT
  the inference procedure (Theorem 4.2's max-of-two-variances CI) is NOT what `synthdid`'s
  default jackknife/placebo SEs compute — implementing the paper's actual variance formula
  (max of the two conditional variances, Eq. in Theorem 4.2) would require custom code (the
  formulas are fully explicit, moderate effort, no package currently implements this specific
  double-robust CI as far as encountered in the paper).
- **Proximal/IV weight variant (Section 5.2)**: would require identifying and justifying valid
  proxy variables per Eq. 15 — substantially more work, is a genuinely separate research
  design decision (finding a Z_t or X_i, i.e., its own instrument-relevance argument), not a
  drop-in code change.
- Overall assessment: the core horizontal/vertical/Synthetic-DiD point estimators are LOW
  engineering lift (mostly already-existing `synthdid`/custom-optimization code); the paper's
  novel INFERENCE procedure (conditional-variance selection depending on assumed confounding
  direction, Theorem 4.1/4.2) is the part that would need custom implementation, of moderate
  (not large) difficulty since all formulas are closed-form / plug-in empirical moments (no new
  simulation or bootstrap machinery required).

## Open items to resolve in batches 2-3

1. Section 5 (and especially 5.3) — the promised gsynth/factor-model comparison; central to the
   applicability verdict. **RESOLVED in batch 2 — see updated Section 3(d)/7/Applicability below.**
2. Full inference section (Section 4) — asymptotic theorems, standard errors, any bootstrap
   or other resampling procedure. **RESOLVED in batch 2 — Theorems 4.1, 4.2 read; no bootstrap,
   pure asymptotic normality + plug-in variance.**
3. Rank/factor-number selection procedure, if any. **RESOLVED — see 5. Statistical methods
   update: NO rank selection needed/used for the SC-style estimators; BIC used only for the
   PCA benchmark in the simulation.**
4. Whether r=0 (no confounding factors) is treated as a degenerate/trivial case. **Addressed
   in 3(d) update below — not literally discussed as "r=0" but the paper's Section 5.3
   discussion directly implies the SC-weight approach does not require knowing/estimating r at
   all, which is the load-bearing point for the applicability verdict.**
5. Data/simulation illustration — **RESOLVED: Table 3, CPS state-earnings panel data
   (Arkhangelsky et al. 2021 dataset), placebo-style Monte Carlo. See Section 4 update below.**
6. Convergence-rate theorems in full — **RESOLVED, Theorems 4.1/4.2 + Corollaries 1/2 + Table 2.**

## Batch 3 (pp. 25-34: Appendices A, B, C) — findings

- **No code/software repository anywhere in the paper.** References list (pp.25-26) contains
  no GitHub/package link; no data/code availability statement in Conclusion or Appendices.
  Confirms the replication-feasibility assessment above: this is a theory paper with a
  standalone illustrative simulation (Table 3), not a paper shipping a package.
- **Appendix A (pp.26-27): randomization inference for a SINGLE treated unit.** Formalizes the
  Abadie-et-al. (2010) placebo-test idea for this framework via Algorithm 2 + Assumption 8 (a
  restatement of Assumption 5's "match the endogenous loadings" condition, but now applied
  WITHIN the control pool to construct a donor pool of "placebo treated units"). Theorem A.1
  gives asymptotic exchangeability of the placebo statistics across control units, enabling a
  permutation-based p-value even with N1=1. **Not directly relevant to the Reddit project**,
  which has ~1700 treated subreddits (large-N1 regime, not the single/few-treated-unit case) —
  Section 4's main asymptotic-normality results (Theorems 4.1, 4.2) are the applicable ones,
  not Appendix A.
- **Appendix B (p.27-28): Proposition B.1**, the formal, high-probability, non-asymptotic
  error bound for the weight estimator θ̂_h (horizontal weights), built on Hirshberg (2021)'s
  error-in-variables theory. Confirms in the proof discussion (last line, p.28): "The
  estimation error depends on the **rank of the matrix A** (i.e., the number of ENDOGENOUS
  factors), but **not on the rank of Γ_i'Λ̃_t**" [the exogenous high-rank part] — this is the
  formal version of the claim already extracted in Section 5.3: only the endogenous-factor
  rank matters for estimation error, not the total factor-space dimension. Reinforces that "no
  usable low-rank structure in the full outcome-generating process" (a gsynth-CV finding) is
  NOT the same statistical object as "the endogenous/confounding part is high-rank" (which is
  what would actually threaten Assumption 4/5 and hence this paper's methods).
- **Appendix C: proofs.** Mechanical; no new conceptual content beyond what's already
  extracted. One incidental confirmation: proofs throughout condition on the assumed-known
  side (loadings for horizontal, factors for vertical) and treat the other side as the sole
  source of CLT randomness — consistent with Table 1's "source of randomness" column.

## Batch 3 update to Section 8 (Replication feasibility) — CONFIRMED

No code repository, package, or software-availability statement anywhere in the paper
(References, Conclusion, Appendices all checked). Full engineering-effort assessment stands
as written above.

---

## Applicability Verdict for This Project

**Short answer: probably not a fix, and the reasoning is subtle — the "zero exploitable
factors" finding from gsynth doesn't mechanically doom Imbens-Viviano's approach the way it
would doom another factor-recovery method, BUT the project's actual problem (a mismatch that
opens 25+ months out and closes as treatment approaches) is very likely a symptom of exactly
the condition that would ALSO make Imbens-Viviano's identification fail — just diagnosed
through a different lens.**

**Why gsynth's r*=0 does not, by itself, prove Imbens-Viviano is doomed.** The paper is
explicit and repeated on this point (Section 5.1's Remark 4, Section 5.3, Appendix B's final
line) that its horizontal/vertical/Synthetic-DiD estimators (a) never estimate the number of
confounding factors r, and (b) their estimation error depends only on the rank of the
ENDOGENOUS factor structure (`rank(A)` in their notation), not on whether the full outcome
process has any exploitable low-rank structure at all. gsynth's cross-validation selecting
r*=0 is a statement about a DIFFERENT estimator — an interactive-fixed-effects/PCA-style
procedure that tries to recover the entire latent factor structure from control-unit outcome
trajectories and asks whether adding factors improves out-of-sample pre-treatment fit. Finding
r*=0 there says "the control units' outcome trajectories don't have low-rank temporal
structure useful for prediction" — a fact about predictive R², not directly a fact about
whether treatment TIMING is confounded with something low-dimensional. In principle these are
different questions, and the paper's own simulation (Table 3) is a real demonstration of
exactly this gap: SC/weight-based estimators (RMSE 0.02-0.03) vastly outperform a
BIC-rank-selected PCA/factor regression (RMSE 0.674) on the same real panel — i.e., a setting
where a factor-recovery method could plausibly select a low or zero rank and perform badly,
while weight-balancing still works.

**Why the project's actual symptom pattern is still bad news for this fix, despite that.**
The load-bearing assumption for ANY of Imbens-Viviano's three regressions (Assumptions 4, 5,
or their disjunction for Synthetic DiD) is that there EXIST reweighting schemes — a set of
pre/post-period weights (horizontal) or control/treated-unit weights (vertical) — under which
the confounding (whatever its dimension) exactly cancels via a match of conditional
expectations (Assumption 4(B)/5(B)). This is a *balancing/matching* condition, not a
*low-rank* condition per se, but in practice this paper's own estimators (Section 5.1)
implement it via `synthdid`/Abadie-style weight-fitting, which can only find good balancing
weights if there IS a good approximate match available in the observed pre-treatment outcome
paths of the specific control pool. The Reddit project's pre-trend problem — a gap that opens
25+ months before treatment and mechanically closes as treatment approaches — is the classic
signature of **selection on a trend/trajectory feature** (e.g., subreddits self-select into
banning AI content based on where their engagement trend was already heading), not a
level-shift confound. This is precisely the scenario where SC-style weighting is known to
struggle: no linear reweighting of control units' outcome LEVELS can replicate a
treatment-correlated DIFFERENCE IN TRAJECTORY SLOPE that is itself the selection mechanism,
because that requires matching not just factor loadings but the entire counterfactual
trajectory shape. Note also this project's earlier finding (per MEMORY.md) that the pre-trend
"survives 9 methods + 2 IV strategies" — Imbens-Viviano would be a 10th and 3rd respectively,
and it shares its core assumption (exact matching of a low-dimensional confounding structure)
with methods this project has already implicitly stress-tested via other channels (e.g., any
prior SC/weighting-adjacent robustness check).

**Bottom line:** gsynth's r*=0 is not itself dispositive evidence against Imbens-Viviano
specifically (they are different estimation strategies with different failure conditions —
this is the one genuinely new, defensible insight this paper offers for the applicability
question). But the SUBSTANTIVE diagnosis already reached elsewhere in this project — that the
divergence looks like trend-based self-selection into timing, not a static/level confound —
is a description of a data-generating process that would ALSO violate Assumptions 4 and 5 (no
low-dimensional exact match exists for a *trend*-based selection mechanism using discrete
unit/period reweighting), meaning Imbens-Viviano's identification conditions are likely to
fail for essentially the same underlying reason gsynth failed, via a different diagnostic
channel (CV over factor rank vs. no valid low-dimensional balancing weights). This paper is
worth citing methodologically (its double-robustness and inference framework are genuinely
useful vocabulary for the write-up, e.g., explaining precisely why the standard confounding
diagnostics don't rescue the design), but it should NOT be expected to produce a materially
different point estimate or resolve the parallel-trends violation if implemented. The most
likely outcome is that Assumption 4/5's balancing condition also fails to hold (undetectable a
priori, would need to be checked empirically by attempting the Section 5.1 weight-fitting and
inspecting whether good pre-period balance is achievable, which is a moderate-effort empirical
check, not a guaranteed fix). Recommend treating this as informative literature for the
identification-strategy discussion in the paper/advisor communication, not as a next
robustness check expected to change the null-result conclusion already reached and communicated
to the advisor on 2026-08-06.
