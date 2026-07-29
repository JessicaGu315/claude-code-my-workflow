# Session Log: 2026-07-27 -- Formalize the theory model

**Status:** FINALIZED — theory model closed, no further revision planned.

## Objective
Formalize a micro-founded theory model of Yelp penetration → restaurant product variety, generating falsifiable comparative-statics predictions for the reduced-form Gardner (2022) 2SDiD empirics — per the approved plan in `quality_reports/plans/hidden-wobbling-puddle.md` and spec in `quality_reports/specs/2026-07-27_theory-model-formalization.md`.

## Changes Made

| File | Change | Reason |
|------|--------|--------|
| `quality_reports/specs/2026-07-27_theory-model-formalization.md` | New | Requirements spec (MUST/SHOULD/MAY + clarity status) |
| `explorations/theory-model/README.md` | New | Exploration-folder protocol entry point |
| `explorations/theory-model/papers/mazzeo_2002.pdf`, `seim_2006.pdf` | New | Source PDFs (preserved permanently per split-pdf skill rules) |
| `explorations/theory-model/mazzeo_2002_notes.md` | New | Deep-read extraction (payoff function, equilibrium concept, comparative statics) |
| `explorations/theory-model/seim_2006_notes.md` | New | Deep-read extraction (BNE structure, distance-banded competition, comparative statics) |
| `explorations/theory-model/data_probe_notes.md` | New | Resolved the BLOCKED spec item: `V_ct`/`HHI_ct`/`n_restaurants` granularity and construction |
| `explorations/theory-model/scripts/probe_variety_vars*.py`, `output/probe_output*.txt` | New | The data-probe scripts and raw output |
| `explorations/theory-model/theory_model_v1.md` | New | The formal model: setup, 3 propositions, theory→empirics mapping table |

## Design Decisions

| Decision | Alternatives Considered | Rationale |
|----------|------------------------|-----------|
| Mazzeo's complete-information two-substage equilibrium concept, not Seim's incomplete-information BNE | Seim's BNE (richer, distance-banded competition) | Yields closed-form threshold comparative statics without nested-fixed-point machinery; both papers' own-type-dominance primitive is needed regardless of which concept is used, so the choice mainly trades off tractability, not substance. Flagged for user sign-off. |
| Single cross-niche competitive parameter (no distance metric) | Seim-style distance-banded Γ matrix | Justified by Mazzeo's own finding that near/far cross-type distance barely matters once ≥3 types exist — a literature-grounded simplification, not an arbitrary one. |
| Market = `CBSA2020 × ym`, not the finer `market` field | Using `market` as originally assumed in the spec's BLOCKED item | Data probe showed many different `market` values share identical `n_restaurants`/`V_ct` in the same period — only explicable if these variables are computed at a broader (CBSA) level. |
| "Spread before doubling up" equilibrium allocation, giving `n* = min(N_n*, K)` | A richer combinatorial allocation rule | Directly generalizes Mazzeo's Appendix A constructive proof to K symmetric niche slots under A1–A2; gives a clean, provable count identity that maps exactly onto `V_ct`'s confirmed construction (a literal type count). |

## Incremental Work Log

