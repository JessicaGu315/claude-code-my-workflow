# Structured Extraction: Seim (2006)

**Katja Seim, "An Empirical Model of Firm Entry with Endogenous Product-Type Choices," RAND Journal of Economics, Vol. 37, No. 3, Autumn 2006, pp. 619-640.**

Read for: adaptation as a stylized theory device (incomplete-information entry + product-type choice) to derive comparative-statics predictions for a restaurant-cuisine-variety / Yelp-platform-penetration theory model. NOT read for structural estimation replication — read for the game structure, payoff functional form, and comparative-statics logic that can be repurposed.

---

## 1. Research Question

How do firms jointly choose *whether* to enter a market and *where to locate in product-characteristics space*, when rivals' locations are not perfectly known ex ante? And: how does the *scope for product differentiation* (size/dispersion of the characteristics space, i.e., market area in the empirical application) affect the equilibrium number of entrants and the distribution of product types they choose? The paper reframes Hotelling/Lancaster-style spatial/characteristics competition as a discrete game of incomplete information, tractable for large numbers of locations and firms — something the complete-information predecessor (Mazzeo 2002) could not handle.

## 2. Audience

Empirical IO / applied econometrics readership at a top field journal (RAND JEcon). Assumes familiarity with entry-game literature (Bresnahan-Reiss, Berry), discrete-choice estimation, Bayesian games, and nested fixed-point (BLP-style) estimation.

## 3. Method

Static, one-shot Bayesian game of incomplete information among potential entrants. Each firm privately observes an idiosyncratic profitability draw; the joint entry/location decision is derived as a symmetric Bayesian Nash equilibrium (BNE) in location conjectures. Estimation is by maximum likelihood via a **nested fixed-point algorithm**: for trial parameter values, solve for the BNE location-choice probabilities by successive approximation (inner loop, market-by-market), then invert for a market-level unobservable that reconciles predicted vs. observed entrant counts (closed form), then evaluate the likelihood and optimize (outer loop, Nelder-Mead).

## 4. Data

