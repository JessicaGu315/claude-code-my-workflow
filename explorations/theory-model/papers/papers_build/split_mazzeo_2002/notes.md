# Mazzeo (2002) "Product Choice and Oligopoly Market Structure" — Reading Notes

## BATCH 1 (pp. 1-12)

### Overview / RQ
- RQ: What drives product-type (quality) decisions of firms in oligopoly markets? Proposes an empirical model that endogenizes both entry AND product-type choice simultaneously, and lets competitive effects differ depending on whether a rival is same-type or different-type.
- Application: 492 oligopoly motel markets along U.S. interstate highway exits (rural, small markets). Motels classified into quality types (low/high in main 2-type model; low/medium/high in extension).
- Positioned as extending Bresnahan & Reiss (1991b) and Berry (1992) equilibrium entry models (which treat firms as homogeneous / take number of entrants as the sole endogenous object) to also endogenize TYPE.
- Key results (preview): strong incentive to differentiate (same-type rivals hurt more than different-type rivals); demand characteristics (demographics) also significant and can outweigh differentiation incentive, producing undifferentiated outcomes in some markets; choice of equilibrium concept (Stackelberg vs. two-substage) has negligible impact on estimates, though it can shift predicted market-structure outcomes in some cases.

### Section 2: Endogenous Product Choice Equilibrium Model

**Payoff/profit function (KEY EQUATION):**
  π_Tm = X_m β_T + g(θ_T; N⃗) + ε_Tm
