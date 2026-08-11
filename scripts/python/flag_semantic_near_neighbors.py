"""
Flag control subreddits that are semantic near-neighbors of a treated
subreddit, to build a "donut" control pool for a spillover-contamination
robustness check.

Motivation: the persistent far-period pre-trends violation (see
scripts/R/_outputs/did_credibility_verdict.md) has survived six structurally
different methods, all implicating a within-treated-group mechanism (reverse
causality/selection). This script operationalizes a SECOND, distinct
mechanism flagged in the original research spec
(quality_reports/research_spec_reddit_ai_ban.md:42) but never implemented:
spillover/SUTVA contamination of the CONTROL pool -- users banned or
discouraged from posting AI content in one subreddit may migrate to a
semantically-adjacent subreddit, making that subreddit a contaminated
("dirty") control rather than a clean counterfactual.

This is a finer-grained check than today's trajectory-matching script, which
exact-matched on the coarse 28-category Topic bucket (e.g. 131 treated
subreddits alone share the "Art" bucket) -- it never tested whether sharing
that broad category is itself a contamination risk. Here, "semantic
near-neighbor" means raw sentence-embedding cosine similarity between
individual subreddits -- a quantity that doesn't exist anywhere in the
pipeline yet (subreddit_taxonomy_*.csv only stores similarity to category
PROTOTYPES, not subreddit-to-subreddit similarity).

Method: same embedding approach as classify_subreddit_type.py (same model,
same title+public_description text construction) restricted to just the
treated + current-control-pool universe (~5,200 subreddits, not the full
~35.7k), so re-embedding is fast and reuses the same methodology for
consistency. For each treated unit, rank its top-K nearest controls by cosine
similarity; the union across all treated units is the "near-neighbor
contaminated" control set to exclude for a donut sample.

K=5/10/20 pool-size sensitivity is reported for free (embeddings computed
once) rather than calibrating a similarity-cutoff threshold -- this project's
taxonomy work already hit the same threshold-calibration wall twice (see
quality_reports/decisions/2026-07-27_taxonomy-v2-established-taxonomies.md);
a small fixed K avoids repeating that.
"""

import json
from pathlib import Path

import numpy as np
import pandas as pd
from sentence_transformers import SentenceTransformer

REPO_ROOT = Path(__file__).resolve().parents[2]
META_PATH = REPO_ROOT / "data" / "raw" / "metadata_full.jsonl"
TREATED_PATH = REPO_ROOT / "data" / "processed" / "treatment_timing_primary_1238.csv"
CONTROL_LIST_PATH = REPO_ROOT / "data" / "processed" / "control_download_list.csv"
PROC_DIR = REPO_ROOT / "data" / "processed"

NEAR_NEIGHBORS_OUT_PATH = PROC_DIR / "control_semantic_near_neighbors.csv"
DONUT_POOL_OUT_PATH = PROC_DIR / "control_pool_donut_k10.csv"

MODEL_NAME = "all-MiniLM-L6-v2"   # same model as classify_subreddit_type.py
K_PRIMARY = 10
K_SENSITIVITY = [5, 10, 20]

# Spot-checking the top-K exclusions revealed a real problem: most treated
# units don't have K genuinely close semantic neighbors in the pool (median
# best_similarity is only ~0.45), so a blind top-K forces low-similarity
# "nearest available" matches into the exclusion set even when they aren't a
# real contamination risk (e.g. valveindex/pots at sim=0.27 -- a VR headset
# vs. a health-condition support community). A similarity FLOOR only
# excludes genuinely-close matches. Per user decision (2026-08-04): produce
# all three donut variants (two floors + the original top-K=10) rather than
# picking one, since they give materially different exclusion sizes and the
# choice isn't obvious a priori.
SIMILARITY_FLOORS = [0.50, 0.60]


def load_valid_metadata(path: Path, subset_lower: set) -> pd.DataFrame:
    """Same text construction as classify_subreddit_type.py's
    load_valid_metadata(), restricted to a given subreddit_lower subset."""
    rows = []
    with open(path, encoding="utf-8") as f:
        for line in f:
            rec = json.loads(line)
            if rec.get("not_found"):
                continue
            name = rec.get("query_name")
            if name is None or name.lower() not in subset_lower:
                continue
            data = rec.get("data") or {}
            title = data.get("title") or ""
            description = data.get("public_description") or ""
            text = f"{title}. {description}".strip() if description else title
            if not text:
                continue
            rows.append({"subreddit": name, "text": text})
    return pd.DataFrame(rows)


