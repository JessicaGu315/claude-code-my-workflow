"""
Match each treated subreddit to K nearest-neighbor control subreddits, rather
than a budget-constrained stratified sample -- this builds the "coarsened/
matched-subsample" specification that ADR-0002 (2026-07-26_control-pool-
construction-method.md) planned as a robustness check but never built, now
repurposed to also define a practically-sized download list.

Design:
1. Exact-match constraint: Topic (Fiesler, 28 categories). A control can only
   match treated subreddits in its own Topic category. This makes Topic
   balance exact by construction, sidestepping the stratified-sample
   granularity problems from the two earlier (budget-based) attempts.
2. Nearest-neighbor distance within each Topic group, over standardized
   covariates: the 5 Archetype similarity scores, ai_reliant similarity score,
   subreddit age (created_utc), over18, subreddit_type=="restricted", and
   log(torrent byte-size) as a size/activity proxy -- these mirror the
   resolved xformla covariates from research_spec_data_construction_plan.md
   (age, over18, restricted retained-not-screened) plus the taxonomy scores,
   with byte-size standing in for the not-yet-computed baseline-window
   size/activity covariate (which needs the raw dumps to compute -- a
   chicken-and-egg problem this proxy avoids).
3. Matching WITHOUT replacement: each control subreddit is used for at most
   one treated subreddit's neighbor set. Treated subreddits are processed in a
   deterministic order (sorted by name) so re-running this script reproduces
   the same match.
4. K=3 control matches per treated subreddit (researcher's choice).

No download-size budget is targeted -- the match determines the size, which
is reported for awareness only. Output: a per-match CSV (which control
matched which treated unit, and at what distance) and a deduplicated final
control-subreddit list for the actual download.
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

MATCHES_OUT_PATH = PROC_DIR / "control_matches_k3.csv"
CONTROL_LIST_OUT_PATH = PROC_DIR / "control_download_list.csv"

K = 3
COVARIATE_COLS = [
    "sim_topical_qa", "sim_learning_perspective_broadening", "sim_social_support",
    "sim_content_generation", "sim_affiliation_with_entity", "sim_ai_reliant",
    "created_utc", "over18", "is_restricted", "log_bytes",
]

FLAG_RATIO = 2.0
FLAG_PP = 5.0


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

    return merged.dropna(subset=["topic"] + COVARIATE_COLS[:6])  # topic + archetype scores must exist


def standardize(df: pd.DataFrame, cols: list) -> pd.DataFrame:
    df = df.copy()
    for col in cols:
        mean, std = df[col].mean(), df[col].std()
        df[col] = (df[col] - mean) / std if std > 0 else 0.0
    return df


def match_within_topic(treated_group: pd.DataFrame, control_group: pd.DataFrame, k: int) -> list:
    """Greedy nearest-neighbor matching without replacement, within one Topic group."""
    matches = []
    available = control_group.copy()
    treated_sorted = treated_group.sort_values("subreddit")

    treated_vecs = treated_sorted[COVARIATE_COLS].to_numpy()
    for i, (_, t_row) in enumerate(treated_sorted.iterrows()):
        if available.empty:
            break
        control_vecs = available[COVARIATE_COLS].to_numpy()
        dists = np.linalg.norm(control_vecs - treated_vecs[i], axis=1)
        n_take = min(k, len(available))
        nearest_idx = np.argsort(dists)[:n_take]
        picked = available.iloc[nearest_idx].copy()
        picked["matched_treated_subreddit"] = t_row["subreddit"]
        picked["distance"] = dists[nearest_idx]
        matches.append(picked)
        available = available.drop(available.index[nearest_idx])
    return matches


def flagged_balance_check(treated_pct: pd.Series, sample_pct: pd.Series, label: str) -> list:
    print(f"\n--- Balance check: {label} ---")
    all_cats = sorted(set(treated_pct.index) | set(sample_pct.index))
    flags = []
    for cat in all_cats:
        t_val = treated_pct.get(cat, 0.0)
        s_val = sample_pct.get(cat, 0.0)
        ratio = (t_val / s_val) if s_val > 0 else float("inf")
        pp_diff = t_val - s_val
        flag = ""
        if (ratio >= FLAG_RATIO or ratio <= 1 / FLAG_RATIO) and s_val > 0:
            flag = "RATIO"
        if abs(pp_diff) > FLAG_PP:
            flag = (flag + "+PP") if flag else "PP"
        print(f"  {cat:<35} treated={t_val:5.1f}%  sample={s_val:5.1f}%  ratio={ratio:.2f}x  pp={pp_diff:+.1f}  {flag}")
        if flag:
            flags.append(cat)
    return flags


def main() -> None:
    universe = build_universe()

    treated_full = pd.read_csv(TREATED_FULL_PATH)
    treated_lower = set(treated_full["subreddit"].str.lower())
    is_treated = universe["subreddit_lower"].isin(treated_lower)
    is_screened_out = (universe["subreddit_type"] == "user") | (universe["quarantine"])

    treated = universe[is_treated].copy()
    control_pool = universe[~is_treated & ~is_screened_out].copy()

    print(f"Treated with full covariates: {len(treated)}")
    print(f"Screened control-pool candidates: {len(control_pool)}")

    combined = pd.concat([treated, control_pool])
    combined = standardize(combined, COVARIATE_COLS)
    treated_std = combined[combined["subreddit_lower"].isin(treated["subreddit_lower"])]
    control_std = combined[combined["subreddit_lower"].isin(control_pool["subreddit_lower"])]

    all_matches = []
    unmatched_treated = []
    for topic_name in sorted(treated_std["topic"].unique()):
        t_group = treated_std[treated_std["topic"] == topic_name]
        c_group = control_std[control_std["topic"] == topic_name]
        if c_group.empty:
            unmatched_treated.extend(t_group["subreddit"].tolist())
            continue
        all_matches.extend(match_within_topic(t_group, c_group, K))

    matches_df = pd.concat(all_matches, ignore_index=True)
    matches_df[["subreddit", "topic", "dominant_archetype", "bytes", "matched_treated_subreddit", "distance"]] \
        .to_csv(MATCHES_OUT_PATH, index=False)

    if unmatched_treated:
        print(f"\nWARNING: {len(unmatched_treated)} treated subreddits had no control candidates "
              f"in their Topic group: {unmatched_treated}")

    control_list = matches_df.drop_duplicates(subset="subreddit")
    control_list[["subreddit", "topic", "dominant_archetype", "bytes"]].to_csv(CONTROL_LIST_OUT_PATH, index=False)

    print(f"\nMatched {len(matches_df)} (treated, control) pairs -> {len(control_list)} unique control subreddits.")
    print(f"Total control download size: {control_list['bytes'].sum()/1e9:.1f} GB")
    print(f"Wrote {MATCHES_OUT_PATH} and {CONTROL_LIST_OUT_PATH}")

    treated_topic_pct = treated["topic"].value_counts(normalize=True) * 100
    control_topic_pct = control_list["topic"].value_counts(normalize=True) * 100
    flagged_balance_check(treated_topic_pct, control_topic_pct, "Topic (exact-match constraint -- should be ~exact)")

    treated_arch_pct = treated["dominant_archetype"].value_counts(normalize=True) * 100
    control_arch_pct = control_list["dominant_archetype"].value_counts(normalize=True) * 100
    arch_flags = flagged_balance_check(treated_arch_pct, control_arch_pct, "Archetype (matched via covariates, not exact-constrained)")

    if arch_flags:
        print(f"\n*** ARCHETYPE IMBALANCE FLAGGED: {arch_flags} ***")
    else:
        print("\nNo Archetype categories flagged.")


if __name__ == "__main__":
    main()
