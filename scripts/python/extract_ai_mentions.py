"""
Extract subreddit x month AI-content-mention frequency from the raw
Pushshift-derived comments/submissions dumps -- same file layout as
build_outcome_panel.py (one {subreddit}_comments.zst / _submissions.zst pair
per subreddit).

Purpose: directly measure whether "AI content actually showing up in the
community" (rather than inferring it indirectly from engagement-side
outcomes) shows the same Feb-Jul 2023 calendar clustering already found in
the pre-trends violation, and whether it correlates with which subreddits
ended up banning AI content vs. not. See
quality_reports/session_logs/2026-08-04_did-pipeline-and-identification-investigation.md
and the /interview-me session immediately following it.

For each subreddit x calendar month (UTC) in [--start-month, --end-month]:
  - n_posts_ai_mention     -- submissions where title OR selftext matches an
                               AI-keyword (case-insensitive, word-boundary
                               regex for short/ambiguous terms)
  - n_comments_ai_mention  -- comments where body matches an AI-keyword
  - (denominators n_posts/n_comments are already in outcome_panel.csv;
     this script does NOT recompute them -- join on subreddit+month to get
     a mention RATE)

Keyword list is deliberately conservative (specific AI-tool/company names
and compound phrases, not bare "AI" or "bot" which are too generic and
would swamp the signal with false positives). See AI_KEYWORDS below --
revisit/expand if the pilot run's hit rate looks too sparse.

Usage:
    python scripts/python/extract_ai_mentions.py \
        --input-dir "data/raw/subreddit sample" \
        --output data/processed/ai_mentions_sample.csv

    # Full-scale run (cluster only -- see run_ai_mentions.sbatch):
    python scripts/python/extract_ai_mentions.py \
        --input-dir /path/to/full/download/dir \
        --output data/processed/ai_mentions_full.csv \
        --workers 32
"""

import argparse
import json
import re
import sys
from calendar import monthrange
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor, as_completed
from datetime import datetime, timezone
from pathlib import Path

import pandas as pd
import zstandard as zstd

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_INPUT_DIR = REPO_ROOT / "data" / "raw" / "subreddit sample"
DEFAULT_FILE_MANIFEST = REPO_ROOT / "data" / "processed" / "aria2_selection_manifest.csv"
DEFAULT_OUTPUT = REPO_ROOT / "data" / "processed" / "ai_mentions.csv"

# Deliberately conservative: specific tool/company names and multi-word
# phrases, not bare "ai"/"bot"/"gpt" which would match too much unrelated
# text (e.g. "ai" inside "said", "wait", "again"). Compiled with word
# boundaries for the short/ambiguous single-token entries.
AI_KEYWORDS = [
    r"chatgpt", r"chat gpt",
    r"\bgpt-?3\b", r"\bgpt-?4\b", r"\bgpt-?3\.5\b",
    r"openai", r"open ai",
    r"midjourney",
    r"dall-?e\b",
    r"stable diffusion",
    r"generative ai", r"generative-ai",
    r"ai-generated", r"ai generated",
    r"large language model", r"\bllm\b",
    r"\bclaude ai\b", r"anthropic",
    r"\bgemini ai\b", r"google bard", r"\bbard ai\b",
]
AI_PATTERN = re.compile("|".join(AI_KEYWORDS), re.IGNORECASE)


def month_bounds(start_month: str, end_month: str) -> tuple[int, int]:
    sy, sm = (int(x) for x in start_month.split("-"))
    ey, em = (int(x) for x in end_month.split("-"))
    start_dt = datetime(sy, sm, 1, tzinfo=timezone.utc)
    last_day = monthrange(ey, em)[1]
    end_dt = datetime(ey, em, last_day, 23, 59, 59, tzinfo=timezone.utc)
    return int(start_dt.timestamp()), int(end_dt.timestamp())


def coerce_created_utc(value) -> int | None:
    if value is None:
        return None
    try:
        return int(float(value))
    except (TypeError, ValueError):
        return None


def month_key(epoch: int) -> str:
    dt = datetime.fromtimestamp(epoch, tz=timezone.utc)
    return f"{dt.year:04d}-{dt.month:02d}"


def has_ai_mention(*texts) -> bool:
    for t in texts:
        if t and isinstance(t, str) and AI_PATTERN.search(t):
            return True
    return False


def iter_records(path: Path):
    dctx = zstd.ZstdDecompressor(max_window_size=2**31)
    bad_json = 0
    with open(path, "rb") as fh:
        reader = dctx.stream_reader(fh)
        buf = b""
        while True:
            chunk = reader.read(2**20)
            if not chunk:
                if buf.strip():
                    try:
                        yield json.loads(buf)
                    except json.JSONDecodeError:
                        bad_json += 1
                break
            buf += chunk
            while b"\n" in buf:
                line, buf = buf.split(b"\n", 1)
                if not line.strip():
                    continue
                try:
                    yield json.loads(line)
                except json.JSONDecodeError:
                    bad_json += 1
    if bad_json:
        print(f"  [{path.name}] skipped {bad_json} malformed JSON line(s)", file=sys.stderr)


