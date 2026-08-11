"""
Read-only diagnostics on the taxonomy outputs (subreddit_taxonomy_topic.csv,
subreddit_taxonomy_archetype_scores.csv) — no pipeline or design changes.

1. Control pool vs. treated: Topic (Fiesler, 28-cat) and Archetype (Prinster/
   Keegan, 5-cat) distribution comparison, flagging categories with a >2x
   ratio or >5pp gap between the two groups, plus a top-1/top-2 confidence-gap
   comparison (treated vs. pool).
2. Non-English noise check: language-detect on title + public_description,
   quantify the non-English share for treated and pool, and compare Topic/
   Archetype top-1 confidence for English vs. non-English subsets.

"Control pool" here means the actual candidate control pool per this
project's screening rules (quality_reports/decisions/2026-07-26_control-pool-construction-method.md
and the 2026-07-26 session's symmetry-principle screen): valid metadata,
excluding subreddit_type == "user" and quarantine == True, excluding all
1,329 treated subreddits (the full clean set, not just the 1,238 primary-
analysis subset -- a treated unit outside the primary window is still a
treated unit, not a valid control).

Outputs a markdown report to quality_reports/diagnoses/ (gitignored --
contains real subreddit names/values, per this repo's convention).
"""

import json
from pathlib import Path

import numpy as np
import pandas as pd
from langdetect import DetectorFactory, detect

DetectorFactory.seed = 0  # langdetect is otherwise non-deterministic

REPO_ROOT = Path(__file__).resolve().parents[2]
META_PATH = REPO_ROOT / "data" / "raw" / "metadata_full.jsonl"
PROC_DIR = REPO_ROOT / "data" / "processed"
TREATED_FULL_PATH = PROC_DIR / "treatment_timing_clean.csv"
TREATED_PRIMARY_PATH = PROC_DIR / "treatment_timing_primary_1238.csv"
TOPIC_PATH = PROC_DIR / "subreddit_taxonomy_topic.csv"
ARCHETYPE_SCORES_PATH = PROC_DIR / "subreddit_taxonomy_archetype_scores.csv"

DIAG_DIR = REPO_ROOT / "quality_reports" / "diagnoses"
REPORT_PATH = DIAG_DIR / "2026-07-28_taxonomy-balance-and-language.md"

ARCHETYPE_NAMES = [
    "topical_qa", "learning_perspective_broadening", "social_support",
    "content_generation", "affiliation_with_entity",
]


def load_metadata_with_screens() -> pd.DataFrame:
    """subreddit, text, subreddit_type, quarantine for all not_found==false records."""
    rows = []
    with open(META_PATH, encoding="utf-8") as f:
        for line in f:
            rec = json.loads(line)
            if rec.get("not_found"):
                continue
            data = rec.get("data") or {}
            title = data.get("title") or ""
            description = data.get("public_description") or ""
            text = f"{title}. {description}".strip() if description else title
            if not text:
                continue
            rows.append({
                "subreddit": rec.get("query_name"),
                "text": text,
                "subreddit_type": data.get("subreddit_type"),
                "quarantine": bool(data.get("quarantine")) if data.get("quarantine") is not None else False,
            })
    return pd.DataFrame(rows)


def build_groups():
    meta = load_metadata_with_screens()
    meta["subreddit_lower"] = meta["subreddit"].str.lower()

    treated_full = pd.read_csv(TREATED_FULL_PATH)
    treated_full_lower = set(treated_full["subreddit"].str.lower())

    treated_primary = pd.read_csv(TREATED_PRIMARY_PATH)
    treated_primary_lower = set(treated_primary["subreddit"].str.lower())

    topic = pd.read_csv(TOPIC_PATH)
    topic["subreddit_lower"] = topic["subreddit"].str.lower()
    archetype = pd.read_csv(ARCHETYPE_SCORES_PATH)
    archetype["subreddit_lower"] = archetype["subreddit"].str.lower()

    merged = meta.merge(topic[["subreddit_lower", "topic", "topic_max_sim"]], on="subreddit_lower", how="left") \
                 .merge(archetype, on="subreddit_lower", how="left", suffixes=("", "_arch"))

    is_screened_out = (merged["subreddit_type"] == "user") | (merged["quarantine"])
    is_treated_full = merged["subreddit_lower"].isin(treated_full_lower)

    control_pool = merged[~is_screened_out & ~is_treated_full].copy()
    treated = merged[merged["subreddit_lower"].isin(treated_primary_lower)].copy()

    return treated, control_pool


