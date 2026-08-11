# Presentation Transcript — `Slides/PointEstimateSummary.pdf`

**Date:** 2026-08-06
**For:** meeting with Ybao
**Companion to:** `advisor_briefing_2026-08-06_summary-stats-and-point-estimate.md`

Spoken talking points per slide. Not a script to read verbatim — a guide for what to say
while that slide is up. Numbers are pulled directly from the slide; no need to re-verify
mid-presentation.

---

### Slide 1 — Title

"This is a quick status check, not a results chapter. I want to show you where the point
estimate lands on the primary panel, and I want to be upfront that this comes with the
same caveat we've been discussing — I'll get to that a few slides in."

### Slide 2 — Sample Composition

"This is the original, confirmed analysis window — December 2022 through February 2025,
27 months. 1,043 treated subreddits, 3,478 controls, about 122,000 subreddit-month rows
after balancing the panel. The archetype breakdown is on the right — affiliation-with-
entity is the largest bucket by a wide margin, topical Q&A the smallest at 57 treated
units, which is why some of the archetype-level tests later don't have enough power to
run."

### Slide 3 — Outcome Descriptives

"Just orienting numbers before the estimate. Raw means for both outcomes go up after the
ban for treated units — but I want to flag immediately that this is not the causal
effect. There's no counterfactual here, no covariate adjustment, and it's mechanically
confounded with which cohorts are represented pre- vs. post-ban and with calendar time.
It's a data-quality sanity check, not a result. The actual estimate is next."

### Slide 4 — Point Estimate

"This is the headline number: Callaway–Sant'Anna doubly-robust ATT, not-yet-treated
controls, age and over-18 as covariates, 1,000 bootstrap iterations — same specification
we've used throughout. Pooled, it's a null result on both outcomes. Unique active users:
−59, confidence interval crosses zero by a wide margin. Posts: +41, same story. So at the
pooled level, I don't have evidence of an effect either direction. There's one exception
at the archetype level, which is the next slide."

### Slide 5 — Event Study

"This is the pooled event-study path for unique active users, which is what that null
pooled number is aggregating over. You can see it hovers close to zero across almost the
whole window — no dramatic post-ban jump. The wide bands out at the edges, past about
month 15 or so, are where I have very few treated units left contributing, so I wouldn't
read too much into that tail."

### Slide 6 — Archetype Breakdown

"Breaking the posting-count result out by archetype: only one cell excludes zero —
content-generation, at +178, confidence interval 50 to 306. So subreddits whose whole
purpose is AI-generated content saw more posting after the ban, not less. That's the
opposite direction from our original hypothesis, which predicted a *decline* for
AI-reliant communities. Every other archetype is a null result for posting."

### Slide 7 — Robustness: Longer Pre-Period Window

"Before I trust that content-generation signal, I wanted to check it's not an artifact of
where the window happens to start. I reran the same specification on the extended window
we've been using for the pre-trends diagnostics — six months further back. Short version:
nothing flips. Pooled stays null on both outcomes, and content-generation stays the one
cell that excludes zero — 155 versus 178, same direction, still significant. So that
signal isn't sensitive to the exact start date."

### Slide 8 — The Caveat

"Here's the part that matters most for how you should read everything I just showed you.
The pre-trend Wald test rejects joint parallel trends at essentially p equals zero, for
the pooled sample and every archetype large enough to test. This isn't new — I've flagged
it in three prior briefings — but I don't want a clean-looking point estimate to make it
look resolved. Since the last time we talked, I've run nine robustness checks and fully
built out two instrumental-variable strategies — shift-share and the Freyaldenhoven-
Hansen-Shapiro approach — and neither one gets past this. Most recently, the FHS
auxiliary covariate passed the statistical relevance bar but failed on whether it's
plausibly driven by the same underlying confound, and that held even when I split by
archetype. So: read everything on the last few slides as descriptive, not yet causal."

### Slide 9 — For Discussion

"So to sum up what I need from you: the point estimate is what you asked to see, it's a
pooled null with one robust archetype-level signal. The identification problem is
unchanged — I'm not asking you to re-litigate that today, just keeping it attached to the
number so it's not read in isolation. What I do want your read on is direction: do we keep
pushing on identification — the IV work, or an honest reframing of what we can claim — or
does it make sense to pause here and talk through options before I put more implementation
time into any one path."

---

## If asked follow-up questions

- **"Why does the archetype signal matter if the pooled estimate is null?"** — it's the
  one cell that's both statistically significant and stable across two different window
  specifications; worth having on record even though it can't be read causally yet given
  the pre-trends problem.
- **"Why didn't you just fix the pre-trends before showing me this?"** — that's the
  explicit ask this time: see the point estimate first, separately from the identification
  work, which is its own multi-week investigation already covered in prior briefings.
- **"What's the fastest path to a defensible number?"** — genuinely open; that's exactly
  what slide 9's discussion question is for.
