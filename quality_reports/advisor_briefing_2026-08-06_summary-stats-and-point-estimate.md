# Advisor Briefing: Sample Summary Statistics & Point Estimate

**Date:** 2026-08-06
**Purpose:** Requested baseline for discussion with Ybao — the original panel's summary
statistics and the Callaway–Sant'Anna staggered-DiD point estimate, set apart from the
identification-fix investigation (FHS, shift-share IV, and 9 prior robustness checks)
that has occupied most of this project to date. Companion slide deck:
`Slides/PointEstimateSummary.tex`.

**Panel:** the project's confirmed **primary analysis window** (`2022-12` to `2025-02`,
27 months). Produced by the standard pipeline (`01_load.R` → `05_figures.R`); summary
statistics computed by `scripts/R/summary_statistics.R`; point estimates read directly
from `scripts/R/_outputs/att_summary_table.csv` (no re-estimation — same numbers already
on record from the last full pipeline run). §4 additionally compares against the
**extended window** (`2022-06` start) used in this session's diagnostic work, as a
robustness check on the point estimate itself — the primary window remains `2022-12`
throughout; nothing here changes that default.

---

## 1. Sample composition

| | Control | Treated | Total |
|---|---|---|---|
| **Units** | 3,478 | 1,043 | 4,521 |

27 months (`2022-12`–`2025-02`), 122,067 subreddit-month rows, balanced panel (silent
months filled as true zeros).

**By Community Archetype (Prinster et al.):**

| Archetype | Control | Treated |
|---|---|---|
| affiliation_with_entity | 1,622 | 446 |
| content_generation | 759 | 249 |
| learning_perspective_broadening | 698 | 191 |
| social_support | 260 | 100 |
| topical_qa | 139 | 57 |

## 2. Outcome descriptives

**Treated vs. control, all panel-months:**

| Outcome | Group | N | Mean | Median | SD |
|---|---|---|---|---|---|
| unique_active_users | control | 93,906 | 2,408 | 754 | 5,779 |
| unique_active_users | treated | 28,161 | 4,023 | 858 | 27,758 |
| n_posts | control | 93,906 | 1,043 | 334 | 4,672 |
| n_posts | treated | 28,161 | 1,489 | 380 | 7,325 |
| n_comments | control | 93,906 | 8,998 | 2,003 | 25,396 |
| n_comments | treated | 28,161 | 15,994 | 2,361 | 128,488 |

**Treated units only, own pre- vs. post-ban months:**

| Outcome | Period | N | Mean | Median | SD |
|---|---|---|---|---|---|
| unique_active_users | pre | 14,401 | 2,870 | 615 | 17,945 |
| unique_active_users | post | 13,760 | 5,229 | 1,203 | 35,173 |
| n_posts | pre | 14,401 | 1,065 | 298 | 5,186 |
| n_posts | post | 13,760 | 1,934 | 477 | 9,016 |

Raw means rise post-ban for treated units — this is **not** the causal estimate (no
counterfactual, no covariate adjustment, mechanically confounded with cohort composition
and calendar time). It is included only as a descriptive anchor; §3 is the actual DiD
estimate.

**Covariate balance** (unit-level, unconditional — matches `covariate_balance.ipynb`):

| Covariate | Control mean | Treated mean |
|---|---|---|
| age_years | 7.72 | 8.13 |
| over18 | 0.204 | 0.200 |
| is_restricted | 0.0078 | 0.0067 |

Balanced without adjustment (consistent with the "ok" SMD verdicts already on record);
`age_years` and `over18` are the two carried into the DiD's `xformla` regardless.

## 3. Point estimate — Callaway–Sant'Anna staggered DiD, overall ATT

Doubly-robust `att_gt(xformla = ~ age_years + over18, control_group = "notyettreated",
biters = 1000)`, aggregated to the overall ATT (`aggte(type = "group")`). Full
specification in `scripts/R/03_analyze.R`; source table
`scripts/R/_outputs/att_summary_table.csv`.

| Archetype | Outcome | ATT | SE | 95% CI | Pre-trend Wald *p* |
|---|---|---|---|---|---|
| **pooled** | unique_active_users | **−59.2** | 155.9 | [−364.8, 246.5] | ≈0 |
| **pooled** | n_posts | **40.7** | 120.8 | [−196.0, 277.4] | ≈0 |
| pooled | n_comments | −1,029.8 | 1,524.7 | [−4,018.3, 1,958.7] | ≈0 |
| affiliation_with_entity | unique_active_users | −42.6 | 200.4 | [−435.3, 350.1] | ≈0 |
| affiliation_with_entity | n_posts | 108.1 | 55.4 | [−0.4, 216.7] | ≈0 |
| content_generation | unique_active_users | 239.97 | 312.9 | [−373.3, 853.3] | ≈0 |
| content_generation | n_posts | **178.1** | 65.4 | **[49.8, 306.3]** | ≈0 |
| learning_perspective_broadening | unique_active_users | −412.7 | 722.7 | [−1,829.2, 1,003.7] | ≈0 |
| learning_perspective_broadening | n_posts | −302.7 | 651.0 | [−1,578.6, 973.2] | ≈0 |
| social_support | unique_active_users | 235.7 | 382.8 | [−514.6, 986.0] | n/a (too small to test) |
| social_support | n_posts | 154.9 | 139.9 | [−119.2, 429.1] | n/a |
| topical_qa | unique_active_users | −888.2 | 763.8 | [−2,385.2, 608.8] | n/a |
| topical_qa | n_posts | −28.0 | 82.3 | [−189.3, 133.4] | n/a |

