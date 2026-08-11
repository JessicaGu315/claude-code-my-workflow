# Literature Review: Causal Effects of AI-Content Bans/AI Adoption on Platform Engagement

**Date:** 2026-07-25
**Query:** Literature review for the Reddit AI-content-ban DiD project — causal effects of platform/community AI-content policies on user engagement, plus methodological precedents for staggered DiD on Reddit.

## Summary

The literature on AI-generated content and platform engagement splits into two bodies that this project sits directly between. The first — concentrated on Stack Exchange/Stack Overflow — studies the *causal effect of banning or permitting AI-generated content* in a reputation-driven Q&A setting, and it is genuinely split: some papers find AI bans improve remaining content quality (Borwankar et al.), others find bans lower quality by forcing lower-effort human replacement (Wang & Zheng), and a third finds the effect is really about volume and contribution-efficiency, not quality, and is concentrated in non-STEM communities (Ma et al.). A separate line studies ChatGPT's *availability* (not a ban) and finds consistent declines in question-asking and platform activity (Xue et al.; del Rio-Chanona et al.). None of this literature studies a social/community platform — it is all Q&A/knowledge-market.

The second body is Reddit-specific but does not study AI-content bans causally: one paper (Lloyd et al., CHI 2025) documents which subreddits *adopt* AI-content rules and when, but treats this descriptively, not as a treatment in a causal design; other Reddit papers (Moehring; Cima et al.; Zhang et al.) establish that staggered/natural-experiment DiD designs work well on Reddit for engagement and moderation outcomes generally, but for different treatments (news-feed rollout, mass deplatforming, AI-search eligibility) — none for AI-content-ban adoption specifically.

This project is positioned exactly at the gap between these two bodies: applying a large-N staggered causal design (matching the Reddit-native methodological precedents) to the substantive question the Q&A literature has only studied on a structurally different platform. No paper found combines (a) AI-content-ban adoption as the staggered treatment, (b) a social/community platform, and (c) heterogeneity by community purpose as the central object of interest.

## Key Papers

### Ma, He, Li & Wu (2026) — "The Double-edged Effect of Banning Generative AI on Online Q&A Communities: Evidence from Stack Exchange" (arXiv:2607.04601)
*(Authors, full names: Yuanhong Ma, Qinglai He, Xitong Li, Lynn Wu.)*
- **Main contribution:** Shows that a Stack Exchange-wide AI-content ban has two distinct, opposite-signed effects rather than one.
- **Method:** Difference-in-differences across the Stack Exchange network.
- **Key finding:** Ban increases question volume (more knowledge-seeking) but reduces contribution efficiency (lower share of questions receiving a satisfactory answer in the expected window); both effects concentrated in **non-STEM** communities.
- **Relevance:** Direct precedent for this project's central hypothesis — that ban effects are heterogeneous by community type, not a single average effect. The STEM/non-STEM cut is a direct analogue to our knowledge/help vs. creative/social subreddit-type cut.

### Borwankar, Khern-am-nuai, Ghosh & Kannan — "Unraveling the Impact: An Empirical Investigation of ChatGPT's Exclusion from Stack Overflow" (SSRN 4481959; *Information Systems Research*, doi:10.1287/isre.2024.1235)
*(The original SSRN working paper lists 3 authors; Ghosh was added as a co-author in the published ISR version — the 4-author byline above matches the ISR version.)*
- **Main contribution:** Isolates the ban's effect on remaining answer quality vs. participation volume.
- **Method:** Difference-in-differences, Stack Overflow.
- **Key finding:** Answer **quality rose** post-ban (more upvotes, longer, more positively received), but overall **volume and first-time-contributor participation fell**.
- **Relevance:** A direct quality-improvement channel — the mechanism this project's Hypothesis attributes to knowledge/help subreddits.

### Wang & Zheng (2024) — "Can Banning AI-generated Content Save User-Generated Q&A Platforms?" (SSRN 4750326)
- **Main contribution:** Challenges the Borwankar et al. quality-improvement finding with an opposite result.
- **Method:** Generalized synthetic control.
- **Key finding:** Largely **negative** — human answers replacing banned AI content are of *lower* average quality, which in turn dampens high-quality question-asking.
- **Relevance:** Direct evidence that the ban literature is unresolved even within the same substantive setting (Stack Exchange family) — motivates treating sign and direction as genuinely open in this project rather than assuming a quality-improvement prior.

