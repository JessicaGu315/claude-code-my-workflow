# Imbens & Viviano (2023), "Identification and Inference for Synthetic Controls with Confounding," arXiv:2312.00955

**Structured extraction, full paper read (all 34 pages, including appendices).**

## Context for this read

Evaluated as a candidate identification-strategy fix for a Reddit AI-content-ban staggered
DiD project. That project's Callaway-Sant'Anna DiD has a persistent, well-documented
parallel-trends violation traced to apparent selection into treatment timing (divergence
opens 25+ months pre-treatment, closes as treatment approaches). Ruled out: anticipation,
control-pool composition, spillover, outcome-choice, estimator artifact — across ~15 robustness
checks. A `gsynth` (generalized synthetic control / IFE) pilot found via cross-validation
**zero exploitable latent factors** (r*=0 selected, MSPE worsens as factors added) — i.e.
`age_years` and `over18` don't span whatever unobserved heterogeneity drives the divergence.
Central question: does Imbens-Viviano's confounding-aware factor model relax the condition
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
The paper is explicit (p.6): standard IFE/factor-model methods (Athey et al. 2021 matrix
completion; Bai 2009; Xu 2017/gsynth's underlying model) treat the factors and loadings as
**fixed, deterministic, and low-rank** — the entire estimation problem is a
prediction/interpolation problem because the researcher can consistently estimate the full
factor structure, and unconfoundedness of assignment given the *estimated* factors is assumed
by construction. Imbens-Viviano's model makes **both Γ̃_i and Λ̃_t random variables** that are
allowed to be **correlated with the assignment mechanism (N0, T0)** — a genuine structural
generalization in the direction of confounding, not merely a bigger factor space. It is NOT
simply "more factors" — it's "factors that the assignment process can depend on, and that you
do NOT fully recover / control for." Their identification results (Assumptions 4/5, Props
3.1-3.4) show that consistent identification requires only matching a **low-dimensional /
sparse subset** of the confounding factors or loadings — explicitly contrasted with "usual
low-rank restrictions in factor models, that instead typically assume we can consistently
estimate all interactive fixed effects" (p.8). So structurally: gsynth assumes you can recover
ALL factors and that assignment given the factors is ignorable; Imbens-Viviano assumes you can
match/balance only a SPARSE subset of (endogenous) factors while the rest remain
unrestricted/high-dimensional confounders whose bias cancels via careful weight construction
(vertical/horizontal) or via the double-robust product structure (Synthetic DiD, Prop 3.3).

**(b) Identification strategy.** Three regression strategies map to three different "limited
confounding" assumptions:
- **Horizontal regression** (Assumption 4, "limited confoundedness over TIME"): requires
  weights `w_h, v_h` (pre/post) that exactly match the **endogenous, low-dimensional factors
  λ_t** (`Σ w_h,s λ_s = Σ v_h,t λ_t`); the *remaining* random factors Λ̃_t must be exogenous
  (`Y_i,t(0) ⊥ [N0,T0] | Γ̃_i`). "No high-dimensional TIME confounders."
- **Vertical regression / classic SC** (Assumption 5, "limited confoundedness over UNITS"):
  symmetric — weights `w_v, v_v` match the endogenous, low-dimensional **loadings** γ_i
  exactly; remaining loadings Γ̃_i must be exogenous. "No high-dimensional UNIT confounders."
  Mirror image of the horizontal case, inverting factors ↔ loadings.
- **Synthetic DiD** (Prop 3.3, p.10): double-robust. Bias = `(Γ̄_pre(w_v) - Γ̄_post(v_v))ᵀ
  (Λ̄_pre(w_h) - Λ̄_post(v_h))` — a **product** of the unit-level mismatch and the time-level
  mismatch. Bias is zero if EITHER factor is well-matched — genuine double robustness, novel
  characterization (builds on Arkhangelsky et al. 2021 intuition but formalized as a function
  of the distributional properties of factors/loadings, differing from Farrell 2015's
  convergence-rate-based double robustness).
- Table 1 (p.12), master summary: for {Horizontal, Vertical, Synthetic DiD, PCA/Least
  Squares}, lists the Assumption, residual "source of randomness" for inference, and
  "confounding effects." PCA/Least Squares row: assumption = "No high rank confounders,"
  source of randomness = ε_i,t only — i.e., **plain factor-model/PCA estimation requires NO
  high-dimensional confounding in EITHER dimension** — the strictest of the four, consistent
  with gsynth-type approaches needing full recoverability.

