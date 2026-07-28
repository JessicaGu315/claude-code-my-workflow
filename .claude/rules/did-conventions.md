---
paths:
  - "**/*did*.R"
  - "**/*did*.do"
  - "**/*event*study*.R"
  - "**/*att_gt*.R"
  - "**/*csdid*.do"
  - "**/*drdid*"
  - "**/*did2s*.R"
  - "scripts/**/*did*.qmd"
---

# DiD / Event-Study Conventions

Methodological standards for difference-in-differences and event-study work, covering two estimator families: **Callaway & Sant'Anna (2021)** / Sant'Anna & Zhao (2020) / Roth, Sant'Anna, Bilinski & Poe (2023, *"What's Trending in DiD?"*), and **Gardner (2022)** two-stage DiD ("Two-Stage Differences in Differences", `did2s` package). The skill [`/did-event-study`](../skills/did-event-study/SKILL.md) implements this; this rule keeps any DiD work in the repo consistent with it.

**The governing principle (from the DiD-vault audit standard): the paper and the original author code are the source of truth; translated wrappers and printed numbers are derived artifacts to be verified against them.** If a result looks implausible, debug the wrapper — sample, weights, clustering, data construction, software engine, target mapping — *before* interpreting it.

The Callaway–Sant'Anna defaults below reflect **Pedro Sant'Anna's sign-off** (2026-06-09).

## Estimator family selection — HARD

Both families target the same class of problem — staggered/absorbing binary treatment, heterogeneous treatment effects, avoiding the negative-weighting bias of naive TWFE — but differ in mechanics and what they buy you:

| | Callaway–Sant'Anna (`did`/`DRDID`) | Gardner (2022) two-stage DiD (`did2s`) |
|---|---|---|
| Core idea | Group-time ATTs `ATT(g,t)` via doubly-robust 2×2 comparisons, then aggregated | Partial out unit+time FE (and covariates) from **untreated observations only**, then regress residuals on treatment/event-time indicators |
| Covariates | `xformla`, doubly robust (IPT + WLS) | Included in the first-stage FE regression |
| Control group | `notyettreated` (default) or `nevertreated` | Implicit: first stage is estimated on never-treated + not-yet-treated (pre-period) observations only |
| Inference | Multiplier bootstrap, uniform bands | Two-stage-aware SEs (do **not** use naive OLS SEs on stage-2 alone — they ignore stage-1 estimation uncertainty); `did2s` computes this correctly |
| Sensitivity tooling | `HonestDiD`, `didFF` | Report HonestDiD-style sensitivity by comparing to the CS estimate |

**There is no repo-wide default family — each project declares its headline estimator in its own `CLAUDE.md`.** Whichever family is not the headline still runs as the **mandatory robustness cross-check**, never omitted. Document both in the passport ([`replication-protocol.md`](replication-protocol.md)); if they diverge materially, that divergence is itself a diagnostic (heterogeneity, functional form, or a coding bug in one wrapper — debug before interpreting, per the governing principle above).

## Data & coding — HARD (both families)
- Data MUST be **LONG**: one row per unit-period.
- These estimators are **staggered-adoption / absorbing only** — once treated, always treated. No reversal.
- No-anticipation: pre-period outcomes for eventually-treated units must not respond to future treatment.

### Callaway–Sant'Anna coding
- `gname` (group) = the **first period a unit is treated**; **never-treated coded EXACTLY `0`**.
- `idname` must be **time-invariant and numeric**, and **unique within each period**. **Check panel balance before any `panel = TRUE` estimation** — unbalanced or duplicate-`(id,period)` data errors in `DRDID`/`did` or silently changes the estimand (balancing drops attriters → a different target). For the full-sample textbook 2×2, use `panel = FALSE` with a row-unique id.
- `ATT(g,t)` is identified only for `t ≥ g`; `t < g` estimates are **pseudo-ATTs for pre-testing only** (valid only under no-anticipation).