### Xue, Wang, Zheng, Li & Tan — "Can ChatGPT Kill User-Generated Q&A Platforms?" (*Information Systems Research*, doi:10.1287/isre.2023.0561, published online 2026)
- **Main contribution:** Studies ChatGPT's *availability* (not a platform ban) as the treatment.
- **Method:** Difference-in-differences.
- **Key finding:** ChatGPT's launch triggered an average **14.09%** reduction in question-asking on Stack Overflow, growing to a 27.88% decline by May 2023, driven by uneven substitution (simpler/lower-quality questions disappear disproportionately) plus a direct quality-composition shift; effects strongest among inexperienced users, with declines in retention and new-user acquisition. *(Note: an earlier SSRN working-paper version of this study, id 4448938, reported a smaller 2.64% estimate — the 14.09%/27.88% figures are from the published ISR version cited here; do not mix the two.)*
- **Relevance:** A distinct causal object (AI availability, not a ban) that nonetheless documents the same volume/quality/retention channels this project's hypothesis relies on — useful for distinguishing "AI availability" effects from "AI ban" effects when interpreting results.

### Lloyd, Gosciak, Nguyen & Naaman (2025) — "AI Rules? Characterizing Reddit Community Policies Towards AI-Generated Content" (arXiv:2410.11698; CHI '25)
- **Main contribution:** Large-scale descriptive characterization of which subreddits adopt AI-content rules, when, and what they cover.
- **Method:** Rule-text scraping and classification across 300,000+ public subreddits, tracked over time.
- **Key finding:** AI-content rules are still uncommon but more than doubled over one year; more common in larger subreddits and art/celebrity-topic communities, less common in social-support communities; rules mostly target AI images and cite quality/authenticity concerns.
- **Relevance:** **Directly load-bearing for this project's treatment-identification methodology** — this is the closest existing work to "which subreddits ban AI content and when," using the same rules-page approach this project plans to use for treatment dating. Should be checked against/cross-validated with the project's own 1,329-subreddit treated sample before finalizing treatment dates. Also foreshadows a covariate: rule *content* (images vs. text) may itself be a heterogeneity dimension.

### Cima, Trujillo, Avvenuti & Cresci (2024) — "The Great Ban: Efficacy and Unintended Consequences of a Massive Deplatforming Operation on Reddit" (arXiv:2401.11254; Companion Publication of the 16th ACM Web Science Conference)
- **Main contribution:** Establishes a causal design for a large-scale Reddit moderation intervention (banning ~2,000 communities, not content rules).
- **Method:** Comparison of banned-community users against controls; ~16M comments, ~17,000 users, 14 months.
- **Key finding:** 15.6% of affected users left Reddit entirely; remaining users reduced toxicity by 6.6% on average, but a 5% subset increased toxicity by over 70% relative to their pre-ban level.
- **Relevance:** Reddit-native precedent for community-level moderation causal analysis and for expecting **heterogeneous, non-uniform responses** to a moderation shock — directly analogous to this project's expectation of sign-varying engagement effects.

