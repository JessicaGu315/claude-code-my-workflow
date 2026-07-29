# Theory Model v1 — Yelp Penetration and Restaurant Product Variety

**Status: FINALIZED 2026-07-27, REVISED 2026-07-28.** The 2026-07-27 version below predicted a **single-peaked** `V_ct` / **U-shaped** `HHI_ct` — rising (falling) at low penetration via a search-friction-reduction ("discovery") force, then falling (rising) at high penetration via an algorithmic-attention-burial force. **The rising/declining discovery-effect segment is not supported empirically and has been dropped.**

**What the empirical work found (2026-07-28, `explorations/did-main-spec/diagnostic_hhi_breakpoint_estimation.R`, `diagnostic_vct_functional_form_and_breakpoint.R`):** a non-parametric functional-form check (binned means + loess on `did2s` stage-1 residuals, treated observations only, both raw-penetration and log-dose space) found **no interior peak/trough anywhere in the data** for either outcome — the quadratic-in-dose headline spec's implied turning point (`yelp_penetration* ≈ 0.187`) does not correspond to an actual trough; the loess minimum sits at the data edge. A formal breakpoint estimate (Muggeo `segmented::segmented()`, Davies test p ≈ 3×10⁻²⁸⁴ for HHI_ct and p ≈ 5×10⁻³⁰⁷ for V_ct, both confirming a real structural break, not noise) instead finds a **single one-sided kink**: both outcomes are flat-or-mildly-trending for `yelp_penetration` below a critical local density (`≈ 1.1–1.2`), then move sharply in the burial-consistent direction above it — `HHI_ct` rises steeply (pre-break slope +0.12, post-break +2.9 to +3.3, i.e. ~24–28× steeper), `V_ct` falls steeply (pre-break slope −0.50, post-break −18 to −21, i.e. ~36× steeper). Independently corroborated by the within-cuisine burial-mechanism proxy test (`quality_reports/decisions/2026-07-28_burial-mechanism-within-cuisine-headline.md`, ADR-0002), which finds no cuisine-composition confound.

