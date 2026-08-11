# Research Specification: Reddit AI-Content Ban Policy — Causal Effects on User Engagement

**Date:** 2026-07-25
**Researcher:** Jessica Gu (University of Illinois Urbana-Champaign)
**Paper type:** reduced-form

## Research Question

Does a subreddit's decision to ban AI-generated content causally affect its user engagement, and does that effect differ systematically by subreddit type (e.g., knowledge/help-oriented vs. creative/meme-oriented communities)?

## Motivation

Since ChatGPT's public launch in November 2022, user-generated-content platforms have faced a wave of community-level decisions about whether to permit AI-generated posts, answers, and images. Reddit is a particularly informative setting because — unlike moderated Q&A platforms — individual subreddits set and enforce their own content rules independently, producing large-scale staggered adoption of AI-content bans across thousands of otherwise-similar communities. This creates a natural laboratory for studying how a platform-level technology shock plays out through decentralized, community-specific governance choices, and for whom.

The closest existing evidence comes from three papers studying Stack Exchange/Stack Overflow's 2022 ban on AI-generated answers, which reach different conclusions depending on outcome and heterogeneity cut:

- **Ma, He, Li & Wu (2026)**, "The Double-edged Effect of Banning Generative AI on Online Question-and-Answer Communities: Evidence from Stack Exchange" (arXiv:2607.04601), find the ban *increased* question volume (more knowledge-seeking) but *reduced* contribution efficiency (a lower share of questions received satisfactory answers within the expected window) — with both effects concentrated in **non-STEM** communities and largely absent in STEM ones.
- **Borwankar, Khern-am-nuai, Ghosh & Kannan** ("Unraveling the Impact: An Empirical Investigation of ChatGPT's Exclusion from Stack Overflow," *Information Systems Research*, forthcoming; SSRN 4481959) find answer **quality rose** post-ban (more upvotes, longer, more positively received) but **overall volume and first-time-contributor participation fell**.
- **Wang & Zheng (2024)**, "Can Banning AI-generated Content Save User-Generated Q&A Platforms?" (SSRN 4750326), using a generalized synthetic control design, find a largely **negative** effect: human answers that replace banned AI content are of *lower* average quality, which in turn dampens high-quality question-asking.

*(Verification note: the arXiv paper was confirmed by direct fetch of its abstract page; the two SSRN papers returned HTTP 403 on direct fetch and are summarized here from search snippets and the corresponding author's publications page — reconfirm against the full PDFs before these findings are quoted precisely in a manuscript draft.)*

Reddit differs from Stack Exchange in a way that plausibly changes which of these mechanisms dominates: Stack Exchange is a reputation-driven Q&A platform where content value is primarily *epistemic* (is the answer correct/useful), whereas Reddit is a social/community platform where engagement is driven at least as much by *identity, belonging, and social interaction* as by informational quality. The Stack Exchange literature's mechanisms — quality-vs-volume tradeoffs, STEM-vs-non-STEM heterogeneity — may not transfer directly; Reddit's analogous heterogeneity is more likely organized around subreddit *purpose* (knowledge/help vs. creative/entertainment vs. general social) than subject-matter rigor.

## Hypothesis

AI-content bans have a heterogeneous, sign-varying effect on engagement depending on subreddit type:

- In knowledge/help-oriented subreddits, a ban is expected to *increase* engagement via a trust/quality channel (less low-effort AI content, more perceived reliability of human answers) — echoing the quality-improvement channel in Borwankar et al.
- In creative/meme-oriented or high-AI-content-reliant subreddits, a ban is expected to *decrease* engagement via a volume/participation channel (loss of content that users valued, friction for contributors who relied on AI tools) — echoing the volume-decline channel in Ma et al. and Borwankar et al.

The testable prediction is not a single-sign average treatment effect, but a significant interaction between treatment and subreddit-type category in the event-study ATT(g,t) estimates.

## Empirical Strategy

- **Method:** Callaway–Sant'Anna (2021) doubly-robust staggered difference-in-differences with event-study aggregation (`did`/`DRDID` in R, per this project's `/did-event-study` skill).
- **Treatment:** A subreddit adopting a rule banning AI-generated content, identified from the subreddit's rules page and dated to the rule's creation date. Adoption is understood to arise from a mix of exogenous shocks (e.g., a viral AI-content controversy) and endogenous moderator decisions (e.g., a response to perceived declining quality) — see identifying assumptions below.
- **Control:** Not-yet-treated and never-treated subreddits, per the Callaway–Sant'Anna default. **[ASSUMED — not yet confirmed with the researcher]** the primary specification will use not-yet-treated controls (more of the sample retained, standard CS practice) with a never-treated-only control group as a robustness check; to be finalized during `/did-event-study` scaffolding.
- **Key identifying assumption:** Parallel trends in engagement between treated and control subreddits absent treatment, conditional on covariates, plus no anticipation effects. This assumption is directly threatened by the two concerns below.
- **Threats to identification (both flagged by the researcher as live concerns):**
  1. **Reverse causality / selection into treatment timing:** moderators may ban AI content *because* engagement or quality was already declining, which would violate parallel trends. Planned check: pre-trend event-study leads, and a test of whether ban timing correlates with pre-period engagement trajectory.
  2. **Spillover / SUTVA violation:** users banned or discouraged from posting AI content in one subreddit may migrate to a topically- or socially-adjacent subreddit, contaminating that subreddit's use as a "clean" control. Planned check: a robustness specification restricting the control pool to subreddits with minimal topical/user overlap with treated subreddits, and a placebo test on never-treated subreddits that are topically similar to treated ones.
