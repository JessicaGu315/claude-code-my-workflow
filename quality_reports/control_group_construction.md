# Control Group Construction: Methodology

**Project:** Reddit AI-Ban Policy: Causal Effects on User Engagement
**Author:** Jessica Gu
**Date compiled:** 2026-07-30 (synthesizing decisions made 2026-07-26 through 2026-07-28)
**Status:** Control pool construction resolved; download list built (3,978 subreddits); real download in progress on the researcher's compute cluster

This document consolidates the control-group methodology into one place. The underlying decisions live in three artifacts, cross-referenced throughout: ADR `quality_reports/decisions/2026-07-26_control-pool-construction-method.md`, `quality_reports/research_spec_data_construction_plan.md`, and session log `quality_reports/session_logs/2026-07-28_control-download-and-matching.md`.

There are actually **two distinct control-group concepts** in this project, serving different purposes. Conflating them is the single easiest way to misread this document, so they are kept separate throughout:

1. **The estimation control pool** — used inside the Callaway–Sant'Anna estimator itself. Broad, not hard-matched.
2. **The download/matched-subsample list** — a physically smaller set of control subreddits selected for (a) a future robustness check and (b) practically, to avoid downloading the entire ~3.96TB torrent. Hard-matched via nearest neighbors.

---

## 1. The primary design: covariate-conditional parallel trends, not hard matching