def cosine_similarity_matrix(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    a_norm = a / np.linalg.norm(a, axis=1, keepdims=True)
    b_norm = b / np.linalg.norm(b, axis=1, keepdims=True)
    return a_norm @ b_norm.T


def main() -> None:
    treated_full = pd.read_csv(TREATED_PATH)
    treated_lower = set(treated_full["subreddit"].str.lower())

    control_list = pd.read_csv(CONTROL_LIST_PATH)
    control_list["subreddit_lower"] = control_list["subreddit"].str.lower()
    control_lower = set(control_list["subreddit_lower"])

    universe_lower = treated_lower | control_lower
    print(f"Treated: {len(treated_lower)}, control pool: {len(control_lower)}, "
          f"union universe to embed: {len(universe_lower)}")

    text_df = load_valid_metadata(META_PATH, universe_lower)
    text_df["subreddit_lower"] = text_df["subreddit"].str.lower()
    print(f"Subreddits with usable text: {len(text_df)}")

    treated_text = text_df[text_df["subreddit_lower"].isin(treated_lower)].reset_index(drop=True)
    control_text = text_df[text_df["subreddit_lower"].isin(control_lower)].reset_index(drop=True)
    print(f"Treated with text: {len(treated_text)}, control with text: {len(control_text)}")

    print(f"Loading embedding model {MODEL_NAME} ...")
    model = SentenceTransformer(MODEL_NAME)

    print("Embedding treated + control text ...")
    treated_emb = model.encode(treated_text["text"].tolist(), show_progress_bar=True, batch_size=256)
    control_emb = model.encode(control_text["text"].tolist(), show_progress_bar=True, batch_size=256)

    sim = cosine_similarity_matrix(treated_emb, control_emb)  # (n_treated, n_control)

    # For each control, the highest similarity to ANY treated unit and that
    # treated unit's rank among the control's neighbors -- but what matters
    # for the donut exclusion is the reverse direction: for each TREATED
    # unit, which controls are in its own top-K. A control can be flagged by
    # more than one treated unit; keep its single best (rank, similarity,
    # matched_treated_subreddit) for reporting.
    n_treated, n_control = sim.shape
    best_rank_per_control = np.full(n_control, np.inf)
    best_sim_per_control = np.full(n_control, -np.inf)
    best_treated_idx_per_control = np.full(n_control, -1, dtype=int)

    K_max = max(K_SENSITIVITY)
    for i in range(n_treated):
        row = sim[i]
        top_idx = np.argsort(-row)[:K_max]
        for rank, c_idx in enumerate(top_idx, start=1):
            if rank < best_rank_per_control[c_idx]:
                best_rank_per_control[c_idx] = rank
                best_sim_per_control[c_idx] = row[c_idx]
                best_treated_idx_per_control[c_idx] = i

    near_neighbors = pd.DataFrame({
        "subreddit": control_text["subreddit_lower"],
        "best_rank": best_rank_per_control,
        "best_similarity": best_sim_per_control,
        "nearest_treated_subreddit": [
            treated_text["subreddit_lower"].iloc[idx] if idx >= 0 else None
            for idx in best_treated_idx_per_control
        ],
    })
    near_neighbors = near_neighbors[near_neighbors["best_rank"] <= K_max].copy()
    near_neighbors["best_rank"] = near_neighbors["best_rank"].astype(int)
    near_neighbors.to_csv(NEAR_NEIGHBORS_OUT_PATH, index=False)
    print(f"\nWrote {NEAR_NEIGHBORS_OUT_PATH} ({len(near_neighbors)} flagged control subreddits, K<={K_max}).")

    # ---- K-sensitivity diagnostics -------------------------------------------
    print("\n--- Pool-size sensitivity across K ---")
    dominant_archetype_lookup = control_list.drop_duplicates(subset="subreddit_lower") \
        .set_index("subreddit_lower")["dominant_archetype"]
    control_text["dominant_archetype"] = control_text["subreddit_lower"].map(dominant_archetype_lookup)

    for K in K_SENSITIVITY:
        flagged = set(near_neighbors.loc[near_neighbors["best_rank"] <= K, "subreddit"])
        remaining = control_text[~control_text["subreddit_lower"].isin(flagged)]
        pct_excluded = 100 * len(flagged) / len(control_text)
        print(f"\nK={K}: {len(flagged)} controls excluded ({pct_excluded:.1f}% of {len(control_text)}), "
              f"{len(remaining)} remain")
        print("  Remaining control count by archetype:")
        print(remaining["dominant_archetype"].value_counts().to_string())

    # ---- Donut pool variant 1: top-K=10 ---------------------------------------
    flagged_k10 = set(near_neighbors.loc[near_neighbors["best_rank"] <= K_PRIMARY, "subreddit"])
    donut_pool_k10 = control_list[~control_list["subreddit_lower"].isin(flagged_k10)].copy()
    donut_pool_k10[["subreddit", "topic", "dominant_archetype", "bytes"]].to_csv(DONUT_POOL_OUT_PATH, index=False)
    print(f"\nWrote {DONUT_POOL_OUT_PATH}: {len(donut_pool_k10)} controls remain after K={K_PRIMARY} exclusion "
          f"(was {len(control_list)}).")

    # ---- Donut pool variants 2-3: similarity floors ----------------------------
    # A control's best_similarity to ANY treated unit is reliably captured in
    # near_neighbors.csv (K_max=20 per treated unit) even though that CSV was
    # built rank-first -- a control with sim >= 0.50 is, empirically, always
    # comfortably within its best-matching treated unit's own top-20 (90th
    # percentile of best_similarity is only ~0.58), so no re-embedding is
    # needed to apply a floor instead of a rank cutoff.
    for floor in SIMILARITY_FLOORS:
        flagged_floor = set(near_neighbors.loc[near_neighbors["best_similarity"] >= floor, "subreddit"])
        donut_pool_floor = control_list[~control_list["subreddit_lower"].isin(flagged_floor)].copy()
        floor_tag = f"sim{int(round(floor * 100)):03d}"
        out_path = PROC_DIR / f"control_pool_donut_{floor_tag}.csv"
        donut_pool_floor[["subreddit", "topic", "dominant_archetype", "bytes"]].to_csv(out_path, index=False)
        print(f"Wrote {out_path}: {len(donut_pool_floor)} controls remain after sim>={floor} exclusion "
              f"({len(flagged_floor)} excluded, was {len(control_list)}).")


if __name__ == "__main__":
    main()
