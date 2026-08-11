"""
Fetch Google Trends search-interest series as a continuous AI-salience shock
for the shift-share IV's first-stage regression (see
scripts/R/shiftshare_first_stage.R). The 2-step calendar shock (ChatGPT-launch
/ GPT-4-launch dummies) showed no first-stage relevance -- per user's read,
the two-date step function may be too narrow to capture the sustained
AI-salience rise already documented (Lloyd et al. 2025's platform-wide
AI-rule-adoption doubling, July 2023-Nov 2024; this project's own calendar-
clustering finding in did_credibility_verdict.md). A continuous, worldwide
search-interest index spans the full window rather than two discrete dates.

Terms fetched separately (each on its own 0-100 relative scale, NOT Google's
shared multi-term scaling, so each term's own trajectory is preserved before
combining) via pytrends, worldwide, weekly resolution (Google Trends'
auto-granularity for a >9-month window), then resampled to monthly to match
the panel's `t` index:
  - "ChatGPT"     -- the single most salient AI-product term
  - "Midjourney"  -- image-generation salience, distinct product/launch cycle
  - "artificial intelligence" -- broad AI-salience term, not product-specific

Composite index = mean of the three terms' own z-scores per month (equal
weight; not tuned/selected to maximize first-stage fit, to avoid a
researcher-degrees-of-freedom objection).

Output: data/processed/ai_salience_trends_monthly.csv (month, chatgpt_trend,
midjourney_trend, ai_trend, composite_index).
"""

import time
from pathlib import Path

import pandas as pd
from pytrends.request import TrendReq

REPO_ROOT = Path(__file__).resolve().parents[2]
OUT_PATH = REPO_ROOT / "data" / "processed" / "ai_salience_trends_monthly.csv"

TIMEFRAME = "2022-05-01 2025-02-28"  # pad one month before the panel start (2022-06)
TERMS = ["ChatGPT", "Midjourney", "artificial intelligence"]


def fetch_term(pytrends: TrendReq, term: str) -> pd.Series:
    pytrends.build_payload([term], cat=0, timeframe=TIMEFRAME, geo="", gprop="")
    df = pytrends.interest_over_time()
    if df.empty:
        raise RuntimeError(f"Empty result for term: {term}")
    return df[term]


def main() -> None:
    pytrends = TrendReq(hl="en-US", tz=360)
    series = {}
    for term in TERMS:
        print(f"Fetching Google Trends: '{term}' ...")
        series[term] = fetch_term(pytrends, term)
        time.sleep(2)  # be polite to the unofficial API, avoid rate-limiting

    weekly = pd.DataFrame(series)
    weekly.index = pd.to_datetime(weekly.index)
    monthly = weekly.resample("MS").mean()
    monthly.index = monthly.index.strftime("%Y-%m")

    monthly = monthly.rename(columns={
        "ChatGPT": "chatgpt_trend", "Midjourney": "midjourney_trend",
        "artificial intelligence": "ai_trend",
    })

    # Composite: equal-weighted mean of each term's own z-score across the
    # fetched window -- not tuned to fit the first stage.
    z = (monthly - monthly.mean()) / monthly.std()
    monthly["composite_index"] = z.mean(axis=1)

    monthly = monthly.reset_index().rename(columns={"date": "month"})
    monthly.to_csv(OUT_PATH, index=False)
    print(f"\nWrote {OUT_PATH} ({len(monthly)} months)")
    print(monthly.to_string(index=False))


if __name__ == "__main__":
    main()