Video retail industry, 1999, USA. 151 sample markets = geographically isolated mid-sized cities/city-groups (population 40,000-150,000, mean 74,367). Locations = Census tracts (mean 21 tracts/market, mean population 4,417/tract), firms and consumers placed at population-weighted tract centroids. Firm-location data from *American Business Disc 1999* (cross-checked against public chains' SEC 10-Ks, >95% match; 31,774 total US video stores in the database, consistent with independent industry estimates). Demographics from Census 2000; business density from a private vendor (Advanced Geographic Solutions). Mean 13.68 firms/market (range 4-33); 40% chain-affiliated but 71% of markets have no chain operating more than one outlet (supports the independent-decision-per-store assumption).

## 5. Statistical / Econometric Methods

- Discrete game of incomplete information; symmetric BNE in conditional location-choice probabilities, solved as a fixed point of a system of L simultaneous logit-type equations (successive approximation).
- Type-1 extreme value (logit) distribution assumed for private idiosyncratic profitability shocks ε, scale normalized to 1 (not separately identified from other payoff parameters).
- Market-level unobservable ξ (affecting the overall attractiveness of entering the market, not any one location) is backed out in closed form to exactly rationalize the observed number of entrants (Berry 1994 / BLP-style inversion), then treated as a normal random effect N(μ, σ²) that enters the likelihood.
- Full likelihood = product across markets of [logit location-choice likelihood | ξ] × [normal density of the ξ draw that exactly rationalizes observed entry].
- Maximized via Nelder-Mead, grid-search starting values.
- Sensitivity check: two assumptions on the unobserved size of the potential entrant pool F (either F such that 50% enter, or F fixed at 50 firms/market).
- Existence proved via Brouwer's Fixed Point Theorem; uniqueness proved analytically only for a simplified 2-band/4-location case (sufficient condition: competitive effect strictly decreasing in distance), and investigated for the general case via simulation only.
- Diagnostics: prediction-error distribution (Fig. 3), Moran's I test for spatial autocorrelation in prediction errors (max = 0.062, little evidence of spatial correlation), comparison of empirical ξ distribution to the assumed normal (Fig. 4).

## 6. Findings

- Own-location/near competitors reduce profits far more than distant competitors: γ₀ (own/immediately-adjacent, <0.5mi) is roughly 70% larger in magnitude than γ₁ (0.5–3mi), which is itself 52–66% larger in magnitude than γ₂ (>3mi). This is the core "returns to differentiation" finding.
- Population and per-capita income raise payoffs, with effects strongly decaying in distance (own-tract population: ~3% choice-probability increase per 1% population increase; most-distant band: only 1–2%).
- Business density has a negative effect on payoffs (proxy for commercial/less-residential character or cost).
- Counterfactual: expanding a market's *geographic* scope for spatial differentiation (holding the demand-generation mechanism fixed) raises predicted per-capita entry substantially in isolation (1.4 → 2.1 entrants per 10,000 people as a base city hypothetically grows in both population and area to population 150,000), but this gain is largely offset in the *actual* (population + area jointly growing) cross-section by the countervailing effect that more dispersed demand also means lower demand density at any given point — net effect of realistic city growth on total entry is only slight.

## 7. Contributions

- First empirically tractable, large-scale model of *joint* entry-and-product-type choice using an incomplete-information (Bayesian Nash) solution concept, dramatically reducing the computational burden relative to Mazzeo's (2002) complete-information framework (which requires checking profit-non-improvement against every alternative configuration for every firm).
- Introduces the distance-band discretization of a full pairwise competitive-effects matrix Γ into a small number of estimable parameters (γ_b), making the "nonuniform competitive effects by product-type distance" idea empirically operational for many locations/firms.
- Quantifies, via counterfactual simulation, the separate contributions of (a) pure population growth and (b) increased geographic/product-space scope for differentiation to equilibrium entry — cleanly separating a demand-density channel from a differentiation/market-power channel.
- General framework stated as portable beyond spatial location to any discretizable horizontal or vertical characteristic (footnote 2); the paper cites contemporaneous extensions (Watson 2005 on eyeglasses; Augereau-Greenstein-Rysman on ISP technology adoption).

## 8. Replication Feasibility

Feasible in spirit but resource-intensive: requires (i) geocoded firm location data matched to a Census-tract-level partition, (ii) a nested fixed-point solver (successive approximation for the inner BNE fixed point, nonlinear optimizer for the outer likelihood), and (iii) simulation/bootstrap infrastructure for the counterfactuals (500 draws from the estimated parameter distribution for confidence bands in Fig. 5). The core equilibrium system (eq. 7) and the ξ-inversion (eq. 11) are explicit and closed-form conditional on the fixed point, which aids replication; the main obstacle is the proprietary firm-location and business-density data (American Business Disc, Advanced Geographic Solutions) rather than the method itself.

---

## Equations & Notation (verbatim/precise)

**Setup.** F potential entrants simultaneously choose whether to enter market m and where to locate. Locations are indexed ℓ = 0, 1, …, L^m, with ℓ = 0 denoting "do not enter." Firm f's location decision is d_f, with d_fℓ = 1 if location ℓ chosen, 0 otherwise. E denotes the (endogenous) number of actual entrants.

**(1) Reduced-form payoff, general form:**
> Π^m_fℓ = X^m_ℓ β + ξ^m + h(Γ^m_·ℓ, n^m) + ε^m_fℓ

- X^m_ℓ: vector of demand/cost characteristics specific to location ℓ in market m (e.g., population, income).
- ξ^m: market-level unobservable (cost/demand shifter common to the whole market, not location-specific).
- h(Γ^m_·ℓ, n^m): competitive-effect term. Γ is an L^m × L^m matrix of competitive effects (by location pair); Γ^m_·ℓ is its ℓ-th column (competitive intensity between rivals in every location and a firm in location ℓ). n^m = vector of firm counts per location. The elements of Γ vary with the *distance* between product types — i.e., the paper's "nonuniform competitive effect" is a **continuous/graded distance metric coarsened into discrete bands**, not a single own-type-vs-other-type binary parameter (contrast with Mazzeo, who uses a small number of *discrete quality tiers* with tier-specific — but not continuously distance-varying — competitive parameters). Seim's Γ is explicitly metric-based: "the appropriate metric to measure the similarity between firms' products is physical distance."
- ε^m_fℓ: firm f's idiosyncratic ("type") profitability component for location ℓ — **this is the private information**. Mean profits from not entering are normalized to zero.

**Assumption 1 (Independent Symmetric Private Values).** Players' profitability types ε^m_1, …, ε^m_F are private information to the players and are independently and identically distributed draws from the distribution G(·). — *This is the incomplete-information primitive*: X, ξ, and the distribution G(·) (and hence the game's structure) are common knowledge; only the realization of each firm's own ε is private.