**Consequence for the model:** the search-friction-reduction ("discovery") force (§2 Force 1 below, original version) predicted a *declining*-HHI/*rising*-V_ct phase at low-to-moderate penetration. No such phase exists in the data — the pre-break slope for HHI_ct is small but *positive* (not negative), and for V_ct small but *negative* (not positive), across the *entire* observed pre-break range. This model is revised below to drop that predicted phase and reframe the composition margin around a **single mechanism (algorithmic/attention burial) operating past a critical density threshold**, not two countervailing forces trading off smoothly. This also removes the motivating mechanism for the original Proposition 2's *rising-phase* (mainstream→niche) prediction — see the revised §6.

Revision-tracking convention used throughout: passages carried over unchanged from the 2026-07-27 version are unmarked; revised passages are marked **[REVISED 2026-07-28]** with the empirical basis noted inline.

**Purpose:** generate falsifiable, sign-able comparative-statics predictions for the reduced-form Gardner (2022) 2SDiD empirics — **not** a structural model to be estimated. Every non-obvious modeling choice below is traced to Mazzeo (2002) or Seim (2006) (`mazzeo_2002_notes.md`, `seim_2006_notes.md`) or to the data probe (`data_probe_notes.md`).

---

## 0. Notation note

Mazzeo and Seim both use π for firm profit. To avoid colliding with **π_m ≡ Yelp penetration in market m** (matching the data's `yelp_penetration` column), profit/payoff is written **Π** throughout.

**Correction from the first draft (2026-07-27, per user correction):** π_m is **continuous and unbounded**, π_m ∈ [0, ∞) — confirmed in `data_probe_notes.md` Finding 4 to be the average number of *new* Yelp reviews per restaurant per month within the county (range 0–9.5 in the data, median 0, heavily right-skewed). It is **not** a [0,1] coverage/adoption probability. The first draft's "probability a consumer discovers a niche restaurant" framing is revised below (§2) to a review-intensity/content-richness channel instead, which is both truer to what the variable measures and matches Fang (2022)'s own empirical shock ("doubling review activity") directly — see §2.

---

## 1. Setup

**Market.** A market is a `COUNTY_GEOID_2020 × ym` cell (county × month) — confirmed as the *exact* granularity for `V_ct`/`HHI_ct`/`n_restaurants` in `data_probe_notes.md` (100% within-cell constancy, `V_ct` matching a direct cuisine-type count at r = 0.999), not the finer `market` field and not the coarser CBSA (an earlier draft of this model used CBSA-level granularity as an approximation before the user corrected it — county is the exact unit "ct" refers to). Index markets by *m*.

**Product types.** Restaurants choose a discrete cuisine type τ from a finite set: τ = 0 ("mainstream" — broadly familiar, chain-associated cuisine categories) or τ ∈ {1, …, K} ("niche" — differentiated, typically independent cuisine categories). K is the number of potential niche cuisine slots a market could support (empirically bounded: `V_ct` tops out at 25 in the data, so K is large but finite). This is a direct generalization of Mazzeo's 2-type (low/high) and 3-type (low/medium/high) setup to K+1 types, needed because the outcome of interest (`V_ct`) is itself a *count* of active types, not a binary quality choice.

**Firms.** A large pool of ex-ante identical potential entrants per type-class, as in Mazzeo §4/Seim §3. Within the niche class, all K potential slots are treated as symmetric in their structural parameters (defined below) — firms are indifferent about *which* empty niche slot to fill; what pins down the equilibrium allocation across slots is the crowding structure (Assumption A2), not any single slot's intrinsic superiority. This symmetry-among-niches assumption is what lets the model speak to variety *count* rather than requiring the ex-ante labeling of specific cuisine types, which is outside its scope.

**Timing (two-substage entry game, following Mazzeo §4's preferred specification).**
- *Substage 1 — entry:* firms simultaneously decide whether to enter (as mainstream or as some niche firm) and total counts are determined by a free-entry / zero-marginal-profit condition.
- *Substage 2 — type/slot allocation:* entered niche firms allocate across the K niche slots.

This is a **static, single-period model** (ASSUMED item — flagged for sign-off below), matching both source papers' cross-sectional framing and matching the model's job here: generating a comparative static in π_m, not an entry *dynamics* result.

---

## 2. Consumers and the Yelp channel: burial past a critical density [REVISED 2026-07-28]

**Empirical basis for this revision:** `explorations/did-main-spec/diagnostic_hhi_breakpoint_estimation.R`, `diagnostic_vct_functional_form_and_breakpoint.R` — see the revision note in the header above. No interior peak/trough exists in the data for either outcome; instead both show a single one-sided kink at `yelp_penetration ≈ 1.1–1.2`.

Per the user's selected mechanism (search/information-friction reduction, grounded in Anderson & Magruder 2012 and Jin & Leslie 2003 — see the lit review) and the corrected variable definition (§0): π_m is the **volume of new Yelp review content generated per restaurant, per month, in county m** — not a coverage/adoption rate.

**[REVISED — was "two countervailing forces" in the 2026-07-27 version.]** That version gave niche restaurants' discoverability a search-friction-reduction force dominating at low π_m (predicting *rising* niche discoverability / *falling* `HHI_ct` at low-to-moderate penetration) countervailed by an attention-congestion force dominating at high π_m. **The search-friction-reduction force's predicted phase — a declining `HHI_ct` / rising `V_ct` segment at low-to-moderate penetration — does not appear anywhere in the data** (§ header; pre-break slopes are small but *positive* for `HHI_ct` and *negative* for `V_ct`, the opposite of what a discovery-dominant phase would produce). The model is revised to a **single mechanism**: attention/algorithmic-curation congestion, operating past a critical local density, with no separately-identified discovery-dominant phase carried forward as a testable prediction.

**Search-cost reduction as background motivation, not a maintained prediction.** It remains plausible in principle that better information lowers a consumer's risk of trying an unfamiliar restaurant (the logic behind Anderson & Magruder 2012 and Jin & Leslie 2003's findings for ratings/quality-disclosure generally) — this is not being declared false. What's being dropped is the claim that this force produces a *detectable, separately-signed phase* in `V_ct`/`HHI_ct` at low-to-moderate `yelp_penetration` in this setting. If it operates at all here, it is not strong enough, or not distinguishable enough from other confounds, to leave a signature the data show.

**The mechanism (unchanged from 2026-07-27, now the model's only formalized force).** As county-wide review activity climbs past a critical density, a fixed amount of consumer attention (and a ranking algorithm that weights review count/recency/rating) has more content to sort through, and empirically such systems tend to **concentrate** attention on already-prominent, high-review-count listings rather than spreading it evenly — the mechanism Fleder & Hosanagar (2009, *Management Science* 55(5):697–712, "Blockbuster Culture's Next Rise or Fall: The Impact of Recommender Systems on Sales Diversity") formalize and simulate: recommender/ranking systems can *reduce* aggregate sales diversity over time by reinforcing the popularity of already-popular items, even though each individual consumer's own recommended set looks more varied. Applied here: once π_m crosses a critical density π†, the *marginal* (newer, thinner-review) niche restaurant's effective discoverability **falls**, even as aggregate review content keeps growing — it gets crowded out by more prominent competitors (mainstream *or* already-established niche "winners") who absorb a growing share of the attention/ranking real estate.

**Formalization [REVISED — threshold/kink, not single-peaked-quadratic].** Let β_n(π_m) be **flat or mildly-varying below a critical density π†, and strictly declining above it**:

> **β_n'(π_m) ≈ 0 (or a small, empirically undetermined sign) for π_m < π†, and β_n'(π_m) < 0, with |β_n'| substantially larger, for π_m > π†.**

(β_0 still does not depend on π_m — mainstream visibility is unaffected either way.) A convenient reduced-form functional form satisfying this is piecewise-linear: `β_n(π_m) = b₀ + b₁·π_m` for `π_m ≤ π†`, and `β_n(π_m) = b₀ + b₁·π† + b₂·(π_m − π†)` for `π_m > π†`, with `b₂ ≪ b₁ < 0` or `b₁ ≈ 0` and `b₂ ≪ 0` — matching the estimated pre-/post-break slopes (§ header). As with the 2026-07-27 version, nothing below depends on this specific functional form, only on the *threshold shape*: flat-or-mild, then a much steeper decline past π†.

**Direct empirical analogue.** Fang (2022) treats "doubling review activity" as her own shock and finds the predicted-direction revenue effect for high-quality independents — but her result does not by itself imply a *declining-HHI* discovery phase; it is consistent with review activity mattering primarily through the same channel this revision keeps (quality-sorting/demand effects), without requiring a separately-signed low-penetration variety effect. The burial/congestion mechanism past π† has no restaurant-specific empirical precedent cited here (Fleder & Hosanagar's evidence is from movie/media recommender systems) — **this remains the honest gap**, now independently corroborated for this setting by the within-cuisine burial-mechanism proxy test (`quality_reports/decisions/2026-07-28_burial-mechanism-within-cuisine-headline.md`, ADR-0002): new restaurants' within-cuisine review share falls significantly as penetration rises, worse the newer the restaurant, robust to thin-cell restriction.

**Discussion aside — supply-side crowding (secondary, not separately formalized; unchanged from 2026-07-27).** A complementary story for the same declining-past-π† portion: as π_m rises, more niche entrants may be drawn in (§4–§5), and more niche entrants competing for the same underlying demand pool lowers each one's expected revenue independent of any attention/ranking-algorithm effect — pure competitive crowding. This channel is **already partially present** in the model via θ_nc (cross-niche crowding, §3) and needs no separate formalization; it is noted here only to be transparent that the algorithmic-attention story is not the only economically plausible route to the same declining-past-threshold shape. The model does not attempt to separate the two — see decision 3 in the status header above (unaffected by this revision).

---

## 3. Firm payoffs

For a mainstream (τ=0) firm in market m, with N_0 mainstream competitors and N_n ≡ Σ_{τ≥1} N_τ total niche competitors:

> **Π_{0,m} = X_m β_0 + θ_00 N_0 + θ_0n N_n + ε_{0,m}**

For a niche firm occupying slot τ (τ ∈ {1,…,K}), with N_τ firms already in that same slot and N_{-τ} ≡ N_n − N_τ firms in *other* niche slots:

> **Π_{τ,m} = X_m β_n(π_m) + θ_nn N_τ + θ_n0 N_0 + θ_nc N_{-τ} + ε_{n,m}**

**Simplification from Mazzeo's leaner 3-type specification (§8.3), justified explicitly by his own finding #10:** Mazzeo's 3-type model found "near" vs. "far" cross-type distance barely mattered once ≥3 types exist (θ_CN ≈ θ_CF, both small and largely insignificant relative to same-type effects). This licenses using a **single** cross-niche parameter θ_nc rather than Seim's full distance-banded Γ matrix — Seim's finer metric buys nothing once same-type dominance is this strong, and the model needs to stay tractable enough to sign comparative statics by hand. (This is a genuine simplification relative to Seim's richer setup, made deliberately and flagged here, not by default.)

**Maintained assumptions (both required by Mazzeo §8.4 for equilibrium existence *and* uniqueness — treated here as primitives, exactly as Mazzeo treats them, not as derived results):**

- **A1 (monotone crowding):** θ_00, θ_0n, θ_nn, θ_n0, θ_nc < 0 — an additional entrant of any type strictly reduces every incumbent's payoff.
- **A2 (own-type crowding dominates cross-type crowding):** |θ_nn| > |θ_n0|, |θ_nc| and |θ_00| > |θ_0n|. This is the formal content of "a same-cuisine rival hurts more than a different-cuisine rival." Both Mazzeo (own-type ≈ 2× cross-type, 2-type model; an order of magnitude larger, 3-type model) and Seim (γ₀ < γ₁ < γ₂, competitive intensity strictly decreasing in product-space distance, and — per his Appendix — this exact ordering is what guarantees a unique equilibrium) independently require and confirm a version of this assumption. That two papers using different equilibrium concepts (complete-information Nash vs. incomplete-information BNE) both need essentially the same primitive is the strongest available justification for carrying it over here without re-deriving it.

---

## 4. Equilibrium: the "spread before doubling up" allocation

**Claim.** Under A1–A2, in the substage-2 allocation subgame (total niche entry N_n taken as given from substage 1), niche entrants fill *empty* slots before adding a second entrant to an already-occupied slot.

**Argument (adapting Mazzeo Appendix A's constructive logic to K symmetric slots).** Consider the marginal niche entrant's choice of slot, given some existing allocation with total niche entrants N_n already placed. Entering an *empty* slot: the new entrant faces 0 same-slot rivals and N_n "other-niche" rivals (all existing niche entrants are in other slots), so `Π = X_mβ_n(π_m) + θ_n0 N_0 + θ_nc·N_n`. Entering a slot that already has 1 entrant: the new entrant faces 1 same-slot rival and N_n−1 "other-niche" rivals (the existing occupant of the target slot is reclassified from "other" to "same"), so `Π = X_mβ_n(π_m) + θ_nn·1 + θ_n0 N_0 + θ_nc·(N_n−1)`. The difference is:

> Π(empty) − Π(occupied) = θ_nc·N_n − [θ_nn + θ_nc·(N_n−1)] = θ_nc − θ_nn = |θ_nn| − |θ_nc|

which is **strictly positive by A2** (|θ_nn| > |θ_nc|). So entering an empty slot strictly dominates entering an occupied one whenever an empty slot exists — the same conclusion Mazzeo's Appendix A reaches to rule out "unbalanced" splits like (L−2, H+2) in the 2-type case, here generalized to rule out any allocation that leaves a slot empty while doubling up elsewhere.

**Corollary (the count identity).** Let N_n* be the equilibrium total niche entrant count from substage 1. Then the number of *active* niche types (types with ≥1 entrant) is:

> **n* = min(N_n*, K)**

— entrants spread one-per-slot until every potential niche slot is filled (n* = K, the "ceiling"), and only additional entry beyond that point doubles up within slots without raising n* further.

**Substage-1 (aggregate entry) condition. [REVISED 2026-07-28 — threshold shape, was single-peaked.]** Following Mazzeo's free-entry threshold logic (§Comparative Statics #1: the *N*-th entrant enters iff marginal payoff ≥ 0, and the (N+1)-th does not), the equilibrium N_n* is (loosely) characterized by

> Π_n(N_n* ; π_m) ≥ 0 > Π_n(N_n*+1; π_m)

where Π_n(·) is the marginal niche entrant's payoff evaluated at the equilibrium allocation rule above (filling empty slots while any remain, i.e., θ_n0 N_0 only, until N_n reaches K; θ_nc-augmented payoffs for entry beyond K). Because **β_n(π_m)** enters Π_n(·) additively, the whole payoff-in-N_n curve shifts up and down exactly as β_n(π_m) does. Since β_n(π_m) is now **flat-or-mild below π† and strictly declining above it** (§2, revised), the threshold N_n*(π_m) that solves the free-entry condition inherits the same threshold shape (the same monotone-comparative-statics argument as Mazzeo's worked PLACEPOP example, §Comparative Statics #1, applied separately on each side of π†):

> **∂N_n*/∂π_m ≈ 0 (small, undetermined sign) for π_m < π†, and ∂N_n*/∂π_m < 0, substantially larger in magnitude, for π_m > π†** — equilibrium niche entry is flat-or-mildly-varying below the critical density and declines sharply above it, not single-peaked. Past π†, rising congestion (§2) pushes the marginal niche entrant's payoff below zero, and — under the model's static, comparative-statics-across-equilibria interpretation (comparing the predicted equilibrium at different π_m, as Mazzeo does across different X_m, not modeling an entry/exit *process* over time) — this is read as **fewer niche firms active in equilibrium once local penetration crosses π†**, i.e., niche firms that would be active below π† are not active (are "buried") above it.

