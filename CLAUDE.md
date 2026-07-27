# CLAUDE.MD -- Academic Project Development with Claude Code

**Project:** Yelp Penetration & Product Variety
**Branch:** main

Studies how Yelp platform penetration affects restaurant market outcomes — especially product variety — combining a micro-founded theoretical model with a staggered difference-in-differences empirical strategy (Gardner 2022 two-stage DiD). Primary dataset: `Data/regdata0626_variety.csv` (restaurant tax-license + Yelp/Google panel, gitignored — see `Data/README.md` for provenance and schema).

---

## Core Principles

- **Plan first** -- enter plan mode before non-trivial tasks; save plans to `quality_reports/plans/`
- **Verify after** -- compile/render and confirm output at the end of every task
- **Single source of truth** -- the LaTeX manuscript (`Paper/manuscript.tex`, once writing starts) is authoritative; any slides built later for talks derive from it, never the reverse
- **Quality gates** -- nothing ships below 80/100
- **[LEARN] tags** -- when corrected, save `[LEARN:category] wrong → right` to [MEMORY.md](MEMORY.md)
- **Working mode** -- plan-first for non-trivial tasks; once a plan is approved, execute autonomously via the relevant skill and only interrupt for genuine ambiguity or a decision that's the user's to make. First few sessions: check in more often while the workflow beds in, then taper.

Cross-session context lives in [MEMORY.md](MEMORY.md); past plans, specs, and session logs are in [quality_reports/](quality_reports/).

---

## Folder Structure

```
product-variety/
├── CLAUDE.md                    # This file
├── .claude/                     # Rules, skills, agents, hooks
├── Bibliography_base.bib        # Centralized bibliography
├── Data/                        # Raw panel data (gitignored — see Data/README.md)
├── Paper/                       # Manuscript .tex (created when writing starts) — the SSOT
├── Figures/                     # Figures and images (publication-ready, from scripts/R/05_figures.R)
├── scripts/R/                   # Data pipeline: load → clean → analyze → tables → figures
├── quality_reports/             # Plans, session logs, merge reports, decision records
├── explorations/                # Research sandbox (see rules)
├── templates/                   # Session log, quality report templates
├── master_supporting_docs/      # Papers and existing slides (background reading)
├── Preambles/header.tex         # LaTeX headers (shared by Paper/ and any Slides/)
├── Slides/, Quarto/, docs/      # Optional — only if a talk/teaching deck is built later; not the default workflow
```

---

## Commands

```bash
# LaTeX (3-pass, XeLaTeX only) — run from the manuscript's directory (e.g. Paper/)
TEXINPUTS=../Preambles:$TEXINPUTS xelatex -interaction=nonstopmode manuscript.tex
BIBINPUTS=..:$BIBINPUTS bibtex manuscript
TEXINPUTS=../Preambles:$TEXINPUTS xelatex -interaction=nonstopmode manuscript.tex
TEXINPUTS=../Preambles:$TEXINPUTS xelatex -interaction=nonstopmode manuscript.tex

# R data pipeline (day-to-day empirical work)
Rscript scripts/R/00_run_all.R     # orchestrates 01_load -> 02_clean -> 03_analyze -> 04_tables -> 05_figures
# or drive it via the /data-analysis skill for the full explore -> clean -> regress -> tables/figures workflow

# Quality score
python scripts/quality_score.py Paper/manuscript.tex

# Deploy Quarto to GitHub Pages (only if a talk deck exists)
./scripts/sync_to_docs.sh <deck-name>

# Surface-count sync (README ↔ CLAUDE.md ↔ guide ↔ landing page)
./scripts/check-surface-sync.sh
```

**Beamer/Quarto assets** (`Slides/`, `Quarto/`, custom environments, CSS classes): only relevant if a presentation or teaching deck is built later. See `/create-lecture`, `/translate-to-quarto`, `/slide-excellence` when that need arises — no slide-specific config is maintained here while the paper is the only deliverable.

---

## Quality Thresholds (advisory)

| Score | Checkpoint | Meaning |
|-------|------|---------|
| 80 | Commit | Good enough to save |
| 90 | PR | Ready for deployment |
| 95 | Excellence | Aspirational |

Enforced by `/commit` (halts + asks for override) **and** — once you run `./scripts/install-hooks.sh` — by a real git pre-commit hook (`.githooks/pre-commit`) that runs the surface-sync + quality (≥80) gates on every commit. Bypass sparingly with `SKIP_QUALITY_GATE=1` or `--no-verify`.

---

## Skills Quick Reference

The full table of all skills lives in [README.md](README.md#skills-claudeskills). Most-used, by workflow, for this project:

- **Empirical strategy:** `/did-event-study` (Gardner 2022 2SDiD — see [`.claude/rules/did-conventions.md`](.claude/rules/did-conventions.md) — and Callaway–Sant'Anna as a robustness cross-check) `/data-analysis` `/simulation-study` `/power-analysis`
- **Reproducibility:** `/audit-reproducibility` `/capture-environment` `/replication-package` `/disclosure-check` `/diagnose`
- **Paper / writing:** `/interview-me` `/lit-review` `/research-ideation` `/review-paper` (`--peer`) `/seven-pass-review` `/respond-to-referees` `/verify-claims` `/proofread` `/humanize` `/submission-disclosures`
- **Code review:** `/review-r`
- **Meta / workflow:** `/commit` `/learn` `/checkpoint` `/context-status` `/deep-audit` `/coauthor-brief` `/triage-inbox`
- **If a talk/teaching deck is later needed:** `/create-lecture` `/compile-latex` `/deploy` `/qa-quarto` `/slide-excellence` `/translate-to-quarto`

Stata (`/stata-replication`), R packages (`/r-package-check`), TikZ (`/extract-tikz`, `/new-diagram`), and more — see the README for the complete index.

---

## Current Project State

| Component | Status | Notes |
| --- | --- | --- |
| Theory model | **Finalized** | `explorations/theory-model/theory_model_v1.md` — discrete entry + cuisine-type choice (Mazzeo/Seim), `V_ct` single-peaked / `HHI_ct` U-shaped in `yelp_penetration` |
| Empirical strategy | Design pending | Gardner (2022) 2SDiD confirmed as estimator; discretizing the continuous `yelp_penetration` dose into a staggered binary treatment is still open (see theory model §11) |
| Data pipeline | **EDA + cleaning run** | `scripts/R/00_run_all.R` runs end-to-end against real data: 36,496 county-months, 1.62M restaurant-months. No regression yet (deferred pending the estimator-design decision above). Outputs in `scripts/R/_outputs/` |
| Manuscript | Not started | Will live in `Paper/manuscript.tex` once drafting begins |

*(Sample `HelloWorld.tex`/`HelloWorld.qmd` demo files remain in `Slides/`/`Quarto/` from the template — harmless, can be deleted whenever a slide deck is confirmed unnecessary.)*
