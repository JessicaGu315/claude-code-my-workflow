"""
Subreddit classification: established Reddit topic + community-archetype taxonomies,
plus one project-specific dimension (ai_reliant).

Three axes, computed from the same subreddit embeddings (title + public_description):

1. Topic (Fiesler et al. 2018, 28 categories, mutually exclusive, argmax).
   Feeds the xformla covariate.
2. Community Archetype (Prinster, Smith, Tan & Keegan 2024, 5 categories, NOT
   mutually exclusive in principle -- reported here as a similarity score per
   archetype plus a forced-argmax `dominant_archetype` for full coverage).
   Behavioral/interaction-format axis.
3. ai_reliant (project-specific -- no established taxonomy covers "core purpose
   is AI-generated content"). Reported as a similarity score, same as the
   5 archetypes.

Every subreddit gets a full-coverage label (topic; dominant_archetype) AND its
similarity score on every dimension -- no hard yes/no threshold is applied by
this script. An earlier pass tried calibrating per-category thresholds and
found the same result twice: a threshold that looks clean against the general
~35.7k-subreddit pool still leaves either too few treated subreddits flagged
(too conservative) or a noisy tail of forced low-confidence matches (too
permissive), and reasonable people can disagree on where to draw that line.
That decision -- which subreddits count as "in" a category for xformla or the
heterogeneity cut -- is a /did-event-study design question, not a labeling
one, so it's deferred: consumers apply their own confidence floor to the
reported scores at estimation time.

See quality_reports/decisions/2026-07-27_taxonomy-v2-established-taxonomies.md
for the full rationale, and quality_reports/decisions/supporting/ for the
verbatim source material (Fiesler's 28 topics; Prinster et al.'s archetype
definitions, extracted from Lloyd et al. 2025's own LLM-labeling prompt).
"""

import argparse
import json
from pathlib import Path

import numpy as np
import pandas as pd
from sentence_transformers import SentenceTransformer

REPO_ROOT = Path(__file__).resolve().parents[2]
META_PATH = REPO_ROOT / "data" / "raw" / "metadata_full.jsonl"
TREATED_PRIMARY_PATH = REPO_ROOT / "data" / "processed" / "treatment_timing_primary_1238.csv"
PROC_DIR = REPO_ROOT / "data" / "processed"

TOPIC_PATH = PROC_DIR / "subreddit_taxonomy_topic.csv"
ARCHETYPE_SCORES_PATH = PROC_DIR / "subreddit_taxonomy_archetype_scores.csv"
ARCHETYPE_SPOTCHECK_PATH = PROC_DIR / "subreddit_taxonomy_archetype_spotcheck.csv"

MODEL_NAME = "all-MiniLM-L6-v2"
SEED = 20260727  # date-seeded, matching this project's R-side convention

# Fiesler et al. (2018), verbatim label order from the paper's own text (also
# reproduced in Lloyd et al. 2025's Appendix A.3 LLM-labeling prompt). Bare
# category names -- faithful to the source, which never wrote per-category
# definitions to paraphrase.
TOPIC_LABELS = [
    "Video Games", "Image Sharing", "Entertainment", "Personal",
    "Technology and Science", "Celebrity", "Hobby", "Local", "Sports",
    "Support", "Music", "Art", "Humor", "Meta", "Business and Organizations",
    "Animals", "Work", "Writing", "Learning", "Politics", "Games", "News",
    "Health", "Food", "Parody", "Culture", "Fashion", "Drugs",
]