def process_subreddit(name: str, input_dir: Path, start_epoch: int, end_epoch: int,
                       filename_map: dict | None = None) -> dict:
    if filename_map is not None:
        entry = filename_map.get(name.lower(), {})
        comments_path = input_dir / entry["comments"] if "comments" in entry else None
        submissions_path = input_dir / entry["submissions"] if "submissions" in entry else None
    else:
        comments_path = input_dir / f"{name}_comments.zst"
        submissions_path = input_dir / f"{name}_submissions.zst"

    agg = defaultdict(lambda: {
        "n_posts_scanned": 0, "n_posts_ai_mention": 0,
        "n_comments_scanned": 0, "n_comments_ai_mention": 0,
    })

    if submissions_path is not None and submissions_path.exists():
        for obj in iter_records(submissions_path):
            ts = coerce_created_utc(obj.get("created_utc"))
            if ts is None or not (start_epoch <= ts <= end_epoch):
                continue
            row = agg[month_key(ts)]
            row["n_posts_scanned"] += 1
            if has_ai_mention(obj.get("title"), obj.get("selftext")):
                row["n_posts_ai_mention"] += 1

    if comments_path is not None and comments_path.exists():
        for obj in iter_records(comments_path):
            ts = coerce_created_utc(obj.get("created_utc"))
            if ts is None or not (start_epoch <= ts <= end_epoch):
                continue
            row = agg[month_key(ts)]
            row["n_comments_scanned"] += 1
            if has_ai_mention(obj.get("body")):
                row["n_comments_ai_mention"] += 1

    rows = [{"subreddit": name, "month": mk, **row} for mk, row in agg.items()]
    return {"subreddit": name, "rows": rows}


def load_filename_map(file_manifest: Path) -> dict[str, dict[str, str]]:
    df = pd.read_csv(file_manifest)
    mapping: dict[str, dict[str, str]] = {}
    for row in df.itertuples(index=False):
        mapping.setdefault(row.subreddit, {})[row.kind] = row.filename
    return mapping


def discover_subreddits(input_dir: Path) -> list[str]:
    names = set()
    for p in input_dir.glob("*_comments.zst"):
        names.add(p.name[: -len("_comments.zst")])
    for p in input_dir.glob("*_submissions.zst"):
        names.add(p.name[: -len("_submissions.zst")])
    return sorted(names)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--input-dir", type=Path, default=DEFAULT_INPUT_DIR)
    parser.add_argument("--file-manifest", type=Path, default=DEFAULT_FILE_MANIFEST)
    parser.add_argument("--no-file-manifest", action="store_true")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--start-month", default="2022-06")
    parser.add_argument("--end-month", default="2025-02")
    parser.add_argument("--workers", type=int, default=1)
    parser.add_argument("--subreddits", nargs="*", default=None)
    args = parser.parse_args()

    if not args.input_dir.exists():
        parser.error(f"--input-dir does not exist: {args.input_dir}")

    subreddits = args.subreddits or discover_subreddits(args.input_dir)
    if not subreddits:
        parser.error("No subreddits found")
    print(f"Scanning {len(subreddits)} subreddit(s) from {args.input_dir}")

    filename_map = None
    if not args.no_file_manifest and args.file_manifest.exists():
        filename_map = load_filename_map(args.file_manifest)
        print(f"Loaded file-manifest: {len(filename_map)} subreddits")
    elif not args.no_file_manifest:
        print(f"NOTE: file-manifest {args.file_manifest} not found, falling back to naive filenames", file=sys.stderr)

    start_epoch, end_epoch = month_bounds(args.start_month, args.end_month)
    print(f"Month window: {args.start_month} .. {args.end_month} (UTC)")
    print(f"Keyword pattern: {AI_PATTERN.pattern}\n")

    all_rows = []
    if args.workers <= 1:
        for name in subreddits:
            result = process_subreddit(name, args.input_dir, start_epoch, end_epoch, filename_map)
            all_rows.extend(result["rows"])
            print(f"  {name}: {len(result['rows'])} subreddit-month rows")
    else:
        with ProcessPoolExecutor(max_workers=args.workers) as ex:
            futures = {ex.submit(process_subreddit, name, args.input_dir, start_epoch, end_epoch,
                                  filename_map): name for name in subreddits}
            for fut in as_completed(futures):
                name = futures[fut]
                result = fut.result()
                all_rows.extend(result["rows"])
                print(f"  {name}: {len(result['rows'])} subreddit-month rows")

    panel = pd.DataFrame(all_rows)
    if panel.empty:
        print("No records found -- nothing to write.", file=sys.stderr)
        sys.exit(1)
    panel = panel.sort_values(["subreddit", "month"]).reset_index(drop=True)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    panel.to_csv(args.output, index=False)
    print(f"\nWrote {len(panel)} subreddit-month rows for {panel['subreddit'].nunique()} subreddits to {args.output}")
    print(f"Total posts scanned: {panel['n_posts_scanned'].sum():,}, with AI mention: {panel['n_posts_ai_mention'].sum():,} "
          f"({panel['n_posts_ai_mention'].sum() / max(panel['n_posts_scanned'].sum(),1) * 100:.2f}%)")
    print(f"Total comments scanned: {panel['n_comments_scanned'].sum():,}, with AI mention: {panel['n_comments_ai_mention'].sum():,} "
          f"({panel['n_comments_ai_mention'].sum() / max(panel['n_comments_scanned'].sum(),1) * 100:.2f}%)")


if __name__ == "__main__":
    main()
