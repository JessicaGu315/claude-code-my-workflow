"""
Build the subreddit x month outcome panel from the raw Pushshift-derived
comments/submissions dumps (Watchful1/academictorrents torrent, one
`{subreddit}_comments.zst` / `{subreddit}_submissions.zst` pair per
subreddit -- same file layout as build_aria2_select_file.py's download
manifest).

For each subreddit x calendar month (UTC) in [--start-month, --end-month]:
  - n_posts, n_comments               -- raw activity counts
  - n_posts_deleted, n_posts_removed  -- selftext == '[deleted]' / '[removed]'
  - n_comments_deleted, n_comments_removed -- body == '[deleted]' / '[removed]'
  - n_automod_comments                -- AutoModerator comments excluded from
                                          every other count (audit trail, not
                                          silently dropped)
  - unique_posters, unique_commenters -- distinct non-bot, non-'[deleted]'-author
                                          authors (author == '[deleted]' means
                                          the ACCOUNT is gone, not just this one
                                          piece of content -- see body vs author
                                          deletion note below)
  - unique_active_users               -- union of the two author sets (primary
                                          outcome; posters/commenters kept
                                          separate for the posting-vs-commenting
                                          heterogeneity cut)

Design decisions (see quality_reports/session_logs/ for the conversation that
settled these):
  - AutoModerator is the ONLY bot excluded. Its identification is clean and
    reproducible (fixed username, distinguished == 'moderator', templated
    stickied content). No heuristic/pattern-based bot detection -- that is
    deferred to a targeted robustness check if a subreddit shows anomalous
    single-account concentration.
  - is_deleted (content-level, body/selftext == '[deleted]') and is_removed
    (body/selftext == '[removed]') are counted, NOT merged -- both still
    count toward volume (the activity occurred), neither is pre-judged as
    noise vs. a real outcome.
  - unique-user exclusion is driven by author == '[deleted]' (account gone,
    no identifiable person), which is a DIFFERENT signal from is_deleted
    (content self-deleted, account may still be identifiable). These do not
    move together empirically -- e.g. in the Rekordbox sample, 1,139
    author-deleted comments vs. only 657 body-deleted.
  - created_utc is inconsistently typed (str or int) across records within
    the same file (two Pushshift schema eras coexist) -- always coerced.

Usage:
    python scripts/python/build_outcome_panel.py \
        --input-dir "data/raw/subreddit sample" \
        --output data/processed/outcome_panel_sample.csv

    # Full-scale run (same script, point at the full download directory;
    # increase --workers to match the cluster node's core count):
    python scripts/python/build_outcome_panel.py \
        --input-dir /path/to/full/download/dir \
        --output data/processed/outcome_panel.csv \
        --workers 32

    # Weekly-granularity panel (same raw dumps, same aggregation, finer time
    # bucketing -- see --granularity below). Output column is named "week"
    # instead of "month":
    python scripts/python/build_outcome_panel.py \
        --input-dir /path/to/full/download/dir \
        --granularity week \
        --output data/processed/outcome_panel_weekly.csv \
        --workers 32

Granularity (--granularity month|week, default month):
  Weeks are ISO 8601 (Monday-Sunday), keyed "YYYY-Www" (e.g. "2023-W05") via
  Python's datetime.isocalendar() -- the standard, unambiguous week
  definition (not a library-specific Sunday-start convention). Per ISO 8601,
  the year in the key is the ISO week-year, which can differ from the
  calendar year for a few days at year boundaries (e.g. 2022-12-31 falls in
  ISO week "2023-W01") -- this is correct, expected ISO behavior, not a bug.
  --start-month/--end-month still bound the underlying epoch range (first day
  of start month 00:00 UTC to last day of end month 23:59:59 UTC) regardless
  of granularity; only the per-record bucketing key changes.
"""

import argparse
import json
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
DEFAULT_TREATED_FILE = REPO_ROOT / "data" / "processed" / "treatment_timing_clean.csv"
DEFAULT_CONTROL_FILE = REPO_ROOT / "data" / "processed" / "control_download_list.csv"
DEFAULT_MANIFEST_FILE = REPO_ROOT / "data" / "processed" / "download_subreddit_list.csv"
DEFAULT_FILE_MANIFEST = REPO_ROOT / "data" / "processed" / "aria2_selection_manifest.csv"
DEFAULT_OUTPUT = REPO_ROOT / "data" / "processed" / "outcome_panel.csv"

BOT_AUTHORS = {"AutoModerator"}
DELETED_SENTINEL = "[deleted]"
REMOVED_SENTINEL = "[removed]"