- **Robustness checks:** pre-trend event-study leads/lags, placebo/topically-adjacent-control test (spillover), selection-into-treatment check (reverse causality), and the never-treated-only control specification.

## Data

- **Primary dataset:** Arctic Shift (Reddit archive/API mirror).
- **Key variables:**
  - Treatment: AI-content-ban rule adoption date, from subreddit rules-page rule-creation timestamps.
  - Primary outcomes: post volume, unique active users.
  - Secondary/robustness outcome: comment volume.
- **Sample:** 1,329 treated subreddits (plus not-yet-treated/never-treated controls), December 2022 – February 2025. Window starts at ChatGPT's public launch to avoid left-censoring early-adopting subreddits' pre-treatment period, and to capture the full staggered adoption curve rather than clipping its front end. *(Corrected 2026-07-26 from an earlier ~1,700/1,777 estimate — a data-audit found the raw treatment-timing file had not actually excluded 453 migration-artifact rows dated 2022-05-19 as intended; see `scripts/R/audit_treatment_and_metadata.R` and `data/processed/treatment_timing_clean.csv`.)*

## Expected Results

Heterogeneous, sign-varying effects by subreddit type: an engagement *increase* in knowledge/help-oriented communities and a *decrease* in creative/meme-oriented or AI-content-reliant communities. A uniform-sign effect across all subreddit types (all up or all down) would be the more surprising result, since it would suggest the trust/quality channel or the volume/participation channel dominates everywhere regardless of community purpose — contrary to the Reddit-vs-Stack-Exchange platform-structure argument motivating this paper.

## Contribution

This paper extends the Stack Exchange AI-ban literature (Ma et al. 2026; Borwankar et al., forthcoming; Wang & Zheng 2024) to a structurally different platform — social/community-based rather than Q&A/reputation-based — to test whether the same quality-vs-volume mechanisms generalize outside a knowledge-market setting. It substitutes an engagement outcome (post volume, active users) for the prior literature's quality/answer-efficiency outcomes, and exploits subreddit-type heterogeneity at substantially larger scale (1,329 subreddits) than the single-platform Q&A studies, allowing the heterogeneity itself — rather than an average effect — to be the paper's central empirical claim. The policy implication (platform-wide mandate vs. community-level self-governance of AI content) is an open question pending results.

## Open Questions

- Control group specification: not-yet-treated vs. never-treated as primary — to resolve during `/did-event-study` scaffolding.
- Formal treatment of spillover/SUTVA violations: control-pool restriction vs. a network-aware spillover-adjusted estimator.
- Subreddit-type taxonomy for the heterogeneity analysis (knowledge/help vs. creative/meme vs. general social, etc.) is not yet defined — needed before the heterogeneity specification can be run.
- Policy-implication framing (platform-wide rule vs. community self-selection) is undecided, pending results.
- Two of the three Stack Exchange citations (Borwankar et al.; Wang & Zheng) rest on search-snippet verification, not full-PDF confirmation — reconfirm before the manuscript draft quotes their findings precisely.