def distribution_comparison(treated: pd.DataFrame, control_pool: pd.DataFrame, col: str, label: str) -> list:
    t_counts = treated[col].value_counts()
    c_counts = control_pool[col].value_counts()
    t_pct = (t_counts / treated[col].notna().sum() * 100)
    c_pct = (c_counts / control_pool[col].notna().sum() * 100)

    all_cats = sorted(set(t_pct.index) | set(c_pct.index))
    lines = [f"### {label}", "", "| Category | Treated % (n={:,}) | Control-pool % (n={:,}) | Ratio (T/C) | pp diff | Flag |".format(
        int(treated[col].notna().sum()), int(control_pool[col].notna().sum())
    ), "|---|---|---|---|---|---|"]

    flagged = []
    for cat in all_cats:
        t_val = t_pct.get(cat, 0.0)
        c_val = c_pct.get(cat, 0.0)
        ratio = (t_val / c_val) if c_val > 0 else float("inf")
        pp_diff = t_val - c_val
        flag = ""
        if (ratio >= 2.0 or ratio <= 0.5) and c_val > 0:
            flag = "RATIO"
        if abs(pp_diff) > 5.0:
            flag = (flag + "+PP") if flag else "PP"
        if flag:
            flagged.append((cat, t_val, c_val, ratio, pp_diff, flag))
        lines.append(f"| {cat} | {t_val:.1f}% | {c_val:.1f}% | {ratio:.2f}x | {pp_diff:+.1f} | {flag} |")

    lines.append("")
    return lines, flagged


def confidence_gap_comparison(df: pd.DataFrame) -> dict:
    sim_cols = [f"sim_{n}" for n in ARCHETYPE_NAMES]
    valid = df.dropna(subset=sim_cols)
    sims = valid[sim_cols].values
    sorted_sims = np.sort(sims, axis=1)[:, ::-1]
    gap = sorted_sims[:, 0] - sorted_sims[:, 1]
    return {
        "n": len(valid),
        "gap_mean": float(np.mean(gap)),
        "gap_median": float(np.median(gap)),
        "gap_p25": float(np.percentile(gap, 25)),
        "gap_p75": float(np.percentile(gap, 75)),
        "pct_clear_ge_005": float(100 * np.mean(gap >= 0.05)),
    }


def detect_language_safe(text: str) -> str:
    try:
        return detect(text)
    except Exception:
        return "unknown"


def language_check(treated: pd.DataFrame, control_pool: pd.DataFrame) -> list:
    lines = ["## 2. Non-English noise check", ""]

    for label, df in [("Treated (n={})".format(len(treated)), treated),
                       ("Control pool (n={})".format(len(control_pool)), control_pool)]:
        df = df.copy()
        df["lang"] = df["text"].apply(detect_language_safe)
        is_en = df["lang"] == "en"
        pct_non_en = 100 * (~is_en).mean()

        en_topic = df.loc[is_en, "topic_max_sim"].mean()
        non_en_topic = df.loc[~is_en, "topic_max_sim"].mean()
        en_arch = df.loc[is_en, "dominant_archetype_sim"].mean()
        non_en_arch = df.loc[~is_en, "dominant_archetype_sim"].mean()

        lines += [
            f"### {label}", "",
            f"- Non-English share: **{pct_non_en:.1f}%**",
            f"- Topic top-1 sim -- English mean: {en_topic:.3f} | Non-English mean: {non_en_topic:.3f} "
            f"(diff {en_topic - non_en_topic:+.3f})",
            f"- Archetype top-1 sim -- English mean: {en_arch:.3f} | Non-English mean: {non_en_arch:.3f} "
            f"(diff {en_arch - non_en_arch:+.3f})",
            "",
            "Top non-English languages detected:",
            "",
        ]
        top_langs = df.loc[~is_en, "lang"].value_counts().head(8)
        lines.append("| Language code | N |")
        lines.append("|---|---|")
        for lang, n in top_langs.items():
            lines.append(f"| {lang} | {n} |")
        lines.append("")

    return lines