**Assumption 2 (linear/separable competitive effect):**
> h(Γ^m_·ℓ; n^m) = Σ_{k=1}^{L^m} γ_kℓ n^m_k

Competitors' effects are additively separable across locations; the incremental impact of an additional firm in a given location on payoffs is constant (not declining in n).

**Assumption 3 (distance-band coarsening):**
> γ_kℓ = γ_k'ℓ = γ_b if D_b ≤ d^m_kℓ, d^m_k'ℓ < D_{b+1}

where D_b, D_{b+1} are cutoffs defining a distance band. This collapses the full L×L matrix Γ into B distance-band parameters γ_0, …, γ_B. In the empirical application, B = 3 bands with cutoffs D₀ = 0.5 miles, D₁ = 3 miles (own tract folded into band 0; band 1 = 0.5–3mi; band 2 = >3mi).

**(2) Payoff function used in estimation (market superscripts suppressed):**
> Π_fℓ = ξ + X_ℓ β + Σ_b γ_b N_bℓ + ε_fℓ

γ_b = competitive effect of firms in distance band b (γ₀ = nearest band, most negative expected; γ₁, γ₂, … progressively weaker with distance). N_bℓ = total number of firms in distance band b around location ℓ: N_bℓ = Σ_k 𝟙^b_kℓ n_k, where 𝟙^b_kℓ = 1 if D_b ≤ d_kℓ < D_{b+1}, else 0. Summing N_bℓ across bands yields the total number of competitors E.

**(3) Expected profit (conjectural form), given imperfect information about rivals:**
> 𝔼[Π_fℓ] = ξ + X_ℓ β + Σ_b γ_b 𝔼[N_bℓ] + ε_fℓ = 𝔼[Π̄_fℓ] + ε_fℓ

where 𝔼[N_bℓ] = Σ_k 𝟙^b_kℓ 𝔼[n_k]. A firm forms an expectation over *rivals'* location choices (since it cannot observe their ε's), but knows its own ε exactly.

**(4) Best-response / conjecture that rival g chooses location ℓ:**
> p_gℓ(d_gℓ = 1 | ξ, X, E, θ₁) = Pr(𝔼[Π̄_gℓ(·)] + ε_gℓ ≥ 𝔼[Π̄_gk(·)] + ε_gk, ∀k ≠ ℓ, ∀g ≠ f)

θ₁ ≡ (β, γ) collects the payoff-function parameters. By symmetry of firms' types, firm f's perception of firm g's location strategy is identical for every g and every rival, so p_g = p* (common conjecture).

**(5) Expected number of firms per distance band under symmetric conjectures:**
> 𝔼[N_bℓ] = Σ_k 𝟙^b_kℓ 𝔼[n_k] = Σ_k 𝟙^b_kℓ (E − 1) p_gk + 𝟙_{b=0}

(The indicator 𝟙_{b=0} accounts for firm f itself, were it to choose location ℓ, being counted in band 0.)

**Solution concept — symmetric Bayesian Nash Equilibrium.** ε is assumed i.i.d. Type-1 extreme value (logit), scale normalized to 1 (not separately identified). This yields closed-form multinomial-logit conjectures:

**(6)**
> p_gℓ = exp(𝔼[Π̄_gℓ]) / Σ_{k=1}^{L} exp(𝔼[Π̄_gk])

**(7) The equilibrium fixed-point system** (the L equations defining the symmetric BNE conjecture vector p*):
> p*_ℓ = exp(Π̄_ℓ(X, p*, E, θ₁)) / Σ_{k=1}^{L} exp(Π̄_k(X, p*, E, θ₁))
> = exp(X_ℓβ + γ_0 + (E−1)Σ_b γ_b Σ_j 𝟙^b_jℓ p*_j) / Σ_{k=1}^{L} exp(X_kβ + γ_0 + (E−1)Σ_b γ_b Σ_j 𝟙^b_jk p*_j),  ∀ℓ = 1, …, L

This is a fixed point of the mapping from a firm's conjecture about rivals' strategies into rivals' conjectures about that firm's own strategy — solved numerically by successive approximation, market-by-market. Existence follows from Brouwer's Fixed Point Theorem (continuous self-map of the (L−1)-simplex); uniqueness is not guaranteed in general (see Comparative Statics / Appendix discussion below).