**(c) Additional data requirements beyond standard SC/gsynth.** The core identification
results (Props 3.1-3.4) require no auxiliary instrument or extra variable — it's an assumption
on the DGP/assignment relationship, not an additional-data requirement. One exception: the
paper's **proximal-methods alternative** (Section 5.2) for weight estimation DOES require
finding valid proxy variables Z_t (or an instrument X_i) satisfying an orthogonality condition
(Eq. 15) — this is a genuine extra-data/extra-assumption requirement, but it is explicitly
offered as an *alternative* route, not a requirement of the main (L2-penalized weight-fitting)
approach. Also flagged (Introduction, p.4): sufficiently fast convergence of the estimated
weights requires "some restrictions on the distribution of factors before the treatment time
occurs" — i.e., pre-treatment period richness (T0) is load-bearing for estimation, though not
a new *type* of data beyond what SC/gsynth already use.

**(d) The degenerate/zero-factor case — the single most important finding for the
applicability question.** Section 5.3 ("Factor models estimators," pp.21-22) directly
addresses this. The model is rewritten as `Y_i,t(0) = λ_t'Γ_i + Λ̃_t'Γ_i + ε_i,t` (Eq. 16),
where `λ_t'Γ_i` is the LOW-RANK endogenous piece and `Λ̃_t'Γ_i` can be an arbitrarily
HIGH-RANK but EXOGENOUS piece. Direct quote (p.21): "Two main differences from properties of
least squares estimators as in Bai (2009) is that Synthetic Control does not require a (i)
**low-rank assumption on the factors, but only a low-rank assumption on the endogenous
factors**; (ii) **it does not require to specify or estimate the number of (endogenous)
factors**." This is the crux: gsynth/IFE-style least-squares factor estimation (Bai 2009; Xu
2017) MUST estimate the full factor structure and requires knowing/selecting the number of
factors r (via CV, as this project's gsynth pilot did). Imbens-Viviano's SC/vertical/
horizontal/Synthetic-DiD weight estimators (Section 5.1's penalized L2-norm optimization —
literally the Arkhangelsky-et-al./Abadie-et-al. weight-fitting procedure) **never estimate r
and never try to recover the factor matrix at all**; per Remark 4 (p.19): "the Synthetic
Control method averages over the component η̃ to obtain consistent weight's estimators
**without estimating the factors directly**." Appendix B's Proposition B.1 confirms formally:
"The estimation error depends on the rank of the matrix A [i.e., the number of ENDOGENOUS
factors], but not on the rank of Γ_i'Λ̃_t" [the exogenous high-rank part].

Consequently, r*=0 from a gsynth-style CV procedure is a finding about a DIFFERENT
estimator — one that tries to recover the entire latent factor structure from control-unit
outcome trajectories and asks whether adding factors improves out-of-sample pre-treatment
fit. It is NOT mechanically evidence that no weight-based rebalancing could succeed. The
paper's own convergence-rate discussion (Section 5.1) notes the SC weight-estimator's error
depends only on `rank(A)` (the rank of the endogenous-factor structure), which can be small
"even in settings where Λ̃_t is high-dimensional." The paper's simulation (Table 3) is a real
demonstration of this gap: SC/weight-based estimators (RMSE 0.020-0.031) vastly outperform a
BIC-rank-selected PCA/factor regression (RMSE 0.674) on a real CPS state-earnings panel — a
setting where a factor-recovery method could plausibly select a low/zero rank and perform
badly while weight-balancing still works. See "Applicability Verdict" below for the full
reasoning on whether this gap is actually exploitable for this specific project.

## 4. Data — CPS state-earnings panel (Arkhangelsky et al. 2021 data), placebo Monte Carlo

**Table 3 (p.22) is the paper's only empirical/simulation illustration in the entire paper:**
- Data: Current Population Survey (CPS) state-level earnings panel, the same dataset used in
  Arkhangelsky et al. (2021)'s Synthetic DiD paper. After removing the originally-treated
  units: T0=30 pre-periods, T1=10 post-periods, N=42 control states.
