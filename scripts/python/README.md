# `scripts/python/` — Python preprocessing steps

Python-side preprocessing that feeds the R pipeline (`scripts/R/`), for tasks
where a Python library is the standard tool (e.g. sentence embeddings) rather
than something worth wrapping via reticulate.

## Files

| Script | Responsibility |
| --- | --- |
| `classify_subreddit_type.py` | Embedding-based zero-shot subreddit-type taxonomy (knowledge/help, creative/meme, AI-reliant, other). See `quality_reports/decisions/2026-07-27_subreddit-type-taxonomy-method.md`. |
| `build_outcome_panel.py` | Parses the raw `{subreddit}_comments.zst`/`_submissions.zst` dumps into the subreddit x month outcome panel (post/comment volume, unique posters/commenters/active users, deleted/removed flags, AutoModerator excluded). Run locally against `data/raw/subreddit sample/` for testing; `run_outcome_panel.sbatch` runs it at full scale on the Illinois Campus Cluster. |

## First-time setup

```bash
pip install -r scripts/python/requirements.txt
```

## Usage

```bash
# Phase A: embed the full valid-metadata universe, score similarity to each
# category prototype, write a spot-check sample for tau calibration.
python scripts/python/classify_subreddit_type.py

# Phase B: after eyeballing data/processed/subreddit_taxonomy_spotcheck.csv
# and picking a threshold, apply it to produce final category labels.
python scripts/python/classify_subreddit_type.py --tau 0.4
```

Outputs go to `data/processed/` (gitignored — regenerable from `data/raw/metadata_full.jsonl`).

```bash
# Local test, against the 5-subreddit sample in data/raw/subreddit sample/
python scripts/python/build_outcome_panel.py --workers 4

# Full-scale run on the Illinois Campus Cluster (see run_outcome_panel.sbatch
# for the sbatch wrapper — fill in --account/--partition, then):
sbatch scripts/python/run_outcome_panel.sbatch
```

`build_outcome_panel.py` needs `aria2_selection_manifest.csv` (or `--no-file-manifest`)
to resolve real, case-preserved on-disk filenames — subreddit lists like
`download_subreddit_list.csv` are lowercased, which only matches actual files by
accident on a case-insensitive filesystem (Windows/macOS), not on the cluster's
case-sensitive one.
