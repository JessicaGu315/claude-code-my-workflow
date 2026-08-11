# Data Construction Plan: Subreddit × Month Panel for Callaway–Sant'Anna Estimation

**Date:** 2026-07-26
**Researcher:** Jessica Gu
**Companion to:** `quality_reports/research_spec_reddit_ai_ban.md`
**Status:** Control-pool construction decided; baseline window + early-treated exclusion decided (2026-07-27); topic-taxonomy decided, executed, AND revised to established taxonomies (2026-07-27, ADR-0005); outcome-variable construction still open

> **Update (2026-07-27):** Primary-analysis treated N is now **1,238** (down from 1,329) — 91 subreddits (6.8%) with treatment dates before the sample window starts (2022-12-01) are excluded from the primary analysis. See ADR `quality_reports/decisions/2026-07-27_baseline-window-and-early-treated-exclusion.md`.

> **Correction (2026-07-26, post-audit):** The N below was revised from ~1,777 to **1,329** after `scripts/R/audit_treatment_and_metadata.R` found that `data/raw/cleantreatment_sample.csv` had NOT actually excluded the 2022-05-19 migration-artifact rows as previously believed — 453 of 1,782 rows (25.4%) carried that exact date. Corrected file: `data/processed/treatment_timing_clean.csv`. All counts below are updated to reflect the corrected file.

## Scope

This document covers construction of the control (comparison) pool for the subreddit × month panel, from the raw components currently in hand:

- **`treatment_timing`**: **1,329** treated subreddits (corrected — see note above), dated via Arctic Shift rule `created_utc`, with the 2022-05-19 migration artifact now actually excluded.
- **`metadata_full.jsonl`**: Reddit `/about.json`-schema subreddit metadata, 40,000 query attempts, of which 4,283 (10.7%) are `not_found`. `retrieved_on` is variant across subreddits, bulk clustered 2025-02-14/15, long tail to 2026-01-21.
- **Watchful1/academictorrents Pushshift-derived dumps**: top-40,000 subreddits by size, full submissions + comments. Confirmed via direct cross-check: 1,326 of 1,329 treated subreddits (99.8%) have valid metadata in this universe; 3 (`rwbynsfw`, `adultdiffusion`, `shemalegooned`) are `not_found` (plausibly banned since the top-40k list was compiled) and will need special handling — drop from the analysis, or fetch their covariates/outcomes via Arctic Shift directly.

> **Size (2026-07-28, verified by parsing the actual `.torrent` bencode file list — first time this was documented rather than assumed):** the full torrent is **~3.96TB** (79,955 files, 40,101 subreddits, organized per-subreddit as `{name}_comments.zst` / `{name}_submissions.zst`, so selective per-subreddit download is possible). All 1,329 treated subreddits confirmed present. Treated-only download: **~324.6GB** (1,329 subs). The full candidate control pool (see below) is **~3,490.8GB** — 85% of the whole torrent — so selective download only helps meaningfully if the control-pool *size* itself is reduced, not just filtered. A matched-control download list was built (see "Matched-subsample robustness check" below): **~518.5GB**, 3,978 subreddits. Combined treated + matched-control download: **~843GB** (~21% of the full torrent). Download will run on the researcher's compute cluster, not locally.

**Outcome-variable construction** (post volume, unique active users, comment volume definitions; bot/deleted-content handling; time bucketing) is **explicitly out of scope for this document** — deferred to a follow-up planning pass at the researcher's request.

## Control Pool Construction

**Decision:** Use covariate-conditional parallel trends inside Callaway–Sant'Anna's doubly-robust estimator (`did::att_gt(xformla = ~X, est_method = "dr")`) as the **primary** design, keeping a plausibility-screened but otherwise broad control pool rather than a hard pre-matched subsample. A coarsened/matched-subsample specification is planned as a **robustness check**, not the primary analysis. Full rationale: ADR `quality_reports/decisions/2026-07-26_control-pool-construction-method.md`.

**Candidate control pool:** top-40k torrent universe, minus the 1,329 treated subreddits (and minus the 4,283 `not_found` records, which have no usable outcome/covariate data at all).

**Missing-metadata treated subreddits (3 of 1,329, 0.23%):** `rwbynsfw`, `adultdiffusion`, `shemalegooned` have no metadata at all and so can't receive `xformla` covariates. **Resolved (2026-07-26):** dropped from the primary analysis, noted as a coverage footnote rather than a load-bearing decision — the share is too small to warrant a bespoke handling scheme.

**Plausibility pre-filter — resolved (2026-07-26) around one governing principle: the control pool should mirror whatever characteristics are actually present among treated units, not be screened independently of them.** Concretely, checked each candidate screen against the treated group itself (1,326 treated subs with valid metadata) before deciding:

| Screen | Share among ALL valid metadata (35,717) | Share among TREATED (1,326) | Decision |
|---|---|---|---|
| `subreddit_type == "user"` | 0.7% | **0%** | **Exclude from control pool.** Zero treated subs are this type (profile pages, not real communities) — no symmetry to preserve. |
| `subreddit_type == "restricted"` | 5.2% | **0.75%** (10 subs) | **Do NOT exclude from control pool.** Some treated subs are restricted-type; blanket-excluding it from controls only would create exactly the kind of covariate imbalance this principle exists to avoid. |
| `quarantine == TRUE` | 0.1% | **0%** | **Exclude from control pool.** Zero treated subs are quarantined — safe to drop entirely, no treated population to stay symmetric with. |
| `over18 == TRUE` | 17.4% | **22.5%** (299 subs) | **Do NOT exclude from control pool.** NSFW is *more* common among treated than in the general pool — excluding it from controls only would be a serious imbalance. Add `over18` as an `xformla` covariate so the DR estimator explicitly balances on it. |

Net effect: the only hard exclusion from the control pool is `subreddit_type == "user"` and `quarantine == TRUE`. `over18` and `subreddit_type == "restricted"` remain in the candidate pool and are handled via covariate adjustment inside the estimator instead.

### Matched-subsample robustness check — built 2026-07-28 (also serves as the practical download list)

The "coarsened/matched-subsample" specification flagged above as a future robustness check (per ADR-0002) was built this session, driven by a practical need: downloading the full ~3.49TB broad candidate pool wasn't feasible on the researcher's takedown-risk timeline. Method: exact-match on Topic (Fiesler, 28 categories) + K=3 nearest-neighbor per treated subreddit on standardized covariates (5 Community Archetype similarity scores, `ai_reliant` similarity score, subreddit age, `over18`, `subreddit_type=="restricted"`, and log(torrent byte-size) as a temporary proxy for the not-yet-computed baseline-window size covariate — computing the real one requires the raw dumps this match is used to select, so the proxy avoids a circularity). Matching without replacement, deterministic (sorted by treated subreddit name).

**Result:** 3,978 unique control subreddits, ~518.5GB. Topic balance exact by construction; Archetype balance checked (not constrained) and clean — no categories flagged at the same >2x ratio / >5pp gap thresholds used in the general balance diagnostic, largest gap −4.9pp on `affiliation_with_entity`. Script: `scripts/python/match_control_to_treated.py`. Outputs: `data/processed/control_matches_k3.csv` (per-match detail with distances), `data/processed/control_download_list.csv` (deduplicated download list). Full narrative: `quality_reports/session_logs/2026-07-28_control-download-and-matching.md`.

**Status: this is the practical download list, not yet confirmed as the actual robustness-check specification for the paper** — that decision (whether/how the matched subsample is used in reported analysis vs. purely as a download-scoping device) is separate from today's practical use of it.

## Pre-Treatment Covariates for `xformla`

| Covariate | Source | Status |
|---|---|---|
| Subreddit age (`created_utc`) | `metadata.jsonl` | **Resolved** — time-invariant, usable as-is |
| NSFW status (`over18`) | `metadata.jsonl` | **Resolved (2026-07-26)** — boolean, time-invariant enough for this purpose; added because NSFW is *more* common among treated (22.5%) than the general control pool (17.4%), so it must be balanced rather than screened out |
| `subreddit_type == "restricted"` (indicator) | `metadata.jsonl` | **Resolved (2026-07-26)** — 0.75% of treated subs are restricted-type; kept in the control pool and added as a covariate rather than excluded, for the same symmetry reason as `over18` |
| Topic/category | `advertiser_category` / `content_category` (`metadata.jsonl`) | **Rejected — confirmed empirically.** `content_category`: 99.9% null/missing. `advertiser_category`: 97.3% empty string, 2.6% non-empty, 0.2% missing. **Replacement decided AND executed, revised to established taxonomies (2026-07-27, ADR-0005)**: local open-source sentence-embedding model (`all-MiniLM-L6-v2`) on `title` + `public_description`, scored against Fiesler et al. (2018)'s 28-category topic taxonomy (this covariate, full-coverage argmax) and Prinster/Keegan (2024)'s 5-category Community Archetype taxonomy (the heterogeneity-analysis cut, reported as similarity scores). Outputs: `data/processed/subreddit_taxonomy_topic.csv`, `subreddit_taxonomy_archetype_scores.csv`. Full rationale: ADR `quality_reports/decisions/2026-07-27_taxonomy-v2-established-taxonomies.md`. |
| Pre-treatment size/activity | `subscribers`, `active_user_count` (`metadata.jsonl`) | **Rejected as-is** — `retrieved_on` distribution: min 2025-02-14 19:26, 25th/50th/75th pctile all within ~7 hours of each other (2025-02-14 23:25 to 2025-02-15 02:14), max 2026-01-21. So the bulk (≥75%) of the metadata was captured in a single tight window right at the *end* of the sample window (Feb 2025), not before it — confirming these fields are late/post-treatment snapshots, not pre-treatment baselines. The long tail out to Jan 2026 (affecting an unknown but apparently small share of subreddits) is a separate data-quality flag worth checking — e.g. whether those are re-fetch retries, renamed/redirected subreddits, or late additions to the tracking list — since it means a subset of subreddits has metadata nearly a year staler/fresher than the rest, which matters if `metadata.jsonl` fields are ever used for anything cross-sectional (not just the rejected covariate use here). |
| Pre-treatment size/activity (reconstructed) | Raw submissions/comments dumps (torrent) | **Resolved (2026-07-27)** — fixed Sep–Nov 2022 baseline window (post/comment/unique-author counts), computed directly from the raw dumps. Confirmed valid pre-treatment for 100% of the 1,238-unit primary analysis sample (see below); fixed (not per-cohort trailing) window, since `xformla` expects a single baseline covariate value per unit. Full rationale: ADR `quality_reports/decisions/2026-07-27_baseline-window-and-early-treated-exclusion.md`. |