- Design: placebo/permutation exercise — 2 or 3 (originally-control) units are artificially
  relabeled as "treated" (true treatment effect = 0 by construction), repeated over all
  pairs/triads of placebo-treated units; RMSE of the estimated ATT is averaged across all
  placebo assignments.
- Estimators compared: Synthetic DiD, Vertical (classic SC), Horizontal, and PCA (estimate
  principal components via PCA on all control units, regress each placebo-treated unit's
  outcome on the PCs; **number of factors for PCA chosen via BIC** — the one place a
  rank-selection procedure appears in the whole paper, used only for the PCA benchmark, not
  the paper's own preferred estimators).
- Results (RMSE, N1=3 / N1=2): Synthetic DiD 0.020/0.025; Vertical 0.020/0.025 (essentially
  tied with Synthetic DiD); Horizontal 0.026/0.031; PCA 0.674/0.674 (~27-34x worse).
- No other empirical application; no Monte Carlo DGP simulation with a known ground-truth
  confounding structure (the placebo design uses real data with effect assumed zero, not a
  simulated factor model with a chosen r).

## 5. Statistical methods

- **Point estimators** (Eq. 5-6, p.12): `τ̂_h_n` (horizontal, per unit n), `τ̂_v_t` (vertical,
  per period t), `τ̂_dr` (double-robust Synthetic-DiD-style), each built from weights
  (w_h,v_h,β_h / w_v,v_v,β_v) then averaged with additional weights q_h, q_v (recommended
  uniform: q_h=1/N1·1, q_v=1/T1·1 — Remark 2, relevant only under treatment-effect
  heterogeneity).
- **Weight estimation (Section 5.1, Eq. 9-10; Algorithm 1)**: penalized L2-norm minimization —
  the same objective as Arkhangelsky et al. (2021)'s Synthetic DiD / Abadie-et-al.-style SC,
  with simplex constraints (`1'w=1, w≥0`), an l∞-norm cap (ruling out sparse/single-donor
  solutions), and an L2 ridge-type stability penalty. A direct outcome-balancing regression —
  no PCA/EM/factor-extraction step anywhere in the point-estimation pipeline. Framed as an
  error-in-variables problem using rate results from Hirshberg (2021).
- **Proximal/IV-based alternative (Section 5.2)**: requires finding auxiliary proxy variables
  Z_t (or instrument X_i) satisfying an orthogonality condition (Eq. 15) — an explicit
  additional-data requirement, offered as an alternative to the main weight estimator.
- **Rank selection**: NOT needed/used for the paper's own preferred estimators — explicitly a
  selling point (Section 5.3). BIC used only for the PCA comparison benchmark in Table 3.
- **Inference (Section 4)**: purely asymptotic-normality-based, no bootstrap/resampling.
  - **Theorem 4.1** (p.13): for horizontal regression with oracle weights,
    `(τ̂_h − τ) / V̄_h^(1/2) →_d N(0,1)`, variance conditional on the LOADINGS, not the
    factors; symmetric result for vertical regression (conditions on factors, not loadings).
  - **Corollary 1** (p.14): decomposes the variance into idiosyncratic-noise + a term
    `ρ_N1 = ‖Σ q_h,n(Γ̃_n+γ_n)‖²` capturing the strength of unit-level confounding.
  - **Corollary 2** (p.15): estimated (data-dependent) weights are asymptotically equivalent
    to oracle weights provided they converge at rate `o_p(N1^(-1/2) T1^(-1/2))`.
  - **Theorem 4.2** (p.16): for Synthetic DiD, a valid CI uses the MAX of two variances, each
    conditional on one confounder type — a conservative/worst-case construction reflecting
    that the researcher doesn't know ex ante which of Assumption 4/5 holds. Differs from
    Arkhangelsky et al. (2021)'s own inference (built for fixed/nonrandom factors); this is
    the paper's distinct inference contribution.
  - **Appendix A**: extends to a single treated unit via Abadie-et-al. placebo tests
    (Algorithm 2, Assumption 8, Theorem A.1) — requires a donor pool of "placebo treated
    units" whose loadings exactly match the remaining controls. Not the relevant regime for a
    project with ~1700 treated units (large-N1 asymptotics of Theorems 4.1/4.2 apply instead).
  - **Appendix B** (Proposition B.1): formal high-probability error bound for the weight
    estimator, built on Hirshberg (2021); confirms error depends on `rank(A)` (endogenous
    factors only), not the rank of the exogenous high-dimensional component.
- **Convergence rates (Table 2, p.17)**: Horizontal SE bounded by
  `‖v*_h‖₂·‖Σ_n q_h,n(Γ̃_n+γ_n)‖₂` (unit-confounder magnitude); Vertical symmetric (time-
  confounder magnitude); Synthetic DiD bounded by the MIN of the pre/post MISMATCH (not
  level) of unit and time confounders. Rate ranges from `1/√N1` (arbitrarily endogenous) to
  `1/√(N1T1)` (fully exogenous); Synthetic DiD's rate depends on mismatch, a strictly weaker
  requirement than confounding level being small.

## 6. Findings

- **Prop 3.1** (Horizontal identification), **Prop 3.2** (Vertical identification, symmetric).
- **Prop 3.3** (double robustness of Synthetic DiD): bias is exactly the product of pre/post
  loading-mismatch and pre/post factor-mismatch (Eq. 4) — zero if either mismatch is zero.
- **Prop 3.4** (Conditioning sets): formalizes which variables each estimator is unbiased
  conditional on.
- **Remark 1**: intercept + weights-summing-to-one are necessary for unbiasedness under fixed
  effects (contrasts with Shen et al. 2022).
- **Remark 2**: under heterogeneous treatment effects, SC-type estimators identify only a
  weighted combination of unit-time effects, governed by the balancing weights.
- **Table 3** (empirical/simulation): SC-style estimators (RMSE 0.02-0.03) vastly outperform
  PCA/factor regression (RMSE 0.674) in a real placebo benchmark.

## 7. Contributions

- Vs. Abadie-style SC: formal treatment of *why* SC/vertical-regression is valid under a
  specific confounding restriction, rather than assuming assignment is as-good-as-random.
- Vs. Athey et al. (2021) matrix completion / Arkhangelsky et al. (2021) Synthetic DiD / other
  IFE-style factor models: those treat factors/loadings as fixed and low-rank; this paper
  makes them random and (possibly) high-dimensional, deriving which parts must be
  low-dimensional-and-matched for each estimator to remain valid, plus the associated
  inference theory (source of randomness per estimator) — described as absent from prior work.
- Vs. IFE/least-squares factor-model estimators (Bai 2009; Moon & Weidner 2017; Xu
  2017/gsynth): (i) only the ENDOGENOUS part of the factor structure needs to be low-rank; (ii)
  never need to specify/estimate r (Moon & Weidner 2017 explicitly require r to be known; with
  unknown r, Moon & Weidner 2015 requires stronger rank restrictions on the error term); (iii)
  formal contrast with Chamberlain & Rothschild (1982) approximate factor models — the
  low-dimensional endogenous piece cannot be cleanly separated from the exogenous
  high-dimensional piece, unlike in Chamberlain-Rothschild, a distinction also flagged
  relative to Athey et al. (2021)'s Section 8.2.
- Direct empirical validation (Table 3): weight-based estimators survive exactly the situation
  where naive factor-model/PCA approaches struggle (20-30x lower RMSE).

## 8. Replication feasibility

**No public code repository, package, or software-availability statement anywhere in the
paper** (main text, References, Conclusion, and all three Appendices checked — none found).
Engineering-effort assessment for a team already running `did`/`DRDID`/`gsynth`:
- **Horizontal/vertical weight estimators**: essentially identical in spirit and computational
  form to the existing `synthdid` R package (Arkhangelsky et al. 2021's own implementation) —
  same penalized-L2 objective, same simplex + l∞-norm constraints. Low effort (likely under a
  day) — a small wrapper/custom `optim`/QP call, since the objective and constraint set (Eq.
  9-10, Algorithm 1) are fully explicit.
- **Synthetic DiD component**: directly available via the `synthdid` package — near-zero
  marginal effort for the point estimate, EXCEPT the paper's actual inference procedure
  (Theorem 4.2's max-of-two-variances CI) is NOT what `synthdid`'s default jackknife/placebo
  SEs compute; implementing it requires custom code (formulas are closed-form, moderate
  effort, no existing package implements this specific double-robust CI).
- **Proximal/IV weight variant**: requires identifying and justifying valid proxy/instrument
  variables (Eq. 15) — a genuinely separate research-design decision, not a drop-in code
  change.
- **Overall**: point estimators are low engineering lift (mostly existing `synthdid`/
  custom-optimization code); the novel INFERENCE procedure is the part requiring custom
  implementation, of moderate (not large) difficulty since all formulas are closed-form/
  plug-in empirical moments (no new simulation or bootstrap machinery needed).

## Applicability Verdict for This Project

**Short answer: probably not a fix.** The "zero exploitable factors" finding from gsynth
doesn't mechanically doom Imbens-Viviano's approach the way it would doom another
factor-recovery method — but the project's actual problem (a mismatch that opens 25+ months
out and closes as treatment approaches) is very likely a symptom of exactly the condition that
would ALSO make Imbens-Viviano's identification fail, just diagnosed through a different lens.

**Why gsynth's r\*=0 does not, by itself, prove Imbens-Viviano is doomed.** The paper
repeatedly emphasizes (Section 5.1's Remark 4, Section 5.3, Appendix B) that its
horizontal/vertical/Synthetic-DiD estimators (a) never estimate the number of confounding
factors r, and (b) their estimation error depends only on the rank of the ENDOGENOUS factor
structure, not on whether the full outcome process has any exploitable low-rank structure at
all. gsynth's CV selecting r\*=0 is a statement about a different estimator — an
interactive-fixed-effects/PCA-style procedure asking whether adding factors improves
out-of-sample pre-treatment fit. Finding r\*=0 there says "the control units' outcome
trajectories don't have low-rank temporal structure useful for prediction" — a fact about
predictive R², not directly a fact about whether treatment timing is confounded with something
low-dimensional. The paper's own simulation (Table 3) is a real demonstration of this gap:
SC/weight-based estimators vastly outperform a BIC-rank-selected PCA/factor regression on the
same real panel.

**Why the project's actual symptom pattern is still bad news for this fix, despite that.** The
load-bearing assumption for any of Imbens-Viviano's three regressions (Assumptions 4, 5, or
their disjunction for Synthetic DiD) is that reweighting schemes EXIST under which the
confounding exactly cancels via a match of conditional expectations. This is a
balancing/matching condition implemented via `synthdid`/Abadie-style weight-fitting, which can
only find good balancing weights if a good approximate match is available in the observed
pre-treatment outcome paths of the specific control pool. The Reddit project's pre-trend
problem — a gap that opens 25+ months before treatment and mechanically closes as treatment
approaches — is the classic signature of **selection on a trend/trajectory feature**, not a
level-shift confound. This is precisely the scenario where SC-style weighting is known to
struggle: no linear reweighting of control units' outcome levels can replicate a
treatment-correlated difference in trajectory slope that is itself the selection mechanism,
since that requires matching the entire counterfactual trajectory shape, not just factor
loadings. The pre-trend has already survived 9 methods + 2 IV strategies per this project's
prior work; Imbens-Viviano would be a 10th/3rd, sharing its core assumption (exact matching of
a low-dimensional confounding structure) with approaches already implicitly stress-tested.

**Bottom line:** gsynth's r\*=0 is not itself dispositive evidence against Imbens-Viviano
specifically — this is the one genuinely new, defensible insight the paper offers for the
applicability question, since the two methods have different failure conditions. But the
substantive diagnosis already reached elsewhere in this project — that the divergence looks
like trend-based self-selection into timing, not a static/level confound — describes a
data-generating process that would ALSO violate Assumptions 4 and 5 (no low-dimensional exact
match exists for a trend-based selection mechanism using discrete unit/period reweighting),
meaning Imbens-Viviano's identification conditions are likely to fail for essentially the same
underlying reason gsynth failed, via a different diagnostic channel. The paper is worth citing
methodologically (its double-robustness and inference framework are useful vocabulary for
explaining precisely why standard confounding diagnostics don't rescue the design), but should
NOT be expected to produce a materially different point estimate or resolve the
parallel-trends violation if implemented. The only way to know for certain would be an
empirical check: attempt the Section 5.1 weight-fitting and inspect whether good pre-period
balance is achievable — a moderate-effort check, not a guaranteed fix. Recommend treating this
paper as informative literature for the identification-strategy discussion, not as a next
robustness check expected to change the null-result conclusion already reached and
communicated to the advisor on 2026-08-06.