**Headline pooled point estimate:** essentially a **null result** on both primary
outcomes — ATT statistically indistinguishable from zero for `unique_active_users`
(−59.2, CI crosses 0 by a wide margin) and for `n_posts` (40.7, same). The only cell that
is naively significant at the archetype level is `content_generation` × `n_posts`
(ATT = 178.1, CI [49.8, 306.3] excludes 0) — positive, i.e. *more* posting after the ban,
concentrated in the AI-content-generation archetype.

## 4. Robustness: does the point estimate hold under a longer pre-period?

The primary window starts `2022-12`. As a check that the pattern above isn't an artifact
of that specific start date, `scripts/R/extended_window_overall_att.R` reruns the same
overall-ATT spec (`xformla = ~ age_years + over18`, not-yet-treated controls, 1,000
bootstrap iterations) on the **extended window** (`2022-06` start, 6 extra months of
pre-period) already used throughout this session's pre-trends diagnostics. Point
estimates only — no HonestDiD/Wald re-check in this pass (that machinery already ran on
this window earlier and is what found the violation is *worse*, not better, under the
longer pre-period — see §5).

| Outcome | Group | Primary window (`2022-12`) ATT [95% CI] | Extended window (`2022-06`) ATT [95% CI] |
|---|---|---|---|
| unique_active_users | pooled | −59.2 [−364.8, 246.5] | −35.1 [−323.8, 253.7] |
| n_posts | pooled | 40.7 [−196.0, 277.4] | 90.5 [−133.9, 315.0] |
| n_posts | affiliation_with_entity | 108.1 [−0.4, 216.7] | 193.2 [−52.4, 438.8] |
| n_posts | **content_generation** | **178.1 [49.8, 306.3]** | **155.0 [28.5, 281.5]** |
| n_posts | learning_perspective_broadening | −302.7 [−1,578.6, 973.2] | −397.7 [−1,639.3, 843.8] |
| n_posts | social_support | 154.9 [−119.2, 429.1] | 518.9 [−529.6, 1,567.4] |
| n_posts | topical_qa | −28.0 [−189.3, 133.4] | −47.4 [−217.0, 122.3] |

**Pattern holds.** Pooled stays a null result on both primary outcomes under the longer
pre-period, and `content_generation × n_posts` stays the one archetype cell that excludes
zero (155.0, CI [28.5, 281.5]) — same sign, similar magnitude, still significant. Nothing
in the headline pattern flips moving the window back 6 months. Full comparison table:
`scripts/R/_outputs/extended_window_overall_att/extended_window_overall_att_summary.csv`.

## 5. The caveat this table needs before it means anything

**Pre-trend Wald test rejects joint parallel trends at *p*≈0** for the pooled sample and
every archetype large enough to test. This is the design-credibility problem already
raised with you in three prior briefings and logged in full technical detail in
`scripts/R/_outputs/did_credibility_verdict.md`:

- `advisor_briefing_2026-07-28_taxonomy-and-estimation-design.md`
- `advisor_briefing_2026-08-04_pretrends-investigation-summary.md`
- `advisor_briefing_2026-08-04_iv-exposure-instrument-proposal.md`
- `advisor_briefing_2026-08-04_shift-share-iv-design-sketch.md`

Nine robustness checks plus two fully-built IV strategies (shift-share, Freyaldenhoven–
Hansen–Shapiro 2019) have been tried since; none resolves it (most recently: FHS's
auxiliary-covariate approach passed the *relevance* bar but failed the *same-confound*
substantive requirement, including under an archetype-specific re-check — logged
2026-08-06). That investigation is intentionally **not** repeated here — this document is
the "what does the point estimate look like" request, set apart from it per your
instruction. But the number above should be read as **descriptive, not causal**, until
that design problem is resolved or the paper's claims are reframed.

## For discussion

1. This is the point estimate as requested — pooled null on both primary outcomes,
   one positive archetype-level signal (`content_generation` × `n_posts`) consistent with
   the pattern already flagged in the 2026-08-04 briefing.
2. That signal is not a short-window artifact — it survives extending the pre-period 6
   months earlier (§4).
3. The pre-trends caveat above is unchanged from prior briefings — nothing new to decide
   here, just carried forward so this table isn't read in isolation.
4. Next step is your call: keep pushing on identification (IV, IV reframing, honest
   weaker claims) per the open items in the 2026-08-04 briefings, or treat this as
   sufficient grounds to pause and discuss direction before more implementation time goes
   in.
