# Data probe: how V_ct / HHI_ct / n_restaurants / yelp_penetration are actually constructed

**Purpose:** resolve the BLOCKED item in `quality_reports/specs/2026-07-27_theory-model-formalization.md` — these variables arrive pre-built in `Data/regdata0626_variety.csv` with no construction code in this repo. Probed directly from the data (`scripts/probe_variety_vars.py`, `scripts/probe_variety_vars2.py`, `scripts/probe_variety_vars3.py`; raw output in `output/`).

**Correction (2026-07-27, second pass):** the first pass of this probe concluded the granularity was `CBSA2020 × ym`. The user corrected this directly: **`ct` in `V_ct`/`HHI_ct` means county × time**, not CBSA × time. Re-running the probe at `COUNTY_GEOID_2020 × ym` confirms the user's correction decisively (Finding 1 below, superseding the original CBSA finding). The user also corrected the economic content of `yelp_penetration`: it is **average new Yelp review counts per restaurant per month within a county**, and is **continuous, not a bounded [0,1] rate or a dummy** — confirmed empirically in Finding 4.

## Finding 1: The granularity is `COUNTY_GEOID_2020 × ym` (county × month) — exact, not approximate

Grouping by `COUNTY_GEOID_2020 × ym`: `n_restaurants`, `V_ct`, and `HHI_ct` are **constant within 100.00%** of cells (vs. 82% at CBSA-level, which was a coarser, imperfect approximation — a CBSA spans multiple counties, so CBSA-level "constancy" was really just several adjacent counties happening to report similar values, not the true construction unit). `V_ct_reported` exactly equals the number of distinct `cuisine_final` values present in the cell in **95.1%** of cells, correlating at **r = 0.999** — essentially a perfect match, confirming `market` in this project's data pipeline is genuinely `COUNTY_GEOID_2020 × ym`, not `market` (the finer field) and not `CBSA2020` (too coarse).

**Implication for the model:** the "market" in the theory model (the unit over which the entry-and-type game is played) is a **county-month cell**. This supersedes the CBSA-based framing in `theory_model_v1.md`'s first draft — corrected there.

## Finding 2: `V_ct` = count of distinct `cuisine_final` types present in the cell (unchanged, now at the right granularity)

Confirmed as before, now with a near-exact match (r = 0.999) rather than the earlier CBSA-level approximation (r = 0.970). `V_ct` is a literal variety **count** — maps directly onto "number of active product types τ" with no interpretive translation.

## Finding 3: `HHI_ct` = Herfindahl index over `cuisine_final` shares (unchanged, now at the right granularity)

`HHI_ct_reported` correlates with the directly-computed Herfindahl index at **r = 0.995** at county granularity (vs. 0.957 at CBSA) — a standard concentration index over cuisine-type composition, computed over restaurant counts by type.

## Finding 4: `yelp_penetration` = average new Yelp reviews per restaurant per month within the county — continuous, unbounded

Per the user's correction, tested directly: `implied_penetration ≡ (Σ yelp_num_review in the county-month cell) / n_restaurants_reported` correlates with the reported `yelp_penetration` column at **r = 0.997**, and individual sampled cells match closely (e.g., 0.9594 vs. 0.9752, 0.80 vs. 0.80 exactly) — confirms the construction.

**Distributional facts (from the full 1.6M-row column, not just cell-level):**
- Range: **0 to 9.5** (not [0,1] — 30.2% of restaurant-months have `yelp_penetration > 1`).
- Heavily mass-at-zero: median = 0, 75th percentile ≈ 0.2–0.24 (most county-months have low-to-no new review activity; a right tail of high-activity county-months pulls the mean to ≈0.80).
- This is a **continuous intensity/rate measure** (reviews per restaurant per month), not a coverage probability and not a binary "on Yelp / not on Yelp" indicator.

**`yelp_penetration` vs. `yelp_penetration_mkt`:** highly correlated but not identical; `yelp_penetration` (no suffix) is the one that matches the `COUNTY_GEOID_2020 × ym` construction confirmed above — **use `yelp_penetration`, not `yelp_penetration_mkt`**, as the county-level treatment/dose variable going forward. `yelp_penetration_mkt` is presumably built at the finer `market` field and needs its own separate check if it's ever used.

## Finding 5: `n_restaurants` (unchanged from first pass)

Directionally confirmed (r = 0.893–1.000 depending on grouping) but not an exact match to a naive row count — construction rule still open, not blocking for theory work, worth resolving before `/data-analysis`.

## Bottom line for the theory model

| Model concept | Data variable | Status |
|---|---|---|
| Market (unit of the entry-and-type game) | `COUNTY_GEOID_2020 × ym` | **Confirmed exact** (corrected from an earlier CBSA-level approximation) |
| Number of active product types (variety) | `V_ct` | Confirmed: literal count of distinct `cuisine_final` (r = 0.999) |
| Concentration | `HHI_ct` | Confirmed: Herfindahl over cuisine-type shares (r = 0.995) |
| Total entrants | `n_restaurants` | Directionally confirmed; exact construction rule still open |
| Yelp penetration (the shock/dose) | `yelp_penetration` (not `_mkt`) | **Confirmed: continuous, unbounded [0, 9.5] average-new-reviews-per-restaurant-per-month intensity measure — NOT a [0,1] rate or a dummy** |

**Consequence for the theory model:** π_m must be modeled as a continuous, non-negative intensity/dose (matching Fang 2022's own empirical measure — she uses "doubling review activity" as her shock, the same construct) rather than a bounded discovery-probability. The model's mechanism (§2 of `theory_model_v1.md`) is revised accordingly. **Consequence for the empirical design (flagged, not resolved here):** `did-conventions.md`'s Gardner (2022) 2SDiD default is built for a binary absorbing treatment; a continuous county-month dose needs either a discretization rule (e.g., first period a county's `yelp_penetration` crosses some threshold, converting it into a staggered binary event) or a genuinely continuous-treatment estimator. This is a design decision for the empirical-strategy stage, not this theory-formalization task.