# Prinster, Smith, Tan & Keegan (2024), verbatim "Characteristics" text from
# Lloyd et al. (2025) Appendix A.3. NOT mutually exclusive.
ARCHETYPE_DEFINITIONS = {
    "topical_qa": (
        "Subreddits that are explicitly set up with strict rules to create a "
        "Question and Answer format around specific topics. Most top-level "
        "posts are questions, while most comments are answers, or discussions "
        "and enrichments of others' answers."
    ),
    "learning_perspective_broadening": (
        "Subreddits that users visit primarily to learn or broaden their "
        "perspective. Top-level posts are often pointers to current events, "
        "publications, or relevant news, or relatable personal stories, "
        "experiences, and questions. Comments tend to elaborate upon the ideas "
        "raised, for example by celebrating or disagreeing, making jokes, "
        "providing contrasting or similar personal stories and experiences, or "
        "adding new ideas and references into the mix."
    ),
    "social_support": (
        "Subreddits where socially supportive behaviors are the main purpose "
        "and organizing principle for gathering. Top-level posts are often "
        "specific personal experiences or sensitive disclosures, questions "
        "about a health issue, announcements of milestones, reflections or "
        "venting, or sharing of resources, artwork, and encouraging thoughts "
        "and memes/jokes. Comments generally offer support, reflection, "
        "commiseration, resources, and validation."
    ),
    "content_generation": (
        "Subreddits that are devoted to content with a specific format, sense "
        "of humor, viewpoint, purpose, or type of creative expression. "
        "Top-level posts exemplify a subreddit's specific content style and "
        "comments often include people's opinions on the content, extra "
        "information about the content, or sometimes commiseration with the "
        "original poster."
    ),
    "affiliation_with_entity": (
        "Subreddits that have explicit affiliations with particular entities, "
        "such as geographical places or organizations (cities, universities), "
        "popular media (book or fan series, TV shows), sports teams, etc. "
        "Posts often feature local or breaking news and events related to the "
        "entity. In the comments, users generally express their feelings about "
        "news or events, and answer questions or offer advice and opinions "
        "about the entity."
    ),
}

# Project-specific (2026-07-27 ADR-0004 addendum) -- not from either
# established taxonomy, since neither covers "core purpose is AI-generated
# content" specifically.
AI_RELIANT_PROTOTYPE = (
    "A subreddit whose core purpose is AI-generated content - sharing, "
    "discussing, or creating images, text, or media produced by AI tools like "
    "Midjourney, Stable Diffusion, DALL-E, or ChatGPT; the community's central "
    "activity is producing or showcasing AI-generated output."
)


def load_valid_metadata(path: Path) -> pd.DataFrame:
    """Parse metadata_full.jsonl, keep only not_found == false records.

    Mirrors the exclusion rule in scripts/R/audit_treatment_and_metadata.R's
    extract_fields() so the taxonomy universe matches the audit's coverage
    numbers (same source file, same filter).
    """
    rows = []
    with open(path, encoding="utf-8") as f:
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
                "title": title,
                "public_description": description,
                "text": text,
            })
    return pd.DataFrame(rows)


