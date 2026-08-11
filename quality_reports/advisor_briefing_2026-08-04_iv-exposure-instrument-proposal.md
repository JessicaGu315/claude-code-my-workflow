# Advisor Briefing: Diffusion/Exposure Instrument Proposal

**Date:** 2026-08-04
**Purpose:** Summary for discussion with Ybao. No resolution proposed — this is a design decision, not a robustness check, and it's being raised now rather than after exhausting cheaper options, specifically because it needs your input before any implementation time goes into it.

---

## A. Background — why this is on the table

The DiD pre-trends Wald test currently rejects (p≈0) for pooled and 3 of 5 Community Archetypes, concentrated in the far pre-period (2+ years before treatment) — see `scripts/R/_outputs/did_credibility_verdict.md`. Every fix tried so far (covariate adjustment in two forms, an anticipation window, `gsynth`, six outcome-variable variations, a narrow-window subsample, and — as of today — trajectory-based control re-matching and a second HonestDiD sensitivity restriction) shares one property: **each conditions *around* the parallel-trends assumption.** None of them can succeed if the assumption itself is false for a structural reason (leading hypothesis: reverse causality — mods ban AI content because engagement was already declining).

An instrumental-variables design is qualitatively different: **it does not need parallel trends to hold at all.** That is the whole reason it's worth a conversation now, independent of whether the two methods run today (trajectory matching, HonestDiD smoothness) succeed.

## B. The proposed instrument

**Exposure/diffusion measure:** for each subreddit, the share of topically- or archetype-similar subreddits that had *already* adopted an AI-content ban by month *t*, used as an instrument for that subreddit's own ban timing.

- **Buildable from data already in hand** — `data/processed/subreddit_taxonomy_topic.csv` (28-category topic) or `subreddit_taxonomy_archetype_scores.csv` (5-category Community Archetype) for the similarity grouping, `data/processed/treatment_timing_clean.csv` for who banned when. No cluster job, no new download.
- **Proposed mechanism:** a subreddit's ban timing is plausibly influenced by *visibility of peer adoption* — moderators see similar communities adopting AI-content rules and face normative/informational pressure to follow, a channel that operates on *timing* somewhat independently of that subreddit's own engagement trajectory. This is the standard logic behind diffusion/exposure instruments in policy-adoption literatures generally.
- Lloyd et al. (2025) — already this project's key related-lit paper — independently documented that formal AI-rule adoption across Reddit accelerated sharply (roughly doubling) between July 2023 and November 2024, consistent with a real diffusion/contagion process existing in this setting, not a hypothetical one.

## C. The exclusion-restriction concern — the actual discussion point

Stated as an open question, not resolved: **does a subreddit's peer-exposure level affect its own engagement *only* through its own ban decision, or also independently?**

Two concrete leakage channels, both already flagged as live threats in the original 2026-07-25 research spec (not new concerns invented for this instrument):

1. **Platform-wide AI-content salience.** If AI-generated content becomes broadly less prevalent or more contested across Reddit as peer-adoption rises, that could shift a subreddit's engagement even absent its own ban — a direct violation.
2. **Spillover/migration between topically-adjacent communities (the original SUTVA threat).** If users displaced by peer subreddits' bans migrate into topically-similar not-yet-banned subreddits, the instrument (peer-ban share) and the outcome (own engagement) would be linked through a channel that has nothing to do with the subreddit's own ban decision.

Neither channel has been assessed for plausibility or magnitude — this needs real scrutiny, and it's the assumption a referee would attack first. Flagging it now, unresolved, rather than after building the instrument.

## D. Why this is a different *kind* of decision than #1–#3

The trajectory-matching and HonestDiD checks run today are diagnostics layered on the existing doubly-robust design — cheap, reversible, don't change what the "primary specification" is. An IV design would **replace** the identification strategy outright if adopted: a materially bigger implementation lift, and one whose validity rests entirely on an assumption (exclusion restriction) that can't be tested with the data in hand, only argued for. That combination — bigger commitment, untestable core assumption — is why this is being raised as a discussion point now rather than deferred until the cheaper options are exhausted.

## E. Not yet done

No code written, no instrument constructed, no assessment of exclusion-restriction plausibility beyond the two channels named above. Whether to pursue this, and if so how to argue for (or design around) the exclusion restriction, is left entirely to the advisor conversation.

---

*No pipeline or design changes were made in producing this briefing.*
