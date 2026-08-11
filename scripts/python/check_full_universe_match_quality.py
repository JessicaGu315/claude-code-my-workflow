"""
Feasibility check: would re-matching against the FULL ~35,578-subreddit
metadata/taxonomy universe (not just the already-downloaded 3,978-control
pool) find meaningfully closer matches than what we currently have?

Motivation: four control-reweighting/matching methods, all operating WITHIN
the already-downloaded pool, left the persistent pre-trend violation intact
(see did_credibility_verdict.md addenda: covariate K-NN, trajectory-shape
K-NN, donut/semantic exclusion, entropy balancing). The already-downloaded
pool was itself selected via K=3 nearest-neighbor matching against the full
universe (match_control_to_treated.py, 2026-07-28) -- so a natural remaining
question is whether that ORIGINAL selection left meaningfully closer
candidates unpicked, which none of today's within-pool methods could ever
reach.

This is a METADATA-ONLY check -- no new download. We have metadata +
taxonomy for the full ~35,578-subreddit universe (subreddit_taxonomy_*.csv,
metadata_full.jsonl) and torrent byte-sizes for the FULL torrent listing
(torrent_subreddit_bytes.json, 40,101 subreddits, confirmed NOT restricted
to the downloaded subset) -- everything match_control_to_treated.py's own
algorithm needs, just pointed at a bigger candidate pool. Actually
downloading any NEWLY-identified candidates' raw comment/submission data
would still require the cluster (same constraint as the blocked AI-mention
job) -- this script only tells us whether that download would be worth it.

Method: identical K=3 exact-topic-match + covariate-K-NN algorithm as
match_control_to_treated.py, but candidate pool = FULL screened universe
(not restricted to control_download_list.csv). Compares each treated unit's
nearest-neighbor distance in the FULL universe against its actual matched
distance in the CURRENT pool (control_matches_k3.csv), and reports how many
of the full-universe nearest neighbors are NOT already in the downloaded set.
"""

import json
from pathlib import Path

import numpy as np
import pandas as pd

REPO_ROOT = Path(__file__).resolve().parents[2]
PROC_DIR = REPO_ROOT / "data" / "processed"
META_PATH = REPO_ROOT / "data" / "raw" / "metadata_full.jsonl"
TREATED_FULL_PATH = PROC_DIR / "treatment_timing_clean.csv"
TOPIC_PATH = PROC_DIR / "subreddit_taxonomy_topic.csv"
ARCHETYPE_SCORES_PATH = PROC_DIR / "subreddit_taxonomy_archetype_scores.csv"
SUBREDDIT_BYTES_PATH = PROC_DIR / "torrent_subreddit_bytes.json"
CURRENT_MATCHES_PATH = PROC_DIR / "control_matches_k3.csv"
DOWNLOADED_POOL_PATH = PROC_DIR / "control_download_list.csv"

OUT_PATH = PROC_DIR / "full_universe_match_comparison.csv"

K = 3
COVARIATE_COLS = [
    "sim_topical_qa", "sim_learning_perspective_broadening", "sim_social_support",
    "sim_content_generation", "sim_affiliation_with_entity", "sim_ai_reliant",
    "created_utc", "over18", "is_restricted", "log_bytes",
]


def load_metadata_covariates() -> pd.DataFrame:
    rows = []
    with open(META_PATH, encoding="utf-8") as f:
        for line in f:
            rec = json.loads(line)
            if rec.get("not_found"):
                continue
            data = rec.get("data") or {}
            rows.append({
                "subreddit": rec.get("query_name"),
                "subreddit_type": data.get("subreddit_type"),
                "quarantine": bool(data.get("quarantine")) if data.get("quarantine") is not None else False,
                "created_utc": data.get("created_utc"),
                "over18": bool(data.get("over18")) if data.get("over18") is not None else False,
            })
    return pd.DataFrame(rows)


def build_universe() -> pd.DataFrame:
    meta = load_metadata_covariates()
    meta["subreddit_lower"] = meta["subreddit"].str.lower()
    topic = pd.read_csv(TOPIC_PATH)
    topic["subreddit_lower"] = topic["subreddit"].str.lower()
    archetype = pd.read_csv(ARCHETYPE_SCORES_PATH)
    archetype["subreddit_lower"] = archetype["subreddit"].str.lower()
    with open(SUBREDDIT_BYTES_PATH) as f:
        subreddit_bytes = json.load(f)
    bytes_lower = {k.lower(): v for k, v in subreddit_bytes.items()}
    merged = meta.merge(topic[["subreddit_lower", "topic"]], on="subreddit_lower", how="left") \
                 .merge(archetype, on="subreddit_lower", how="left", suffixes=("", "_arch"))
    merged["bytes"] = merged["subreddit_lower"].map(bytes_lower).fillna(0)
    merged["log_bytes"] = np.log1p(merged["bytes"])
    merged["is_restricted"] = (merged["subreddit_type"] == "restricted").astype(float)
    merged["over18"] = merged["over18"].astype(float)
    return merged.dropna(subset=["topic"] + COVARIATE_COLS[:6])