---

## 5. Proposition 1 (Composition margin) — flat-or-mild, then declining past a threshold [REVISED 2026-07-28, was "hump-shaped"]

**Empirical basis:** header revision note above; `explorations/did-main-spec/diagnostic_hhi_breakpoint_estimation.R`, `diagnostic_vct_functional_form_and_breakpoint.R`.

Combining the count identity (`n* = min(N_n*, K)`) with the now-threshold-shaped `N_n*(π_m)` (§4, revised) gives a single dominant regime, with the ceiling mechanism retained only as a secondary modifier — not, as in the 2026-07-27 version, the source of a three-case rise/plateau/decline hump:

**Below π†:** `N_n*(π_m)` is flat or mildly-varying (§4). If pre-threshold entry never reaches the ceiling K, `n*(π_m) = N_n*(π_m)` is itself flat-or-mild below π†. If pre-threshold entry is high enough to saturate K, `V_ct*` instead sits flat at the ceiling below π† — a plateau, not a rise *to* a peak. Either sub-case predicts flat-or-mild behavior below π†; neither predicts a rising-then-falling hump, because `N_n*(π_m)` itself no longer rises then falls (§4, revised) — it is flat-or-mild throughout the pre-threshold range.

**Above π†:** declining `N_n*(π_m)` (§4) pushes `n*(π_m)` down (whether or not the ceiling bound below π†), so:

