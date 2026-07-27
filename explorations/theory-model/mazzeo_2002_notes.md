# Reading Notes: Mazzeo (2002), "Product Choice and Oligopoly Market Structure"

**Citation:** Mazzeo, Michael J. 2002. "Product Choice and Oligopoly Market Structure." *RAND Journal of Economics* 33(2): 221–242 (source PDF pp. 1–22).

**Purpose of this extraction:** deep read for adapting Mazzeo's entry-with-product-type-choice framework as a **stylized theoretical device** in a separate paper on restaurant cuisine variety and Yelp platform penetration — NOT for structural estimation. Emphasis below is on exact functional forms, the equilibrium-existence device, and the formalization of own-type vs. cross-type competition, since these are the pieces to be adapted honestly.

---

## 1. Research Question

What drives firms' product-type (quality) decisions in oligopoly markets, and how does the equilibrium mix of product types interact with entry? Mazzeo asks this as a genuinely **simultaneous** question: firms choose *both* whether to enter and which product type to offer, and every firm's choice affects the profitability of every other firm's choice. The paper's applied question is why observed markets differentiate more or less depending on demand conditions — is it strategic (differentiation softens competition) or purely a demand-driven artifact (everyone chooses the type with strongest baseline demand)?

## 2. Audience

Empirical industrial organization economists working on entry models / product differentiation (direct continuation of the Bresnahan-Reiss and Berry "multiple-agent qualitative-response" entry literature) and, secondarily, IO theorists whose product-differentiation game predictions (Hotelling-descendant models) the paper is empirically adjudicating. Published in *RAND Journal of Economics* — a top field IO journal; audience is technically sophisticated (comfortable with discrete-game likelihood constructions, entry models, existence proofs).

## 3. Method