**Decision (ADR-0002, 2026-07-26):** the control group for the *primary analysis* is **not** a pre-matched fixed sample. It is the full plausibility-screened candidate pool, with balancing done inside the estimator via `xformla` in `did::att_gt(..., est_method = "dr")` (Callaway–Sant'Anna, doubly-robust).

**Why not hard-match as the primary design:** a fixed matched sample doesn't compose cleanly with **staggered treatment timing**. Callaway–Sant'Anna's comparison set changes per cohort (each treatment-timing group `g` gets its own not-yet-treated comparison set at each period `t`). A single fixed match built against one reference date is either wrong for most cohorts, or has to be rebuilt per cohort — multiplying implementation complexity for no real gain, since the doubly-robust estimator already performs equivalent covariate balancing without discarding candidate control data up front.

A coarsened/hard-matched subsample was explicitly deferred to a **robustness check**, not eliminated — see §3.

### Candidate control pool definition

**Universe:** the Watchful1/academictorrents Pushshift-derived dump — top-40,000 subreddits by size (79,955 files, 40,101 subreddits, ~3.96TB total; confirmed via direct bencode parse of the `.torrent` file, 2026-07-28). All 1,329 treated subreddits are confirmed present in this universe, so treated and control outcome data share the same source — this avoids a source-driven data-quality confound between the two groups.

**Candidate pool = full universe minus:**
- the 1,329 treated subreddits
- 4,283 subreddits (10.7% of 40,000 metadata query attempts) with `not_found` metadata — no usable outcome/covariate data at all

### Plausibility screening rule (the "symmetry principle")

Resolved 2026-07-26 around one governing rule: **the control pool should mirror whatever characteristics are actually present among treated units — it should not be screened independently of them.** Concretely, each candidate exclusion was checked against the treated group's *own* composition before deciding whether to apply it to controls:

| Screen | Share, all valid metadata (35,717) | Share, TREATED (1,326 with metadata) | Decision |
|---|---|---|---|
| `subreddit_type == "user"` | 0.7% | **0%** | **Exclude from control pool.** Zero treated subs are this type (profile pages, not communities) — no symmetry to preserve. |
| `quarantine == TRUE` | 0.1% | **0%** | **Exclude from control pool.** Same reasoning. |
| `subreddit_type == "restricted"` | 5.2% | **0.75%** (10 subs) | **Keep in control pool** + add as `xformla` covariate. Some treated subs are restricted-type; excluding it from controls only would create the exact imbalance this principle exists to prevent. |
| `over18 == TRUE` | 17.4% | **22.5%** (299 subs) | **Keep in control pool** + add as `xformla` covariate. NSFW is *more* common among treated than the general pool — screening it out would be a serious imbalance, not a fix. |

**Net effect:** the only hard exclusions from the control pool are `subreddit_type == "user"` and `quarantine == TRUE`. `over18` and `subreddit_type == "restricted"` are retained and instead enter `xformla` as covariates, so the doubly-robust estimator balances on them explicitly rather than the sample being screened to hide the imbalance.

### `xformla` covariates (pre-treatment, time-invariant)

| Covariate | Source | Status |
|---|---|---|
| Subreddit age (`created_utc`) | `metadata.jsonl` | Resolved — usable directly |
| `over18` (NSFW indicator) | `metadata.jsonl` | Resolved — kept per symmetry principle above |
| `subreddit_type == "restricted"` indicator | `metadata.jsonl` | Resolved — same reasoning |
| Topic (28-category) | Fiesler et al. (2018) taxonomy, embedding-classified | Resolved (ADR-0005) — replaces unusable `advertiser_category`/`content_category` fields (99.9% null / 97.3% empty) |
| Pre-treatment size/activity | Reconstructed from raw torrent dumps, fixed Sep–Nov 2022 baseline window | Resolved — `metadata.jsonl`'s `subscribers`/`active_user_count` were rejected as covariates because their `retrieved_on` timestamps cluster at the *end* of the sample window (bulk within ~7 hours on 2025-02-14/15), i.e., they're post-treatment snapshots, not pre-treatment baselines |

---

## 2. Subreddit-type / topic taxonomy (feeds both `xformla` and the matched-subsample below)

Two established, peer-reviewed taxonomies (following Lloyd et al. 2025's precedent), applied via zero-shot cosine similarity of a local sentence-embedding model (`all-MiniLM-L6-v2`) on `title` + `public_description` text — no manual labeling, no API cost:

- **Topic** — Fiesler et al. (2018), 28 categories, full-coverage forced argmax. Feeds `xformla` and is the **exact-match constraint** in the matched-subsample design (§3).
- **Community Archetype** — Prinster, Smith, Tan & Keegan (2024), 5 categories (Topical Q&A, Learning and Perspective Broadening, Social Support, Content Generation, Affiliation with an Entity), reported as similarity scores on every dimension (not a hard label). Used as **nearest-neighbor covariates** in §3.
- **`ai_reliant`** — project-specific similarity score (no established taxonomy covers "core purpose is AI-generated content"); also used as a matching covariate.

No hard similarity threshold is baked in anywhere — every subreddit gets full-coverage labels/scores; where to draw a confidence floor is deferred to `/did-event-study`. Full rationale: ADR `2026-07-27_taxonomy-v2-established-taxonomies.md`.

---

## 3. The matched-subsample / download list (the practical control list)

This is **not** the estimation control pool from §1 — it is a smaller, hard-matched subset built for two purposes at once: (a) the coarsened-matching robustness check that ADR-0002 planned but deferred, and (b) a practically downloadable list, since the full §1 candidate pool is ~3.49TB (85% of the whole torrent) and downloading it wasn't feasible on the researcher's takedown-risk timeline.

### Method: exact-match on Topic + K=3 nearest neighbor

Script: `scripts/python/match_control_to_treated.py`. Design, in order:

1. **Exact-match constraint on Topic** (Fiesler's 28 categories). A control subreddit can only be matched to treated subreddits in its *own* Topic category. This makes Topic balance exact by construction (ratio = 1.00×, 0.0pp gap on every category) and sidesteps the granularity problems below.
2. **Nearest-neighbor distance within each Topic group**, computed over 10 standardized (z-scored) covariates:
   - 5 Archetype similarity scores (`sim_topical_qa`, `sim_learning_perspective_broadening`, `sim_social_support`, `sim_content_generation`, `sim_affiliation_with_entity`)
   - `sim_ai_reliant`
   - `created_utc` (subreddit age)
   - `over18`
   - `is_restricted` (`subreddit_type == "restricted"`)
   - `log_bytes` — log of the subreddit's total byte size in the torrent, used as a **temporary proxy** for pre-treatment size/activity. The real baseline-window covariate (§1) needs the raw dumps to compute, which are exactly what this match is selecting for download — using it here would be circular, so log(bytes) stands in until post-download.
3. **Matching without replacement**: each control subreddit can be used for at most one treated subreddit's neighbor set. Treated subreddits are processed in a deterministic order (sorted by name), so re-running the script reproduces the same match exactly.
4. **K = 3** control matches per treated subreddit (researcher's choice, over K=1 or K=5).
5. **No download-size budget is targeted** — the match determines the resulting size; size is reported for awareness only, not optimized against.

### Why this design, not a size-budgeted stratified sample

Three earlier attempts were tried and rejected before landing on the above (session log, 2026-07-28):

| Attempt | Approach | Failure |
|---|---|---|
| v1 | Count-budgeted, 140 cells (Topic × Archetype), largest-first | Overshot target size 7.7× |
| v2 | GB-budgeted, same 140 cells | Overshot size *and* corrupted balance — a few oversized subreddits dominated small cells |
| v3 | GB-budgeted, coarser 28 cells (Topic only) | Hit the size target, but Topic balance itself got noisy (86 subreddits too few to fill 28 categories properly) |

**Generalizable finding** [LEARN:calibration]: a budget-constrained stratified sample fights itself when strata are numerous and unit sizes are heavy-tailed — finer strata blow the budget unevenly; coarser strata fix the budget but lose per-cell balance. An **exact-match constraint on the single highest-priority balance axis, combined with real nearest-neighbor matching on the rest**, sidesteps the granularity problem rather than tuning cell counts against a shifting budget. The researcher explicitly asked to stop budget-constraining and instead build a real matched design "based on the treated," which is what triggered this pivot.

### Result

- **3,978 unique control subreddits** (up to K=3 × 1,326 treated-with-covariates, minus dedup from shared near-neighbors)
- **518.5GB** total download size (not targeted, just measured)
- **Topic balance:** exact by construction, 1.00× ratio / 0.0pp gap on every category
- **Archetype balance:** checked (not constrained) and clean — no category flagged at the >2× ratio / >5pp gap thresholds; largest gap −4.9pp on `affiliation_with_entity`, just under the flag threshold

Outputs:
- `data/processed/control_matches_k3.csv` — full per-match detail (which control matched which treated subreddit, and at what distance)
- `data/processed/control_download_list.csv` — deduplicated final list, 3,978 rows: `subreddit, topic, dominant_archetype, bytes`

Combined with the full 1,329-subreddit treated set (kept whole for the download, not the 1,238-subreddit primary-analysis subset — see `build_aria2_select_file.py`'s rationale, since downloading only 1,238 would leave 91 treated subreddits' own data missing while still pulling controls matched against them), the total download is **~843GB** (~21% of the full 3.96TB torrent), run via `aria2c --select-file` on the Illinois Campus Cluster.

---

## 4. Open items / not yet done

- **Status: this matched-subsample is confirmed as the practical download list, but NOT yet confirmed as the actual robustness-check specification for the paper.** Whether/how it's used in reported analysis (vs. purely a download-scoping device) is a separate decision.
- After download completes: compute the **real** baseline-window size/activity covariate from the raw dumps (Sep–Nov 2022 window) and consider re-running/refining the match with it in place of the `log(bytes)` proxy currently used.
- The confidence-floor question for Archetype/`ai_reliant` scores (whether/how they feed the heterogeneity cut in `att_gt`) is deferred to `/did-event-study`, not resolved here.

---

## Cross-references

- ADR `quality_reports/decisions/2026-07-26_control-pool-construction-method.md` — primary-design decision (§1)
- ADR `quality_reports/decisions/2026-07-27_taxonomy-v2-established-taxonomies.md` — taxonomy method (§2)
- `quality_reports/research_spec_data_construction_plan.md` — full data construction plan, all components
- `quality_reports/session_logs/2026-07-28_control-download-and-matching.md` — matched-subsample build narrative, iteration history
- `scripts/python/match_control_to_treated.py` — matching implementation
- `scripts/python/build_aria2_select_file.py` — download-list → torrent-index translation