**Worked numerical example (3×3 grid, eq. 8), for intuition on how the bands enter payoffs:**
> 𝔼[Π̄_7] = ξ + X_7β + γ_0 + (E−1)(γ_0 p*_7 + γ_1(p*_4 + p*_5 + p*_8) + γ_2(p*_1 + p*_2 + p*_3 + p*_6 + p*_9))

**(9) Probability of entry** (aggregating the location-choice value into a binary entry decision via the logit/extreme-value assumption):
> Pr(entry) = exp(ξ)[Σ_{ℓ=1}^L exp(Π̄_ℓ(X, p*, E, θ₁))] / (1 + exp(ξ)[Σ_{ℓ=1}^L exp(Π̄_ℓ(X, p*, E, θ₁))])

Entry probability is identical across all potential entrants in a market (symmetry). Market-level ξ shifts the overall attractiveness of entering the market without differentially affecting any one location's relative appeal.

**(10) Expected number of entrants:**
> E = F · Pr(entry)

**(11) Closed-form inversion for the market-level unobservable ξ**, obtained by substituting the *observed* number of entrants for E in (9)-(10) [this is the key estimation trick — analogous to Berry 1994 / BLP]:
> ξ = ln(E) − ln(F − E) − ln(Σ_{ℓ=1}^L exp(Π̄_ℓ(X, p*, E, θ₁)))

ξ is then treated as a draw from N(μ, σ²), independent of the location-specific ε, with (μ, σ) estimated.

**(12) Full likelihood:**
> L(θ₁, θ₂) = Π_{m=1}^M p_{θ₁}(d^m | ξ^m, X^m, E^m) · g_{θ₂}(ξ^m | X^m, E^m, F^m)

where d^m = (d^m_1, …, d^m_F) is the vector of actions of the F players in market m, θ₂ = (μ, σ), and g_{θ₂} is the Normal density of ξ^m. Maximized via Nelder-Mead with grid-search starting values, nested around the nested fixed-point solve of (7) for p* on each market at each trial parameter vector.

**Estimated parameters (Table 4, 50-firm potential-entrant-pool specification):**

| Parameter | Coefficient (s.e.) | Interpretation |
|---|---|---|
| Population₀ (own/near band) | 2.1258 (.1764) | demand, nearest band |
| Population₁ (mid band) | 1.7349 (.1498) | demand, mid band |
| Population₂ (far band) | 1.1348 (.1486) | demand, far band |
| Business density | −.8889 (.1477) | cost/commercial-character proxy |
| Per capita income₀ | 1.0380 (.1233) | demand, nearest band |
| Per capita income₁ | .9188 (.2043) | demand, mid band |
| Per capita income₂ | .4884 (.2601) | demand, far band |
| γ₀ (own/adjacent competitive effect) | −3.3853 (.3266) | most negative — strongest competition |
| γ₁ (mid-band competitive effect) | −1.0087 (.0923) | weaker |
| γ₂ (far-band competitive effect) | −.4870 (.0934) | weakest |
| σ (s.d. of ξ) | 4.6760 (.4316) | |
| μ (mean of ξ) | −7.0364 (1.5801) | |

Monotone ordering |γ₀| > |γ₁| > |γ₂| is the paper's central empirical signature of "returns to product differentiation."

**Appendix — existence/uniqueness (for reference if adapting the equilibrium object theoretically):**

Sufficient condition for a unique equilibrium (2-band, 4-location worked case): the matrix of partial derivatives of Ψ(p, X, E) = p − F(p, X, E) with respect to p must be a positive dominant diagonal matrix:
> 1. ∂Ψ_ℓ/∂p_ℓ > 0
> 2. |∂Ψ_ℓ/∂p_ℓ| ≥ Σ_{k≠ℓ} |∂Ψ_ℓ/∂p_k|

For the 2×2-city example, expected profits are:
> 𝔼[Π_fℓ] = ξ + X_ℓβ + γ_0(1 + (E−1)p_ℓ) + γ_1(E−1)Σ_{k≠ℓ} p_k + ε_fℓ  (A2)

with partials (normalizing p₄ = 1 − (p₁+p₂+p₃)):
> ∂Ψ_ℓ/∂p_ℓ = 1 − (E−1)p_ℓ(γ_0 − γ_1)(1 − p_ℓ + p₄)   (A3)
> ∂Ψ_ℓ/∂p_k = −(E−1)p_ℓ(γ_0 − γ_1)(−p_k + p₄), k ≠ ℓ