def month_bounds(start_month: str, end_month: str) -> tuple[int, int]:
    """Inclusive [start_month, end_month] -> [start_epoch, end_epoch) in UTC, both 'YYYY-MM'."""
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


def week_key(epoch: int) -> str:
    """ISO 8601 week (Monday-Sunday), e.g. "2023-W05". Uses the ISO week-year,
    which can differ from the calendar year at year boundaries by design."""
    dt = datetime.fromtimestamp(epoch, tz=timezone.utc)
    iso_year, iso_week, _ = dt.isocalendar()
    return f"{iso_year:04d}-W{iso_week:02d}"


def period_key(epoch: int, granularity: str) -> str:
    return week_key(epoch) if granularity == "week" else month_key(epoch)


def iter_records(path: Path):
    """Stream-decode a .zst newline-delimited-JSON file, yielding parsed dicts.

    Tolerant of malformed lines (skipped, counted) -- both Pushshift schema
    eras are handled by the caller reading fields via .get().
    """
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
                       filename_map: dict | None = None, granularity: str = "month") -> dict:
    """Returns {period_key: row_dict} for one subreddit, plus a status note.

    filename_map, if given, is {subreddit_lower: {"comments": filename, "submissions": filename}}
    with case-PRESERVED real filenames (from aria2_selection_manifest.csv) -- required on
    case-sensitive filesystems (the cluster) since subreddit lists elsewhere (e.g.
    download_subreddit_list.csv) are lowercased and won't match the actual .zst filenames
    directly. Falls back to naive f"{name}_comments.zst" construction when no map is given
    (fine for a directory where `name` was itself derived from the real filenames, e.g. via
    discover_subreddits).
    """
    if filename_map is not None:
        entry = filename_map.get(name.lower(), {})
        comments_path = input_dir / entry["comments"] if "comments" in entry else None
        submissions_path = input_dir / entry["submissions"] if "submissions" in entry else None
    else:
        comments_path = input_dir / f"{name}_comments.zst"
        submissions_path = input_dir / f"{name}_submissions.zst"

    agg = defaultdict(lambda: {
        "n_posts": 0, "n_comments": 0,
        "n_posts_deleted": 0, "n_posts_removed": 0,
        "n_comments_deleted": 0, "n_comments_removed": 0,
        "n_automod_comments": 0,
        "posters": set(), "commenters": set(),
    })

    files_found = []
    if submissions_path is not None and submissions_path.exists():
        files_found.append("submissions")
        for obj in iter_records(submissions_path):
            ts = coerce_created_utc(obj.get("created_utc"))
            if ts is None or not (start_epoch <= ts <= end_epoch):
                continue
            author = obj.get("author")
            row = agg[period_key(ts, granularity)]
            selftext = obj.get("selftext")
            if selftext == DELETED_SENTINEL:
                row["n_posts_deleted"] += 1
            elif selftext == REMOVED_SENTINEL:
                row["n_posts_removed"] += 1
            row["n_posts"] += 1
            if author and author not in BOT_AUTHORS and author != DELETED_SENTINEL:
                row["posters"].add(author)

    if comments_path is not None and comments_path.exists():
        files_found.append("comments")
        for obj in iter_records(comments_path):
            ts = coerce_created_utc(obj.get("created_utc"))
            if ts is None or not (start_epoch <= ts <= end_epoch):
                continue
            author = obj.get("author")
            if author in BOT_AUTHORS:
                agg[period_key(ts, granularity)]["n_automod_comments"] += 1
                continue
            row = agg[period_key(ts, granularity)]
            body = obj.get("body")
            if body == DELETED_SENTINEL:
                row["n_comments_deleted"] += 1
            elif body == REMOVED_SENTINEL:
                row["n_comments_removed"] += 1
            row["n_comments"] += 1
            if author and author != DELETED_SENTINEL:
                row["commenters"].add(author)

    period_col = "week" if granularity == "week" else "month"
    rows = []
    for pk, row in agg.items():
        rows.append({
            "subreddit": name,
            period_col: pk,
            "n_posts": row["n_posts"],
            "n_comments": row["n_comments"],
            "n_posts_deleted": row["n_posts_deleted"],
            "n_posts_removed": row["n_posts_removed"],
            "n_comments_deleted": row["n_comments_deleted"],
            "n_comments_removed": row["n_comments_removed"],
            "n_automod_comments": row["n_automod_comments"],
            "unique_posters": len(row["posters"]),
            "unique_commenters": len(row["commenters"]),
            "unique_active_users": len(row["posters"] | row["commenters"]),
        })

    return {"subreddit": name, "rows": rows, "files_found": files_found}