> **∂V_ct*/∂π_m ≈ 0 (small, empirically undetermined sign) for π_m < π†, and ∂V_ct*/∂π_m < 0, substantially larger in magnitude, for π_m > π†.**

`V_ct* ≡ 1{N_0*>0} + n*` still maps directly onto `V_ct` (confirmed in `data_probe_notes.md` to be literally a count of distinct active `cuisine_final` types).

**Corollary (HHI) — mirrors the decline as a rise, not a U-shape.** By the same "more active types → lower Herfindahl" logic as the 2026-07-27 version (directional, not a tight combinatorial proof — same caveat as before), `HHI_ct*(π_m)` traces the mirror image of `V_ct*`: flat-or-mild below π†, **rising sharply above it** as declining active variety re-concentrates the type distribution:

> **∂HHI_ct*/∂π_m ≈ 0 (small, empirically undetermined sign) for π_m < π†, and > 0, substantially larger in magnitude, for π_m > π†** — a **one-sided threshold rise**, not a U-shape.

**One merged prediction (final decision 3, unaffected by this revision — still not separately identified).** Whether the decline past π† comes from ceiling saturation, attention/algorithmic congestion (§2, primary mechanism per decision 4), or some blend of both, the model does **not** attempt to attribute it to one source or the other. The single testable claim, revised:

> `V_ct*(π_m)` is **flat-or-mildly-varying below a critical density π†, then declines**, and `HHI_ct*(π_m)` is **flat-or-mildly-varying below π†, then rises**, in `yelp_penetration` — tested as one reduced-form threshold shape (a piecewise-linear/breakpoint specification, not a quadratic-in-dose), not as competing mechanisms to distinguish, and **no longer as a hump/U-shape with an interior turning point** (mapping table row P1, revised below).

---

## 6. Proposition 2 (Repositioning margin) — reversal/exit retained, rising-phase switching dropped [REVISED 2026-07-28]

**Empirical basis:** §2's revision (no rising/discovery-dominant phase supported) removes this proposition's original motivating mechanism for mainstream→niche switching at low-to-moderate penetration — see below. Note also that P2/P2' have not yet been empirically tested at all (`within-uid_clean cuisine_final` never changes in this data — `explorations/did-main-spec/README.md` finding 5's era, and the theory-model README's own status note); this revision is about keeping the *prediction* internally consistent with §2/§5, independent of the separate, still-open question of how to test it.

An **incumbent** mainstream firm (already active, sunk entry cost paid) can switch to an empty niche slot at a one-time switching cost S ≥ 0 (heterogeneous across incumbents, drawn from some distribution — the source of a smooth repositioning *probability* rather than an all-or-nothing prediction). It switches iff:

> Π_n(empty slot; π_m) − S > Π_0