- **Structural discrete-game entry model** ("multiple-agent qualitative-response model") that endogenizes both the *number* of firms and their *product type* (quality tier) in a market, extending Bresnahan & Reiss (1991b) and Berry (1992), who only endogenized firm *counts*.
- A **reduced-form profit function** (not derived from an underlying demand/pricing primitive — chosen explicitly for estimation tractability) is specified for each product type.
- Two alternative **equilibrium concepts** (ordering/commitment devices) for how entry and type choice unfold are specified, estimated separately, and compared: a **Stackelberg (sequential, irrevocable)** game and a **two-substage (entry-then-type)** game; a **three-substage** analogue is used when there are 3 product types.
- Estimation is by **maximum likelihood** (2-type case: direct numerical integration of a bivariate normal density over polygonal regions of the error space defined by the profit inequalities) and by a **simulated-frequency maximum-likelihood estimator with smoothing** (3-type case, because the region boundaries become intractable to integrate directly).
- The paper explicitly is **not** a dynamic model — no Markov-perfect equilibrium computation over time (that's flagged as future/alternative work, citing Ericson & Pakes 1995); it draws inference from a **single cross-section**.

## 4. Data

- New hand-assembled dataset: **492 oligopoly motel markets** along 30 U.S. interstate highways, **1,817 individual motel establishments**.
- A "market" = the cluster of motels at a single interstate highway exit (assumes within-exit competition >> across-exit competition; a SPACING variable partially controls for cross-market leakage).
- Restricted to small/rural exits (excludes metro-area exits and "big motel counties" with >15 motels) to preserve an oligopoly (not monopolistic-competition) structure.
- Motels classified by AAA diamond rating (and chain-modal-category imputation for unlisted chain motels; unlisted independents → low quality) into **2-type (low/high)** and **3-type (low/medium/high)** quality classifications.
- Demand/market covariates: PLACEPOP (population of nearest town), TRAFFIC (FHWA average daily traffic at the exit), SPACING (distance to nearest motel-market neighbors), WEST (region dummy). All but WEST are log-demeaned: `X*_m = ln(X_m / mean(X))`.
- Data sources: AAA TourBooks (50.2%), chain directories (14.6%), AHMA directory (1.2%), telephone survey (34.0%) — the latter needed because AAA/chain directories alone would have missed over a third of the low-end/independent stock.

## 5. Statistical Methods

- MLE via a **likelihood built directly from a partition of the bivariate (or trivariate) normal error space** into regions, each corresponding to one discrete equilibrium outcome under the specified game form (illustrated by the paper's Figure 1 partition diagram).
- Errors ε_Tm (type × market specific) assumed **bivariate normal** (2-type case) with correlation fixed at 0 (robustness checked against other ρ values — little change) or **trivariate normal** (3-type case).
- 2-type case: exact integration of the bivariate normal over each polygonal region → closed-form-ish likelihood contributions.
- 3-type case: **simulated frequency estimator** — draw K realizations of (ε_L, ε_M, ε_H), compute the implied equilibrium configuration per draw under given parameters, and use the simulated match-frequency as the probability; likelihood function is **smoothed** by replacing hard profit-inequality indicators `I[π_A > π_B]` with `Φ([π_A − π_B]/h)` (Φ = standard normal CDF) to make the simulated likelihood surface differentiable/optimizable (h=.1, K=100 used in reported estimates).
- Model comparison across equilibrium concepts (Stackelberg vs. substage games) via comparing log-likelihoods and a **Vuong (1989) nonnested-model test** — finds no significant difference.

## 6. Findings

1. **Strong, quantified own-type differentiation incentive**: a same-type rival's negative effect on a firm's payoff is up to roughly **twice** as large as a different-type rival's effect (2-type model); in the 3-type model the gap becomes an order of magnitude (cross-type effects nearly negligible next to same-type effects).
2. **Demand/demographic effects are large enough to sometimes overturn the differentiation incentive**, producing equilibrium market structures with little or no differentiation — this is presented as a genuine equilibrium outcome, not noise.
3. **Equilibrium-concept/commitment assumptions matter little empirically**: Stackelberg vs. substage-entry specifications yield nearly identical parameter estimates and predicted market structures (predictions differ in <3% of cases in the 2-type model, <1% in the 3-type model) — contra the theoretical IO literature's emphasis on commitment/timing assumptions as first-order.
4. A non-monotonic-in-quality-ladder finding in the 3-type model: **medium quality can become the single *best* option specifically in very large markets** (because the medium-type population coefficient is the largest of the three types), not simply "more differentiation with size."

## 7. Contributions

- Methodological: first (per the paper's framing) to **endogenize product type jointly with entry** in a discrete-game equilibrium entry model, rather than treating firm count alone as the endogenous object (extends Bresnahan & Reiss 1991b, Berry 1992; contrasts with Berry & Waldfogel 1999, who allow heterogeneous-product entry but not type-varying competitive effects).
- Substantive: provides one of the first **direct, parameterized measurements of the differential competitive effect of same- vs. different-type rivals** — putting an empirical number on the Hotelling-style differentiation intuition rather than leaving it purely theoretical.
- Shows empirically that **alternative game-theoretic timing/commitment assumptions**, despite mattering a great deal in the pure theory literature for which market structures can be supported, matter little for the actual estimated market-structure predictions in this industry — a caution against over-weighting strategic sophistication in applied entry modeling.

## 8. Replication Feasibility

- Data collection is labor-intensive and bespoke (multi-source cross-referencing: AAA TourBooks + chain directories + AHMA directory + telephone survey) — not trivially replicable without redoing fieldwork, though the *methodology* (defining markets as highway exits, classifying by AAA diamond rating) is clearly documented and could be reapplied to a new sample.
- The 2-type estimator (direct numerical integration over bivariate-normal regions) is described precisely enough (Figure 1 + inequality system) to reimplement.
- The 3-type simulated/smoothed likelihood estimator is also described with enough detail (K, h values given; smoothing functional form given) to reimplement, though it is acknowledged in-paper to be numerically delicate (flat regions / discontinuities in the unsmoothed likelihood).
- Appendices A (existence/uniqueness proof) and B (frequency simulator details) are self-contained and would let a reader reconstruct the identification argument without the original code.

---

## Equations & Notation (verbatim/precise)

### 8.1 The payoff/profit function (the core object)

For any firm operating as quality type *T* in market *m*:

```
π_Tm = X_m β_T + g(θ_T; N⃗) + ε_Tm
```

Term-by-term definitions:
- **T**: product/quality type index (e.g., T ∈ {L, H} in the 2-type model; T ∈ {L, M, H} in the 3-type model).
- **m**: market index (m = 1, …, 492).
- **X_m**: vector of *observed market demand characteristics* (PLACEPOP, TRAFFIC, SPACING, WEST) — same X_m vector for all firms in market m, i.e., no firm-specific observables.
- **β_T**: type-specific coefficient vector on X_m — the effect of demand shifters is allowed to differ by product type. This is what lets "market size raises high-type payoffs more than low-type payoffs" be a testable, estimated pattern rather than an assumption.
- **g(θ_T; N⃗)**: the *competitive-effects function*. N⃗ is the vector of the **number of competing firms of each type** the firm in question faces (i.e., market structure *excluding* the firm whose payoff is being evaluated). θ_T is a type-specific parameter vector governing how rivals' counts (by type) map into a payoff decrement.
- **ε_Tm**: the *unobserved* component of type-T payoffs in market m. Critical assumptions: (i) additively separable, (ii) independent of all observables including N⃗, (iii) **identical across all firms of the same type in the same market** — i.e., firms of a given type in a given market are treated as ex-ante symmetric/interchangeable up to this common shock. Assumed bivariate normal ((ε_L, ε_H), corr = 0) in the 2-type model, trivariate normal in the 3-type model.
- Footnote interpretation: the whole expression can be read as `log(market-size/demand term) × (variable-profit term depending on # and types of competitors)` — i.e., it is consistent with a multiplicative demand-scale × per-unit-margin structure, log-linearized for tractability. **There are no firm-specific factors** — every firm of type T in market m with the same N⃗ earns the same π (up to ε).

### 8.2 The competitive-effects function g(θ_T; N⃗) — exact operational form (2-type model)

```
g_LOW  = θ_LL1 · 1[≥1 low competitor]   + θ_LL2 · 1[≥2 low competitors]
       + θ_L0H1 · 1[≥1 high competitor | 0 low competitors]
       + θ_L0HA · (# additional high competitors | 0 low competitors)
       + θ_L1H  · (# high competitors | exactly 1 low competitor)
       + θ_L2H  · (# high competitors | exactly 2 low competitors)

g_HIGH = θ_HH1 · 1[≥1 high competitor]  + θ_HH2 · 1[≥2 high competitors]
       + θ_H0L1 · 1[≥1 low competitor | 0 high competitors]
       + θ_H0LA · (# additional low competitors | 0 high competitors)
       + θ_H1L  · (# low competitors | exactly 1 high competitor)
       + θ_H2L  · (# low competitors | exactly 2 high competitors)
```
Notes:
- Own-type effects enter as a **step/dummy function of rival count** (presence-of-1st, presence-of-2nd), allowing the marginal effect of an additional same-type rival to *diminish* (and empirically it does — see §Comparative Statics).
- Cross-type effects are **interacted with the number of own-type rivals already present** — i.e., the effect of a cross-type rival is allowed to depend on how many same-type rivals are already there. This is more flexible than a simple additive separable count-effect and is a design choice to keep g(·) tractable while still letting same/cross asymmetry vary with market composition.
- Effects of same-type/cross-type rivals beyond the enumerated cells are treated as **constant per additional rival** (linear) — an explicit tractability-driven simplification (paper's footnote 33).
- **Truncation**: markets are constrained to 0–3 firms per type in estimation; incremental competitive effects are assumed to die out beyond the 3rd same-type rival.

### 8.3 The competitive-effects function — exact operational form (3-type model, leaner spec)

```
g_LOW  = θ_LL · (# low competitors)  + θ_CN · (# medium competitors) + θ_CF · (# high competitors)
g_MED  = θ_MM · (# medium competitors) + θ_CN · (# low competitors + # high competitors)
g_HIGH = θ_HH · (# high competitors) + θ_CF · (# low competitors)  + θ_CN · (# medium competitors)
```
- **θ_LL, θ_MM, θ_HH**: "same-type" effects — one parameter per type.
- **θ_CN** ("near cross"): the effect of a rival exactly **one quality tier away** in product space (low↔medium, medium↔high).
- **θ_CF** ("far cross"): the effect of a rival **two quality tiers away** (low↔high).
- This is a much leaner, *linear-in-counts* specification (no step dummies, no interaction with own-type count) — tractability again forces this simplification once you move to 3 types, and the paper reports that a version distinguishing θ_CF by *direction* (low-on-high vs. high-on-low) found no difference, supporting a symmetric-distance-in-product-space formalization.

**This is the cleanest formalization to borrow if the adapting model wants an explicit "distance in product space" decay parameter** — g(θ; N⃗) built from a same-type coefficient plus one or more distance-band cross-type coefficients.

### 8.4 Equilibrium concepts (the "ordering" device used to guarantee existence)

Mazzeo treats each market as playing a generic **two-stage game**: an "investment" stage (entry + type decisions) followed by a "competition" stage (payoffs realized, taking the final configuration N⃗ as given). Firms are an **infinite pool of ex-ante identical potential entrants** (symmetric within type/market); non-entrants earn 0.

**(A) Stackelberg / sequential-entry version** — this is the direct analogue of an "ordered entry" convention:
- Firms move **sequentially**, each making an **irrevocable** entry-and-type decision before the next firm moves, anticipating that later firms will also get to choose. (Order among *identical* potential entrants is a modeling device — it is not that specific real firms are ranked; any entry order among symmetric firms leads to the same equilibrium counts by symmetry.)
- A Nash equilibrium (L, H) is characterized by the following inequalities (verbatim as printed in the paper):
  ```
  π_L(L−1,H) > 0     π_L(L,H) < 0     π_L(L−1,H) > π_H(L−1,H)
  π_H(L,H−1) > 0     π_H(L,H) < 0     π_H(L,H−1) > π_L(L,H−1)
  ```
  Reading: the last (Lth) low-type entrant must (i) find entry profitable, (ii) prefer low to high given the final configuration, and (iii) an (L+1)th low-type entrant must NOT be profitable; symmetric conditions define the last high-type entrant.
- **Existence requires two maintained assumptions** (paper's footnote 12, stated formally — these are exactly the assumptions the task asked about):
  1. **Monotone crowding**: an additional entrant of *either* type always strictly decreases every incumbent's profit:
     `π_T(L,H) > π_T(L+1,H)` and `π_T(L,H) > π_T(L,H+1)` for T ∈ {L,H}.
  2. **Own-type crowding dominates cross-type crowding** (THE formal statement of "same-type competitors hurt more than different-type competitors"):
     `π_L(L,H) − π_L(L+1,H) > π_L(L,H) − π_L(L,H+1)`
     `π_H(L,H) − π_H(L,H+1) > π_H(L,H) − π_H(L+1,H)`
     i.e., the profit *decrement* from one more same-type rival exceeds the decrement from one more cross-type rival. This is stated as a **primitive assumption required for the equilibrium construction to work**, not merely an empirical regularity — the empirical estimates later happen to confirm it, but the model's existence/uniqueness proof (Appendix A) explicitly invokes it as a maintained assumption.

**(B) Two-substage version** (the paper's preferred/primary specification, motivated by the empirical context: in the motel industry, entering a market is harder than switching product type once in):
- **Substage 1**: firms choose entry only (commit to operate or not); the number of entrants is the **maximum L+H** for which *some* (L,H) split exists with both π_L and π_H simultaneously profitable.
- **Substage 2**: entered firms choose product type simultaneously, taking total entry as fixed.
- **Uniqueness/existence proof (Appendix A)**, exact logic:
  - Given N* = L+H entrants, find a candidate split (L, N*−L) with π_L(L−1,N*−L) > 0 and π_H(L,N*−L−1) > 0.
  - This candidate is an equilibrium unless (A1) `π_H(L,N*−L−1) < π_L(L,N*−L−1)` or (A2) `π_L(L−1,N*−L) < π_H(L−1,N*−L)` — these cannot both hold.
  - If (A1) fails the candidate, the process shows (L+1, N*−L−1) becomes the new candidate; iterate until reaching the boundary (N*, 0); a sufficient condition there (`π_L(N*−1,0) > π_H(N*−1,0)`) closes the induction (else (N*−1,1) is the equilibrium). This constructs existence.
  - **Uniqueness proof invokes the SAME own-type > cross-type crowding assumption** to rule out alternative splits like (L−2,H+2) — i.e., **the "own-type effect dominates" assumption is load-bearing for uniqueness in both game forms**, not an artifact of the Stackelberg ordering alone.
- For **three product types**, the direct two-substage game has **no pure-strategy Nash equilibrium**; Mazzeo instead uses a **three-substage** game: substage 1 = entry; substage 2 = binary choice low vs. not-low; substage 3 = (for non-low entrants) binary choice medium vs. high. The structural trick is that **at every substage each firm faces only a binary choice** — this is the generalizable technique for extending the ordering device beyond 2 types.

**Divergence between the two concepts** (explicit worked example from the paper, useful for showing the adapting paper *why* the choice of convention isn't innocuous in general even though it turns out to matter little in this application):
Given `π_H(L,H) > 0`, `π_L(L−1,H+1) < 0`, `π_L(L−1,H) > π_H(L−1,H)`:
- Stackelberg predicts (L−1, H+1): the marginal low-type entrant anticipates a subsequent high-type entrant will make low-type operation unprofitable, so it doesn't enter as low.
- Two-substage predicts (L,H): total entry is fixed first at L+H (since (L,H+1) can't support a profitable low type), then type is chosen; the marginal (L+H)th entrant prefers low.

### 8.5 Likelihood function (2-type)

```
𝓛 = Π_{m=1}^{492} Prob[(L,H)^O_m]
```
where `(L,H)^O_m` is the observed configuration in market m, and its probability is obtained by integrating the bivariate normal density f(ε_L, ε_H) over the polygonal region of the (ε_L, ε_H) plane implied by the profit inequalities for that configuration under the chosen equilibrium concept (regions illustrated in the paper's Figure 1).

### 8.6 Simulated/smoothed likelihood (3-type)

```
𝓛 = Π_{m=1}^{492} [ P_m(β,θ) / K ],   P_m(β,θ) = Σ_{k=1}^{K} 1[(L,M,H)^S_{mk} = (L,M,H)^O_m]
```
Smoothing: replace each hard inequality indicator `1[π_A(N⃗_A) > π_B(N⃗_B)]` with `Φ( [π_A(N⃗_A) − π_B(N⃗_B)] / h )`, Φ = standard normal CDF. Reported estimates: h = .1, K = 100.

---

## Comparative Statics Results

All results below are from Section 4 ("Estimation results," subsections "Results," "Predictions and policy experiments," and "Three-product-type model") of Mazzeo (2002); market/parameter values as printed in the paper (Table 6 for 2-type, Table 7 for 3-type, Figure 2 for the two-substage equilibrium map).

1. **Population (PLACEPOP) → more entry.** At the sample-mean market, a **31% increase in PLACEPOP** (≈1,800 more people) is exactly the threshold that makes a 3rd high-quality motel newly profitable, shifting the predicted equilibrium from (1 low, 2 high) toward a larger configuration. *(Section 4, "Predictions and policy experiments"; solves `2.5252 − 2.0270 − .6841 + ln(x/5802) = 0`.)*

2. **Traffic (TRAFFIC) → more entry, but a weaker lever than population.** TRAFFIC would need to **more than double** to support one additional entrant at the mean market — i.e., in this parameterization, population growth is a "cheaper" route to additional entry than traffic growth. *(Same subsection.)*

3. **Population and traffic both shift the equilibrium type MIX toward high quality, not just entry counts.** For every demand variable except WEST, the estimated coefficient on high-type payoffs exceeds the coefficient on low-type payoffs (2-type model, Table 6): β_H−PLACEPOP = .6768 > β_L−PLACEPOP = .2711; β_H−TRAFFIC = .2419 > β_L−TRAFFIC = −.0616 (note the *low*-type traffic coefficient is even negative, though insignificant); β_H−SPACING = .5157 > β_L−SPACING = .3724. Because demand growth raises high-type payoffs disproportionately, **bigger/denser/better-served markets are predicted to be disproportionately high-quality**, all else equal.

4. **WEST region is the one demand variable that reverses this pattern**, favoring low type: β_L−WEST = .5281 > β_H−WEST = .2562. Western markets are predicted to be relatively more low-quality-favoring than otherwise-similar non-West markets.

5. **Demand effects can overturn the differentiation incentive** (the paper's central qualitative comparative static). Worked example: with one high-type rival present at mean X (non-WEST), a firm's low-quality payoff (π_L = 1.6254 − .8552 = .7702) exceeds its high-quality payoff (π_H = 2.5252 − 2.0270 = .4982) — **differentiate (choose low)**. But if PLACEPOP is instead **twice the sample mean** in that same one-high-rival market, the ranking flips: π_H = 2.5252 − 2.0270 + .6931(.6768) = .9673 > π_L = 1.6254 − .8552 + .6931(.2711) = .9567 — **the firm now prefers to match rather than differentiate**, because the demand-driven preference for high quality outweighs the competitive cost of head-to-head competition. *(Table 6 numbers; Section 4 "Results" subsection.)*

6. **A single incumbent's optimal type responds to a pure traffic shock even with population fixed and low.** At a low-population market (PLACEPOP = 0.1× mean) with mean TRAFFIC, the sole surviving motel is predicted to choose **low** quality (π_L = 1.001 > π_H = .9668). If TRAFFIC then **doubles** at that same low-population market, the incumbent's optimal choice flips to **high** quality (π_L = 1.083 < π_H = 1.134, footnote 40) — i.e., traffic alone, not just population, can tip equilibrium type composition. *(Section 4, "Predictions and policy experiments.")*

7. **Own-type crowding is roughly 2× cross-type crowding, and this differential is itself the source of the differentiation result** (2-type model, Table 6): first-same-type-rival effect θ_LL1 = −1.7744 vs. first-cross-type-rival effect θ_L0H1 = −.8552 for low type (>2×); θ_HH1 = −2.0270 vs. θ_H0L1 = −1.2261 for high type (65% larger). The **difference** between same- and cross-type effects is statistically significant at 5% even though the cross-type coefficients individually are not. *(Table 6; Section 4 "Results.")*

8. **Marginal crowding effects diminish with additional same-type rivals.** The 2nd same-type high-type rival's effect (θ_HH2 = −.6841) is about **one-third** the magnitude of the 1st same-type rival's effect (θ_HH1 = −2.0270); the sum of the first two (−2.7111) exceeds the high-type constant (C_H = 2.5252) in absolute value, so **a 3rd high-quality entrant is unprofitable on average at the mean market** — an endogenous, estimated entry-deterrence result, not an imposed truncation. *(Table 6; Section 4 "Results.")*

9. **The own-type/cross-type gap widens sharply with a finer quality ladder.** Moving from 2 to 3 quality types (Table 7), same-type effects (θ_LL = −1.1881, θ_MM = −1.4939, θ_HH = −1.6779) become an **order of magnitude** larger than cross-type effects (θ_CN = −.0243, θ_CF = −.0227, both barely/non-significant) — author's interpretation: a finer quality grid reduces within-type firm heterogeneity, making same-type rivals closer substitutes and sharpening the differentiation incentive relative to the coarser 2-type classification. *(Table 7; Section 4 "Three-product-type model.")*

10. **"Near" vs. "far" cross-type distance barely matters once ≥3 types exist** — θ_CN ≈ θ_CF (−.0243 vs. −.0227) — i.e., empirically the relevant contrast is binary (same-type vs. any-different-type), not a smoothly decaying function of distance in the quality ladder. *(Table 7.)*

11. **A genuinely non-monotonic, quality-ladder-position-dependent comparative static**: in the 3-type model, medium quality can become the single *most profitable* option specifically in **large** markets, even edging out high quality — because β_Medium−PLACEPOP (.7681) is the **largest** of the three population coefficients (larger than β_High−PLACEPOP = .2603). Worked example (one medium rival present): at mean PLACEPOP/SPACING, medium is the *worst* option (π_M = −.0001 vs. π_L = 1.1694, π_H = 1.0068); at PLACEPOP = 2 (transformed, i.e., a very large market), medium becomes *best* (π_M = 1.5361 vs. π_L = 1.3948, π_H = 1.5274). *(Table 7; Section 4 "Three-product-type model.")* — **flagged as a particularly interesting result to consider when adapting**, since it shows demand growth need not push toward the "extreme" quality tier; it can favor a middle tier if that tier's demand-responsiveness parameter happens to be largest.

12. **Equilibrium-concept (Stackelberg vs. substage) choice has a small but nonzero effect on predicted market structure**, concentrated in specific regions of demand-variable space: predictions differ in <3% of cases (2-type model, mapped in Figure 4 over PLACEPOP × TRAFFIC space) and <1% of cases (3-type model, via simulation rather than re-estimation). Parameter estimates themselves are "strikingly similar" across the two concepts (log-likelihoods −1143.01 vs. −1143.12; Vuong test finds no significant difference). This is explicitly the paper's third headline conclusion: **strategic/commitment assumptions matter far less empirically than the theory literature emphasizes; the dominant forces are the (Hotelling-style) differentiation incentive and demand-driven type preference.**

---

## Explicitly Stated Assumptions (for honest adaptation)

These are the assumptions the paper states are *necessary* for its results/proofs to go through — important to track since a stylized adaptation should either keep them or flag where it deviates:

1. **Ex-ante firm symmetry within type/market**: all firms of the same type in the same market earn identical payoffs (up to the common market-type shock ε_Tm); "there are no firm-specific factors in the profit function." No firm heterogeneity within a type-market cell.
2. **ε_Tm structure**: additively separable, independent of all observables (including the competitor-count vector N⃗), and common across firms of the same type in a market (not i.i.d. across firms of that type — it's one shared shock per type-market cell).
3. **Monotone crowding**: an additional entrant of *any* type strictly reduces the profits of existing firms (needed for both equilibrium concepts' existence proofs).
4. **Own-type crowding > cross-type crowding**: the profit decrement from an additional same-type entrant strictly exceeds the decrement from an additional different-type entrant (needed for both existence *and* uniqueness proofs — this is a maintained modeling assumption, not merely an estimated finding, though the estimates turn out to confirm it).
5. **Identical entry costs across firms** (footnote 5): needed to interpret "positive/negative profits" as cleanly reflecting competitive conditions rather than heterogeneous fixed costs; the paper notes real-world entrants' profits must exceed entry costs and that unprofitable firms may still operate if variable costs are covered, so "profit" language is used loosely.
6. **Establishment-level profit-maximization**: each individual establishment's characteristics reflect that establishment's own profit-maximizing choice — explicitly flagged as problematic in principle for multi-outlet chain-owned properties (where franchisor-level optimization could differ from establishment-level optimization), but argued to be a reasonable approximation because the sample is rural/small markets where independent franchisees, not corporate chains, typically make the type decision.
7. **Static, single-cross-section framework**: no attempt to model the entry process as dynamic (no Markov-perfect equilibrium over time); the model treats the observed cross-section as one static equilibrium realization.
8. **Truncation at 3 same-type rivals**: incremental competitive effects assumed to vanish beyond the 3rd same-type competitor (an estimation-tractability assumption, not derived).
9. **Linearity/constancy of effects beyond enumerated cells**: within the flexible dummy specification, the effect of each additional competitor beyond the specified thresholds is assumed constant (linear) — an explicit tractability-vs-flexibility tradeoff the author flags (footnote 33).
10. **No cost-side X variables**: variables representing operating costs were tried and found to have no meaningful effect, so the payoff function's X_m vector is demand-side only — this is an empirical finding used to justify a specification choice, not a maintained assumption per se, but worth noting since a theory adaptation might want to keep cost heterogeneity explicit rather than following this empirical simplification.

---

## Report

**Pages read:** all 22 pages of the source PDF (6 split files: pp1-4, pp5-8, pp9-12, pp13-16, pp17-20, pp21-22), covering the full article text, Tables 1–7, Figures 1–4, Appendices A and B, and the reference list.

**Key equations found:** the reduced-form payoff function `π_Tm = X_mβ_T + g(θ_T;N⃗) + ε_Tm`; the fully flexible step-dummy competitive-effects specification g_LOW/g_HIGH for the 2-type model; the leaner same-type/near-cross/far-cross linear specification g_LOW/g_MED/g_HIGH for the 3-type model; the Stackelberg equilibrium's 6-inequality characterization plus its two existence-defining maintained assumptions (monotone crowding; own-type-crowding-dominates-cross-type-crowding); the two-substage game's constructive existence/uniqueness proof (Appendix A); the exact likelihood and simulated/smoothed likelihood constructions.

**One-sentence summary:** Mazzeo (2002) builds a discrete-game entry-and-product-type-choice model in which firms' reduced-form payoffs depend on demand shifters and on a competitive-effects function that lets same-type rivals hurt profits roughly twice as much as different-type rivals, proves equilibrium existence/uniqueness under two alternative entry-commitment conventions (both of which require "own-type crowding dominates cross-type crowding" as a maintained assumption), and finds empirically — using 492 rural U.S. motel markets — that this differentiation incentive is real and strong but can be outweighed by demand conditions, while the choice between entry-commitment conventions barely affects the predictions at all.

**Notes file:** intermediate batch-by-batch reading notes saved to `C:\Users\25131\product-variety\explorations\theory-model\papers\papers_build\split_mazzeo_2002\notes.md`.