def load_filename_map(file_manifest: Path) -> dict[str, dict[str, str]]:
    """subreddit_lower -> {"comments": real_filename, "submissions": real_filename},
    from aria2_selection_manifest.csv (filename column is case-PRESERVED, subreddit
    column is lowercased -- the join key)."""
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


def load_group_labels(treated_file: Path, control_file: Path) -> pd.DataFrame:
    treated = pd.read_csv(treated_file)[["subreddit", "treatment_time"]].copy()
    treated["group"] = "treated"
    control = pd.read_csv(control_file)[["subreddit"]].copy()
    control["treatment_time"] = pd.NA
    control["group"] = "control"
    labels = pd.concat([treated, control], ignore_index=True)
    dupes = labels["subreddit"].str.lower().duplicated(keep=False)
    if dupes.any():
        print(f"WARNING: {dupes.sum()} subreddit(s) appear in both treated and control lists:\n"
              f"{sorted(labels.loc[dupes, 'subreddit'].str.lower().unique())}", file=sys.stderr)
    labels["subreddit_lower"] = labels["subreddit"].str.lower()
    return labels.drop_duplicates(subset="subreddit_lower", keep="first")


def load_subreddit_manifest(manifest_file: Path, treated_file: Path) -> tuple[list[str], pd.DataFrame]:
    """Authoritative subreddit + group list (e.g. download_subreddit_list.csv:
    subreddit, group columns, one row per subreddit actually on disk).
    treatment_time is still pulled from treated_file since the manifest itself
    doesn't carry it.
    """
    manifest = pd.read_csv(manifest_file)[["subreddit", "group"]].copy()
    treated_times = pd.read_csv(treated_file)[["subreddit", "treatment_time"]].copy()
    treated_times["subreddit_lower"] = treated_times["subreddit"].str.lower()
    manifest["subreddit_lower"] = manifest["subreddit"].str.lower()
    labels = manifest.merge(
        treated_times[["subreddit_lower", "treatment_time"]], on="subreddit_lower", how="left"
    )
    missing_time = labels[(labels["group"] == "treated") & labels["treatment_time"].isna()]
    if len(missing_time):
        print(f"WARNING: {len(missing_time)} 'treated' subreddit(s) in the manifest have no "
              f"treatment_time in {treated_file}: {sorted(missing_time['subreddit'].tolist())[:20]}",
              file=sys.stderr)
    return manifest["subreddit"].tolist(), labels.drop_duplicates(subset="subreddit_lower", keep="first")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--input-dir", type=Path, default=DEFAULT_INPUT_DIR,
                         help="Directory containing {subreddit}_comments.zst / _submissions.zst files")
    parser.add_argument("--treated-file", type=Path, default=DEFAULT_TREATED_FILE)
    parser.add_argument("--control-file", type=Path, default=DEFAULT_CONTROL_FILE)
    parser.add_argument("--subreddit-list", type=Path, default=None,
                         help="Authoritative manifest CSV with 'subreddit','group' columns (e.g. "
                              "download_subreddit_list.csv) -- if given, this drives BOTH which "
                              "subreddits are processed and their group label, instead of "
                              "auto-discovering from --input-dir and merging --treated-file/--control-file "
                              "separately for the group. treatment_time is still pulled from --treated-file.")
    parser.add_argument("--file-manifest", type=Path, default=DEFAULT_FILE_MANIFEST,
                         help="CSV with 'filename' (case-PRESERVED),'subreddit' (lowercased),'kind' "
                              "columns (e.g. aria2_selection_manifest.csv) -- resolves real on-disk "
                              "filenames from a (possibly lowercased) subreddit name. REQUIRED for "
                              "correctness on case-sensitive filesystems (the cluster) when subreddits "
                              "come from a lowercased source like --subreddit-list. Pass "
                              "--no-file-manifest to fall back to naive name-based file lookup instead.")
    parser.add_argument("--no-file-manifest", action="store_true",
                         help="Disable --file-manifest lookup; construct filenames as "
                              "'{subreddit}_comments.zst' directly from each subreddit's own casing "
                              "(only safe if that casing already matches the real files on disk).")
    parser.add_argument("--granularity", choices=["month", "week"], default="month",
                         help="Time-bucketing granularity for the output panel. 'week' uses ISO 8601 "
                              "weeks (Monday-Sunday), column named 'week' instead of 'month' -- see "
                              "module docstring. Default: month (backward-compatible).")
    parser.add_argument("--output", type=Path, default=None,
                         help=f"Default: {DEFAULT_OUTPUT} for --granularity month, "
                              f"{DEFAULT_OUTPUT.with_name('outcome_panel_weekly.csv')} for --granularity week.")
    parser.add_argument("--start-month", default="2022-12",
                         help="Inclusive, 'YYYY-MM' -- bounds the underlying epoch range for either "
                              "granularity (default: study window start)")
    parser.add_argument("--end-month", default="2025-02",
                         help="Inclusive, 'YYYY-MM' -- bounds the underlying epoch range for either "
                              "granularity (default: study window end)")
    parser.add_argument("--workers", type=int, default=1,
                         help="Parallel worker processes (one subreddit per task). Default 1 for local testing; "
                              "raise to match available cores on the cluster.")
    parser.add_argument("--subreddits", nargs="*", default=None,
                         help="Optional explicit subreddit list (default: auto-discover from --input-dir)")
    args = parser.parse_args()

    if args.output is None:
        args.output = (DEFAULT_OUTPUT.with_name("outcome_panel_weekly.csv")
                        if args.granularity == "week" else DEFAULT_OUTPUT)

    if not args.input_dir.exists():
        parser.error(f"--input-dir does not exist: {args.input_dir}")

    manifest_labels = None
    if args.subreddits:
        subreddits = args.subreddits
    elif args.subreddit_list:
        subreddits, manifest_labels = load_subreddit_manifest(args.subreddit_list, args.treated_file)
    else:
        subreddits = discover_subreddits(args.input_dir)
    if not subreddits:
        parser.error(f"No subreddits found (checked --subreddit-list / --input-dir)")
    print(f"Processing {len(subreddits)} subreddit(s) from {args.input_dir}")

    filename_map = None
    if not args.no_file_manifest:
        if not args.file_manifest.exists():
            parser.error(f"--file-manifest not found: {args.file_manifest} "
                          f"(pass --no-file-manifest to use naive name-based file lookup instead)")
        filename_map = load_filename_map(args.file_manifest)
        print(f"Loaded file-manifest: {len(filename_map)} subreddits, real on-disk filenames "
              f"resolved case-sensitively from {args.file_manifest}")

    start_epoch, end_epoch = month_bounds(args.start_month, args.end_month)
    period_col = "week" if args.granularity == "week" else "month"
    print(f"Date window: {args.start_month} .. {args.end_month} (UTC), granularity={args.granularity}")

    all_rows = []
    incomplete = []

    if args.workers <= 1:
        for name in subreddits:
            result = process_subreddit(name, args.input_dir, start_epoch, end_epoch, filename_map,
                                        granularity=args.granularity)
            all_rows.extend(result["rows"])
            if len(result["files_found"]) < 2:
                incomplete.append((name, result["files_found"]))
            print(f"  {name}: {len(result['rows'])} subreddit-{period_col} rows, "
                  f"files={result['files_found']}")
    else:
        with ProcessPoolExecutor(max_workers=args.workers) as ex:
            futures = {ex.submit(process_subreddit, name, args.input_dir, start_epoch, end_epoch,
                                  filename_map, args.granularity): name
                       for name in subreddits}
            for fut in as_completed(futures):
                name = futures[fut]
                result = fut.result()
                all_rows.extend(result["rows"])
                if len(result["files_found"]) < 2:
                    incomplete.append((name, result["files_found"]))
                print(f"  {name}: {len(result['rows'])} subreddit-{period_col} rows, "
                      f"files={result['files_found']}")

    if incomplete:
        print(f"\nWARNING: {len(incomplete)} subreddit(s) missing one of comments/submissions:")
        for name, found in incomplete:
            print(f"  {name}: found only {found}")

    panel = pd.DataFrame(all_rows)
    if panel.empty:
        print("No records found in the specified month window -- nothing to write.", file=sys.stderr)
        sys.exit(1)

    labels = manifest_labels if manifest_labels is not None else load_group_labels(args.treated_file, args.control_file)
    panel["subreddit_lower"] = panel["subreddit"].str.lower()
    panel = panel.merge(labels[["subreddit_lower", "group", "treatment_time"]],
                         on="subreddit_lower", how="left").drop(columns="subreddit_lower")

    unmatched = panel.loc[panel["group"].isna(), "subreddit"].unique()
    if len(unmatched):
        print(f"\nWARNING: {len(unmatched)} subreddit(s) in the data have no treated/control label: "
              f"{sorted(unmatched)[:20]}", file=sys.stderr)

    panel = panel.sort_values(["subreddit", period_col]).reset_index(drop=True)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    panel.to_csv(args.output, index=False)
    print(f"\nWrote {len(panel)} subreddit-{period_col} rows for {panel['subreddit'].nunique()} subreddits "
          f"to {args.output}")
    print(panel["group"].value_counts(dropna=False).to_string())


if __name__ == "__main__":
    main()
