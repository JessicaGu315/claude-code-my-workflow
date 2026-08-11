# CLAUDE.MD -- Academic Project Development with Claude Code

<!-- HOW TO USE: Replace [BRACKETED PLACEHOLDERS] with your project info.
     Customize Beamer environments and CSS classes for your theme.
     Keep this file under ~150 lines — Claude loads it every session.
     See the guide at docs/workflow-guide.html for full documentation. -->

**Project:** Reddit AI-Ban Policy: Causal Effects on User Engagement
**Institution:** University of Illinois Urbana-Champaign
**Branch:** main

---

## Core Principles

- **Plan first** -- enter plan mode before non-trivial tasks; save plans to `quality_reports/plans/`
- **Verify after** -- run/render and confirm output at the end of every task
- **Single source of truth** -- `scripts/R/` produces every reported number; the manuscript never hand-edits a result (see `replication-protocol.md`'s `passport.yaml` claims-provenance chain)
- **Quality gates** -- nothing ships below 80/100
- **[LEARN] tags** -- when corrected, save `[LEARN:category] wrong → right` to [MEMORY.md](MEMORY.md)

Cross-session context lives in [MEMORY.md](MEMORY.md); past plans, specs, and session logs are in [quality_reports/](quality_reports/).

---

## Folder Structure

```
my-project/
├── CLAUDE.MD                    # This file
├── .claude/                     # Rules, skills, agents, hooks
├── scripts/R/                   # DiD analysis pipeline (00_run_all.R … 05_figures.R)
├── explorations/                # Research sandbox for alternative specs/estimators (see rules)
├── quality_reports/              # Plans, specs, session logs, passports, merge reports
├── templates/                   # Session log, quality report, passport, journal-profile templates
├── Bibliography_base.bib        # (dormant — Beamer/Quarto scaffolding, unused by this project)
├── Figures/                     # (dormant — same)
├── Preambles/header.tex         # (dormant — same)
├── Slides/                      # (dormant — same)
├── Quarto/                      # (dormant — same)
├── docs/                        # (dormant — same)
└── master_supporting_docs/      # (dormant — same)
```

The seven folders marked "dormant" are unused Beamer/Quarto lecture-slide scaffolding inherited from the template fork. Left in place (nothing deleted) but not part of this project's active workflow.

---

## Commands

```bash
# Run the full DiD analysis pipeline
Rscript scripts/R/00_run_all.R

# Quality score (R scripts)
python scripts/quality_score.py scripts/R/03_analyze.R

# Numeric-claims audit (manuscript vs. scripts/R/_outputs/)
# — see /audit-reproducibility

# One-time: activate the pre-commit quality gate
./scripts/install-hooks.sh

# Nightly reproducibility-drift check
./scripts/nightly-repro-check.sh
```

<details>
<summary>Legacy (slide-deck) commands — inactive for this project</summary>

```bash
# LaTeX (3-pass, XeLaTeX only)
cd Slides && TEXINPUTS=../Preambles:$TEXINPUTS xelatex -interaction=nonstopmode file.tex
BIBINPUTS=..:$BIBINPUTS bibtex file
TEXINPUTS=../Preambles:$TEXINPUTS xelatex -interaction=nonstopmode file.tex
TEXINPUTS=../Preambles:$TEXINPUTS xelatex -interaction=nonstopmode file.tex

# Deploy Quarto to GitHub Pages
./scripts/sync_to_docs.sh LectureN

# Palette sync (LaTeX ↔ SCSS)
./scripts/check-palette-sync.sh
```

</details>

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

The full table of all skills lives in [README.md](README.md#skills-claudeskills). Most-used, by workflow:

- **Data / reproducibility:** `/data-analysis` `/did-event-study` `/simulation-study` `/audit-reproducibility` `/diagnose` `/replication-package` `/capture-environment` `/power-analysis` `/disclosure-check`
- **Papers / review:** `/review-paper` (`--peer MKTSCI` / `--peer MGMTSCI`) `/seven-pass-review` `/respond-to-referees` `/verify-claims` `/proofread` `/humanize` `/submission-disclosures`
- **Research / writing:** `/interview-me` `/lit-review` `/research-ideation` `/preregister` `/grant-proposal` `/data-management-plan`
- **Meta / workflow:** `/commit` `/learn` `/new-skill` `/checkpoint` `/context-status` `/deep-audit` `/coauthor-brief` `/triage-inbox`
- **Slides / teaching (inactive for this project):** `/create-lecture` `/compile-latex` `/deploy` `/qa-quarto` `/slide-excellence` `/syllabus` `/teach-from-paper` `/scaffold-exercises`

Stata (`/stata-replication`), R packages (`/r-package-check`), TikZ (`/extract-tikz`, `/new-diagram`), and more — see the README for the complete index.

---

## Beamer Custom Environments

Not used in this project (no Beamer decks).

## Quarto CSS Classes

Not used in this project (no Quarto slides).

---

## Current Project State

*(Last synced with `scripts/R/_outputs/did_credibility_verdict.md` and repo history: 2026-08-11.)*

| Stage | Status | Notes |
| --- | --- | --- |
| Research spec | Done (2026-07-25) | `quality_reports/research_spec_reddit_ai_ban.md` via `/interview-me`; hypothesis is heterogeneous/sign-varying by subreddit type, not a single-sign ATE |
| Data | Done, cleaned | 1,238 treated subreddits (primary-analysis count after sample-window exclusions; 1,329 is the full clean treated count pre-exclusion, 1,782 raw) |
| Analysis (`scripts/R/00_run_all.R` … `05_figures.R`) | Primary run done; **identification blocked** | Callaway–Sant'Anna via `/did-event-study`; pooled ATT on primary panel is a null result. Pre-trend violation survives 9 robustness checks + 3 identification strategies (shift-share ×2 designs, FHS) — all fail downstream checks as of 2026-08-10. See `did_credibility_verdict.md` before citing any point estimate as a finding |
| Manuscript | Not started | Target journals: Marketing Science, Management Science |
| Replication package | Not started | Via `/replication-package`, gated on `/audit-reproducibility` |