### Cima, Tessa, Cresci, Trujillo & Avvenuti (2024) — "Investigating the Heterogeneous Effects of a Massive Content Moderation Intervention via Difference-in-Differences" (arXiv:2411.04037; also published in *Online Social Networks and Media*, 2025)
- **Main contribution:** Extends the Great Ban analysis with an explicit difference-in-differences design (vs. the companion paper's more descriptive comparison).
- **Method:** Difference-in-differences, ~53M comments, ~34,000 users.
- **Key finding:** 15.6% of moderated users abandoned the platform; remaining users decreased toxicity by 4.1% on average; a minority showed heightened toxicity but without proportionally higher engagement.
- **Relevance:** The most methodologically direct Reddit-native DiD precedent found — same platform, same "heterogeneous effects across user/community segments" framing this project needs, though neither paper uses a Callaway–Sant'Anna-style staggered estimator (see Gaps).

### Moehring — "News Feeds and User Engagement: Evidence from the Reddit News Tab" (SSRN 4193945, MIT DSpace 2022)
- **Main contribution:** Establishes a clean natural-experiment design for causal engagement effects on Reddit.
- **Method:** Difference-in-differences exploiting an iOS-only feature rollout. *(The Android-as-control-group framing is the natural design given an iOS-only rollout but was confirmed only from the abstract, not the full paper body — verify before citing precisely.)*
- **Key finding:** The News tab increased engagement with news content on iOS, but with a relatively larger increase in *low-quality* engagement (measured via voting behavior) than in higher-quality engagement, alongside increased diversity of engagement across the political spectrum.
- **Relevance:** Methodological precedent for identifying clean control groups on Reddit (platform/feature-eligibility-based rather than community-based) — relevant to this project's control-group and spillover-robustness design.

### del Rio-Chanona, Laurentsyeva & Wachs (2024) — "Large Language Models Reduce Public Knowledge Sharing on Online Q&A Platforms" (*PNAS Nexus* 3(9):pgae400)
- **Main contribution:** Documents ChatGPT's effect on Stack Overflow using a cross-country/cross-forum comparison design.
- **Method:** Comparison of Stack Overflow activity against Russian/Chinese counterparts (limited ChatGPT access) and against math-forum activity (where ChatGPT is less capable).
- **Key finding:** ~25% relative activity decline within 6 months of ChatGPT's release; no significant change in post quality; declines similar across experience levels.
- **Relevance:** A different identification strategy (comparative-market DiD) reaching a volume-decline conclusion consistent with Xue et al. — reinforces that AI availability (as distinct from a ban) reliably reduces contribution volume in Q&A settings, a useful baseline against which to interpret a ban's (potentially opposite-signed) effect.

### Narang, Ahlbom & Banerjee (2023) — "Generative AI Spurs Passive But Not Active Engagement with Content: Evidence from Field and Online Experiments" (SSRN 4558719; retitled from the earlier working-paper title "How Generative AI Impacts Content Engagement: Evidence from an Online Learning Platform")
- **Main contribution:** Field experiment (not observational) on whether AI-assisted posts change *how others engage* with content.
- **Method:** Randomized field experiment on Yellowdig.com plus two follow-up online studies.
- **Key finding:** Neither AI-only nor AI-assisted treatment significantly increased *active* engagement; AI-assisted posts generated significantly more *passive* engagement.
- **Relevance:** Introduces an active/passive engagement distinction this project should consider when defining outcomes — "unique active users" and "post volume" may move differently than a passive-engagement metric (views, low-effort upvotes) would.

### Zhang, Cui & Zhang (2026) — "The Impact of AI Search on the Online Content Ecosystem: Evidence from Google and Reddit" (arXiv:2605.16428)
- **Main contribution:** A same-platform (Reddit) DiD using content-policy-driven eligibility (SFW vs. NSFW) as the treatment/control split for a *different* AI-related shock (Google AI Overviews).
- **Method:** Difference-in-differences, SFW-eligible vs. NSFW-excluded subreddits.
- **Key finding:** AI Overviews increased engagement in SFW communities (daily comments +12.0%, commenting users +12.4%), concentrated in experience-driven (not factual) discussions; gains disappeared once conversational AI Mode launched.
- **Relevance:** Closest methodological sibling found — same platform, same "engagement" outcome family (comments, commenting users), and shows Reddit engagement responds measurably and heterogeneously (by discussion type) to AI-related shocks, reinforcing that a heterogeneity-by-community-type design is the right lens here too.

## Thematic Organization

### Theoretical Contributions
The Q&A-ban literature converges on two competing channels: a **quality/trust channel** (removing low-effort AI content raises the average quality of what remains — Borwankar et al.) and a **volume/participation channel** (removing AI content removes a source of contributions users valued, or forces lower-quality human replacement — Wang & Zheng; Ma et al.'s efficiency-decline result). No paper offers a unified theory predicting which channel dominates where; Ma et al.'s STEM/non-STEM split is the only paper to formalize *when* one channel wins, and it does so via an epistemic-rigor argument (STEM questions have verifiable answers, reducing AI's value-add and thus the ban's bite) that does not obviously map onto Reddit's social/community-identity structure — a genuine theoretical gap this project's Motivation section already stakes out.

### Empirical Findings
Across the four Stack Exchange/Stack Overflow AI-ban-or-availability papers, the *sign* of the effect on quality is contested (up: Borwankar et al.; down: Wang & Zheng; not directly measured, volume/efficiency instead: Ma et al., Xue et al.), while the effect on *volume/participation* is more consistently negative (Borwankar et al.; Xue et al.; del Rio-Chanona et al.), except where the ban itself increases question volume via renewed knowledge-seeking (Ma et al.). On Reddit specifically, the two moderation-causal papers (Cima et al. ×2) find large, heterogeneous behavioral responses to a moderation shock (departure vs. toxicity change vs. no change), and the two engagement-methodology papers (Moehring; Zhang et al.) find Reddit engagement responds measurably to feature/policy changes, with effects concentrated in specific content types rather than uniform across the platform — a pattern this project's community-type heterogeneity hypothesis directly extends.

### Methodological Innovations
Identification strategies found: single-event DiD (most Q&A papers), generalized synthetic control (Wang & Zheng), cross-market/cross-forum comparison DiD (del Rio-Chanona et al.), platform-feature-eligibility DiD (Moehring; Zhang et al.), and a randomized field experiment (Narang et al.). **None of the papers found use a Callaway–Sant'Anna-style staggered, doubly-robust DiD** — every Reddit or Q&A moderation study treats the policy change as a single, platform-wide event date (or a fixed eligibility split), not as a staggered adoption across thousands of independently-timed community decisions. This project's design is methodologically novel relative to this literature on that dimension alone, independent of the substantive contribution.

### Open Debates
1. **Does an AI-content ban raise or lower content quality?** Borwankar et al. (up) directly contradicts Wang & Zheng (down) in the same platform family — unresolved.
2. **Is the relevant effect about quality at all, or about volume/efficiency?** Ma et al. reframes the question entirely around contribution efficiency rather than quality, arguing the STEM/non-STEM heterogeneity dominates any average effect.
3. **Does AI *availability* (Xue et al.; del Rio-Chanona et al.) behave like AI *prohibition* in reverse, or are they distinct causal objects with independent mechanisms** (e.g., a ban doesn't just undo availability — it also signals platform values, which could carry its own trust effect)? No paper in this set directly tests this equivalence.

## Gaps and Opportunities

1. **No staggered, large-N causal design exists for AI-content-ban adoption.** Every ban/availability study treats the shock as a single event or a fixed eligibility split; this project's 1,329-subreddit staggered-adoption design, using Callaway–Sant'Anna, is genuinely novel on the identification-strategy axis alone.
2. **No causal study of AI-content bans exists on a social/community platform.** All ban-effect evidence is from Stack Exchange/Stack Overflow, a reputation/epistemic-value platform; whether the same mechanisms transfer to Reddit's identity/social-value structure is untested.
3. **Lloyd et al. (2025) documents *which* subreddits adopt AI rules and when, but not their causal engagement consequences** — this project is a natural, direct causal follow-up to that descriptive work and should use it as a cross-check on treatment-date coding.
4. **No paper tests a rich subreddit-type heterogeneity taxonomy** beyond Ma et al.'s binary STEM/non-STEM split; Reddit's much richer community-purpose variation (knowledge/help, creative, meme/entertainment, general social) is unexplored territory for this exact question.
5. **Spillover/SUTVA is essentially untested across this entire literature.** No paper models or checks for users migrating from a banned subreddit to a topically-adjacent one still permitting AI content — a first-order concern on Reddit given its low cost of cross-subreddit migration, unlike Stack Exchange's more siloed sub-sites.

## Suggested Next Steps

- Obtain and review Lloyd et al. (2025)'s subreddit AI-rule dataset/methodology as a cross-check for this project's own treated-subreddit identification and rule-adoption dating.
- Read Cima et al.'s two Great Ban papers in full for their control-group construction and heterogeneity-testing approach — the closest available Reddit-native template for this project's own robustness section.
- Read Borwankar et al. and Wang & Zheng in full (not just abstracts/snippets — both are SSRN-hosted and were only snippet-verified here) to extract their exact mechanism decompositions before drafting this project's Motivation section claims precisely.
- Consider Narang et al.'s active/passive engagement distinction when finalizing outcome variable definitions (post volume and unique active users are both "active" measures — worth flagging as a scope decision, not an oversight).

## Post-Flight Verification

**Claims extracted:** 11 (one citation + finding pair per Key Paper)
**Verified independently:** 11 (forked `claim-verifier` agent, fresh context, did not see this draft)
**Outcome:** FAIL → regenerated (2 HIGH discrepancies found and corrected below; all other claims MATCH)

### Verified

| ID | Claim | Evidence |
|----|-------|----------|
| C1 | Ma et al. (2026) — ban raises question volume, lowers contribution efficiency, non-STEM only | arXiv:2607.04601 abstract, verbatim match |
| C2 | Borwankar et al. — quality up, volume/first-time-contributors down | Verified against SSRN abstract + ISR listing |
| C3 | Wang & Zheng (2024) — negative, lower-quality human replacement, synthetic control | SSRN 4750326 abstract, verbatim match |
| C5 | Lloyd et al. (2025) — AI rules rare but doubled in a year, larger/art-celebrity subreddits, less common in social-support | arXiv:2410.11698 abstract, verbatim match |
| C6 | Cima, Trujillo, Avvenuti & Cresci (2024) — 15.6% left, 6.6% toxicity reduction, 5% subset +70% | WebSci 2024 companion paper, numbers verbatim |
| C7 | Cima, Tessa, Cresci, Trujillo & Avvenuti (2024) — distinct paper, 15.6%/4.1%, confirmed not a duplicate of C6 | Different arXiv ID, author order, and sample size confirmed |
| C9 | del Rio-Chanona et al. (2024) — 25% decline in 6 months, no quality change, similar across experience levels | PNAS Nexus 3(9):pgae400 abstract, verbatim match |
| C10 | Narang et al. — no active-engagement gain, passive engagement gain from AI-assisted posts | Confirmed, though paper has since been retitled (corrected in draft) |
| C11 | Zhang, Cui & Zhang (2026) — SFW/NSFW DiD, +12.0%/+12.4%, AI Mode eliminates gains | arXiv:2605.16428, verbatim match |

### Discrepancies (regenerated)

- **C4 (Xue et al.)** — original draft stated a "~2.64% average reduction" citing the published ISR DOI. The verifier found the published ISR version actually reports **14.09%** (27.88% by May 2023); 2.64% belongs to an earlier SSRN working-paper version (id 4448938) of the same study. **Corrected** in the Key Papers entry and BibTeX to cite 14.09%/27.88% against the ISR version, with an explicit note not to conflate the two estimates.
- **C8 (Moehring)** — original draft stated the News tab caused "no quality degradation." The verifier found the actual abstract reports the *opposite*: a relatively larger increase in **low-quality** engagement (via voting behavior) than in higher-quality engagement. **Corrected** in the Key Papers entry to state the finding accurately.

### Minor corrections applied (not full discrepancies)

- Ma et al.: full author first names added (Yuanhong Ma, Qinglai He, Xitong Li, Lynn Wu) — originally last-names-only.
- Borwankar et al.: added ISR DOI (10.1287/isre.2024.1235) and noted the SSRN preprint has 3 authors vs. 4 in the published version.
- Cima et al. (C7): noted the *Online Social Networks and Media* (2025) journal version alongside the arXiv preprint.
- Narang et al.: updated to the paper's current published title (was retitled from the working-paper title used in the initial draft).

## BibTeX Entries

```bibtex
@misc{ma2026doubleedged,
  title = {The Double-edged Effect of Banning Generative AI on Online Question-and-Answer Communities: Evidence from Stack Exchange},
  author = {Ma, Yuanhong and He, Qinglai and Li, Xitong and Wu, Lynn},
  year = {2026},
  eprint = {2607.04601},
  archivePrefix = {arXiv}
}

@article{borwankar2026unraveling,
  title = {Unraveling the Impact: An Empirical Investigation of ChatGPT's Exclusion from Stack Overflow},
  author = {Borwankar, ??? and Khern-am-nuai, ??? and Ghosh, ??? and Kannan, ???},
  journal = {Information Systems Research},
  year = {2026},
  doi = {10.1287/isre.2024.1235},
  note = {First names not confirmed; SSRN working-paper version (id 4481959) lists only 3 authors -- Ghosh was added for the published ISR version}
}

@misc{wang2024banning,
  title = {Can Banning AI-generated Content Save User-Generated Q\&A Platforms?},
  author = {Wang, Xiaoxiao (Shawn) and Zheng, Jinyang},
  year = {2024},
  howpublished = {SSRN Working Paper},
  doi = {10.2139/ssrn.4750326}
}

@article{xue2026chatgpt,
  title = {Can ChatGPT Kill User-Generated Q\&A Platforms?},
  author = {Xue, Junzhi and Wang, Lizheng and Zheng, Jinyang and Li, Yongjun and Tan, Yong},
  journal = {Information Systems Research},
  year = {2026},
  doi = {10.1287/isre.2023.0561},
  note = {Published-version headline estimate: 14.09\% average reduction in question-asking (27.88\% by May 2023). An earlier SSRN working paper (id 4448938) reported a smaller 2.64\% estimate -- do not conflate the two}
}

@inproceedings{lloyd2025airules,
  title = {AI Rules? Characterizing Reddit Community Policies Towards AI-Generated Content},
  author = {Lloyd, Travis and Gosciak, Jennah and Nguyen, Tung and Naaman, Mor},
  booktitle = {Proceedings of the 2025 CHI Conference on Human Factors in Computing Systems},
  year = {2025},
  doi = {10.1145/3706598.3713292}
}

@inproceedings{cima2024greatban,
  title = {The Great Ban: Efficacy and Unintended Consequences of a Massive Deplatforming Operation on Reddit},
  author = {Cima, Lorenzo and Trujillo, Amaury and Avvenuti, Marco and Cresci, Stefano},
  booktitle = {Companion Publication of the 16th ACM Web Science Conference},
  year = {2024},
  doi = {10.1145/3630744.3663608}
}

@misc{cima2024heterogeneous,
  title = {Investigating the Heterogeneous Effects of a Massive Content Moderation Intervention via Difference-in-Differences},
  author = {Cima, Lorenzo and Tessa, Benedetta and Cresci, Stefano and Trujillo, Amaury and Avvenuti, Marco},
  year = {2024},
  eprint = {2411.04037},
  archivePrefix = {arXiv},
  note = {Also published in Online Social Networks and Media, 2025}
}

@techreport{moehring2022newsfeeds,
  title = {News Feeds and User Engagement: Evidence from the Reddit News Tab},
  author = {Moehring, Alex},
  year = {2022},
  institution = {MIT},
  note = {SSRN Working Paper id 4193945}
}

@article{delriochanona2024llms,
  title = {Large Language Models Reduce Public Knowledge Sharing on Online Q\&A Platforms},
  author = {del Rio-Chanona, R. Maria and Laurentsyeva, Nadzeya and Wachs, Johannes},
  journal = {PNAS Nexus},
  volume = {3},
  number = {9},
  pages = {pgae400},
  year = {2024}
}

@techreport{narang2023generativeai,
  title = {Generative AI Spurs Passive But Not Active Engagement with Content: Evidence from Field and Online Experiments},
  author = {Narang, Unnati and Ahlbom, Carl-Philip and Banerjee, Shrabastee},
  year = {2023},
  note = {SSRN Working Paper id 4558719; retitled from the earlier draft title "How Generative AI Impacts Content Engagement: Evidence from an Online Learning Platform"}
}

@misc{zhang2026aisearch,
  title = {The Impact of AI Search on the Online Content Ecosystem: Evidence from Google and Reddit},
  author = {Zhang, Peibo and Cui, Ruomeng and Zhang, Dennis J.},
  year = {2026},
  eprint = {2605.16428},
  archivePrefix = {arXiv}
}
```
