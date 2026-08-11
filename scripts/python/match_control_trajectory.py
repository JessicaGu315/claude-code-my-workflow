"""
Re-match each treated subreddit to K nearest-neighbor control subreddits by
the SHAPE of their pre-treatment monthly outcome trajectory, rather than by
covariate summaries (match_control_to_treated.py, already done) or a low-rank
factor model (gsynth_exploration.R, already tried -- CV found no exploitable
factor structure). This is a diagnostic/robustness check, not a replacement
for the primary covariate-conditional specification: matching directly on the
outcome's own pre-period path is a legitimate design (the same logic
gsynth/synthdid use), but it should be read as a check on whether control-pool
composition explains the persistent pre-trends violation, not as a candidate
primary spec.

Design (mirrors match_control_to_treated.py's conventions):
1. Exact-match constraint: Topic (Fiesler, 28 categories) -- same axis the
   original covariate-based match already exact-constrained on.
2. Candidate control universe: the already-downloaded, already topic/covariate
   -matched control pool (control_download_list.csv, ~3,978 subreddits) --
   not the full ~40k torrent universe, since that's what has outcome-panel
   data on disk.
3. Trajectory vector per subreddit: log1p(unique_active_users) across the 6
   months Jun-Nov 2022 -- the fixed window every unit in the current primary
   analysis sample has as genuine pre-treatment history (earliest treatment
   in the sample is Dec 2022, post the early-treated exclusion). Standardized
   WITHIN-UNIT (subtract the unit's own mean, divide by its own SD) so the
   match is on trajectory SHAPE, not level -- level is already handled by the
   existing covariate-based control pool.
4. Nearest-neighbor distance within each Topic group, Euclidean, K=3, greedy
   without replacement, deterministic sorted order -- identical mechanics to
   match_control_to_treated.py, just swapping the distance metric's input
   vector.

Output: data/processed/control_matches_trajectory_k3.csv (subreddit, topic,
matched_treated_subreddit, distance). No new download list -- outcome data
already exists for this candidate pool.
"""

from pathlib import Path

import numpy as np
import pandas as pd

REPO_ROOT = Path(__file__).resolve().parents[2]
PROC_DIR = REPO_ROOT / "data" / "processed"
OUTCOME_PANEL_PATH = REPO_ROOT / "data" / "outcome_panel.csv"
TOPIC_PATH = PROC_DIR / "subreddit_taxonomy_topic.csv"
CONTROL_LIST_PATH = PROC_DIR / "control_download_list.csv"

MATCHES_OUT_PATH = PROC_DIR / "control_matches_trajectory_k3.csv"

K = 3
BASELINE_MONTHS = ["2022-06", "2022-07", "2022-08", "2022-09", "2022-10", "2022-11"]


def build_trajectory_matrix(panel: pd.DataFrame) -> pd.DataFrame:
    """One row per subreddit: log1p(unique_active_users) for each of
    BASELINE_MONTHS, standardized within-row (shape, not level)."""
    baseline = panel[panel["month"].isin(BASELINE_MONTHS)].copy()
    baseline["subreddit_lower"] = baseline["subreddit"].str.lower()
    baseline["log_uau"] = np.log1p(baseline["unique_active_users"])

    wide = baseline.pivot_table(
        index="subreddit_lower", columns="month", values="log_uau", aggfunc="first"
    ).reindex(columns=BASELINE_MONTHS)

    # A subreddit missing any of the 6 months has no genuine baseline
    # trajectory to match on (build_outcome_panel.py only emits a row for a
    # month with >=1 post/comment -- see 02_clean.R's TRUE-zero-fill comment;
    # outcome_panel.csv itself is not pre-balanced, so a missing month here IS
    # missing, not a real zero) -- drop rather than impute.
    wide = wide.dropna(how="any")

    vecs = wide.to_numpy()
    row_mean = vecs.mean(axis=1, keepdims=True)
    row_std = vecs.std(axis=1, keepdims=True)
    shape = np.divide(vecs - row_mean, row_std, out=np.zeros_like(vecs), where=row_std > 0)

    shape_df = pd.DataFrame(shape, index=wide.index, columns=BASELINE_MONTHS).reset_index()
    return shape_df