**Uniqueness holds (2-band case) if and only if, essentially, γ_0 < γ_1** (own/near competitive effect more negative than the more-distant one) — i.e., competitive intensity strictly decreasing in distance is sufficient for a unique equilibrium in this simplified case. The general 3-band case (eqs. A4-A5) is analytically intractable; uniqueness is checked only via simulation, which confirms that (a) γ_b becoming *less* negative with distance (the paper's maintained empirical pattern) reliably yields a unique fixed point even under homogeneous locations, while (b) γ_b becoming *more* negative with distance, or positive spillovers (γ_b > 0, clustering externalities), can produce multiple equilibria unless there is enough exogenous demographic heterogeneity or many locations to break the symmetry.

---

## Comparative Statics Results

1. **Direction — own vs. distant competition:** An additional competitor in the nearest distance band reduces payoffs far more than an additional competitor further away. Quantitatively: the band-0 competitive effect is ~70% stronger (more negative) than the band-1 effect, and the band-1 effect is 52–66% stronger than the band-2 (>3 mile) effect. **Direction: competitive intensity strictly decreasing in product-space distance.**

2. **Direction — population size (holding differentiation scope/area fixed):** Growing a market's population while holding its geographic layout (and hence the scope for spatial/product differentiation) fixed has two offsetting effects: (i) *intensified competition* — population growth with no added space means more direct rivals per unit area, dampening the incentive for additional entry, and (ii) *increased demand access* — a firm's own catchment population rises, raising payoffs and encouraging entry. In this application, **the competition-dampening effect dominates on net**: predicted per-capita entry under fixed geographic area is generally *lower* than in markets that grow in both population and area (Figure 5, Panel A), though the fixed-area gap sits within a fairly wide 95% confidence band.

3. **Direction — pure differentiation-scope effect (netting out the local-population-access channel):** When the three population parameters are constrained equal (to strip out the local-access confound) and a base city (Jamestown, NY) is allowed to grow *both* in population to 150,000 *and* in geographic area/scope for spatial differentiation, predicted entry rises from **1.4 to 2.1 stores per 10,000 people** — i.e., **more scope for product differentiation supports strictly more per-capita entry**, holding demand-access effects fixed. **Direction: positive** — expanding the characteristics space raises the number of firms that can profitably coexist.

4. **Direction — net effect of realistic market-area growth on total entry:** When both channels are allowed to operate jointly and area grows the way it actually does across the cross-section of sample markets (not artificially fixed), **the net effect of increasing market area on the number of entrants is small/insignificant** — most predicted entry values for the actual sample markets fall inside the 95% confidence band of the fixed-area counterfactual. The gains from greater differentiation scope (item 3) are largely offset by the loss of demand density from dispersion (item 2), because video-rental demand is highly localized. **Direction: population and area growing together ⇒ roughly flat/near-constant per-capita entry, with a slight decline as market size grows** (an approximately linear, near-constant-or-slightly-declining relationship between market size and predicted per-capita entrants — Figure 5 top-line pattern, and reiterated in the Conclusion as consistent with a Bresnahan-Reiss-style constant "entry threshold" reinterpreted for differentiated-product markets).

5. **Qualitative takeaway for a theory adaptation:** the paper's headline comparative static is that **the net effect of characteristics-space size on equilibrium entry depends on a race between two forces** — (a) local market power from added differentiation possibilities (positive on entry) and (b) demand dilution from a more dispersed, thinner consumer base per unit of characteristics space (negative on entry) — and which force dominates is an empirical/parametric question governed by how quickly consumer preferences for characteristics decay in distance (i.e., how "local" demand is) relative to how quickly competitive intensity decays in distance. In a low-travel-cost / highly local-demand setting like video rental, the forces roughly cancel; in a setting with different demand-decay parameters they need not.

---

## Assumptions Stated Explicitly by the Paper

- **Assumption 1 (Independent Symmetric Private Values):** ε types are private information, i.i.d. draws from common-knowledge distribution G(·) — the incomplete-information primitive.
- **Assumption 2 (linear/separable competitive effect):** h(·) is additively separable across locations/rivals; the marginal impact of one more firm at a given location on payoffs is constant (does not decline in the number of rivals already there) — an explicit simplification relative to Berry (1992) / Bresnahan-Reiss (1991), who allow h to decline at a declining rate in n.
- **Assumption 3 (distance-band coarsening):** competitive-effect parameters γ_kℓ are constant within a distance band — needed to make estimation tractable given irregular Census-tract geography (no two tract-pairs are exactly equidistant).
- **Distributional assumption:** ε_fℓ ~ i.i.d. Type-1 Extreme Value (logit), scale normalized to 1 — chosen for closed-form choice probabilities; explicitly noted cost: profitability is uncorrelated across firms within a location and across locations for a given firm (rules out spatial correlation in private values without further extension).
- **Distributional assumption:** market-level unobservable ξ ~ i.i.d. Normal(μ, σ²) across markets, independent of the location-specific ε — needed to close the model econometrically.
- **Symmetry:** profits depend on the *number* of entrants at each location, not entrants' identities; any two firms have identical conjectures about a third firm's profitability, and profitability of any firm-pair is identically distributed. Explicitly flagged as a simplification chosen for computational reasons — "one can allow for more heterogeneous payoff functions" (footnote 6, citing Einav 2003 on a sequential Bayesian timing game with heterogeneity).
- **Static/one-shot model:** firms choose based on single-period expected post-entry profits; explicitly flagged in the Conclusion as an approximation to a genuinely dynamic/repeated industry-evolution process, justified only by the intractability of dynamic alternatives (e.g., Ericson-Pakes 1995) for markets with many locations/firms.
- **Independent decisions per store, not per chain:** each store (not each multi-store firm) is assumed to make an independent entry/location decision with its own idiosyncratic draw — justified empirically by the fact that in 71% of sample markets no chain operates more than one outlet (footnote 4 flags this as ignoring cannibalization of existing-product revenue for multi-product/chain firms).
- **Market definition / exogeneity of the choice set:** the set of possible locations (Census tracts) and the market boundary are treated as exogenously given, with geographic isolation criteria imposed ex ante to make the market boundary meaningful (nearest larger city sufficiently far away and small).

---

## Notes on Sequential vs. Joint Entry/Type-Choice Structure

Entry and location/type choice are modeled as a **single combined discrete choice**, not as two sequential within-firm stages. Each potential entrant simultaneously picks one alternative from the choice set {do not enter (ℓ=0), locate at 1, …, locate at L}. There is no "enter, then conditional on entering choose a type" two-stage structure inside a firm's decision problem — the outside option (not entering) is simply one more alternative in the same multinomial logit choice set as the L product-type/location alternatives, with mean profit from the outside option normalized to zero. This is evident in eq. (7)/(9): the entry probability (9) is derived directly by aggregating over the same L location-specific expected-profit terms used in the location-conjecture system (7), via the logit form's IIA-style aggregation (Σ_ℓ exp(Π̄_ℓ) enters both the location-choice denominator and the entry-probability numerator/denominator). This is a **notable contrast to Mazzeo (2002)**, which the paper does not fully detail equation-by-equation in the pages read, but which Seim characterizes (p.620) as also solving a joint entry/quality-choice game — the distinguishing difference Seim draws out is not sequential-vs-joint structure but **complete vs. incomplete information** and the associated equilibrium concept (exact best-response equilibrium checked against every alternative configuration, vs. Bayesian Nash conjectures with closed-form logit probabilities).

## Comparison with Mazzeo (2002) (as characterized by Seim)

- **Information structure:** Mazzeo = complete information (all firms know all rivals' realized profitability/types); Seim = incomplete information (idiosyncratic ε private to each firm, distribution common knowledge — Assumption 1).
- **Solution concept:** Mazzeo = Nash equilibrium in pure location configurations, verified by checking that no firm can improve profits by unilaterally deviating to any alternative configuration — computationally burdensome, "even with three quality levels... estimation is burdensome due to the large number of profit constraints that must hold." Seim = symmetric Bayesian Nash Equilibrium in conjectures, computed as a fixed point of a smooth (logit) best-response mapping — tractable for many locations.
- **Product-type differentiation metric:** Mazzeo (per Seim's characterization, footnote 2 and p.620) works with a small number of discretized quality tiers (his motel application uses three quality levels), essentially a coarse discrete-type competitive-effects structure. Seim generalizes to a full **distance metric** in characteristics space (Γ matrix, continuous distance collapsed into bands via Assumption 3) — explicitly framed as accommodating "a number of horizontal or vertical product differentiation choices, including discrete product attributes, combinations of attributes, or continuous attributes that can be discretized into distinct categories" (footnote 2). So: Seim's own-type-vs-other-type effect is not a single binary parameter but a **graded/distance-banded** set of parameters (γ_0, γ_1, γ_2, …), nesting Mazzeo's coarser own-tier/other-tier structure as a special case with very few bands.
