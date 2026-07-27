# `scripts/R/` — Reproducibility-first analysis template

This directory ships a numbered-script template for **reproducible** data analysis. Every script has one responsibility; all orchestration happens through `00_run_all.R`.

## Conventions

- **Run everything from `00_run_all.R`** — never source mid-pipeline scripts individually unless you're debugging.
- **Paths via [`here::here()`](https://here.r-lib.org/)** — never `setwd()`. The project root is the git repo root.
- **Fixed seed** set once in `00_run_all.R`: `set.seed(20260413)`. No script re-seeds locally (INV-9: seed set once) — none of 01–05 currently perform a stochastic operation; if one is added later, it should rely on the seed already set in `00_run_all.R`, not re-seed itself. Change the seed only with a recorded reason in the session log.
- **`sessionInfo()` written to `scripts/R/_outputs/sessionInfo.txt`** at the end of `00_run_all.R` so reviewers can verify the environment.
- **Outputs to `scripts/R/_outputs/`** — tables (`*.tex`), figures (`*.pdf`, `*.svg`), and RDS snapshots (`*.rds`). Directory is `.gitignore`d in most setups; decide per-project.
- **No hardcoded absolute paths anywhere.** `/review-r` enforces this.
- **Log package versions** either via `renv` (recommended) or a `DESCRIPTION` file at repo root.

## Files

| Script | Responsibility |
| --- | --- |
| `00_run_all.R` | Orchestrator. Sources 01–05 in order, writes `sessionInfo()`, prints timing. |
| `01_load.R` | Read raw data into data frames. No transformations. |
| `02_clean.R` | Type coercion, missingness handling, join logic, derived columns. Saves `county_month.rds`/`restaurant_panel.rds`. |
| `03_analyze.R` | As of 2026-07-27: descriptive/diagnostic statistics only (no regression yet — see `quality_reports/plans/`). Saves `eda_results.rds`. |
| `04_tables.R` | Summary-statistics table → `.tex`/`.html`. |
| `05_figures.R` | `ggplot2` figures → PDF + PNG + SVG. |

## First-time setup

Hard dependencies (pipeline fails loudly if missing):

```r
# From the R console, at the repo root
install.packages(c("here", "ggplot2"))       # required — pipeline won't run without these
```

Optional but recommended:

```r
install.packages(c("svglite", "renv"))        # svglite = SVG figures for Quarto; renv = version pinning
renv::init()                                  # capture current package versions if you want a lockfile
```

Why the split? `here` + `ggplot2` are load-bearing: without them the pipeline either can't resolve paths or can't build the documented `fig_main.pdf`. `svglite` is optional — if absent, `05_figures.R` emits a **warning** and skips `fig_main.svg`. Quarto slides that reference the SVG will fail to render that figure; Beamer slides (PDF only) are unaffected.

Then run:

```r
source("scripts/R/00_run_all.R")
```

Expected outputs in `scripts/R/_outputs/` (current pipeline, 2026-07-27):

| File | Condition |
| --- | --- |
| `county_month.rds`, `restaurant_panel.rds` | Always (from `02_clean.R`) |
| `eda_results.rds` | Always (from `03_analyze.R`) |
| `tables/table_summary_stats.tex`, `.html`, `panel_facts.txt` | Always |
| `figures/fig01–fig04*.pdf`, `.png` | Always |
| `figures/fig01–fig04*.svg` | Only if `svglite` is installed |
| `sessionInfo.txt` | Always |

Verify:

```r
list.files("scripts/R/_outputs/")
```

## Reviewing

`/review-r scripts/R/03_analyze.R` runs the R code-review agent. `/audit-reproducibility` (when shipped) will verify fixed seeds, no absolute paths, sessionInfo capture, and that `00_run_all.R` actually regenerates all outputs.

## Removing this template

Once you have your own analysis, the scripts 01–05 become yours. Delete this README (or rewrite it for your project). Keep `00_run_all.R` — the convention is the part that matters.
