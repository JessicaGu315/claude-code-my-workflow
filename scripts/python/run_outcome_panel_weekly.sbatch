#!/bin/bash
# SLURM job: build the subreddit x ISO-week outcome panel from the full raw
# Pushshift-derived comments+submissions dump on the Illinois Campus Cluster.
#
# Same job as run_outcome_panel.sbatch, --granularity week added -- see
# build_outcome_panel.py's module docstring for the week-bucketing convention
# (ISO 8601, Monday-Sunday, "YYYY-Www" keys). Runtime should be comparable to
# the monthly job: decompress+parse of the same raw files dominates cost:
# finer time-bucketing only adds a few more dict-key lookups per record, not
# more I/O.
#
# FILL IN before submitting:
#   --account   : your ICC allocation/project name (`sacctmgr show associations user=$USER` to list)
#   --partition : your allocation's partition (e.g. an "eng-research" or a per-lab partition)
#
# Submit with:  sbatch scripts/python/run_outcome_panel_weekly.sbatch

#SBATCH --job-name=reddit_outcome_panel_weekly
#SBATCH --account=<YOUR_ALLOCATION>
#SBATCH --partition=<YOUR_PARTITION>
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=64G
#SBATCH --time=04:00:00
#SBATCH --output=logs/outcome_panel_weekly_%j.out
#SBATCH --error=logs/outcome_panel_weekly_%j.err

set -euo pipefail
mkdir -p logs

# --- Environment ---------------------------------------------------------
# Adjust to however Python is provisioned on your allocation, e.g.:
#   module load python/3.11
# or, if you use a conda/venv you already built:
#   source ~/envs/reddit/bin/activate
module load python/3.11 2>/dev/null || true
python -m pip install --user -q zstandard pandas

# --- Paths -----------------------------------------------------------------
# REPO_DIR: wherever this git repo lives on the cluster (must contain
# scripts/python/build_outcome_panel.py and the data/processed/*.csv
# manifests you scp'd over: aria2_selection_manifest.csv,
# download_subreddit_list.csv, treatment_timing_clean.csv). Adjust if you
# placed the manifests somewhere else instead of under the repo.
REPO_DIR="${REPO_DIR:-$HOME/my-project}"
DATA_DIR="/projects/illinois/cob/ba/ybao/zhen/reddit/treatment_control_submcomments"

python "$REPO_DIR/scripts/python/build_outcome_panel.py" \
    --input-dir "$DATA_DIR" \
    --subreddit-list "$REPO_DIR/data/processed/download_subreddit_list.csv" \
    --file-manifest "$REPO_DIR/data/processed/aria2_selection_manifest.csv" \
    --treated-file "$REPO_DIR/data/processed/treatment_timing_clean.csv" \
    --granularity week \
    --output "$REPO_DIR/data/processed/outcome_panel_weekly_full.csv" \
    --workers "${SLURM_CPUS_PER_TASK:-32}"