**[REVISED — the 2026-07-27 version's rising-phase prediction is dropped.]** That version had `Π_n(empty slot; π_m)` moving with a single-peaked `β_n(π_m)`, giving a signed prediction that switching probability *rises* with π_m below π\*. Since `β_n(π_m)` is now flat-or-mildly-varying (empirically undetermined sign) below π† (§2, revised), the switching net-benefit below π† is **not signed by this model**:

> **∂ Pr(switch mainstream→niche | incumbent) / ∂π_m is not predicted to have a consistent sign for π_m < π†** — this model no longer generates a low-penetration mainstream→niche switching prediction. If such switching is observed empirically, it needs an explanation this model does not supply (e.g., a mechanism outside the algorithmic-attention channel, or noise).

**Retained — decline/exit for niche incumbents above π† (was "reversal," now the model's only signed repositioning prediction).** For any firm at a niche slot — whether it entered there originally or repositioned into it, the model does not distinguish — its payoff `Π_n(π_m)` follows `β_n(π_m)`: flat-or-mild below π†, then declining above it (§2, §4). Once π_m crosses π†, and `Π_n(π_m)` falls below `Π_0` net of a *return* switching cost S' (plausibly smaller than the original S, or possibly larger if there's asymmetric switching friction — not modeled), the firm's optimal choice flips:

> **∂ Pr(switch niche→mainstream, or exit | niche incumbent) / ∂π_m > 0 for π_m > π†** (rising with π_m once local penetration crosses the critical density) — **∂ Pr(·)/∂π_m ≈ 0 (undetermined) for π_m < π†.**

This is the individual-firm-level content of "burial": once county-month review intensity crosses π†, niche restaurants find themselves crowded out — either exiting or reverting to a mainstream category — regardless of when or why they became niche in the first place. Unlike the 2026-07-27 version, this is not framed as a reversal *from* an earlier rising phase (there was none) — it is simply the direct, single-mechanism consequence of §2/§5's threshold shape applied at the individual-firm level.

This maps onto the data as within-`uid_clean` changes in `cuisine_final`: niche→mainstream/exit above π† — separable from the entry/exit-driven composition margin in Proposition 1 via `entry_month`/`exit_month` (composition) vs. same-`uid_clean` `cuisine_final` change over time (repositioning), as anticipated in the requirements spec. The mainstream→niche direction is no longer part of this model's testable prediction set (see above).

*(Note: repositioning **into** an already-occupied niche slot, or between two niche slots, remains out of scope for the same reason as the 2026-07-27 version — it saves nothing on same-type crowding relative to staying mainstream/at the current slot unless the destination is empty. This scope-narrowing is unaffected by this revision.)*

---

## 7. Proposition 3 (Heterogeneity)

### 3a — Information-scarcity heterogeneity [REVISED 2026-07-28 — re-targeted to the post-threshold effect, was pre-threshold]

**Empirical basis for the revision:** §2's discovery/search-friction force (the mechanism this heterogeneity prediction was originally attached to) is dropped; retargeting the same literature-grounded heterogeneity logic to the retained burial mechanism is this section's own extrapolation, flagged honestly below, not a result carried over unchanged.

Let z_m denote a market's baseline non-Yelp information availability (e.g., an indicator for tourist/traveler traffic, proxied in the data by `near_highway_unadj`/`hwy_rest`, or by `downtown`, or by a low pre-period level of `yelp_penetration` itself). Anderson & Magruder (2012) and Fang (2022) find empirically that reviews matter *more* for demand where alternative information is scarcer ("larger where alternate information is scarcer" / "twice as large near highway exits... vs. nonhighway areas"). **[REVISED]** The 2026-07-27 version applied this to amplify the (now-dropped) low-penetration discovery force. Applied instead to the retained post-threshold burial mechanism — if reviews are a market's primary information channel where z_m is low, attention-concentration dynamics on that channel plausibly have a *larger* effect on which restaurants get buried once π_m crosses π† — the extension gives:

> ∂³β_n / ∂π_m∂z_m (for π_m > π†) — burial's marginal bite is stronger where z_m is low, i.e. a **steeper post-threshold decline** in low-information markets.

> **|∂V_ct*/∂π_m| and |∂HHI_ct*/∂π_m|, both evaluated for π_m > π†, are larger in low-z_m (information-scarce) markets** — the post-threshold effects, not a low-penetration effect (there is none — §2, §5).

**Honest flag:** this is a *weaker* claim than the 2026-07-27 version presented. Anderson & Magruder and Fang document information-scarcity heterogeneity for a *discovery/demand* mechanism; extending it to amplify a *burial/concentration* mechanism instead is this project's own extrapolation, not a result either paper establishes. Treat 3a as a plausible hypothesis worth testing, not literature-established the way Proposition 1's core mechanism (§9, burial — independently corroborated by ADR-0002) now is.

### 3b — Regime heterogeneity (model-derived, not literature-sourced — merged per final decision 3) [terminology aligned to §5's revision]

Above the critical density π†, Proposition 1's effect turns negative for `V_ct` (positive for `HHI_ct`) — the post-threshold segment of the revised prediction in §5 (no longer "the declining arm of a hump/U-shape" — there is no rising arm). The model does not decompose this into "ceiling saturation" vs. "congestion" as separately identified sub-mechanisms (final decision 3); both are consistent with, and jointly captured by, the single merged threshold shape. No separate heterogeneity split is proposed here beyond the piecewise/breakpoint-in-dose test now specified for Proposition 1 (mapping table row P1, revised).

---

## 8. Theory → Empirics Mapping Table

**[REVISED 2026-07-28 — table updated for the threshold/structural-break mechanism, §2/§5/§6/§7 above. The discretization question in §11 is now largely resolved by the empirical work: `explorations/did-main-spec/rebuild_treatment_threshold_persistence.R` implements a threshold+persistence absorbing-treatment construction (adapted from Bao, Fang & Osborne, SSRN 4804928) that is exactly the "route 1" discretization anticipated below, and the critical density π† in this table now has an empirical estimate: `yelp_penetration ≈ 1.1–1.2` (`diagnostic_hhi_breakpoint_estimation.R`).**

| # | Proposition | Outcome (LHS) | Sample / cut | Margin | Predicted sign of `∂Outcome/∂(yelp_penetration)` |
|---|---|---|---|---|---|
| **P1** | **Prop. 1 (merged, revised)** | `V_ct`, `HHI_ct` | **Piecewise-linear/breakpoint spec** (not quadratic-in-dose — the quadratic's implied interior turning point is not supported empirically, see header revision note), full county×month panel, breakpoint estimated at `π† ≈ 1.1–1.2` | Composition | **`V_ct`: ≈0 or small/undetermined sign below π†, significantly negative above π†**; **`HHI_ct`: ≈0 or small/undetermined sign below π†, significantly positive above π†**. One merged test — no attempt to attribute the post-threshold shape to a specific sub-mechanism (final decision 3). **No longer single-peaked/U-shaped.** |
| ~~P2~~ | ~~Prop. 2, low-dose region~~ | ~~Indicator: within-`uid_clean` `cuisine_final` change, mainstream→niche category, no intervening exit~~ | — | — | **DROPPED (2026-07-28).** No longer predicted — depended on the now-dropped rising/discovery phase (§6). If observed empirically, needs an explanation outside this model. |
| P2' | Prop. 2, decline/exit above π† (was "reversal") | Indicator: within-`uid_clean` `cuisine_final` change, niche→mainstream or exit, no intervening re-entry | Restricted to incumbents in a niche category; `π_m > π†` | Repositioning | **+** (higher reversion/exit probability once local `yelp_penetration` crosses π†) — **≈0/undetermined for `π_m < π†`** |
| P3a | Prop. 3a (revised, honest-extrapolation flag — §7) | `V_ct`, `HHI_ct` | Split: `near_highway_unadj`/`hwy_rest`, `downtown`, or low pre-period `yelp_penetration` | Composition (heterogeneity) | **Larger \|effect\| in information-scarce split, evaluated for `π_m > π†` (not a low-dose-region claim — there is no signed low-dose effect to have heterogeneity in)** |

Every row is stated as a **sign/direction** and a **sample cut/specification shape**, not a point estimate — appropriate for a model built to motivate a reduced-form design, not to be structurally estimated (per the requirements spec's MUST constraint).

---

## 9. Explicit assumptions carried over (traceable to source papers)

| Assumption here | Source | Where in source notes |
|---|---|---|
| A1 (monotone crowding) | Mazzeo (2002), footnote 12 | `mazzeo_2002_notes.md` §8.4 |
| A2 (own-type ≫ cross-type crowding) | Mazzeo (2002) footnote 12 *and* Seim (2006) Appendix uniqueness condition γ₀<γ₁ | `mazzeo_2002_notes.md` §8.4; `seim_2006_notes.md` Appendix section |
| Single cross-niche parameter (no distance metric) | Justified by Mazzeo's own finding that near/far cross-type barely differs once ≥3 types exist | `mazzeo_2002_notes.md` Comparative Statics #10 |
| Ex-ante symmetric firms within a type/slot | Mazzeo (2002) explicit assumption | `mazzeo_2002_notes.md` "Explicitly Stated Assumptions" #1 |
| Static, single-period/cross-section framework | Both papers; explicitly flagged by both as a tractability simplification vs. a dynamic alternative | `mazzeo_2002_notes.md` #7; `seim_2006_notes.md` assumptions list |
| Demand shifter enters payoff additively, reduced-form (not derived from a pricing/demand primitive) | Mazzeo (2002) §8.1 | `mazzeo_2002_notes.md` §8.1 |
| ~~Search/discovery mechanism, rising portion (β_n increasing in π_m for π_m<π\*)~~ **[DROPPED 2026-07-28]** | Not from either source paper — was this project's mechanism choice, grounded in Anderson & Magruder (2012) and Jin & Leslie (2003) from the lit review. **Not supported empirically** (header revision note) — no rising/declining phase found below π† for either outcome. Retained only as background motivation for why information could plausibly matter (§2), not as part of the maintained testable prediction. | `quality_reports/lit_review_yelp_penetration_product_variety.md`; empirical basis for dropping: `explorations/did-main-spec/diagnostic_hhi_breakpoint_estimation.R`, `diagnostic_vct_functional_form_and_breakpoint.R` |
| Congestion/burial mechanism, now the model's **sole** formalized force (β_n flat-or-mild for π_m<π†, declining for π_m>π†) [REVISED 2026-07-28 — was one of two forces] | Not from either source paper, and not from a restaurant-platform-specific study — grounded in Fleder & Hosanagar (2009), *Management Science* 55(5):697–712, on recommender/ranking systems concentrating rather than diversifying attention/sales diversity over time | **CONFIRMED via `claim-verifier` (forked, fresh-context), 2026-07-27** — bibliographic details and core finding both verified against the publisher DOI page (INFORMS) and two independent RePEc records. **Independently corroborated for this restaurant-platform setting, 2026-07-28** — the within-cuisine burial-mechanism proxy test (`quality_reports/decisions/2026-07-28_burial-mechanism-within-cuisine-headline.md`, ADR-0002) finds new restaurants' within-cuisine review share falls significantly as penetration rises, worse the newer the restaurant, robust to thin-cell restriction. Caveat carried forward regardless: Fleder & Hosanagar's own evidence is from movie/media recommender systems, not restaurant review platforms — applying their mechanism here is still an analogy, though now a data-corroborated one, not just a literature-adjacent hypothesis (see §2's "honest gap" note). |

---

## 10. Limitations flagged during formalization (not hidden, not fixed here)

1. **Seim's demand-dilution caution (his finding #4) has no analogue here.** Seim finds that when market *area* and *population* grow together, a positive "more room to differentiate" effect is largely offset by a negative "thinner demand per unit space" effect, so the *net* effect of scope-for-differentiation on entry is close to zero in his application. This model does not include an analogous offsetting force for π_m — it treats X_m (demand) and π_m (Yelp penetration) as separately varying. **If, empirically, Yelp penetration is correlated with market growth in ways that also dilute demand per restaurant, Proposition 1's predicted sign could be attenuated for reasons outside this model.** Worth a robustness check (control for market size trends) at the empirical stage, not fixable by adding complexity here without better justification for a specific functional form.
2. **The switching-cost distribution in Proposition 2 is unmodeled** (assumed to exist, not characterized) — the prediction is a comparative static on a probability, not a point prediction, which is appropriate for a reduced-form-testable model but should be stated as such, not oversold as more precise than it is.
3. **K (the number of potential niche slots) is treated as exogenous and fixed**, when in reality the number of "plausible" cuisine categories a market could support might itself depend on population/demographic composition (immigration patterns, etc.) — a market-size-driven K would interact with the ceiling mechanism (§5, §3b) in ways not modeled here.
4. **Mainstream type's independence from π_m (β_0 not a function of π_m) is an assumption, not derived** — consistent with Luca (2016)'s empirical finding that chain-affiliated restaurants show no rating effect, but this is one paper's result being used to justify a modeling choice, not an independently-established mechanism.
5. **By design (final decision 3), the model does not attempt to separately identify ceiling saturation from congestion/burial as distinct sources of the high-dose decline.** Both are consistent with the single merged prediction (§5, §7 3b); the mapping table's one quadratic-in-dose test (P1) is deliberately silent on which force is responsible. This is a scope choice, not an oversight — a future extension could attempt the split (e.g., using pre-period `V_ct` proximity to a plausible ceiling as an additional interaction), but it is out of scope for this finalized version.
6. **[UPDATED 2026-07-28] The congestion/burial mechanism (§2) had no restaurant-platform-specific empirical precedent cited as of 2026-07-27** — Fleder & Hosanagar (2009) was verified and on-point for recommender systems generally (confirmed via `claim-verifier`, §9), but extending it to Yelp/restaurant search specifically was this theory section's own proposed analogy, not an established finding for this setting. **This gap is now partially closed**: the within-cuisine burial-mechanism proxy test (ADR-0002, §9) independently corroborates the mechanism in this restaurant-platform setting. It remains a *proxy* test (no click/ranking data exists to test attention allocation directly), so "closed" is an overstatement — but it is no longer purely a literature-adjacent hypothesis with zero setting-specific evidence.
7. **[NEW 2026-07-28] This revision was made *after* observing the empirical pattern, not before — disclose this, don't obscure it.** The 2026-07-27 version of this model predicted a single-peaked `V_ct` / U-shaped `HHI_ct`, motivated by two theoretically-motivated forces (search-friction reduction, then congestion). The 2026-07-28 functional-form robustness check found that prediction wrong in a specific way (no interior turning point; a one-sided threshold instead) and this document was then revised to match. That is a **post-hoc theory revision informed by the data it will also be tested on** — a real research-integrity risk (data-mining / theory-chasing-results), not a cosmetic concern. Two things limit, but do not eliminate, the risk: (a) the revision drops a prediction and narrows the model's claims (no more rising-phase discovery effect, no more mainstream→niche low-dose repositioning prediction) rather than adding flexibility to fit a pattern — a revision that makes the model harder to satisfy, not easier, is a weaker form of overfitting than one that adds free parameters; (b) the retained mechanism (burial) was already the model's *primary*, pre-specified mechanism as of the 2026-07-27 finalization (decision 4, header) — this revision removes the secondary, less-well-grounded force, it does not introduce a new mechanism invented to match the data. Neither point makes this a genuine out-of-sample or pre-registered test of the threshold shape. **The manuscript must disclose this revision history explicitly** (e.g., in a footnote or methods note: "an earlier version of this model predicted X; a non-parametric check of the composition-margin outcome found Y instead, and the model was revised accordingly — see `theory_model_v1.md`'s revision history for the full record") rather than presenting the threshold prediction as if it were derived and then confirmed in that order. If a future extension of this project has access to a genuinely held-out sample (a different time window, a different state, a different platform), testing the threshold prediction there — not just re-confirming it on the same 1995–2019 Texas panel — would be the strongest available check on this concern.

---

## 11. Continuous dose vs. the repo's binary-treatment DiD default — RESOLVED (user: "no need change estimator")

`.claude/rules/did-conventions.md` (this repo's DiD conventions, extended for this project to cover Gardner 2022 2SDiD) is written around a **binary, absorbing** treatment: `gname` = the first period a unit is treated, `treatment` = a 0/1 indicator in `did2s::did2s()`. `yelp_penetration` is a **continuous, unbounded, non-monotone-over-time** county-month dose (confirmed in `data_probe_notes.md` Finding 4) — it does not arrive pre-packaged as a single "first period treated" event.

This model's comparative statics are all stated as continuous partial derivatives (`∂V_ct*/∂π_m`, etc.), which is the right object for a *dose-response* relationship but is not automatically the same object a binary-treatment 2SDiD estimator recovers. Three routes exist to reconcile them, **not resolved here** (this is an empirical-design decision, out of scope for the theory-formalization task):

1. **Discretize:** define treatment as the first county-month `yelp_penetration` crosses some threshold, converting the continuous dose into a staggered binary event Gardner 2SDiD can consume directly.
2. ~~Continuous-dose estimator (`contdid::cont_did`) instead of `did2s`~~ — **ruled out by the user ("no need change estimator")**. The empirical design stays on `did2s`/Gardner 2SDiD as already established in `did-conventions.md`; whatever dose-to-binary construction is used, it feeds that estimator, not a swap to the CS-family continuous-treatment tool.
3. **Bin into dose tiers:** a small number of discrete "dose bands," each its own staggered binary treatment — a middle ground that partially preserves dose information while staying inside the `did2s`/`did` toolchain.

**[RESOLVED 2026-07-28 — this concern is now moot under the revised model, and the empirical work already implements the right construction.]** The 2026-07-27 version worried that a naive single threshold would pool a rising-phase and a falling-phase together under one treatment definition, mixing two propositions with opposite signs into one ATT, and recommended a dose-*level*-aware, two-threshold discretization (route 1/3 extension) to keep them separate. **Since the revised model (§2, §5) has only one mechanism and one critical density π†, not two phases, this concern does not apply** — a single threshold is theoretically the *correct* construction now, not a simplification that risks conflating opposite-signed regions. `explorations/did-main-spec/rebuild_treatment_threshold_persistence.R` already implements exactly this: a single global threshold (median of within-county mean penetration, 0.1814) plus a persistence rule (adapted from Bao, Fang & Osborne, SSRN 4804928) to filter transient noise spikes out of the treatment-start definition — route 1, single-threshold, as anticipated below, and it turns out to be the theoretically appropriate choice under the revised model, not merely a pragmatic empirical necessity. Note the threshold used for *treatment timing* (0.1814, the median penetration level at which sustained platform presence begins) is a different quantity from the critical density π† where the *burial effect* kicks in (`≈1.1–1.2`, estimated in `diagnostic_hhi_breakpoint_estimation.R`) — the former is about when a county is "on the platform" at all, the latter is about the dose level within treated observations where attention-concentration dynamics dominate. Both matter for the empirical design; they should not be conflated with each other in the manuscript.

---

## Final decisions (record, 2026-07-27) — model closed as of that date

1. **Static timing** — confirmed.
2. **Mazzeo's complete-information two-substage equilibrium concept** (not Seim's BNE) — confirmed.
3. **Ceiling and congestion merged into one reduced-form prediction** (`V_ct` single-peaked, `HHI_ct` U-shaped in `yelp_penetration`) — not tested as separately identified mechanisms. Applied throughout §5, §7, §8, §10. **Superseded 2026-07-28 — see below; the "merged, not separately identified" principle survives the revision, the single-peaked/U-shaped functional form does not.**
4. **Primary mechanism: algorithmic/attention burial** (Fleder & Hosanagar 2009) — a fixed attention pool increasingly captured by already-prominent listings as county review volume grows. Supply-side crowding is secondary, noted as a discussion aside in §2, not separately formalized. **Unaffected by the 2026-07-28 revision — this remains the model's mechanism, now its sole one.**

Remaining open item as of 2026-07-27, deferred to the empirical-strategy stage: the specific discretization rule in §11. **Resolved 2026-07-28** — see below.

---

## Revision record (2026-07-28) — model re-closed

**Trigger:** `explorations/did-main-spec/diagnostic_hhi_breakpoint_estimation.R` and `diagnostic_vct_functional_form_and_breakpoint.R` found no interior turning point for either `V_ct` or `HHI_ct` — the 2026-07-27 model's single-peaked/U-shaped prediction is not supported. Both outcomes instead show a one-sided threshold/kink at `yelp_penetration ≈ 1.1–1.2` (Davies test p<10⁻²⁸⁰ for both), confirmed robust to raw-vs-log-dose space and to trimming the sparse high-penetration tail.

**Revised, section by section:**
- **§2** — dropped the search-friction-reduction ("discovery") force as a maintained testable mechanism; retained congestion/burial as the model's sole formalized force; β_n(π_m) changed from single-peaked-quadratic to flat-or-mild-then-declining (threshold/piecewise-linear).
- **§4** — equilibrium niche entry `N_n*(π_m)` changed from single-peaked to flat-or-mild-then-declining, inheriting §2's revised shape.
- **§5 (Proposition 1)** — `V_ct*` changed from single-peaked (hump) to flat-or-mild-then-declining; `HHI_ct*` changed from U-shaped to flat-or-mild-then-rising. No more interior turning point in either direction.
- **§6 (Proposition 2)** — the rising-phase mainstream→niche switching prediction **dropped** (had no motivating mechanism once §2's discovery force was dropped); the niche→mainstream/exit prediction **retained**, reframed as a direct consequence of crossing π† rather than a "reversal" from an earlier rise.
- **§7 (Proposition 3a)** — retargeted from amplifying a (dropped) low-penetration discovery effect to amplifying the post-threshold burial effect, flagged explicitly as this project's own extrapolation of the cited literature's heterogeneity logic, not a result those papers establish.
- **§8 (mapping table)** — P1 restated as a piecewise-linear/breakpoint spec (not quadratic-in-dose); P2 marked dropped; P2' and P3a re-scoped to `π_m > π†`.
- **§9, §10** — assumptions table and limitations updated; **new limitation #7** explicitly discloses that this revision was made after observing the empirical pattern, not before, and states what would constitute a stronger out-of-sample check.
- **§11** — the two-threshold discretization concern is resolved as moot (the revised model has one mechanism, one threshold); the empirical work's actual single-threshold-plus-persistence construction is now recognized as theoretically appropriate, not just pragmatic.

**Not revised:** decision 3's "merged, not separately identified" principle (ceiling vs. congestion) and decision 4 (burial as the mechanism) both survive unchanged — this is a revision to the predicted *shape*, not to the underlying mechanism or the modeling philosophy.

**Remaining open item:** none at the theory-model level. The empirical-design discretization question (§11) is now resolved by the completed empirical work. Any further revision (e.g., if V_ct's still-unresolved selection-into-treatment issue changes its result) should append a new dated revision record here, not silently edit the sections above.