def main() -> None:
    print("Building treated / control-pool groups (screened per 2026-07-26 rules) ...")
    treated, control_pool = build_groups()
    print(f"Treated (primary, N=1,238 file): {len(treated)} rows in merged universe.")
    print(f"Control pool (screened, excl. all 1,329 treated): {len(control_pool)} rows.")

    DIAG_DIR.mkdir(parents=True, exist_ok=True)

    report = [
        "# Diagnostic: Taxonomy Balance (Control Pool vs. Treated) + Non-English Noise Check",
        "",
        f"**Date:** 2026-07-28",
        "**Status:** Read-only diagnostic -- no pipeline or design changes. "
        "xformla construction and the heterogeneity-cut design remain separate, undecided items.",
        "",
        f"**Treated group:** {len(treated)} of 1,238 primary-analysis treated subreddits "
        "(rows with usable metadata text; the known no-metadata gap accounts for the rest).",
        f"**Control pool:** {len(control_pool)} subreddits -- valid metadata, usable text, "
        "excluding `subreddit_type == \"user\"` and `quarantine == True` "
        "(per the 2026-07-26 screening decision), excluding all 1,329 treated subreddits "
        "(the full clean set, not just the 1,238 primary-analysis subset).",
        "",
        "## 1. Topic and Archetype distribution: control pool vs. treated",
        "",
    ]

    topic_lines, topic_flagged = distribution_comparison(treated, control_pool, "topic", "Topic (Fiesler, 28 categories)")
    report += topic_lines
    arch_lines, arch_flagged = distribution_comparison(treated, control_pool, "dominant_archetype", "Dominant Archetype (Prinster/Keegan, 5 categories)")
    report += arch_lines

    report += ["### Flagged categories (>2x ratio or >5pp gap)", ""]
    all_flagged = [("Topic", *f) for f in topic_flagged] + [("Archetype", *f) for f in arch_flagged]
    if all_flagged:
        report.append("| Axis | Category | Treated % | Control % | Ratio | pp diff | Flag |")
        report.append("|---|---|---|---|---|---|---|")
        for axis, cat, t_val, c_val, ratio, pp_diff, flag in sorted(all_flagged, key=lambda x: -abs(x[5])):
            report.append(f"| {axis} | {cat} | {t_val:.1f}% | {c_val:.1f}% | {ratio:.2f}x | {pp_diff:+.1f} | {flag} |")
    else:
        report.append("None.")
    report.append("")

    report += ["### Top-1/top-2 confidence gap: treated vs. control pool", ""]
    treated_gap = confidence_gap_comparison(treated)
    pool_gap = confidence_gap_comparison(control_pool)
    report += [
        "| Group | n | Mean gap | Median gap | 25th pctile | 75th pctile | % \"clear winner\" (gap≥0.05) |",
        "|---|---|---|---|---|---|---|",
        f"| Treated | {treated_gap['n']} | {treated_gap['gap_mean']:.3f} | {treated_gap['gap_median']:.3f} | "
        f"{treated_gap['gap_p25']:.3f} | {treated_gap['gap_p75']:.3f} | {treated_gap['pct_clear_ge_005']:.1f}% |",
        f"| Control pool | {pool_gap['n']} | {pool_gap['gap_mean']:.3f} | {pool_gap['gap_median']:.3f} | "
        f"{pool_gap['gap_p25']:.3f} | {pool_gap['gap_p75']:.3f} | {pool_gap['pct_clear_ge_005']:.1f}% |",
        "",
    ]

    print("Running language detection (this scans every subreddit's text once) ...")
    report += language_check(treated, control_pool)

    REPORT_PATH.write_text("\n".join(report), encoding="utf-8")
    print(f"Wrote {REPORT_PATH}")


if __name__ == "__main__":
    main()