- T = product/quality type (e.g., L=low, H=high); m = market index.
- X_m: vector of market demand characteristics (observed); β_T varies by type T (effect of demand shifters differs by type).
- g(θ_T; N⃗): competitive-effects function; N⃗ = vector of number of competing firms of EACH type the firm faces (excludes itself). θ_T is a parameter vector that also varies by T. Distinguishes same-type vs. different-type competitor effects and captures incremental effect of additional firms of each type.
- ε_Tm: market-type-specific unobserved payoff shock — additively separable, independent of observables (including N), and IDENTICAL for all firms of the same type in a given market (i.e., firms of the same type in the same market are ex-ante identical / symmetric — an important simplifying assumption).
- Interpretation footnote: can be read as log(demand/market-size term) × (variable-profits term depending on # and types of competitors). No firm-specific factors in the profit function (all firms of a type in a market have identical payoffs up to the common ε).
- This is a REDUCED-FORM profit function (not derived from an explicit demand/pricing model) — chosen for estimation tractability.

**Equilibrium concepts — two-stage game (Sutton 1998-style):**
- Stage 1 "investment": firms decide entry AND product type.
- Stage 2 "competition": payoffs realized given final (L,H) configuration.
- Firms are treated as an infinite pool of EX-ANTE IDENTICAL potential entrants — symmetric within a type/market cell.
- Non-operating firms earn 0.

**Concept A — Stackelberg (sequential, irrevocable) entry-order convention:**
- Firms play SEQUENTIALLY, each makes an irrevocable entry+type decision before the next firm moves; each anticipates future entrants. This ordered/sequential-move convention is exactly the device used to guarantee equilibrium EXISTENCE despite multiple discrete actions (this is the "ordered entry" convention referenced in the task — NOT literally "largest market first," but sequential/Stackelberg entry with commitment).
- Equilibrium (L,H) characterized by 6 inequalities (verbatim, my notation matches paper):
  π_L(L−1,H) > 0        π_L(L,H) < 0        π_L(L−1,H) > π_H(L−1,H)
  π_H(L,H−1) > 0        π_H(L,H) < 0        π_H(L,H−1) > π_L(L,H−1)
  - Reading: the last (Lth) low-type entrant must find entry profitable and prefer low to high type; one more low-type entrant would be unprofitable; symmetric conditions for the last high-type entrant.
- Existence relies on TWO ordering/monotonicity assumptions (footnote 12, stated formally):
  (a) An additional market participant always DECREASES profits for incumbents:
      π_T(L,H) > π_T(L+1,H)  and  π_T(L,H) > π_T(L,H+1)   for T ∈ {L,H}
  (b) The profit decrease from an ADDITIONAL SAME-TYPE entrant is LARGER than from an additional DIFFERENT-TYPE entrant:
      π_L(L,H) − π_L(L+1,H) > π_L(L,H) − π_L(L,H+1)
      π_H(L,H) − π_H(L,H+1) > π_H(L,H) − π_H(L+1,H)
  - This is THE formalization of "own-type effect stronger than cross-type effect" — it is stated as a maintained ASSUMPTION needed for equilibrium existence/uniqueness under Stackelberg, not just an empirical finding. (Empirical finding later confirms it holds in the data.)

**Concept B — Two-substage entry (alternative device):**
- Substage 1: firms choose ENTRY only (commit to operating or not), not yet type. The number that enter, L+H, is the MAXIMUM total for which some (L,H) split exists where both π_L and π_H are profitable.
- Substage 2: entered firms simultaneously choose product type.
- Motivation (real-world): in the motel industry entering a market is harder than switching product types (footnote 13) — switching is easy (upgrade/downgrade facilities, re-affiliate chain), so less commitment is realistic for type choice than for entry.
- A proof of unique equilibrium existence under the SAME two assumptions (a) and (b) above is in Appendix A (not reproduced in main text; appendix presumably in later pages — watch for it).
- Note: for >2 types (three-type extension), no pure-strategy Nash equilibrium exists for the simple two-substage game; author proposes a THREE-substage variant: substage 1 = entry; substage 2 = choose low vs. not-low; substage 3 = (for non-low entrants) choose medium vs. high. Key structural feature preserved: at every substage each firm faces a BINARY choice.

**Why Stackelberg vs. two-substage can differ (worked example, footnote/main text):**
- Given: π_H(L,H) > 0, π_L(L−1,H+1) < 0, π_L(L−1,H) > π_H(L−1,H).
- Stackelberg outcome: (L−1, H+1) — the Lth low-type firm anticipates that once the (H+1)th high-type firm follows, it would be unprofitable to be a low type, so it doesn't enter as low.
- Two-substage outcome: (L,H) — total entry fixed at L+H first (since low can't operate profitably in the (L,H+1) config), then type chosen; last entrant prefers low type.
- General statement: "these two equilibrium concepts make different predictions for some values of the profit functions," i.e., NOT always equivalent — this is an explicit, quantifiable divergence, later shown empirically to matter little on average but to matter for specific market-structure predictions.

### Estimation (Section 2 cont.)
- Dependent variable: ordered pair (L,H) [or triple for 3 types] — equilibrium configuration. With ≤3 firms/type counted (effects assumed to die out beyond 3rd same-type firm — truncation assumption), 15 possible outcomes for 2-type case.
- Errors (ε_L, ε_H) assumed BIVARIATE NORMAL, correlation ρ = 0 (tried other ρ values — little parameter change).
- Likelihood: L = Π_{m=1}^{492} Prob[(L,H)^O_m], MLE over profit-function parameters.
- Each equilibrium concept maps each (ε_L,ε_H) realization into a discrete outcome via a partition of the {ε_L,ε_H} plane (illustrated in Figure 1) whose boundaries are the profit-inequality boundaries above; probabilities computed by integrating bivariate normal density over each region.
- The two equilibrium concepts assign the ANOMALOUS region (triangle where πL(L−1,H)=0, πH(L−1,H)=0 boundary lines and πL(L−1,H)>πH(L−1,H)) differently: contributes to (L−1,H+1) under Stackelberg, to (L,H) under two-substage — this is exactly the wedge between the two likelihoods.
- No (0,0) markets in sample (by construction — market defined as ≥1 motel) → probabilities conditioned on π_L(0,0), π_H(0,0) not both <0.
- THREE-type case: exact integration infeasible → simulated frequency estimator: draw many (ε_L,ε_M,ε_H) ~ trivariate normal, compute implied equilibrium configuration per draw/parameter guess, choose parameters maximizing simulated-frequency match to observed configs across markets (details in Appendix B).

### Section 3: Industry & Data
- Motel industry along US interstates; market = cluster of motels at a single interstate exit (assumes competition within-exit >> across-exit; partially controlled via SPACING variable = distance to nearest motel-market neighbors).
- 30 interstate highways (Table 1), small/rural exits only (excludes MSA exits and "big motel counties" >15 motels per County Business Patterns) to preserve oligopoly (not monopolistic-competition) structure and homogeneity.
- 492 markets, 1,817 firms total. Table 2: distribution skewed small (26% have exactly 1 motel; ~80% have ≤5; only 3% have >10).
- Data sources: AAA TourBooks (50.2% of motels), chain directories (14.6%), AHMA directory (1.2%), telephone survey (34.0%).
- Quality/type classification: based on AAA diamond rating (1=low,2=medium,3-4=high); chain-affiliated non-AAA-listed motels assigned to modal category of their chain; unlisted independents → low quality (AAA has minimum standards for listing). Table 3: 42.5% low, 30.8% medium, 26.7% high (of 1,817 total); 44.9% of all motels are independents (unaffiliated).
- For main 2-type results: medium+high categories COMBINED into "high" (chosen because it minimizes within-type heterogeneity among simple reclassification options) — footnote 29.
- Table 4: observed 2-type configurations across the 492 markets — differentiated configs (e.g., (1,1): 40 markets, 8.1%) more common than same-type-only small configs (2,0):26 mkts/5.3%; (0,2):30/6.1%) but some large unbalanced configs also frequent, e.g. (1,3): 35 markets/7.1%; (3,3): 58/11.8% (largest single cell).

### X (demand) variables used in payoff function (Table 5 lead-in):
(i) PLACEPOP — population of town nearest the exit; expected +.
(ii) TRAFFIC — FHWA annual average daily traffic at the exit; expected +.
(iii) SPACING — miles to nearest motel-market neighbors (sum of distances on both sides); expected + (more isolated = more local demand captured).
(iv) WEST — dummy for western U.S. region (different quality-preference mix expected).
- PLACEPOP, TRAFFIC, SPACING are log-demeaned/normalized: e.g. PLACEPOP*_m = ln( PLACEPOP_m / mean(PLACEPOP) ) so mean market has value 0, above/below mean is +/-.
- Cost-side variables were tried as X's too but had no meaningful effect (footnote 31) — not included in final specification.

### To follow up in batch 2
- Actual parameter estimates / tables of coefficients (own-type vs cross-type effect magnitudes).
- Explicit comparative statics propositions on market size ↔ type distribution / entry counts.
- Policy experiments (mentioned in intro as being in Section 4).
- Conclusions (Section 5).
- Appendix A (equilibrium existence proof for two-substage game) and Appendix B (simulation estimator details) — check if included in this split.

## BATCH 2 (pp. 13-22)

### Competitive-effects dummy specification (2-type model), verbatim structure (p.13)
g_LOW  = θ_LL1 * [presence of 1st low competitor]
       + θ_LL2 * [presence of 2nd low competitor]
       + θ_L0H1 * [presence of 1st high competitor, given 0 low competitors]
       + θ_L0HA * [# additional high competitors, given 0 low competitors]
       + θ_L1H  * [# high competitors, given 1 low competitor]
       + θ_L2H  * [# high competitors, given 2 low competitors]

g_HIGH = θ_HH1 * [presence of 1st high competitor]
       + θ_HH2 * [presence of 2nd high competitor]
       + θ_H0L1 * [presence of 1st low competitor, given 0 high competitors]
       + θ_H0LA * [# additional low competitors, given 0 high competitors]
       + θ_H1L  * [# low competitors, given 1 high competitor]
       + θ_H2L  * [# low competitors, given 2 high competitors]
- This is a fully flexible dummy/step specification: own-type effects enter via "presence of Nth same-type competitor" dummies (allows nonlinearity/diminishing effect of own type); cross-type effects are conditioned on the number of own-type rivals already present (interaction between own- and cross-type counts). Effect of each additional competitor beyond what's specified assumed constant (linear) within a cell — noted as a flexibility/tractability tradeoff (footnote 33).
- Truncation: incremental competitive effects assumed to die out beyond 3rd same-type firm (markets w/ 3+ of a type treated identically) — footnote 30.

### Table 6 — Two-Product-Type Estimates (both Two-Substage and Stackelberg columns; log-likelihoods −1143.01 and −1143.12 resp.)
Two-substage version (headline numbers):
- Low-type payoff eq: C_L=1.6254(.945); θ_LL1=−1.7744(.923); θ_LL2=−.6497(.093); θ_L0H1=−.8552(.945); θ_L0HA=−.1247(.098); θ_L1H=−.0122(.141); θ_L2H≈0(.0000); β_L−PLACEPOP=.2711(.055); β_L−TRAFFIC=−.0616(.107); β_L−SPACING=.3724(.127); β_L−WEST=.5281(.152).
- High-type payoff eq: C_H=2.5252(.940); θ_HH1=−2.0270(.928); θ_HH2=−.6841(.063); θ_H0L1=−1.2261(.931); θ_H0LA≈0; θ_H1L≈0; θ_H2L≈0; β_H−PLACEPOP=.6768(.055); β_H−TRAFFIC=.2419(.114); β_H−SPACING=.5157(.133); β_H−WEST=.2562(.159).
- Stackelberg estimates nearly identical (e.g., θ_HH1=−2.0346, C_H=2.5303, etc.) — see full table numbers in split PDF pp13-14 if needed verbatim.
- KEY FINDING — own-type vs cross-type asymmetry (this is THE central empirical result the task asked about):
  - Low type: first low (same-type) competitor effect θ_LL1=−1.7744 is MORE THAN TWICE the first high (cross-type) competitor effect θ_L0H1=−.8552.
  - High type: first high (same-type) competitor effect θ_HH1=−2.0270 is 65% GREATER than first low (cross-type) competitor effect θ_H0L1=−1.2261.
  - Both same-type-first-competitor coefficients are statistically significant; both different-type-first-competitor coefficients are negative but NOT individually significant; but the DIFFERENCE between same- and different-type effects is significant at 5% (parameter estimates are correlated, footnote 36).
  - Incremental effects (2nd competitor) are smaller than 1st-competitor effect: e.g., θ_HH2=−.6841 is about 1/3 of θ_HH1=−2.0270. Sum of first two high-type-on-high-type effects (−2.7111) exceeds C_H in absolute value ⇒ a 3rd high-quality entrant is unprofitable on average at mean-X market (predicts entry deterrence / truncation naturally emerges from estimates, not just imposed).

### Worked numeric illustrations (all at "sample mean" transformed X ⇒ contributes 0 unless noted)
1. No competitors, mean X: π_H=2.5252 > π_L=1.6254 → high quality preferred baseline.
2. Low-population market (PLACEPOP = 0.1×mean ⇒ ln(.1)=−2.303), no competitors, other X at mean, non-WEST: π_L=1.6254+(−2.303)(.2711)=1.001 > π_H=2.5252+(−2.303)(.6768)=.9668 → low quality preferred at low-population market.
3. One high-type competitor present, mean X, non-WEST: π_L=1.6254+(−.8552)=.7702 > π_H=2.5252+(−2.0270)=.4982 → LOW quality preferred (differentiation dominates baseline quality preference) — this is the headline "differentiation is profitable" illustration.
4. Same as (3) but PLACEPOP = 2×mean (ln(2)=.6931): π_H=2.5252−2.0270+.6931(.6768)=.9673 > π_L=1.6254−.8552+.6931(.2711)=.9567 → population effect flips the choice back to HIGH quality even with a same-... i.e. cross-type competitor present — demonstrates demand effects can outweigh differentiation incentive.
5. Two high-type competitors, mean X: high-type payoff falls by θ_HH1+θ_HH2 = −2.7111, exceeding C_H ⇒ 3rd high-quality entrant unprofitable at mean market.

### Policy experiments / comparative statics on ENTRY COUNTS (Section 4, "Predictions and policy experiments," Figure 2 = two-substage predicted equilibrium map over PLACEPOP × TRAFFIC, non-WEST, SPACING at mean)
- At sample-mean PLACEPOP & TRAFFIC: predicted equilibrium = (1 low, 2 high) [i.e., (1,2)] — origin of Figure 2.
- Population comparative static on ENTRY: a 31% increase in PLACEPOP (mean market) makes a 3rd high-quality motel profitable (solves 2.5252−2.0270−.6841+ln(x/5802)=0 ⇒ ~1,800-person increase) → MORE FIRMS (specifically more high-type entrants) as market size (population) grows. [Monotonic population ⇒ more entry, esp. of high type]
- TRAFFIC comparative static on entry: TRAFFIC would need to MORE than double to support one additional entrant at the mean market — i.e., population is a "cheaper"/stronger lever for supporting extra entry than traffic in this parameterization.
- TYPE-CHOICE comparative static (given fixed low entry, N=1): at low-population market (0.1×mean) w/ average TRAFFIC, only 1 motel operates and the model predicts it will be LOW quality (π_L>π_H, per illustration #2 above). If TRAFFIC then DOUBLES at that same low-population single-motel market, the incumbent's preferred type flips to HIGH quality (π_L=1.083 < π_H=1.134, footnote 40) → a positive TRAFFIC shock, holding population low, tips a single incumbent's optimal type from low to high — i.e., TRAFFIC (like PLACEPOP) shifts equilibrium type composition toward high quality, not just entry counts.
- General qualitative comparative-static statement (prose, Fig. 2 description + conclusion): Larger/denser markets (higher PLACEPOP and, to a lesser extent, TRAFFIC) → (a) support MORE total entrants, and (b) shift the equilibrium TYPE MIX toward high-quality, because β_H (esp. β_H−PLACEPOP=.6768) is uniformly larger than β_L (β_L−PLACEPOP=.2711) for the demand variables — i.e., demand growth raises high-type payoffs more than low-type payoffs, so bigger markets are disproportionately high-quality. This β_H > β_L pattern holds for PLACEPOP, SPACING, and (with opposite-signed β_L−TRAFFIC=−.0616 vs positive β_H−TRAFFIC=.2419) TRAFFIC too.
- SPACING (isolation) effect: β_L−SPACING=.3724, β_H−SPACING=.5157 — both positive, high-type again reacts more strongly; more-isolated markets (larger SPACING) → higher payoffs for both types, again tilted toward high quality.
- WEST region: β_L−WEST=.5281 > β_H−WEST=.2562 — unusual reversal: WEST raises LOW-type payoffs MORE than high-type payoffs (only demand variable where the sign of the β_H>β_L pattern reverses) → West-region markets predicted to be relatively more low-quality-favoring than similar non-West markets, all else equal.

### Robustness: Stackelberg vs. Two-substage comparison (Figures 3 & 4)
- Parameter estimates "strikingly similar" across the two equilibrium concepts (small difference in competitive-effect θ's, "almost no difference" in demand β's).
- Equilibrium PREDICTIONS (market configurations) also nearly identical: predictions differ in FEWER THAN 3% of cases tested (2-type model) — Figure 4 maps the (small) region of (PLACEPOP,TRAFFIC) space where predictions diverge, concentrated in the lower-right area (specific configs shown: overlap in the (1,0)/(0,1) boundary area).
- Log-likelihoods: −1143.01 (two-substage) vs. −1143.12 (Stackelberg) — Vuong (1989) nonnested-model test: NO significant difference between specifications.
- Explicit interpretive claim (paper's main "surprise" finding): "the importance of the specification of competition is much smaller empirically than the theoretical literature has suggested" — game-form/commitment assumptions matter much less than (a) the differentiation incentive and (b) demand-driven type preference.

### Three-Product-Type Model (Low/Medium/High) — Table 7, leaner spec (only PLACEPOP & SPACING as X; θ's collapsed to same-type + two cross-type distance bands)
Competitive-effect spec (verbatim structure, p.17-18):
  g_LOW  = θ_LL * (# low competitors) + θ_CN * (# medium competitors) + θ_CF * (# high competitors)
  g_MED  = θ_MM * (# medium competitors) + θ_CN * (# low competitors + # high competitors)
  g_HIGH = θ_HH * (# high competitors) + θ_CF * (# low competitors) + θ_CN * (# medium competitors)
- θ_CN = "near-cross" effect (competitor one type away in product space, e.g., low↔medium or medium↔high).
- θ_CF = "far-cross" effect (competitor two types away, e.g., low↔high).
- Footnote 42: an alternative spec allowing θ_CF to differ by direction (θ_LH for high-on-low vs θ_HL for low-on-high) showed NO difference — supports symmetric-distance-in-product-space formalization.
- ESTIMATES (Table 7): Constants: Low=1.1937(.058), Medium=1.4938(.051), High=1.0311(.054).
  Same-type effects: θ_LL=−1.1881(.051), θ_MM=−1.4939(.047), θ_HH=−1.6779(.047).
  Cross effects: θ_CN=−.0243(.021) [not stat. significant — SE nearly as large as estimate], θ_CF=−.0227(.006).
  PLACEPOP: Low=.1127(.024), Medium=.7681(.059), High=.2603(.025).
  SPACING: Low=.0120(.057, insignificant), Medium=.6145(.024), High=.2901(.063).
- KEY FINDING (sharper than 2-type case): with 3 types, cross-type effects (θ_CN, θ_CN≈−.02 to −.03) are "almost negligible" relative to same-type effects (θ_LL,θ_MM,θ_HH ≈ −1.2 to −1.7) — an order of magnitude difference. There is also little difference between "near" and "far" cross effects (θ_CN≈θ_CF), i.e., distance-in-product-space beyond "same vs. different" barely matters once you already have ≥3 categories — it's a binary same/different effect empirically, not a smooth distance-decay effect.
- Interpretation given by author: adding a 3rd quality category reduces within-type firm heterogeneity, making same-type rivals closer substitutes → sharper differentiation incentive than in the 2-type (coarser) classification.
- Demand/type-mix example (medium-quality "sweet spot" illustration): with 1 medium competitor at mean PLACEPOP/SPACING: π_M=1.4938−1.4939=−.0001 (worst option) vs π_L=1.1937−.0243=1.1694, π_H=1.0311−.0243=1.0068 (medium is dominated at the mean market). But if PLACEPOP is transformed value = 2 (≈ e^2× mean, i.e., very large market): π_M=1.4938−1.4939+2(.7681)=1.5361, π_L=1.1937−.0243+2(.1127)=1.3948, π_H=1.0311−.0243+2(.2603)=1.5274 → MEDIUM quality becomes the HIGHEST-payoff option in large markets (edges out even high) — nonmonotonic/interior comparative static: medium quality is favored specifically at LARGE population, not simply "more differentiation" — because β_Medium−PLACEPOP=.7681 is the LARGEST population coefficient of the three types (larger than β_High−PLACEPOP=.2603!). This is a genuinely interesting non-monotonic-in-quality-ladder comparative static worth flagging for adaptation.
- Robustness (3-type case): Stackelberg vs. three-substage equilibrium concept predictions differ in FEWER THAN 1% of cases (calculated via simulation using one parameter set across varying X and error draws, not via re-estimating the alternative likelihood — footnote 44).

### Section 5: Conclusion — Three headline takeaways (explicit numbered claims by the author)
1. Strong support for differentiation: same-type competitor's negative effect on payoffs is "up to twice as large" as a different-type competitor's effect.
2. Demand/demographic variables materially affect BOTH entry counts and type choice; effects can be large enough to outweigh the differentiation incentive → undifferentiated equilibria arise in some markets as a genuine (not mis-specified) equilibrium outcome.
3. Equilibrium-concept/commitment assumptions (Stackelberg vs. two-/three-substage) have minimal empirical effect on both parameter estimates and predicted market structure — "the theory literature has overemphasized the role of strategic firm behavior in predicting equilibrium product-type outcomes... the simpler forces, as described by Hotelling, dominate."

### Appendix A — Existence & Uniqueness Proof (Two-Substage Game), full logic captured
- Setup: N* = L+H firms entered in substage 1 (fixed total). Some (L, N*−L) split must have π_L(L−1,N*−L)>0 and π_H(L,N*−L−1)>0 (both types profitable at that split) — such splits are equilibrium candidates.
- A candidate (L,N*−L) is an equilibrium UNLESS either:
    (A1) π_H(L,N*−L−1) < π_L(L,N*−L−1)   [next entrant, if it were low instead, would prefer... i.e., the marginal firm strictly prefers switching]
    (A2) π_L(L−1,N*−L) < π_H(L−1,N*−L)
  (A1) and (A2) cannot both hold simultaneously.
- If (A1) holds, shows π_L(L,N*−L−1)>0 and π_H(L+1,N*−L−2)>0, so (L+1,N*−L−1) becomes a new equilibrium candidate — process iterates (L increases by 1 each failed step) until reaching the boundary configuration (N*,0) (all-low). At the boundary, π_L(N*−1,0) > π_H(N*−1,0) is SUFFICIENT for (N*,0) to be an equilibrium; if it fails, (N*−1,1) is the equilibrium. Symmetric argument if (A2) holds instead. ⇒ EXISTENCE is established constructively (a finite iterative/tâtonnement-style argument over splits of the fixed total N*).
- UNIQUENESS: Suppose (L,H) is an equilibrium: π_L(L−1,H) > π_H(L−1,H) [A4] and π_H(L,H−1) > π_L(L,H−1) [A5].
  - Rules out (L−1,H+1) as an alternative equilibrium (would require π_H(L−1,H)>π_L(L−1,H), contradicting A4).
  - Rules out (L+1,H−1) symmetrically via A5.
  - Rules out (L−2,H+2): would require π_H(L−1,H+1) > π_L(L−2,H+1); combined with A4 and the MAINTAINED ASSUMPTION that "an additional same-type competitor reduces profits more than an additional different-type competitor" (⇒ π_L(L−1,H) < π_L(L−2,H+1)), this is contradicted. Symmetric argument for (L+2,H−2).
  - So uniqueness rests critically on the SAME two maintained assumptions used for the Stackelberg case: (i) monotonic decline in profits with more entrants of either type, and (ii) own-type decrement > cross-type decrement. This confirms: the "own-type effect > cross-type effect" assumption is not just an empirical regularity Mazzeo finds — it is a PRIMITIVE ASSUMPTION baked into the model needed to prove equilibrium uniqueness/existence in both game forms.

### Appendix B — Frequency Simulator (3-type estimation), key mechanics
- K random draws from trivariate normal (ε_L,ε_M,ε_H); for each draw k and market m, compute simulated equilibrium configuration given data + parameter guess; P_m(β,θ) = count of draws where simulated config matches observed config at market m; simulated likelihood L = Π_m [P_m(β,θ)/K].
- Consistent as K→∞ (simulated MLE, not simulated method-of-moments — SMM ruled out because "quantifying distance between predicted and observed market structures is not feasible with multiple product types," footnote 45).
- Optimization difficulty: indicator function ⇒ flat regions + discontinuous jumps in likelihood surface. SMOOTHED via replacing each hard indicator I[π_A(N_A)>π_B(N_B)] with Φ([π_A(N_A)−π_B(N_B)]/h), Φ = std normal CDF, h = smoothing bandwidth. Reported estimates used h=.1, K=100.

### Data sources / methodology notes not to lose
- Full reference list confirms Bresnahan & Reiss (1991a "Empirical Models of Discrete Games," 1991b "Entry and Competition in Concentrated Markets"), Berry (1992 airline entry), Sutton (1998 Technology and Market Structure) as the direct methodological ancestors — useful for citing when adapting.
- Mazzeo (1998) Stanford dissertation is the ur-source (this article = dissertation essay 1 revised).

