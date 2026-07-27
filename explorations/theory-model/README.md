# Theory Model — Yelp Penetration & Restaurant Product Variety

## Goal
Formalize a micro-founded theory model (discrete entry + endogenous cuisine-type choice, à la Mazzeo 2002 / Seim 2006) that generates falsifiable comparative-statics predictions for the reduced-form Gardner (2022) 2SDiD empirics. See `quality_reports/specs/2026-07-27_theory-model-formalization.md` for the full requirements spec.

## Status
**FINALIZED** (2026-07-27) — `theory_model_v1.md` is closed to further revision. Remaining work is empirical-design (the §11 discretization rule), not theory.

## Hypotheses (final — see `theory_model_v1.md` for the full propositions)
1. `V_ct` is single-peaked and `HHI_ct` is U-shaped in `yelp_penetration` (a continuous review-intensity dose, not a coverage rate) — composition margin, tested as one merged reduced-form shape (quadratic-in-dose), not decomposed into separate mechanisms. Primary mechanism: algorithmic/attention burial (Fleder & Hosanagar 2009) — a fixed attention pool increasingly captured by already-prominent listings as review volume grows; supply-side crowding is a secondary, undifferentiated discussion point.
2. Repositioning margin: incumbents switch mainstream→niche as penetration rises (low-dose region), with a symmetric reversal (niche→mainstream or exit) at high penetration.
3. Both composition effects are stronger where information was previously scarcest (low baseline `yelp_penetration`, non-downtown/non-highway markets) — unaffected by the single-peaked revision, still literature-grounded (Anderson & Magruder 2012; Fang 2022).

## Success Criteria
- Every proposition traceable to the Mazzeo (2002) / Seim (2006) setup adapted here (not reconstructed from memory).
- Every proposition stated in terms of the actual data variables (`V_ct`, `HHI_ct`, `n_restaurants`, `cuisine_final`) at the correct granularity (see `data_probe_notes.md`).
- A complete theory → empirics mapping table (proposition ↔ regression spec ↔ expected sign).

## Findings (updated as work progresses)
- **2026-07-27:** Data probe confirms `V_ct`/`HHI_ct`/`n_restaurants` are computed at `COUNTY_GEOID_2020 × ym` granularity (corrected from an initial CBSA-level approximation per user correction — county is the exact "ct" unit, 100% within-cell constancy). `V_ct` is a literal cuisine-type count (r=0.999), `HHI_ct` is a Herfindahl over cuisine-type shares (r=0.995). `yelp_penetration` confirmed continuous and unbounded [0, 9.5] — average new Yelp reviews per restaurant per month in the county, not a [0,1] rate or dummy. Full detail in `data_probe_notes.md`.
- Deep-read of Mazzeo (2002) and Seim (2006) complete — `mazzeo_2002_notes.md` / `seim_2006_notes.md`.
- `theory_model_v1.md` drafted and revised for the county-granularity + continuous-dose correction. 4 open items flagged for user sign-off, including a new empirical-design question (§11: how to convert a continuous county-month dose into Gardner 2SDiD's binary-treatment format).

## Timeline
- 2026-07-27: Started exploration. Requirements spec approved. Data probe complete (CBSA-level, later corrected to county). Mazzeo/Seim deep-read complete. Model v1 drafted, self-checked, then revised after user correction on granularity (`ct`=county) and `yelp_penetration`'s continuous/unbounded definition. Further revised to add a single-peaked/congestion mechanism (Fleder & Hosanagar 2009, verified via `claim-verifier`) per user instruction. **Finalized** after user confirmed 4 final decisions (static timing, Mazzeo equilibrium, merged ceiling/congestion prediction, algorithmic-burial-primary mechanism) — model closed to further revision.

## Folder contents
- `data_probe_notes.md` — findings on how `V_ct`/`HHI_ct`/`n_restaurants` are constructed.
- `mazzeo_2002_notes.md`, `seim_2006_notes.md` — deep-read extraction notes (via `/split-pdf`).
- `theory_model_v1.md` — the formal model (setup, propositions, theory→empirics mapping).
- `papers/` — source PDFs (Mazzeo 2002, Seim 2006) and their split/build artifacts.
- `scripts/`, `output/` — the data-probe script and its raw output.
