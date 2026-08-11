"""
Verify the aria2c torrent download (treated + matched-control subreddits) against
the selection manifest built by build_aria2_select_file.py.

Checks, per expected file in data/processed/aria2_selection_manifest.csv:
- present on disk
- size matches exactly (aria2c preallocates full size, so a short file means
  either still-downloading or a truncated/corrupted transfer)
- (optional, --integrity) zstd frame integrity via `zstd -t`, since a file can
  match its expected byte size and still be corrupt (e.g. truncated then
  re-padded, or a bit-flip mid-file)

Also flags leftover `*.aria2` control files -- aria2c writes one per
in-progress download and deletes it on successful completion, so any
`<filename>.aria2` still present means that file did NOT finish, regardless
of what the .zst itself looks like.

Usage:
    python scripts/python/verify_torrent_download.py /path/to/download/dir
    python scripts/python/verify_torrent_download.py /path/to/download/dir --integrity
    python scripts/python/verify_torrent_download.py /path/to/download/dir --report data/processed/download_verification.csv
"""

import argparse
import shutil
import subprocess
from pathlib import Path

import pandas as pd

REPO_ROOT = Path(__file__).resolve().parents[2]
MANIFEST_PATH = REPO_ROOT / "data" / "processed" / "aria2_selection_manifest.csv"


def check_integrity(path: Path) -> bool:
    result = subprocess.run(["zstd", "-t", str(path)], capture_output=True)
    return result.returncode == 0


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("download_dir", type=Path, help="Directory the torrent files landed in")
    parser.add_argument("--integrity", action="store_true",
                         help="Also run `zstd -t` on every present file (slow at 843GB -- run on the cluster, not locally)")
    parser.add_argument("--report", type=Path, default=None,
                         help="Optional path to write the full per-file status table as CSV")
    args = parser.parse_args()

    if args.integrity and shutil.which("zstd") is None:
        parser.error("--integrity requires the `zstd` CLI on PATH (module load zstd, or conda install zstd)")

    manifest = pd.read_csv(MANIFEST_PATH)
    print(f"Manifest: {len(manifest)} expected files, {manifest['length'].sum() / 1e9:.2f} GB, "
          f"from {MANIFEST_PATH}")
    print(f"Checking against: {args.download_dir}\n")

    statuses = []
    for row in manifest.itertuples(index=False):
        fpath = args.download_dir / row.filename
        aria2_ctrl = args.download_dir / f"{row.filename}.aria2"

        if not fpath.exists():
            status = "missing"
        elif aria2_ctrl.exists():
            status = "incomplete (aria2 control file present)"
        elif fpath.stat().st_size != row.length:
            status = f"size_mismatch (got {fpath.stat().st_size}, expected {row.length})"
        elif args.integrity and not check_integrity(fpath):
            status = "corrupt (zstd -t failed)"
        else:
            status = "ok"

        statuses.append({"filename": row.filename, "subreddit": row.subreddit,
                          "kind": row.kind, "expected_length": row.length, "status": status})

    result = pd.DataFrame(statuses)
    ok = (result["status"] == "ok").sum()
    total = len(result)
    ok_bytes = result.loc[result["status"] == "ok", "expected_length"].sum()
    total_bytes = result["expected_length"].sum()

    print(f"Complete: {ok}/{total} files ({ok / total:.1%}), "
          f"{ok_bytes / 1e9:.2f}/{total_bytes / 1e9:.2f} GB ({ok_bytes / total_bytes:.1%})\n")

    problems = result[result["status"] != "ok"]
    if problems.empty:
        print("All files present, correctly sized" + (", integrity-checked" if args.integrity else "") + ".")
    else:
        print(f"{len(problems)} problem files:")
        print(problems["status"].value_counts().to_string())
        print("\nSample of affected subreddits (up to 20):")
        print(problems[["subreddit", "kind", "status"]].head(20).to_string(index=False))

    if args.report:
        result.to_csv(args.report, index=False)
        print(f"\nFull per-file report written to {args.report}")


if __name__ == "__main__":
    main()
