#!/bin/bash
# SLURM job: extract subreddit x month AI-content-mention frequency from the
# full raw Pushshift-derived comments+submissions dump on the Illinois
# Campus Cluster. Sibling job to run_outcome_panel.sbatch -- same input
# corpus, same file-manifest resolution, different (lighter) per-record work
# (regex match vs. full aggregation), so expect a similar or somewhat
# shorter walltime.
#
# FILL IN before submitting:
#   --account   : your ICC allocation/project name
#   --partition : your allocation's partition
#
# Pilot validated locally (2026-08-04) on the 5-subreddit test sample:
# 101,882 posts / 1,126,614 comments scanned, ~0.02% AI-keyword hit rate on
# non-AI-focused test subreddits (Rekordbox, CAguns, etc.) -- confirms the
# extraction logic works and isn't wildly over/under-matching. Real
# treated-unit subreddits should show a meaningfully higher rate if the
# mechanism hypothesis holds.
#
# Submit with:  sbatch scripts/python/run_ai_mentions.sbatch

#SBATCH --job-name=reddit_ai_mentions
#SBATCH --account=<YOUR_ALLOCATION>
#SBATCH --partition=<YOUR_PARTITION>
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=64G
#SBATCH --time=04:00:00
#SBATCH --output=logs/ai_mentions_%j.out
#SBATCH --error=logs/ai_mentions_%j.err

set -euo pipefail
mkdir -p logs

module load python/3.11 2>/dev/null || true
python -m pip install --user -q zstandard pandas

REPO_DIR="${REPO_DIR:-$HOME/my-project}"
DATA_DIR="/projects/illinois/cob/ba/ybao/zhen/reddit/treatment_control_submcomments"

python "$REPO_DIR/scripts/python/extract_ai_mentions.py" \
    --input-dir "$DATA_DIR" \
    --file-manifest "$REPO_DIR/data/processed/aria2_selection_manifest.csv" \
    --output "$REPO_DIR/data/processed/ai_mentions_full.csv" \
    --start-month 2022-06 --end-month 2025-02 \
    --workers "${SLURM_CPUS_PER_TASK:-32}"