- Requirements spec approved via `AskUserQuestion` (2 rounds — first round rejected by user pending clarification that the empirical strategy stays reduced-form; second round resolved all 4 scoping questions with recommended defaults).
- Downloaded and split Mazzeo (2002) and Seim (2006) PDFs; launched two isolated background agents (per split-pdf's Agent Isolation Protocol) to deep-read them without polluting main context.
- While those ran, executed the data probe on `Data/regdata0626_variety.csv` directly (pandas, ~1.6M rows) — confirmed `CBSA2020 × ym` granularity, `V_ct` = literal cuisine-type count, `HHI_ct` = Herfindahl over cuisine shares.
- Both deep-reads returned with detailed, equation-level extractions (Mazzeo: 22 pages; Seim: 22 pages, a scanned ProQuest reprint read visually since text extraction failed).
- Drafted `theory_model_v1.md`: setup, search-friction mechanism (β_n(π_m) increasing), payoff functions, equilibrium characterization, Propositions 1 (composition + HHI corollary), 2 (repositioning), 3 (two heterogeneity predictions — one literature-grounded, one model-derived/novel), and the theory→empirics mapping table.
- Self-check pass caught and fixed one imprecise algebra step in the "spread before doubling up" argument (had skipped a term in the payoff-difference derivation) and added a rigor hedge to the HHI corollary (directional claim, not a tight combinatorial proof).

## Learnings & Corrections

- [LEARN:workflow] For theory-formalization tasks, a requirements-spec round can get rejected on the first pass if a load-bearing constraint (here: "reduced form only") wasn't surfaced yet — the user preferred to add that context before answering, not mid-question. Worth explicitly inviting "anything to add before I ask?" rather than assuming clarifying questions are complete on the first attempt.
- [LEARN:pattern] `PyPDF2`'s page count is authoritative; the `file` command's PDF page-count metadata was wrong for the Mazzeo PDF (reported 10, actual 22) — don't trust `file` for PDF page counts when precision matters (e.g., before splitting).
- [LEARN:pattern] ProQuest/ABI-INFORM scanned reprints (like the Seim 2006 copy found online) fail plain-text extraction (PyPDF2 returns only boilerplate) but read fine visually via the Read tool's image rendering — don't treat a failed `pypdf`/`PyPDF2` text-extraction sanity check as a blocker for the actual split-pdf deep-read workflow.

## Verification Results

| Check | Result | Status |
|-------|--------|--------|
| Every design choice adapted from Mazzeo/Seim traced to source notes | Done — see model's §9 table | PASS |
| Predictions stated in terms of actual data variables (`V_ct`, `HHI_ct`, `n_restaurants`, `cuisine_final`) at correct granularity | Done — grounded in `data_probe_notes.md` | PASS |
| Model stays reduced-form-only (no structural estimation claim) | Confirmed throughout; mapping table states signs/sample cuts, not point estimates | PASS |
| Every proposition paired with a concrete regression specification | Done — §8 mapping table, 6 rows | PASS |
| Self-check of derivations | One algebra imprecision found and fixed (§4); one corollary hedged for rigor (HHI) | PASS (with hedges disclosed, not hidden) |

## Open Questions / Blockers

- [ ] User sign-off needed on 3 items (theory_model_v1.md's closing section): (1) static vs. dynamic framing, (2) Mazzeo vs. Seim equilibrium concept, (3) commitment to the novel "ceiling" prediction (§7.3b) as a testable claim.
- [ ] `n_restaurants`'s exact construction rule (vs. `V_ct`/`HHI_ct`, which are well-confirmed) remains only directionally confirmed (r=0.893, not exact match) — flagged as a `/data-analysis`-stage task, not blocking the theory work.

## Next Steps

- [ ] User reviews `theory_model_v1.md` and responds to the 4 open items (see addendum below for the 4th).
- [ ] Once settled, either graduate the model into `Paper/manuscript.tex`'s theory section, or continue iterating (v2) if the equilibrium-concept choice changes.
- [ ] Separately (future task): resolve `n_restaurants`'s exact construction before it's used as a regression outcome.
- [ ] Separately (future task): resolve the continuous-dose-to-binary-treatment discretization decision (§11 of the model) before running the actual Gardner 2SDiD estimation.

---

## Addendum (same session, immediately after presenting v1): user correction round

The user corrected two factual claims in the just-presented model:
1. **Granularity:** "ct" in `V_ct`/`HHI_ct` means **county × time**, not CBSA × time (my data probe had used CBSA as a plausible-looking approximation — 82% within-cell constancy, r=0.970 — without testing county directly).
2. **`yelp_penetration`:** it's the **average new Yelp review count per restaurant per month within a county** — continuous, not a [0,1] rate or a dummy.

Re-ran the data probe at `COUNTY_GEOID_2020 × ym`: confirmed exactly (100% within-cell constancy, `V_ct` match r=0.999). Confirmed `yelp_penetration`'s construction directly (r=0.997 against the implied formula) and its distribution (range 0–9.5, 30% of observations exceed 1, heavily mass-at-zero).

**Files revised:** `data_probe_notes.md` (corrected granularity finding, added the `yelp_penetration` construction finding), `theory_model_v1.md` (market definition throughout, §2's mechanism reframed from a bounded discovery-probability to a continuous review-intensity channel — mathematically the comparative statics were already continuous-domain-compatible, so this was an interpretation/domain fix, not a structural rebuild; added §11 flagging the binary-vs-continuous treatment-construction question for the empirical stage), `README.md` (findings/timeline updated).

**[LEARN:workflow]** When a data probe finds a "strong but not exact" match (86–95%, not ~100%) for a hypothesized variable-construction rule, don't stop at the first plausible grouping variable that clears some threshold — test the more granular candidate too before writing up a finding as confirmed. The CBSA-level probe's 82%/86% match looked confirmatory enough to write up, but county-level gave 100%/95%+r=0.999 — a materially tighter, more honest result that was available from data already being read into memory, at near-zero extra cost.

---

## Addendum 2 (same session): user-directed mechanism addition — "burial at high penetration"

Second round of user feedback, three items in one message: (1) confirm static framing, (2) confirm Mazzeo equilibrium concept, (3) new economic content — "when yelp penetration high enough, some niche will be buried" — and (4) "no need change estimator" (resolves §11's route-2 option).

Items 1/2/4 were direct confirmations, applied without further discussion. Item 3 required substantive theory work: verified Fleder & Hosanagar (2009, *Management Science* 55(5):697–712, "Blockbuster Culture's Next Rise or Fall") as the right citation for a recommender/ranking-system attention-concentration mechanism (via WebSearch cross-referencing, then a full `claim-verifier` fork-context check — both CONFIRMED, no discrepancies), then reworked the model's core mechanism from monotonic to single-peaked in `yelp_penetration`, cascading through:
- §2: added "Force 2" (congestion/algorithmic-curation), explicit honest-gap flag (Fleder & Hosanagar's evidence is media/movie recommenders, not restaurant platforms — an analogy, not an established restaurant-specific finding).
- §4-§5: reworked the free-entry and count-identity comparative statics into a 2-regime (Case A/B) hump-shaped `V_ct*(π_m)` and mirror-image U-shaped `HHI_ct*(π_m)`.
- §6: added a symmetric reversal prediction (already-niche incumbents reverting to mainstream or exiting at high `yelp_penetration`).
- §7: distinguished "ceiling saturation" (flattening) from "congestion" (reversal) as two different structural reasons for a weaker high-dose effect — flagged as empirically hard to separate without a dose-aware (quadratic/piecewise) specification, not a below/at-ceiling split.
- §8: three new mapping-table rows (P1d, P2', P3c) testing for sign reversal specifically, not just attenuation.
- §10, §11: added the ceiling-vs-congestion identification limitation; marked §11's estimator-choice route resolved, added a discretization-design consequence of the new hump-shaped mechanism.

**[LEARN:pattern]** When a user's one-line economic critique implies a *shape* change to a mechanism (monotonic → non-monotonic), the revision cascades through every downstream proposition, not just the section where the mechanism lives — worth systematically walking every section that referenced the old shape (search for the old assumption's keyword) rather than patching only the section that seems most directly affected.

## Next Steps (updated)

- [ ] User reviews the revised model — 3 new open items in the "Status of open items" section (ceiling-prediction commitment given the new congestion distinction; discretization specifics for §11; whether "burial" was meant as an algorithmic-attention story or a different mechanism).
- [ ] Once settled, graduate into `Paper/manuscript.tex`'s theory section.
- [ ] Separately (future task): resolve `n_restaurants`'s exact construction; resolve the §11 discretization specifics before running the actual Gardner 2SDiD estimation.

---

## Addendum 3 (same session): model finalized — closing decisions

User returned with the final answers to Addendum 2's 3 open items, explicitly: **"Theory model is finalized — do not revisit."**

1. Static timing — confirmed (already the working assumption; no change needed).
2. Mazzeo equilibrium concept — confirmed (already the working assumption; no change needed).
3. **Ceiling and congestion merged into one reduced-form prediction** (`V_ct` single-peaked, `HHI_ct` U-shaped) — do not attempt to separately identify which mechanism drives the high-dose decline. This *did* require edits: removed the P1c/P1d and P3b/P3c split in the mapping table (merged into a single row P1, quadratic-in-dose test), simplified §5's "two implications" into one merged statement, simplified §7's 3b subsection, reframed §10's identification-challenge limitation as a deliberate scope choice rather than an unresolved problem.
4. **Algorithmic/attention burial confirmed as the primary mechanism**; supply-side crowding is secondary — added as a brief discussion-only aside in §2 (not formalized; noted that θ_nc already partially captures it).

Interpreted "do not revisit" as: apply exactly these 4 confirmed decisions to close out the document (including the edits decision 3 required), then stop — not "leave the document as-is despite containing now-resolved open questions." Updated `theory_model_v1.md`'s header to **FINALIZED**, replaced the "Status of open items" section with a closed "Final decisions" record, updated `README.md`'s status/hypotheses/timeline to match.

**Remaining item (explicitly NOT part of the theory model, deferred to the empirical-strategy stage):** §11's discretization rule (which threshold(s)/dose tiers convert continuous `yelp_penetration` into `did2s`'s binary/staggered format).

## Final Status

`explorations/theory-model/` is complete: `data_probe_notes.md`, `mazzeo_2002_notes.md`, `seim_2006_notes.md`, `theory_model_v1.md` (finalized), `README.md` (updated). Next real work on this project is either (a) graduating the theory section into `Paper/manuscript.tex`, or (b) planning the empirical strategy (data pipeline execution + the §11 discretization decision) — both are new tasks requiring their own plan-first cycle, not continuations of this one.
