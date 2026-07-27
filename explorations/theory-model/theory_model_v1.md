# Theory Model v1 — Yelp Penetration and Restaurant Product Variety

**Status: FINALIZED** (2026-07-27). Final decisions, confirmed by user:
1. Static timing — confirmed.
2. Mazzeo equilibrium concept (not Seim's BNE) — confirmed.
3. Ceiling and congestion are **merged into one reduced-form prediction** (`V_ct` single-peaked, `HHI_ct` U-shaped in `yelp_penetration`) — not tested as separately identified mechanisms. The model does not attempt to attribute the decline to "ceiling" vs. "congestion" specifically.
4. Mechanism: **algorithmic/attention burial is the primary channel** — a fixed pool of consumer attention increasingly captured by already-prominent listings as county review volume grows (Fleder & Hosanagar 2009). Supply-side crowding (more niche entrants competing for the same demand pool) is secondary — noted as a discussion aside in §2, not separately formalized.

No further revisions planned. This section records the final state; §5/§7/§8 below reflect it.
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

## 2. Consumers and the Yelp channel: two countervailing forces

Per the user's selected mechanism (search/information-friction reduction, grounded in Anderson & Magruder 2012 and Jin & Leslie 2003 — see the lit review) and the corrected variable definition (§0): π_m is the **volume of new Yelp review content generated per restaurant, per month, in county m** — not a coverage/adoption rate. The first draft of this model gave niche restaurants' discoverability a single, monotonically increasing relationship to π_m. **The user flagged a missing force: at high enough π_m, some niche restaurants get *buried* rather than discovered.** This is incorporated as a second, countervailing channel.

**Force 1 — search-friction reduction (dominates at low π_m, unchanged from the first draft).** A mainstream restaurant is discovered regardless of local review activity (brand familiarity substitutes for platform search). A niche restaurant's discoverability rises with review volume: more content is more searchable/rankable, and more social proof lowers a consumer's risk of trying an unfamiliar option.

**Force 2 — attention/algorithmic-curation congestion (dominates at high π_m, new).** As county-wide review activity climbs, a fixed amount of consumer attention (and a ranking algorithm that weights review count/recency/rating) has more content to sort through, and empirically such systems tend to **concentrate** attention on already-prominent, high-review-count listings rather than spreading it evenly — the mechanism Fleder & Hosanagar (2009, *Management Science* 55(5):697–712, "Blockbuster Culture's Next Rise or Fall: The Impact of Recommender Systems on Sales Diversity") formalize and simulate: recommender/ranking systems can *reduce* aggregate sales diversity over time by reinforcing the popularity of already-popular items, even though each individual consumer's own recommended set looks more varied. Applied here: as π_m rises past some point, the *marginal* (newer, thinner-review) niche restaurant's effective discoverability **falls**, even as aggregate review content keeps growing — it gets crowded out by more prominent competitors (mainstream *or* already-established niche "winners") who absorb a growing share of the attention/ranking real estate.

**Formalization.** Let β_n(π_m) be **single-peaked** in π_m: there exists an interior π* > 0 such that

> **β_n'(π_m) > 0 for π_m < π\*, and β_n'(π_m) < 0 for π_m > π\*.**

(β_0 still does not depend on π_m — mainstream visibility is unaffected either way.) A convenient — not the only possible, and not separately estimated here — reduced-form functional form satisfying this is the quadratic `β_n(π_m) = b₁π_m − b₂π_m²` (b₁, b₂ > 0, peak at π\* = b₁/2b₂); nothing below depends on the specific functional form, only on the single-peaked *shape*, in the same reduced-form spirit as Mazzeo's own unrestricted β_T coefficients (§8.1).

This is still the model's single mechanism assumption, now with two named forces instead of one. It remains a modeling *primitive*, not derived from a deeper search/ranking model — same tractability tradeoff as the first draft, now honestly reflecting a shape the user identified and that has independent support in the recommender-systems literature.

**Direct empirical analogue.** The rising portion is the same construct Fang (2022) treats as her own shock ("doubling review activity"), which independently found the predicted-direction revenue effect for high-quality independents. The falling portion has no restaurant-specific empirical precedent cited here (Fleder & Hosanagar's evidence is from movie/media recommender systems, not restaurant review platforms) — **this is the honest gap**: Force 2's existence in *this* setting is a plausible, literature-adjacent hypothesis this theory section is proposing, not an established restaurant-platform finding. Worth flagging explicitly to a referee rather than implying it's as well-established as Force 1.

**Discussion aside — supply-side crowding (secondary, not separately formalized).** A complementary story for the same falling portion: as π_m rises, more niche entrants are drawn in (§4–§5), and more niche entrants competing for the same underlying demand pool lowers each one's expected revenue independent of any attention/ranking-algorithm effect — pure competitive crowding. This channel is **already partially present** in the model via θ_nc (cross-niche crowding, §3) and needs no separate formalization; it is noted here only to be transparent that the algorithmic-attention story (Force 2, primary per the user's direction) is not the only economically plausible route to the same single-peaked shape. The model does not attempt to separate the two — see decision 3 in the status header above.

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

**Substage-1 (aggregate entry) condition.** Following Mazzeo's free-entry threshold logic (§Comparative Statics #1: the *N*-th entrant enters iff marginal payoff ≥ 0, and the (N+1)-th does not), the equilibrium N_n* is (loosely) characterized by

> Π_n(N_n* ; π_m) ≥ 0 > Π_n(N_n*+1; π_m)

where Π_n(·) is the marginal niche entrant's payoff evaluated at the equilibrium allocation rule above (filling empty slots while any remain, i.e., θ_n0 N_0 only, until N_n reaches K; θ_nc-augmented payoffs for entry beyond K). Because **β_n(π_m)** enters Π_n(·) additively, the whole payoff-in-N_n curve shifts up and down exactly as β_n(π_m) does. Since β_n(π_m) is now **single-peaked** rather than monotonic (§2), the threshold N_n*(π_m) that solves the free-entry condition inherits the same shape (the same threshold/monotone-comparative-statics argument as Mazzeo's worked PLACEPOP example, §Comparative Statics #1, applied separately on each side of π\*):

> **∂N_n*/∂π_m > 0 for π_m < π\*, and ∂N_n*/∂π_m < 0 for π_m > π\*** — equilibrium niche entry is single-peaked in π_m, peaking at π\*. Past π\*, rising congestion (Force 2, §2) pushes the marginal niche entrant's payoff below zero, and — under the model's static, comparative-statics-across-equilibria interpretation (comparing the predicted equilibrium at different π_m, as Mazzeo does across different X_m, not modeling an entry/exit *process* over time) — this is read as **fewer niche firms active in equilibrium at higher π_m**, i.e., some niche firms that would have been active at π\* are not active (are "buried") at π_m > π\*.

---

## 5. Proposition 1 (Composition margin) — now hump-shaped, not monotonic

Combining the count identity (`n* = min(N_n*, K)`) with the now-single-peaked `N_n*(π_m)` gives **three possible regimes**, depending on whether equilibrium niche entry ever reaches the ceiling K:

**Case A — the ceiling is never reached** (`N_n*(π_m) < K` for all π_m in the relevant range, i.e., even peak niche entry at π_m=π\* doesn't fill every potential cuisine slot). Then `n*(π_m) = N_n*(π_m)` throughout, and `V_ct*` directly inherits the single-peaked shape:

> **∂V_ct*/∂π_m > 0 for π_m < π\*, and ∂V_ct*/∂π_m < 0 for π_m > π\*.**

**Case B — the ceiling binds over a middle range** (`N_n*(π_m) ≥ K` for `π_m ∈ [π_a, π_b]`, with `0 < π_a ≤ π* ≤ π_b`). Then `V_ct*` **rises, plateaus at K, then declines**: increasing for `π_m < π_a`, flat at `K` for `π_m ∈ [π_a, π_b]`, decreasing for `π_m > π_b`. This nests the first draft's ceiling-only result (Case B with `π_b = ∞`, i.e., congestion never strong enough to push entry back below K) as a special case.

Either way, **the qualitative prediction is a hump (or a plateaued hump), not a monotone increase** — this supersedes the first draft's "weakly increasing, flattening at the ceiling" result. `V_ct* ≡ 1{N_0*>0} + n*` still maps directly onto `V_ct` (confirmed in `data_probe_notes.md` to be literally a count of distinct active `cuisine_final` types).

**Corollary (HHI) — directional, mirrors the hump as a dip.** By the same "spread more evenly → lower Herfindahl" logic as the first draft (directional, not a tight combinatorial proof — see the same caveat as before), `HHI_ct*(π_m)` should trace the **mirror image**: falling while `V_ct*` rises, flat where `V_ct*` plateaus at the ceiling, then **rising again** once congestion (π_m > π_b, or π_m > π\* in Case A) pulls niche entry — and hence active variety — back down and re-concentrates the type distribution:

> **∂HHI_ct*/∂π_m < 0 for π_m < π_a; = 0 for π_m ∈ [π_a,π_b] (Case B only); > 0 for π_m beyond the relevant threshold** — a **U-shape** (or plateaued U) mirroring V_ct*'s hump.

**One merged prediction (final decision 3 — not separately identified).** Whether the decline on the right tail comes from ceiling saturation, attention/algorithmic congestion (§2, primary mechanism per decision 4), or some blend of both, the model does **not** attempt to attribute it to one source or the other. The single testable claim is:

> `V_ct*(π_m)` is **single-peaked** (rises, then falls) and `HHI_ct*(π_m)` is **U-shaped** (falls, then rises) in `yelp_penetration` — tested as one reduced-form shape, not as competing mechanisms to distinguish (mapping table row P1).

---

## 6. Proposition 2 (Repositioning margin) — now including reversal

An **incumbent** mainstream firm (already active, sunk entry cost paid) can switch to an empty niche slot at a one-time switching cost S ≥ 0 (heterogeneous across incumbents, drawn from some distribution — the source of a smooth repositioning *probability* rather than an all-or-nothing prediction). It switches iff:

> Π_n(empty slot; π_m) − S > Π_0

Since `Π_n(empty slot; π_m)` moves with `β_n(π_m)` — now **single-peaked** rather than monotonic (§2) — the switching net-benefit `Π_n(empty slot; π_m) − Π_0` is single-peaked in π_m too, so:

> **∂ Pr(switch | incumbent) / ∂π_m > 0 for π_m < π\*, and < 0 for π_m > π\***, for incumbents originally at τ=0, so long as an empty niche slot exists into which to switch.

**New (per this revision) — reversal for already-niche incumbents.** The same logic applies in reverse to a firm that *already* repositioned (or entered) as niche during the rising phase: if π_m keeps rising past π\*, that firm's niche payoff `Π_n(π_m)` eventually falls, and once it falls below `Π_0` net of a *return* switching cost S' (plausibly smaller than the original S, or possibly larger if there's asymmetric switching friction — not modeled), the firm's optimal choice flips back:

> **∂ Pr(switch niche→mainstream, or exit | already-niche incumbent) / ∂π_m > 0 for π_m > π\*** (rising with π_m once past the peak).

This is the individual-firm-level content of "burial": at high enough county-month review intensity, some niche restaurants that entered or repositioned when penetration was moderate find themselves crowded out — either exiting or reverting to a mainstream category — as penetration continues to climb.

This maps onto the data as within-`uid_clean` changes in `cuisine_final`: mainstream→niche (rising phase) and niche→mainstream/exit (post-peak, high-π_m phase) — both separable from the entry/exit-driven composition margin in Proposition 1 via `entry_month`/`exit_month` (composition) vs. same-`uid_clean` `cuisine_final` change over time (repositioning), as anticipated in the requirements spec.

*(Note: repositioning **into** an already-occupied niche slot, or between two niche slots, is a strictly weaker case in the rising phase — it saves nothing on same-type crowding relative to staying mainstream unless the destination slot is empty — so the model's sharpest, most defensible repositioning prediction is specifically mainstream⇄empty-niche-slot switching, not niche→niche churn. This scope-narrowing is retained from the first draft and applies symmetrically to the new reversal prediction.)*

---

## 7. Proposition 3 (Heterogeneity)

### 3a — Information-scarcity heterogeneity (literature-grounded: Anderson & Magruder 2012; Fang 2022)

Let z_m denote a market's baseline non-Yelp information availability (e.g., an indicator for tourist/traveler traffic, proxied in the data by `near_highway_unadj`/`hwy_rest`, or by `downtown`, or by a low pre-period level of `yelp_penetration` itself). Extend §2's mechanism with a standard diminishing-marginal-value-of-information assumption:

> ∂²β_n / ∂π_m ∂z_m < 0

(an additional unit of Yelp penetration raises niche discoverability *less* where consumers already have good alternative information — the same logic Anderson & Magruder (2012) and Fang (2022) find empirically for ratings' effect on demand: larger where "alternate information is scarcer" / "twice as large near highway exits... vs. nonhighway areas"). This directly implies:

> **∂²V_ct*/∂π_m∂z_m < 0 and ∂²HHI_ct*/∂π_m∂z_m > 0** — the Proposition 1 effects are stronger in low-z_m (information-scarce) markets.

### 3b — Regime heterogeneity (model-derived, not literature-sourced — merged per final decision 3)

At high `yelp_penetration`, Proposition 1's effect turns negative for `V_ct` (positive for `HHI_ct`) — the declining arm of the single-peaked/U-shaped prediction in §5. The model does not decompose this into "ceiling saturation" vs. "congestion" as separately identified sub-mechanisms (final decision 3); both are consistent with, and jointly captured by, the single merged shape. No separate heterogeneity split is proposed here beyond the quadratic-in-dose test already specified for Proposition 1 (mapping table row P1).

---

## 8. Theory → Empirics Mapping Table

**Partially resolved construction question (see §11): every row below states a comparative-static *sign* in continuous π_m (`∂Outcome/∂π_m`), matching what the model actually derives. The estimator is settled — `did2s`/Gardner 2SDiD, per the user's "no need change estimator" — but the discretization of the continuous `yelp_penetration` dose into that estimator's required binary/staggered treatment format is still open (§11, routes 1 vs. 3). The table states the theory's prediction; the exact empirical specification per row is provisional pending that discretization choice.**

| # | Proposition | Outcome (LHS) | Sample / cut | Margin | Predicted sign of `∂Outcome/∂(yelp_penetration)` |
|---|---|---|---|---|---|
| **P1** | **Prop. 1 (merged, final)** | `V_ct`, `HHI_ct` | **Quadratic-in-dose spec: include both `yelp_penetration` and `yelp_penetration²`** (or a piecewise/spline spec with a data-driven knot), full county×month panel | Composition | **`V_ct`: positive on the linear term, negative on the squared term (single-peaked)**; **`HHI_ct`: negative on the linear term, positive on the squared term (U-shaped)**. One merged test — no attempt to attribute the shape to a specific sub-mechanism (final decision 3). |
| P2 | Prop. 2, low-dose region | Indicator: within-`uid_clean` `cuisine_final` change, mainstream→niche category, no intervening exit | Restricted to incumbent spells; low-dose region | Repositioning | **+** (higher switching probability) |
| P2' | Prop. 2, reversal | Indicator: within-`uid_clean` `cuisine_final` change, niche→mainstream or exit, no intervening re-entry | Restricted to incumbents already in a niche category; high-dose region | Repositioning (reversal) | **+** (higher reversion/exit probability as `yelp_penetration` rises further) |
| P3a | Prop. 3a | `V_ct`, `HHI_ct` | Split: `near_highway_unadj`/`hwy_rest`, `downtown`, or low pre-period `yelp_penetration` | Composition (heterogeneity) | **Larger \|effect\| in information-scarce split, in the low-dose region** |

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
| Search/discovery mechanism, rising portion (β_n increasing in π_m for π_m<π\*) | Not from either source paper — this project's mechanism choice, grounded instead in Anderson & Magruder (2012) and Jin & Leslie (2003) from the lit review | `quality_reports/lit_review_yelp_penetration_product_variety.md` |
| Congestion/burial mechanism, falling portion (β_n decreasing in π_m for π_m>π\*) | Not from either source paper, and not from a restaurant-platform-specific study — grounded in Fleder & Hosanagar (2009), *Management Science* 55(5):697–712, on recommender/ranking systems concentrating rather than diversifying attention/sales diversity over time | **CONFIRMED via `claim-verifier` (forked, fresh-context), 2026-07-27** — bibliographic details and core finding both verified against the publisher DOI page (INFORMS) and two independent RePEc records. Caveat carried forward regardless: the paper's evidence is from movie/media recommender systems, not restaurant review platforms — applying it here is an analogy, not a restaurant-specific finding (see §2's "honest gap" note). |

---

## 10. Limitations flagged during formalization (not hidden, not fixed here)

1. **Seim's demand-dilution caution (his finding #4) has no analogue here.** Seim finds that when market *area* and *population* grow together, a positive "more room to differentiate" effect is largely offset by a negative "thinner demand per unit space" effect, so the *net* effect of scope-for-differentiation on entry is close to zero in his application. This model does not include an analogous offsetting force for π_m — it treats X_m (demand) and π_m (Yelp penetration) as separately varying. **If, empirically, Yelp penetration is correlated with market growth in ways that also dilute demand per restaurant, Proposition 1's predicted sign could be attenuated for reasons outside this model.** Worth a robustness check (control for market size trends) at the empirical stage, not fixable by adding complexity here without better justification for a specific functional form.
2. **The switching-cost distribution in Proposition 2 is unmodeled** (assumed to exist, not characterized) — the prediction is a comparative static on a probability, not a point prediction, which is appropriate for a reduced-form-testable model but should be stated as such, not oversold as more precise than it is.
3. **K (the number of potential niche slots) is treated as exogenous and fixed**, when in reality the number of "plausible" cuisine categories a market could support might itself depend on population/demographic composition (immigration patterns, etc.) — a market-size-driven K would interact with the ceiling mechanism (§5, §3b) in ways not modeled here.
4. **Mainstream type's independence from π_m (β_0 not a function of π_m) is an assumption, not derived** — consistent with Luca (2016)'s empirical finding that chain-affiliated restaurants show no rating effect, but this is one paper's result being used to justify a modeling choice, not an independently-established mechanism.
5. **By design (final decision 3), the model does not attempt to separately identify ceiling saturation from congestion/burial as distinct sources of the high-dose decline.** Both are consistent with the single merged prediction (§5, §7 3b); the mapping table's one quadratic-in-dose test (P1) is deliberately silent on which force is responsible. This is a scope choice, not an oversight — a future extension could attempt the split (e.g., using pre-period `V_ct` proximity to a plausible ceiling as an additional interaction), but it is out of scope for this finalized version.
6. **The congestion/burial mechanism (§2 Force 2) has no restaurant-platform-specific empirical precedent cited** — Fleder & Hosanagar (2009) is verified and on-point for recommender systems generally (confirmed via `claim-verifier`, §9), but extending it to Yelp/restaurant search specifically is this theory section's own proposed analogy, not an established finding for this setting. State it as a hypothesis the model formalizes, not a result being imported.

---

## 11. Continuous dose vs. the repo's binary-treatment DiD default — RESOLVED (user: "no need change estimator")

`.claude/rules/did-conventions.md` (this repo's DiD conventions, extended for this project to cover Gardner 2022 2SDiD) is written around a **binary, absorbing** treatment: `gname` = the first period a unit is treated, `treatment` = a 0/1 indicator in `did2s::did2s()`. `yelp_penetration` is a **continuous, unbounded, non-monotone-over-time** county-month dose (confirmed in `data_probe_notes.md` Finding 4) — it does not arrive pre-packaged as a single "first period treated" event.

This model's comparative statics are all stated as continuous partial derivatives (`∂V_ct*/∂π_m`, etc.), which is the right object for a *dose-response* relationship but is not automatically the same object a binary-treatment 2SDiD estimator recovers. Three routes exist to reconcile them, **not resolved here** (this is an empirical-design decision, out of scope for the theory-formalization task):

1. **Discretize:** define treatment as the first county-month `yelp_penetration` crosses some threshold, converting the continuous dose into a staggered binary event Gardner 2SDiD can consume directly.
2. ~~Continuous-dose estimator (`contdid::cont_did`) instead of `did2s`~~ — **ruled out by the user ("no need change estimator")**. The empirical design stays on `did2s`/Gardner 2SDiD as already established in `did-conventions.md`; whatever dose-to-binary construction is used, it feeds that estimator, not a swap to the CS-family continuous-treatment tool.
3. **Bin into dose tiers:** a small number of discrete "dose bands," each its own staggered binary treatment — a middle ground that partially preserves dose information while staying inside the `did2s`/`did` toolchain.

**Consequence of this revision's hump-shaped mechanism (§2, §5) for whichever of routes 1/3 is eventually chosen:** the discretization should be aware that "more penetration" is not uniformly "more treatment" in the direction Proposition 1 predicts — a naive single threshold (e.g., "first period penetration > 0") would pool the rising-phase and falling-phase county-months together under one `gname`/treatment definition, mixing two propositions with opposite predicted signs into one ATT. If routes 1 or 3 are pursued, the discretization should be dose-*level*-aware (e.g., separate staggered events for "first crosses the low threshold" vs. "first crosses a high/congestion-range threshold"), not just timing-aware. This is a natural extension of routes 1/3, not a new route — flagged so it isn't lost when the empirical-design session happens.

---

## Final decisions (record, 2026-07-27) — model closed

1. **Static timing** — confirmed.
2. **Mazzeo's complete-information two-substage equilibrium concept** (not Seim's BNE) — confirmed.
3. **Ceiling and congestion merged into one reduced-form prediction** (`V_ct` single-peaked, `HHI_ct` U-shaped in `yelp_penetration`) — not tested as separately identified mechanisms. Applied throughout §5, §7, §8, §10.
4. **Primary mechanism: algorithmic/attention burial** (Fleder & Hosanagar 2009) — a fixed attention pool increasingly captured by already-prominent listings as county review volume grows. Supply-side crowding is secondary, noted as a discussion aside in §2, not separately formalized.

Remaining open item, deferred to the empirical-strategy stage (not a theory-model question): the specific discretization rule in §11 (which threshold(s)/dose tiers convert the continuous `yelp_penetration` dose into `did2s`'s required binary/staggered format). Everything else in this document is final.
