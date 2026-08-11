#!/bin/bash
# SLURM job: build the subreddit x month outcome panel from the full raw
# Pushshift-derived comments+submissions dump on the Illinois Campus Cluster.
#
# FILL IN before submitting:
#   --account   : your ICC allocation/project name (`sacctmgr show associations user=$USER` to list)
#   --partition : your allocation's partition (e.g. an "eng-research" or a per-lab partition)
#
# Throughput measured on 5 sample subreddits (843GB total download, comments-
# heavy): ~5-12 MB/s per core for decompress+parse. At 843GB with 32 cores
# in parallel (one subreddit per core, embarrassingly parallel across the
# 5,307 independent subreddit files) this should finish in well under the
# 4-hour walltime below -- adjust --cpus-per-task and --time if your
# allocation gives you a different core count per node.
#
# Submit with:  sbatch scripts/python/run_outcome_panel.sbatch

#SBATCH --job-name=reddit_outcome_panel
#SBATCH --account=<YOUR_ALLOCATION>
#SBATCH --partition=<YOUR_PARTITION>
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=64G
#SBATCH --time=04:00:00
#SBATCH --output=logs/outcome_panel_%j.out
#SBATCH --error=logs/outcome_panel_%j.err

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
    --output "$REPO_DIR/data/processed/outcome_panel_full.csv" \
    --workers "${SLURM_CPUS_PER_TASK:-32}"