def standardize(df: pd.DataFrame, cols: list) -> pd.DataFrame:
    df = df.copy()
    for col in cols:
        mean, std = df[col].mean(), df[col].std()
        df[col] = (df[col] - mean) / std if std > 0 else 0.0
    return df


def nearest_in_topic(treated_row, candidates: pd.DataFrame) -> tuple:
    if candidates.empty:
        return None, np.inf
    cand_vecs = candidates[COVARIATE_COLS].to_numpy(dtype=np.float64)
    treated_vec = treated_row[COVARIATE_COLS].to_numpy(dtype=np.float64)
    dists = np.linalg.norm(cand_vecs - treated_vec, axis=1)
    best = np.argmin(dists)
    return candidates.iloc[best]["subreddit"], dists[best]


def main() -> None:
    universe = build_universe()
    treated_full = pd.read_csv(TREATED_FULL_PATH)
    treated_lower = set(treated_full["subreddit"].str.lower())
    is_treated = universe["subreddit_lower"].isin(treated_lower)
    is_screened_out = (universe["subreddit_type"] == "user") | (universe["quarantine"])

    treated = universe[is_treated].copy()
    full_pool = universe[~is_treated & ~is_screened_out].copy()  # ALL candidates, not just downloaded

    downloaded = set(pd.read_csv(DOWNLOADED_POOL_PATH)["subreddit"].str.lower())

    print(f"Treated with full covariates: {len(treated)}")
    print(f"Full candidate universe (not just downloaded): {len(full_pool)}")
    print(f"Already-downloaded subset of that universe: {len(downloaded)}")

    combined = pd.concat([treated, full_pool])
    combined = standardize(combined, COVARIATE_COLS)
    treated_std = combined[combined["subreddit_lower"].isin(treated["subreddit_lower"])]
    pool_std = combined[combined["subreddit_lower"].isin(full_pool["subreddit_lower"])]

    current_matches = pd.read_csv(CURRENT_MATCHES_PATH)
    current_best_dist = current_matches.groupby("matched_treated_subreddit")["distance"].min()

    rows = []
    for topic_name in sorted(treated_std["topic"].unique()):
        t_group = treated_std[treated_std["topic"] == topic_name]
        c_group = pool_std[pool_std["topic"] == topic_name]
        for _, t_row in t_group.iterrows():
            nn_subreddit, nn_dist = nearest_in_topic(t_row, c_group)
            current_dist = current_best_dist.get(t_row["subreddit"], np.nan)
            rows.append({
                "treated_subreddit": t_row["subreddit"], "topic": topic_name,
                "full_universe_nearest": nn_subreddit, "full_universe_distance": nn_dist,
                "full_universe_nearest_already_downloaded": (nn_subreddit or "").lower() in downloaded,
                "current_pool_best_distance": current_dist,
            })

    comparison = pd.DataFrame(rows)
    comparison["improvement"] = comparison["current_pool_best_distance"] - comparison["full_universe_distance"]
    comparison.to_csv(OUT_PATH, index=False)

    print(f"\nWrote {OUT_PATH} ({len(comparison)} treated units)")
    print(f"\nFull-universe nearest neighbor already in downloaded pool: "
          f"{comparison['full_universe_nearest_already_downloaded'].sum()} / {len(comparison)} "
          f"({100*comparison['full_universe_nearest_already_downloaded'].mean():.1f}%)")

    valid = comparison.dropna(subset=["improvement"])
    print(f"\nDistance improvement (current_pool_best - full_universe_nearest), n={len(valid)}:")
    print(valid["improvement"].describe())
    meaningfully_better = valid[valid["improvement"] > 0.1]
    print(f"\nTreated units with a MEANINGFULLY closer match available outside the current pool "
          f"(improvement > 0.1 in standardized-distance units): {len(meaningfully_better)} / {len(valid)} "
          f"({100*len(meaningfully_better)/len(valid):.1f}%)")
    not_downloaded_and_better = meaningfully_better[~meaningfully_better["full_universe_nearest_already_downloaded"]]
    print(f"  ...of which NOT already downloaded (would require a new pull): {len(not_downloaded_and_better)}")


if __name__ == "__main__":
    main()
