"""
Build the aria2c --select-file index list for downloading only the treated
(full 1,329) + matched-control (3,978) subreddits' comments+submissions files
from the full ~3.96TB Watchful1/academictorrents torrent, rather than the
whole thing.

Background: an earlier local-download attempt (qBittorrent) was abandoned in
favor of running the download on the Illinois Campus Cluster via aria2c,
which supports BitTorrent directly (no separate BT client needed). aria2c's
--select-file takes a 1-based file index list matching the torrent's internal
file order (the same order this script parses from the .torrent's bencode
`info.files` list).

The treated side here is deliberately the FULL 1,329-subreddit clean set
(not the 1,238 primary-analysis subset) -- the 3,978 matched controls in
control_download_list.csv were matched against all 1,329 (see
match_control_to_treated.py), so downloading only 1,238 treated would leave
91 treated subreddits' own data missing while still downloading controls
matched to them. Selecting all 1,329 keeps the treated/control matching
internally consistent.

Outputs:
- data/processed/aria2_select_file_1329.txt -- the raw --select-file string
- data/processed/aria2_selection_manifest.csv -- every selected file, its
  torrent index, subreddit, kind (comments/submissions), and byte size, for
  an auditable record of exactly what this selection contains
"""

from pathlib import Path

import pandas as pd

REPO_ROOT = Path(__file__).resolve().parents[2]
PROC_DIR = REPO_ROOT / "data" / "processed"
TORRENT_PATH = Path(r"D:\redditdata\reddit\complete 40000.torrent")
TREATED_FULL_PATH = PROC_DIR / "treatment_timing_clean.csv"
CONTROL_LIST_PATH = PROC_DIR / "control_download_list.csv"

SELECT_FILE_OUT = PROC_DIR / "aria2_select_file_1329.txt"
MANIFEST_OUT = PROC_DIR / "aria2_selection_manifest.csv"


def bdecode(data: bytes, i: int = 0):
    if data[i:i + 1] == b"i":
        end = data.index(b"e", i)
        return int(data[i + 1:end]), end + 1
    elif data[i:i + 1] == b"l":
        i += 1
        result = []
        while data[i:i + 1] != b"e":
            item, i = bdecode(data, i)
            result.append(item)
        return result, i + 1
    elif data[i:i + 1] == b"d":
        i += 1
        result = {}
        while data[i:i + 1] != b"e":
            key, i = bdecode(data, i)
            val, i = bdecode(data, i)
            result[key] = val
        return result, i + 1
    else:
        colon = data.index(b":", i)
        length = int(data[i:colon])
        start = colon + 1
        return data[start:start + length], start + length


def load_torrent_files(torrent_path: Path) -> pd.DataFrame:
    data = torrent_path.read_bytes()
    torrent, _ = bdecode(data)
    files = torrent[b"info"][b"files"]
    records = []
    for idx, f in enumerate(files):
        path_parts = [p.decode("utf-8", errors="ignore") for p in f[b"path"]]
        fname = path_parts[-1]
        base = fname.replace("_comments.zst", "").replace("_submissions.zst", "")
        if fname.endswith("_comments.zst"):
            kind = "comments"
        elif fname.endswith("_submissions.zst"):
            kind = "submissions"
        else:
            kind = "other"
        records.append({"index": idx, "filename": fname, "base_lower": base.lower(),
                         "kind": kind, "length": f[b"length"]})
    return pd.DataFrame(records)


def compress_to_ranges(indices_1based: list) -> str:
    ranges = []
    start = prev = indices_1based[0]
    for i in indices_1based[1:]:
        if i == prev + 1:
            prev = i
            continue
        ranges.append((start, prev))
        start = prev = i
    ranges.append((start, prev))
    return ",".join(f"{a}" if a == b else f"{a}-{b}" for a, b in ranges)


def main() -> None:
    files_df = load_torrent_files(TORRENT_PATH)
    print(f"Torrent file list: {len(files_df)} files.")

    treated = pd.read_csv(TREATED_FULL_PATH)
    control = pd.read_csv(CONTROL_LIST_PATH)
    treated_names = set(treated["subreddit"].str.lower())
    control_names = set(control["subreddit"].str.lower())
    overlap = treated_names & control_names
    if overlap:
        print(f"WARNING: {len(overlap)} names overlap between treated and control lists: {sorted(overlap)[:10]}")

    target = treated_names | control_names
    print(f"Target subreddits: {len(target)} (treated {len(treated_names)} + control {len(control_names)}, "
          f"{len(overlap)} overlap)")

    matched = files_df[files_df["base_lower"].isin(target)].copy()
    print(f"Matched files: {len(matched)} (expected {2 * len(target)})")
    print(matched["kind"].value_counts().to_string())
    print(f"Total selected size: {matched['length'].sum() / 1e9:.2f} GB")

    present = matched.groupby("base_lower")["kind"].apply(set)
    missing = target - set(present.index)
    partial = {name: kinds for name, kinds in present.items() if len(kinds) < 2}
    print(f"Target subreddits with zero matching files: {len(missing)}")
    if missing:
        print(f"  {sorted(missing)}")
    print(f"Target subreddits with only one of {{comments, submissions}}: {len(partial)}")
    if partial:
        print(f"  {partial}")

    matched_sorted = matched.sort_values("index")
    matched_sorted.assign(
        subreddit=lambda d: d["base_lower"]
    )[["index", "filename", "subreddit", "kind", "length"]].to_csv(MANIFEST_OUT, index=False)

    indices_1based = (matched_sorted["index"] + 1).tolist()
    select_file_str = compress_to_ranges(indices_1based)
    SELECT_FILE_OUT.write_text(select_file_str, encoding="ascii")

    print(f"\nWrote {MANIFEST_OUT} ({len(matched_sorted)} rows)")
    print(f"Wrote {SELECT_FILE_OUT} ({len(select_file_str)} chars, "
          f"{select_file_str.count(',') + 1} ranges)")


if __name__ == "__main__":
    main()