def cosine_similarity_matrix(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    """Row-wise cosine similarity between every row of a and every row of b."""
    a_norm = a / np.linalg.norm(a, axis=1, keepdims=True)
    b_norm = b / np.linalg.norm(b, axis=1, keepdims=True)
    return a_norm @ b_norm.T


def write_spotcheck_sample(df: pd.DataFrame, score_cols: list, out_path: Path,
                            treated_subreddits_lower: set, label: str) -> None:
    """Top-20 highest-similarity subreddits per score column, from BOTH the
    general pool and the treated-1,238 subset specifically, plus a random-30
    general sample and a random-30 treated sample.

    Pulling treated-specific samples is the direct fix for this session's
    calibration bug: a threshold that looks clean against the general pool
    can still be unusable against the specific subset it will split.
    """
    df = df.copy()
    df["is_treated_primary"] = df["subreddit"].str.lower().isin(treated_subreddits_lower)

    chunks = []
    for col in score_cols:
        top_general = df.nlargest(20, col).copy()
        top_general["spotcheck_reason"] = f"top20_general_{col}"
        chunks.append(top_general)

        treated_only = df[df["is_treated_primary"]]
        top_treated = treated_only.nlargest(20, col).copy()
        top_treated["spotcheck_reason"] = f"top20_treated_{col}"
        chunks.append(top_treated)

    random_general = df.sample(n=min(30, len(df)), random_state=SEED).copy()
    random_general["spotcheck_reason"] = "random30_general"
    chunks.append(random_general)

    treated_only = df[df["is_treated_primary"]]
    random_treated = treated_only.sample(n=min(30, len(treated_only)), random_state=SEED).copy()
    random_treated["spotcheck_reason"] = "random30_treated"
    chunks.append(random_treated)

    spotcheck = pd.concat(chunks, ignore_index=True)
    spotcheck = spotcheck.drop_duplicates(subset=["subreddit", "spotcheck_reason"])

    cols = ["subreddit", "spotcheck_reason", "text", "is_treated_primary"] + score_cols
    spotcheck[cols].to_csv(out_path, index=False)
    print(f"Wrote {out_path} ({len(spotcheck)} rows) for {label} calibration.")


def run_phase_a() -> None:
    print(f"Loading valid metadata from {META_PATH} ...")
    df = load_valid_metadata(META_PATH)
    print(f"{len(df)} subreddits with usable text (valid metadata, non-empty title/description).")

    treated = pd.read_csv(TREATED_PRIMARY_PATH)
    treated_lower = set(treated["subreddit"].str.lower())
    print(f"Treated primary-analysis universe: {len(treated_lower)} subreddits (N=1,238 file).")

    print(f"Loading embedding model {MODEL_NAME} ...")
    model = SentenceTransformer(MODEL_NAME)

    print(f"Embedding {len(df)} subreddit texts ...")
    subreddit_embeddings = model.encode(df["text"].tolist(), show_progress_bar=True, batch_size=256)

    # --- Topic axis (Fiesler, argmax, no threshold) ---
    print("Scoring topic axis (28 Fiesler categories) ...")
    topic_embeddings = model.encode(TOPIC_LABELS, show_progress_bar=False)
    topic_sims = cosine_similarity_matrix(subreddit_embeddings, topic_embeddings)
    df["topic"] = [TOPIC_LABELS[i] for i in topic_sims.argmax(axis=1)]
    df["topic_max_sim"] = topic_sims.max(axis=1)

    PROC_DIR.mkdir(parents=True, exist_ok=True)
    df[["subreddit", "topic", "topic_max_sim"]].to_csv(TOPIC_PATH, index=False)
    print(f"Wrote {TOPIC_PATH} ({len(df)} rows).")
    print("Topic distribution:")
    print(df["topic"].value_counts())

    # --- Archetype axis (Prinster/Keegan, multi-label) + ai_reliant ---
    print("Scoring archetype axis (5 categories) + ai_reliant ...")
    archetype_names = list(ARCHETYPE_DEFINITIONS.keys())
    archetype_texts = list(ARCHETYPE_DEFINITIONS.values()) + [AI_RELIANT_PROTOTYPE]
    all_dim_names = archetype_names + ["ai_reliant"]
    dim_embeddings = model.encode(archetype_texts, show_progress_bar=False)
    dim_sims = cosine_similarity_matrix(subreddit_embeddings, dim_embeddings)

    sim_cols = []
    for i, name in enumerate(all_dim_names):
        col = f"sim_{name}"
        df[col] = dim_sims[:, i]
        sim_cols.append(col)

    archetype_sim_cols = [f"sim_{n}" for n in archetype_names]
    df["dominant_archetype"] = [archetype_names[i] for i in dim_sims[:, : len(archetype_names)].argmax(axis=1)]
    df["dominant_archetype_sim"] = df[archetype_sim_cols].max(axis=1)

    out_cols = ["subreddit"] + sim_cols + ["dominant_archetype", "dominant_archetype_sim"]
    df[out_cols].to_csv(ARCHETYPE_SCORES_PATH, index=False)
    print(f"Wrote {ARCHETYPE_SCORES_PATH} ({len(df)} rows).")

    write_spotcheck_sample(df, sim_cols, ARCHETYPE_SPOTCHECK_PATH, treated_lower, "archetype + ai_reliant")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    run_phase_a()


if __name__ == "__main__":
    main()