## Data Source Mapping

| Panel component | Source | Notes |
|---|---|---|
| Treatment date | Arctic Shift (already done) | 1,329 treated subreddits (corrected N, post-audit) |
| Treated-unit outcomes (raw posts/comments) | Watchful1 torrent | Confirmed in-universe; no need to mix in a separate Arctic Shift pull for outcome construction |
| Control-candidate outcomes (raw posts/comments) | Watchful1 torrent | Same source/collection process as treated units — avoids a source-driven confound between treated and control data quality |
| Static covariate: subreddit age | `metadata.jsonl` | Usable directly |
| Static covariates: topic, pre-treatment size | Needs reconstruction (see table above) | Not directly usable from `metadata.jsonl` as currently fetched |

## Explicitly Deferred

- **Outcome variable construction** — post volume, unique active users, comment volume definitions; bot/deleted-content handling; time bucketing. Needs a full pass on the raw submission/comment schema before this can be resolved. Flagged for a follow-up `/interview-me` or direct scripting session.
- **Topic/category taxonomy** — carried over from `research_spec_reddit_ai_ban.md`'s Open Questions, now further motivated by `advertiser_category`/`content_category`'s unreliability as a direct source.
- **Baseline-window choice** (fixed single window vs. per-cohort trailing window) for reconstructed pre-treatment covariates.

## Open Questions

- [x] ~~Resolve subreddit-type/topic taxonomy~~ — **superseded twice, now settled on ADR-0005 (2026-07-27).** First pass: homemade knowledge_help/creative_meme/ai_reliant/other scheme with a calibrated τ — caught two problems after execution (wrong N used throughout: 1,329 instead of 1,238; and an 84% "other" residual, the researcher's direct objection, since a hypothesis-specific 3-bucket scheme can't also serve as a general covariate). **Resolved (ADR-0005, same day):** replaced with two established, peer-reviewed taxonomies also used together by Lloyd et al. (2025) — Fiesler et al. (2018)'s 28-category topic taxonomy (feeds `xformla`, no residual "other" by design) and Prinster, Smith, Tan & Keegan (2024)'s 5-category Community Archetype taxonomy (behavioral axis, replacing knowledge_help/creative_meme with grounded definitions). `ai_reliant` stays project-specific (no established taxonomy covers it). No hard yes/no threshold is baked into the classifier — every subreddit gets a full-coverage label (`topic`; `dominant_archetype`) plus its similarity score on every dimension; where to draw a confidence floor is deferred to `/did-event-study`, same as the ai_reliant-stratification question. **Outputs:** `data/processed/subreddit_taxonomy_topic.csv`, `data/processed/subreddit_taxonomy_archetype_scores.csv`. Full rationale: ADR `quality_reports/decisions/2026-07-27_taxonomy-v2-established-taxonomies.md`. Full narrative in the ADR's new "Execution" section.
- [x] ~~Decide baseline window for reconstructed pre-treatment size/activity covariates~~ — fixed Sep–Nov 2022 window confirmed (2026-07-27), valid for 100% of the 1,238-unit primary analysis sample. See ADR `2026-07-27_baseline-window-and-early-treated-exclusion.md`.
- [x] ~~Decide handling for treated subreddits with treatment dates before the sample window starts~~ — 91 of 1,329 (6.8%, earliest 2022-05-22) dropped from the primary analysis (2026-07-27); primary-analysis treated N is now **1,238**. Same ADR.
- [ ] Full outcome-variable construction plan (deferred to a separate session, per researcher).
- [x] ~~Confirm all treated subreddits fall within the top-40k metadata universe~~ — confirmed via `scripts/R/audit_treatment_and_metadata.R`: 1,326/1,329 (99.8%), 3 exceptions noted above.
- [x] ~~Confirm the 2022-05-19 migration artifact is excluded from the treatment file~~ — it was NOT; fixed in `data/processed/treatment_timing_clean.csv` (2026-07-26 audit).
- [x] ~~Decide handling for the 3 treated subreddits with no valid metadata~~ — dropped from the primary analysis, noted as a coverage footnote (2026-07-26, cheap default given 0.23% share).
- [x] ~~Decide quarantine/NSFW/subreddit_type screening rule for the control pool~~ — resolved via a symmetry principle checked against the treated group itself: exclude `subreddit_type == "user"` and `quarantine == TRUE` (zero treated subs have either), retain `over18` and `subreddit_type == "restricted"` in the control pool and add both as `xformla` covariates (treated subs have non-trivial shares of both — 22.5% and 0.75% respectively) (2026-07-26).