### Gardner 2SDiD coding
- Need a treatment indicator (0/1, absorbing) and, for the event-study form, a relative-time variable (event time = calendar period − first-treated period; undefined/NA for never-treated).
- First-stage sample = **untreated observations only** (never-treated, plus not-yet-treated units' pre-treatment periods) — verify this filter before estimating; leaking treated observations into stage 1 reintroduces the TWFE contamination the estimator exists to avoid.

## Callaway–Sant'Anna estimator — HARD
- **Doubly robust is the default:** `did::att_gt(est_method = "dr")`, `DRDID::drdid(estMethod = "imp")` (IPT propensity score + WLS outcome regression — doubly robust for *inference*). `est_method` matters only when covariates are included.
- 2×2 → `DRDID::drdid`; multi-period/staggered → `did::att_gt` (which calls `drdid` internally per `ATT(g,t)`).
- Continuous dose → `contdid::cont_did` (`dname` time-invariant, its **real** value pre-treatment, **not 0**). *ALPHA — API may change; no covariates/RC/unbalanced/time-varying-dose yet.*
- Covariates must be **time-invariant / baseline** (time-varying → use the base-period value; never condition on post-treatment / treatment-affected covariates).
- DRDID convention: always `cbind(1, covariates)`.
- **Control group:** `notyettreated` is the default for staggered designs (a larger, time-varying comparison; it imposes stronger cross-group PT — "no free lunch"); use `nevertreated` for a clean 2×T design. **Never use already-treated units as controls** under heterogeneity (the source of "forbidden comparisons").
- **Inference:** multiplier bootstrap with **uniform/simultaneous** bands (`bstrap = TRUE, cband = TRUE`, `biters ≥ 1000`; **25000** for publication) — never ship pointwise-only bands as the headline. `set.seed(...)` before any estimation. `clustervars ≤ 2`, one must equal `idname`. Report design-relevant weights (`weightsname`) AND report results weighted *and* unweighted.

## Gardner (2022) 2SDiD estimator — HARD
- **Package:** `did2s::did2s()` (Butts & Gardner). Never hand-roll the two-stage residualization — the package's SE correction accounts for first-stage estimation uncertainty; a manual "regress, save residuals, regress again" replica understates SEs.
- **Stage 1** (`first_stage` argument): partial out unit + time fixed effects (and any time-invariant/baseline covariates) using **only untreated observations** — `did2s` enforces this via the treatment indicator you pass in, but confirm the filter matches the "untreated observations only" rule above before trusting output.
- **Stage 2** (`second_stage` argument): regress the stage-1 residuals (computed for *all* observations, treated included) on the treatment indicator for a single ATT, or on event-time dummies (`i(rel_year, ref = -1)`-style) for the dynamic/event-study specification.
- **Clustering:** cluster at `idname` (the unit level) via the `cluster_var` argument — same unit-level default as the CS family.
- **Control group is implicit**, not chosen: the first-stage sample *is* the control group (never-treated + not-yet-treated pre-periods). There is no `notyettreated`/`nevertreated` switch — if you need that choice made explicit, that's a signal to run the CS-family estimate instead/alongside.
- **Event-study reference period:** normalize to the period immediately before treatment (`ref = -1`), matching the CS-family convention so the two are visually comparable on the same plot.
- **Robustness pairing:** always report the non-headline family's Overall ATT alongside the headline estimate (see "Estimator family selection" above) — which family is headline for a given project is declared in that project's `CLAUDE.md`, not hardcoded here.

## Aggregation & reporting — HARD
- **Always aggregate;** never present the full `ATT(g,t)` matrix as the result. Pass `type` explicitly to `aggte()`; **avoid `type = "simple"`** (overweights early-treated).
- Headline = **Overall ATT from `aggte(type = "group")`**; dynamics = `type = "dynamic"`; per-period = `type = "calendar"`.
- Event-study plots show **both** simultaneous and pointwise bands. Map every table/figure to its generating script + line.

## Diagnostics — HARD (none skippable)
- **Pre-trends is a PRE-TEST, not a test** — *evidence on credibility*, never proof. Do **NOT** pre-test with a TWFE event study (it can reject PT under selective timing even when it holds); use the `ATT(g,t)` pre-test (CS) or the pre-period event-time coefficients from `did2s` (Gardner) — either way, report it as evidence, not proof.
- **Sensitivity is robustness, not a gate:** report **HonestDiD** (Rambachan & Roth) breakdown values and **`didFF`** functional-form sensitivity (parallel trends is **not** invariant to levels vs logs). Formal sensitivity should be standard practice, paired with substantive reasoning about plausible confounders.
- Confirm `att_gt(est_method = "reg")` matches the TWFE event study in simple cases, so divergence is attributable to *design* (negative weights), not a coding bug.
- **Gardner vs. CS divergence check:** run both estimators on the headline specification; a large gap is itself a diagnostic (treatment-effect heterogeneity interacting with each estimator's implicit weighting, or a data/wrapper bug) — debug before interpreting.

## Verification — HARD
- **R is the benchmark for the estimators.** His R packages (`did`/`DRDID`/`didFF`/`contdid`) are the canonical implementations — **Stata (`csdid`/`drdid` via `asinr` = "as in R") and Python ports must reproduce R** to `abs_diff < 1e-6` on point estimate AND analytic SE (bootstrap-SE and cosmetic graphing differences excepted). For Gardner 2SDiD, `did2s` (R) is the canonical implementation; benchmark any Stata/Python port the same way.
- **Replicating a published paper is a separate check:** translate from, and verify against, *that paper's* original author code (often Stata) — there, the paper's author code is the truth for its numbers. Benchmark against the actual `esttab`/`outreg` outputs, not printed numbers; match to `1e-6`, loosening only deliberately and documented.
- "Replication first — match original numbers before extending."

## Pitfalls — DON'T
- ❌ Read pre-trends (or anything) off **dynamic TWFE** event-study coefficients under staggered timing.
- ❌ Use **already-treated** units as controls (CS family) / leak treated observations into the `did2s` first stage (Gardner family) — the same mistake in each estimator's own vocabulary.
- ❌ **Over-read pre-trends** — condition the analysis on "passing" a pre-test, or treat passing as proof of PT.
- ❌ Wrong **clustering** level (cluster where treatment is independently assigned).
- ❌ Ignore **functional form** — PT in levels ≠ PT in logs.
- ❌ Present **`type = "simple"`** or the raw `ATT(g,t)` matrix as the headline.
- ❌ Condition on **post-treatment / treatment-affected covariates** ("bad controls").
- ❌ **Hand-roll the Gardner two-stage residualization** instead of using `did2s` — the naive replica gets the point estimate right but the SEs wrong.
- ❌ Interpret an implausible number before **debugging the wrapper**.

## Cross-references
- [`.claude/skills/did-event-study/SKILL.md`](../skills/did-event-study/SKILL.md) — the pipeline.
- [`.claude/rules/replication-protocol.md`](replication-protocol.md) · [`.claude/rules/r-code-conventions.md`](r-code-conventions.md) · [`.claude/rules/simulation-conventions.md`](simulation-conventions.md).
- Canonical resources: <https://psantanna.com/did-resources/> (the JEL Practitioner's Guide, *What's Trending*, the course, all Callaway–Sant'Anna packages); Gardner, J. (2022), "Two-Stage Differences in Differences" (working paper); `did2s` package (Butts & Gardner) documentation.
