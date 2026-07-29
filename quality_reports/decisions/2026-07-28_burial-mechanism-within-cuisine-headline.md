# ADR-0002: Within-cuisine burial-mechanism proxy test as the mechanism-section headline

**Status:** ACCEPTED
**Date:** 2026-07-28
**Context:** `/did-event-study` mechanism-testing pass, following ADR-0001 (HHI_ct headline confirmed under corrected treatment). Proxy tests for the algorithmic/attention-burial mechanism (Fleder & Hosanagar 2009) that motivates the theory model's single-peaked/U-shaped predictions — no click/ranking data exists in this dataset, so every result below is indirect proxy evidence, never a direct mechanism test.

## Problem

Does review attention concentrate on established, incumbent restaurants as Yelp penetration rises (burial), and — critically — does this happen *within* cuisine categories (the version that can mechanically explain HHI_ct, which measures concentration *across* cuisine types)? The first-pass tests contained construction errors that had to be found and fixed before the result could be trusted; this ADR documents that chain rather than presenting only the final numbers.

## Threats to validity identified and resolved (in place of "options considered" — this is a chain of corrections, not a choice among designs)

### 1. Wrong restaurant unit: `uid_clean` vs `uid_location`

**Found:** 2,782 of 19,193 `uid_location`s (14.5%) have multiple, always-sequential (never concurrent — 0 of 1,621,152 uid_location-month cells show overlapping occupancy) `uid_clean` values over time — ownership/registration turnover at the same physical Yelp listing. The physical listing (and its accumulated review history) persists across these turnovers; `uid_clean` resets identity at each one.
**Fix:** collapsed to `(uid_location, ym)` grain throughout; `uid_clean`-grain results (`diagnostic_burial_mechanism_proxies.R`) superseded, not cited.

### 2. Wrong tenure origin: `entry_month_uidlocation` field mismatch

**Found:** `entry_month_uidlocation` (and the identically-valued `entry_month`) do not measure true operational entry. Comparison to `respond_begin` (the actual tax-license start date) showed discrepancies up to 70 months; the field instead tracks `entry_time_overlap`, an administrative license-overlap event. 22,043 rows (1.36% of the panel) showed negative "tenure" under the naive construction — not a data error in the outcome, an error in how tenure was being measured.
**Fix:** `tenure_months` redefined as months since `uid_location`'s own first observed row in the panel — non-negative by construction, and a more faithful proxy for "how long has this listing been accumulating reviews/reputation" than either administrative field.

### 3. Cross-cuisine confound: no cuisine dimension in the original spec

**Found:** the corrected (uid_location, fixed tenure) spec measured review share within the *whole* county-month, so it couldn't separate "old beats new within a cuisine" (relevant to HHI_ct) from "restaurants in currently-popular cuisines pull ahead of restaurants in less-popular cuisines, regardless of tenure" (a composition confound, not the HHI_ct mechanism).
**Fix — tested both, not just one:**
- **2A:** `cuisine_final^t_num` fixed effects added to the county-wide-share spec (nets out cuisine-level popularity trends; same outcome variable).
- **2B:** review share **recomputed within** cuisine-county-month cells (`cum_num_review / total cuisine-cell review count`) — the direct test of "does an old Sichuan restaurant pull ahead of a new Sichuan restaurant."

### 4. Thin-cell mechanical artifact

**Found:** median cell size in the unrestricted 2B sample was 2 restaurants per cuisine-county-month cell — the same class of concern (thin comparison cells) that caused the CS covariate-matching test to fail outright in the HHI_ct analysis (ADR-0001).
**Fix:** re-ran 2B restricted to cells with ≥3 and ≥4 restaurants (41.7% and 33.8% of cells respectively — a substantial subsample, not a sliver). If the effect were a small-denominator artifact, restricting to larger, better-behaved cells should have shrunk or killed it.

## Results across the chain

| Spec | `logYelp_treat` (tenure=0) | `logYelp_treat:tenure_months` |
|---|---:|---:|
| Test 1 (review-count HHI, concentration) | n/a | n/a — null throughout: 0.0939 (p=0.884) / 0.0234 (p=0.920), unaffected by any correction |
| Test 2, uid_clean grain, bad tenure (superseded) | 0.0106 (p=0.265) | 0.000092 (p=0.001) |
| Test 2, uid_location + fixed tenure, no cuisine | 0.0113 (p=0.112) | 0.000097 (p=0.0001) |
| 2A: cuisine×time FE, county-wide share | 0.0069 (p=0.158) | 0.000079 (p=0.0002) |
| 2B: within-cuisine share, unrestricted (median 2/cell) | **−0.0157 (p<0.0001)** | 0.000119 (p<0.0001) |
| **2B, ≥3 restaurants/cell (N=388,628)** | **−0.0249 (p<0.0001)** | **0.000192 (p<0.0001)** |
| **2B, ≥4 restaurants/cell (N=362,332)** | **−0.0244 (p<0.0001)** | **0.000180 (p<0.0001)** |

Both the negative tenure=0 main effect and the positive interaction **strengthen**, not weaken, as the cell-size restriction tightens — the opposite signature of a mechanical-artifact result.

## Decision

**Accept the within-cuisine (2B), ≥3/≥4-cell-restricted result as the mechanism-section headline finding:** new restaurants' within-cuisine review share falls significantly as Yelp penetration rises (not merely grows slower than incumbents'), and this effect is worse the newer the restaurant. Proxy evidence for the burial mechanism, not a direct test.

## Consequences

- **Manuscript methods/robustness section** should report the full chain above, not just the final numbers — each correction is itself informative (what could have gone wrong silently, and how it was caught).
- **Explicit methodological note contrasting with ADR-0001:** the same underlying concern — thin comparison cells — was raised for both the CS/Gardner HHI_ct cross-check and this burial-mechanism test. In the CS case, thin cells caused outright non-identification (88.5% NA cells, ADR-0001) and CS was dropped as a cross-check. In this case, thin cells were tested directly (≥3/≥4 restriction) and the result held up — strengthened, not vanished. **Same concern raised in both places, opposite outcome, both documented rather than assumed** — this is the point worth making explicitly: the thin-cell check is a real methodological habit in this analysis, not a one-off excuse.
- Test 1 (review-count concentration) remains inconclusive/null throughout every correction — report as a proxy test that did not find supporting evidence, not omit it.
- Superseded, not to be cited: `diagnostic_burial_mechanism_proxies.R` (uid_clean grain, broken tenure), and the no-cuisine-control version of Test 2.

## Rejected / superseded alternatives — why not

- **uid_clean as the restaurant unit:** conflates ownership turnover with the physical listing's continuous review history; empirically wrong given confirmed sequential-never-concurrent occupancy.
- **entry_month_uidlocation as tenure origin:** confirmed to measure a different administrative event (entry_time_overlap), not operational entry.
- **County-wide review share without cuisine control:** cannot distinguish the HHI_ct-relevant within-cuisine mechanism from a cross-cuisine composition confound.