def match_within_topic(treated_group: pd.DataFrame, control_group: pd.DataFrame, k: int) -> list:
    """Greedy nearest-neighbor matching without replacement, within one Topic group."""
    matches = []
    available = control_group.copy()
    treated_sorted = treated_group.sort_values("subreddit_lower")

    treated_vecs = treated_sorted[BASELINE_MONTHS].to_numpy()
    for i, (_, t_row) in enumerate(treated_sorted.iterrows()):
        if available.empty:
            break
        control_vecs = available[BASELINE_MONTHS].to_numpy()
        dists = np.linalg.norm(control_vecs - treated_vecs[i], axis=1)
        n_take = min(k, len(available))
        nearest_idx = np.argsort(dists)[:n_take]
        picked = available.iloc[nearest_idx].copy()
        picked["matched_treated_subreddit"] = t_row["subreddit_lower"]
        picked["distance"] = dists[nearest_idx]
        matches.append(picked)
        available = available.drop(available.index[nearest_idx])
    return matches


def main() -> None:
    panel = pd.read_csv(OUTCOME_PANEL_PATH, usecols=["subreddit", "month", "group", "unique_active_users"])
    shape_df = build_trajectory_matrix(panel)

    group_lookup = panel[["subreddit", "group"]].drop_duplicates()
    group_lookup["subreddit_lower"] = group_lookup["subreddit"].str.lower()
    group_lookup = group_lookup.drop_duplicates(subset="subreddit_lower").set_index("subreddit_lower")["group"]
    shape_df["group"] = shape_df["subreddit_lower"].map(group_lookup)

    topic = pd.read_csv(TOPIC_PATH)
    topic["subreddit_lower"] = topic["subreddit"].str.lower()
    topic_lookup = topic.drop_duplicates(subset="subreddit_lower").set_index("subreddit_lower")["topic"]

    control_list = pd.read_csv(CONTROL_LIST_PATH)
    control_list["subreddit_lower"] = control_list["subreddit"].str.lower()
    control_topic_lookup = control_list.drop_duplicates(subset="subreddit_lower").set_index("subreddit_lower")["topic"]

    treated = shape_df[shape_df["group"] == "treated"].copy()
    treated["topic"] = treated["subreddit_lower"].map(topic_lookup)
    treated = treated.dropna(subset=["topic"])

    # Candidate control universe: the already-downloaded, already topic/
    # covariate-matched pool (control_download_list.csv) -- restricted further
    # to units with a full 6-month baseline trajectory.
    control_candidates = shape_df[shape_df["subreddit_lower"].isin(control_topic_lookup.index)].copy()
    control_candidates["topic"] = control_candidates["subreddit_lower"].map(control_topic_lookup)

    print(f"Treated with full 6-month baseline trajectory + topic: {len(treated)}")
    print(f"Control candidates (already-downloaded pool) with full baseline trajectory: {len(control_candidates)}")

    all_matches = []
    unmatched_treated = []
    for topic_name in sorted(treated["topic"].unique()):
        t_group = treated[treated["topic"] == topic_name]
        c_group = control_candidates[control_candidates["topic"] == topic_name]
        if c_group.empty:
            unmatched_treated.extend(t_group["subreddit_lower"].tolist())
            continue
        all_matches.extend(match_within_topic(t_group, c_group, K))

    matches_df = pd.concat(all_matches, ignore_index=True)
    matches_df = matches_df.rename(columns={"subreddit_lower": "subreddit"})
    matches_df[["subreddit", "topic", "matched_treated_subreddit", "distance"]].to_csv(
        MATCHES_OUT_PATH, index=False
    )

    if unmatched_treated:
        print(f"\nWARNING: {len(unmatched_treated)} treated subreddits had no control candidates "
              f"in their Topic group: {unmatched_treated}")

    unique_controls = matches_df["subreddit"].nunique()
    print(f"\nMatched {len(matches_df)} (treated, control) pairs -> {unique_controls} unique control subreddits.")
    print(f"Wrote {MATCHES_OUT_PATH}")

    print("\n--- Match rate per topic ---")
    per_topic = matches_df.groupby("topic")["matched_treated_subreddit"].nunique()
    treated_per_topic = treated.groupby("topic").size()
    for t in sorted(treated_per_topic.index):
        matched_n = per_topic.get(t, 0)
        total_n = treated_per_topic[t]
        print(f"  {t:<35} {matched_n}/{total_n} treated subs matched")

    print("\n--- Distance distribution ---")
    print(matches_df["distance"].describe())


if __name__ == "__main__":
    main()
