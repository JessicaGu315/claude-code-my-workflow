# Literature Review: Econometric Solutions to Endogenous Treatment Timing — Deep Dive Beyond the Initial Search

**Date:** 2026-08-06
**Query:** Targeted follow-up search on econometric solutions to endogenous treatment timing / self-selection into treatment in DiD settings, going beyond the project's already-verified papers (Ghanem/Sant'Anna/Wüthrich 2022; Marx/Tamer/Tang 2024; Freyaldenhoven/Hansen/Shapiro 2019; Rambachan & Roth 2023 HonestDiD; Ban & Kédagni 2022). Four sub-questions: (1) synthetic-control extensions for self-selected adoption, (2) Heckman-style selection correction for staggered DiD, (3) textbook treatment of self-selected vs. externally-imposed timing, (4) whether "credible" Reddit-moderation causal papers (Chandrasekharan et al.; Cima et al.) explicitly name externally-imposed timing as what makes their design work.
**For:** advisor conversation — every citation independently verified (CoVe) before inclusion.

## Summary

The search produced two genuine hits and two genuine misses, and the misses are informative in their own right. On the synthetic-control side, two 2023 papers — Arkhangelsky & Hirshberg, and Imbens & Viviano — directly formalize what happens to synthetic control when treatment adoption is itself driven by the same unobserved factors that drive outcomes (exactly this project's suspected mechanism), rather than treating selection-on-unobservables as an afterthought the way the standard `gsynth` (Xu 2017) application does. On the Heckman-selection side, no one has literally adapted the 1979 two-stage selection model to staggered DiD, but the modern MTE (marginal treatment effects) literature is its direct intellectual descendant, and Picchetti (2023) extends MTE specifically to *sequential* self-selection into a treatment regime over multiple periods — the closest existing formalization of "a unit's choice of *when* to adopt" as an explicit selection equation.

The two negative results are the more surprising finding. Scott Cunningham's Mixtape (Chapter 9) discusses treatment endogeneity in general and Goodman-Bacon's decomposition for differential timing mechanically, but never names or contrasts self-selected-timing against externally-imposed timing as a distinct identification category — a genuine gap in the standard teaching reference, not a search failure. More strikingly, Cima et al.'s "Great Ban" paper — this project's own closest Reddit-moderation precedent — turns out to use **no control group at all** (within-user before/after comparison) and explicitly disclaims causal language, never invoking "self-selection" or "endogenous timing" by name. It does, however, contain an adjacent and genuinely useful observation: banned subreddits' activity visibly halted *before* Reddit's official ban announcement — an anticipation-like pattern the authors note as a data-collection footnote, not a formal identification threat, but one that echoes this project's own far-pre-period pattern. Chandrasekharan et al.'s 2015-ban paper could not be fully re-verified (full-text access failed twice; checked via a secondary summary only), so is flagged with appropriately lower confidence rather than reported as a clean negative.

## Key Papers

### Arkhangelsky & Hirshberg (2023) — "Large-Sample Properties of the Synthetic Control Method under Selection on Unobservables"
- **Main contribution:** Formal large-sample theory for synthetic control when treatment *assignment itself* depends on unobserved unit heterogeneity and pre-treatment data — i.e., builds in self-selection rather than assuming it away.
- **Method:** Panel data with many units; treatment assignment allowed to be a function of latent heterogeneity under both strictly and sequentially exogenous assignment processes.
- **Key finding:** SC delivers asymptotically normal estimators for a broad class of linear panel models *provided the number of pre-treatment periods is large enough and the input features (predictors used to build the synthetic control) can approximate the unobserved heterogeneity driving both selection and outcomes.*
- **Relevance:** This is the theoretical condition this project's own `gsynth` pilot silently assumed and never tested — the pilot found CV selects zero latent factors (no exploitable common-factor structure), which in this paper's own terms is direct evidence the input features/covariates on hand do **not** span the unobserved heterogeneity — i.e., this paper explains *why* `gsynth` failing here is diagnostic of exactly the selection problem suspected, not a generic implementation dead-end.

### Imbens & Viviano (2023) — "Identification and Inference for Synthetic Controls with Confounding"
- **Main contribution:** Models the exact failure mode this project suspects directly: outcomes follow a factor model where the same latent factors/loadings also determine *when* treatment is implemented and *which* units receive it.
- **Method:** Factor-model panel framework; unobserved confounders enter both the outcome process and the treatment-timing/assignment process simultaneously.
- **Key finding:** Provides identification and inference results for treatment effects under this joint confounding structure, rather than requiring it away by assumption.
- **Relevance:** Authored by Guido Imbens (2021 Nobel laureate, co-developer of much of the modern causal-panel toolkit this project already uses) — a high-visibility, defensible citation for an advisor conversation. Directly names the mechanism ("when the treatment is implemented depends on time-varying factors, and who receives the treatment depends on unit-level confounders") that matches this project's own leading hypothesis almost verbatim.

### Picchetti (2023) — "Identification in Endogenous Sequential Treatment Regimes"
- **Main contribution:** Nonparametric identification for settings where units make *repeated*, self-selected treatment decisions over multiple periods (not a single binary choice) — the sequential/dynamic generalization of Marginal Treatment Effects (MTE), the modern econometric descendant of Heckman's two-stage selection-correction tradition.
- **Method:** Dynamic instrumental-variables assumptions + a dynamic version of MTE; relaxes support restrictions and assumptions on unobservable treatment gains relative to the existing dynamic-treatment-effects literature. (Correction from an earlier draft of this review: does **not** use the g-formula — that attribution did not survive verification and has been removed.)
- **Key finding:** Provides a sieve-estimator-based identification strategy for treatment effects when the *timing* of entry into treatment is itself an endogenous, repeated choice.
- **Relevance:** The closest existing answer to sub-question 2 — not a literal Heckman two-stage model bolted onto DiD (that specific combination does not appear to exist in the literature as searched), but the direct modern equivalent: a formal selection equation over treatment *timing*, applicable in principle to "when does a subreddit choose to adopt an AI-content ban" as the endogenous sequential decision. Substantially more technical than this project's current CS/HonestDiD toolkit — a bigger lift than anything tried so far, flagged honestly as such.

### Botosaru & Ferman (2019) — "On the Role of Covariates in the Synthetic Control Method," *The Econometrics Journal* 22(2): 117–130
- **Main contribution:** Revisits whether the classic Abadie et al. (2010) synthetic-control bias bound survives when covariate balance (not just pre-treatment *outcome* balance) is imperfect.
- **Method:** Theoretical bounds analysis.
- **Key finding (corrected from an earlier draft — the direction matters):** Bounds *can* be derived without requiring perfect covariate balance, but **only at the cost of stronger assumptions and looser (less informative) bounds** — this is a trade-off, not a free pass. The paper also warns that good pre-treatment *outcome* fit alone does **not** guarantee approximate covariate balance.
- **Relevance:** Secondary/background rather than a direct fix — relevant context on how much flexibility synthetic control genuinely buys relative to DiD under imperfect balance, but not a tool that resolves this project's selection problem on its own, and should not be cited as "SC tolerates non-random assignment cheaply."

### Ben-Michael, Feller & Rothstein (2022) — "Synthetic Controls with Staggered Adoption," *JRSSB* 84(2): 351–381
*(User-proposed 2026-08-06 with an author misattribution — the third author is **Jesse Rothstein**, not Rambachan; corrected here after direct verification against the NBER working-paper page and the published PDF.)*
- **Main contribution:** Generalizes synthetic control from a single treated unit to staggered adoption via "partially pooled" SCM weights — a hyperparameter trades off per-unit balance against average-cohort balance, avoiding the bias either extreme produces alone. Implemented in the `augsynth` R package.
- **Method:** Bounds the estimation error for the average effect as a function of both per-unit and cohort-average imbalance; applied empirically to teacher collective bargaining and school spending.
- **Key finding:** Checked directly against the paper's own stated assumptions (not just the abstract): the method requires **conditional parallel trends within adoption cohorts**, not exogenous adoption timing — but it does **not** explicitly model or discuss self-selected/endogenous adoption (the words "self-select," "endogenous," and "selection on unobservables" do not appear substantively in its assignment-mechanism discussion).
- **Relevance: does NOT fill the sub-question-1 gap.** This is an estimation-mechanics contribution within the same conditional-parallel-trends assumption family already tested nine ways in this project (covariate DR, matching, gsynth, HonestDiD ×2, donut/spillover, shift-share) — not a selection-on-unobservables-aware method like Arkhangelsky-Hirshberg or Imbens-Viviano above. Citable as background on the staggered-SCM literature generally; running it would very likely be a tenth convergence on the same failing assumption, not a new lens on the identification problem.

## Sub-question 3: Textbook treatment — a genuine negative result

Checked Scott Cunningham's *Causal Inference: The Mixtape*, Chapter 9 (Difference-in-Differences) directly, twice, independently. **No specific, named discussion exists of self-selected treatment *timing* as distinct from externally-imposed timing.** The chapter's one relevant passage — "One situation where parallel trends would be obviously violated is if the treatment itself was endogenous...the assignment of the treatment status would be directly dependent on potential outcomes" — addresses treatment *endogeneity* generally, at the level of a textbook restatement of the parallel-trends assumption, not the specific self-selected-vs-imposed-timing distinction. Goodman-Bacon's decomposition appears in the differential-timing section (§9.6) purely as *mechanics* (how TWFE aggregates 2×2 comparisons under staggered timing), not as a discussion of *who chose* the timing or why that matters for identification. Every worked example in the chapter (Snow's cholera map, Card–Krueger, abortion legalization, ACA Medicaid expansion) has timing set by an external actor, and the chapter never contrasts that pattern against unit-chosen timing. This appears to be a real gap in the standard teaching reference, not a search failure — worth noting to the advisor as such, rather than assumed to exist and left uncited.

## Sub-question 4: Do "credible" Reddit-moderation causal papers name this boundary? — Two negative results, one substantively useful anyway

**Cima, Trujillo, Avvenuti & Cresci (2024), "The Great Ban"** (arXiv:2401.11254) — full text checked directly. **Confirmed negative, strongly.** Zero occurrences of "self-select," "endogenous," or "parallel trends" anywhere in the paper. More fundamentally, **the paper does not use a control-group DiD design at all** — it is a within-user before/after comparison, and the authors explicitly disclaim causal language ("care is needed in establishing causal relationships from the findings presented herein"). DiD is mentioned exactly once, as a method they did *not* use: "Future work could adopt more sophisticated causal inference techniques, for instance difference-in-differences or interrupted time series. However, finding suitable control subreddits...remains a significant challenge." This means Cima et al. cannot serve as a "credible design that works because treatment was externally imposed" comparison case at all — it isn't attempting the same kind of causal design this project is.

**One adjacent, genuinely useful detail, not a formal identification discussion:** the paper reports it "could not collect any data between May and June 2020, due to several subreddits having halted their activity, or being banned, before Reddit's public announcement of The Great Ban on June 29, 2020" — i.e., banned communities' activity measurably dropped *before* the official administrative announcement. The authors treat this as a data-collection footnote, not a threat to identification, but it is structurally the same shape as this project's own far-pre-period divergence (activity change predates the "official" treatment date) — worth citing as a documented parallel phenomenon in a comparable setting, with the explicit caveat that Cima et al. never analyze or name it as an identification concern.

**Chandrasekharan et al. (2017), "You Can't Stay Here"** — could **not** be independently verified at full-text depth; two direct fetch attempts to the paper (eegilbert.org PDF, ACM DL) failed on connection/access errors, and only a secondary blog summary was checked, which found no discussion of the self-selection-vs-external-imposition boundary. **Flagged with appropriately lower confidence, not reported as a confirmed negative** — if this specific check matters for the advisor conversation, the paper should be re-accessed directly (a university library ACM Digital Library login would likely resolve the 403) before citing its absence as fact.

## Thematic Organization

### Theoretical Contributions
Arkhangelsky-Hirshberg and Imbens-Viviano both formalize selection-on-unobservables *within* the synthetic-control/factor-model framework rather than as an external threat to be conditioned away — a materially different theoretical posture than this project's `gsynth` pilot, which used a standard interactive-fixed-effects estimator and found (via cross-validation selecting zero factors) that the available covariates don't span whatever is driving the divergence. Picchetti's dynamic MTE extends the selection-equation tradition (Heckman's direct descendant) to sequential/repeated treatment choice, formalizing "when does a unit choose to enter treatment" as its own identified object rather than a nuisance.

### Empirical Findings
No new empirical (applied) results — all four Key Papers are methodological/theoretical. The empirical content in this review is negative: neither of the two Reddit-moderation papers checked contains an empirical or discursive treatment of the self-selected-vs-externally-imposed timing distinction, despite Cima et al. being the closest available Reddit-native precedent.

### Methodological Innovations
Two genuinely new tools relative to this project's prior search: (1) Imbens & Viviano's confounding-aware synthetic control, which could in principle be applied where the standard `gsynth` pilot already ran and found no common-factor structure — worth trying if the factor-model framing itself (not just the estimator) is suspected to be the missing piece; (2) Picchetti's dynamic MTE, a substantially bigger methodological lift, requiring a genuine instrument for sequential treatment entry (the same exclusion-restriction burden this project's shift-share IV work already struggled to clear) — flagged as high-effort, not recommended as a near-term next step.

### Open Debates
1. **Is "selection on unobservables that also drives outcomes" (Arkhangelsky-Hirshberg's framing, Imbens-Viviano's framing) the same claim as "reverse causality" (this project's own working diagnosis)?** They're closely related but not identical: reverse causality implies outcomes causally drive treatment timing; selection-on-unobservables only requires a *common unobserved cause* of both. This project's own evidence (a far-pre-period divergence opening 2+ years before treatment) is arguably more consistent with the latter, weaker claim than the former, stronger one — worth being precise about this distinction with the advisor rather than treating "reverse causality" and "selection on unobservables" as interchangeable.
2. **Why does no methods textbook or Reddit-moderation paper name this boundary explicitly, if it's this consequential?** Plausible explanation, not confirmed: most applied DiD/synthetic-control work in practice studies externally-imposed treatments (policy changes, natural disasters, platform-wide rules) specifically *because* those are the settings where standard designs are known to work — meaning self-selected-timing settings may be systematically underrepresented in the both the pedagogical and empirical literature precisely because they're harder to publish credibly, not because the problem is rare or unimportant. If true, this is itself a framing point worth making explicitly in this project's own manuscript.

## Gaps and Opportunities

1. **No paper (found in this search) directly applies a selection-aware synthetic-control estimator (Arkhangelsky-Hirshberg or Imbens-Viviano) to a staggered, many-cohort setting like this project's.** Both papers are relatively recent (Nov/Dec 2023) theoretical contributions; applying either to this project's data would likely be a genuine, publishable methodological exercise on top of the substantive contribution, not just a robustness check — though a real implementation lift, comparable in scope to the shift-share IV work already attempted and set aside.
2. **No textbook names the self-selected-vs-externally-imposed timing distinction as its own category**, despite it being the exact fork separating "designs that work" (Chandrasekharan, admin-imposed) from "designs that don't" (this project, self-initiated) in this project's own working diagnosis. Worth stating explicitly and citing this review's own negative-search result as evidence, rather than assuming an authoritative source exists somewhere and eliding it.
3. **Cima et al.'s undated activity-drop-before-announcement footnote is a real, citable parallel case study**, worth a closer read for what (if anything) they say about why it didn't derail their design — likely because their design doesn't rely on a clean pre/post comparison to begin with (no control group), which sidesteps rather than solves the problem this project is facing.

## Suggested Next Steps

- Bring the theoretical distinction (selection-on-unobservables vs. reverse causality, Open Debate #1 above) to the advisor conversation explicitly — it may sharpen how the paper's limitations section is framed regardless of which further design work (if any) is pursued.
- If pursuing a further methodological fix at all: Imbens & Viviano's confounding-aware synthetic control is the more tractable of the two theoretical papers found (doesn't require a new instrument, unlike Picchetti's dynamic MTE) and could reuse the `gsynth` pilot's existing panel construction — the natural next thing to scope, not yet started.
- Re-attempt full-text access to Chandrasekharan et al. via institutional ACM Digital Library credentials before citing its absence-of-discussion as confirmed; current verification is secondary-source-only for that one paper.
- Consider directly reading Cima et al.'s activity-drop-before-announcement passage in full alongside their public dataset (Zenodo record cited in the paper) as a possible informal comparison case, with the explicit caveat that their design sidesteps rather than resolves the underlying identification problem.

## Post-Flight Verification

**Claims extracted:** 6 (4 positive citations + 2 negative/absence claims)
**Verified independently:** 6 (forked `claim-verifier` agent, fresh context, did not see this draft; direct WebFetch re-checks on primary sources for both negative claims)
**Outcome:** PARTIAL → 2 MATCH exactly as drafted, 2 required correction (both corrected in the text above before inclusion), 2 negative claims CONFIRMED (one with full confidence, full-text-verified; the Chandrasekharan negative flagged as lower-confidence, secondary-source-only)

### Corrections applied
- **Picchetti (2023):** removed an incorrect "g-formula" attribution — the paper's actual building blocks are dynamic IV assumptions + dynamic MTE with a sieve estimator; no g-formula appears in the abstract or verified content.
- **Botosaru & Ferman (2019):** reversed a drafted claim that had the paper's result backwards — bounds without perfect covariate balance require *stronger* assumptions and yield *looser* bounds, not a free pass; the paper also explicitly warns that pre-treatment outcome balance does not imply covariate balance. Reframed as a trade-off, not a workaround.
- **Chandrasekharan et al. (2017):** downgraded from an implied confirmed negative to an explicitly lower-confidence flag, since full-text access failed twice and only a secondary summary was checked — this review does not claim certainty about content it could not directly verify.

No citations were found to be fabricated; no claims required removal outright.

## BibTeX Entries

```bibtex
@misc{arkhangelsky2023largesample,
  title = {Large-Sample Properties of the Synthetic Control Method under Selection on Unobservables},
  author = {Arkhangelsky, Dmitry and Hirshberg, David},
  year = {2023},
  eprint = {2311.13575},
  archivePrefix = {arXiv}
}

@misc{imbens2023identification,
  title = {Identification and Inference for Synthetic Controls with Confounding},
  author = {Imbens, Guido W. and Viviano, Davide},
  year = {2023},
  eprint = {2312.00955},
  archivePrefix = {arXiv}
}

@misc{picchetti2023identification,
  title = {Identification in Endogenous Sequential Treatment Regimes},
  author = {Picchetti, Pedro},
  year = {2023},
  eprint = {2311.18555},
  archivePrefix = {arXiv},
  note = {Affiliation (Insper) reported by secondary sources, not independently confirmed on the arXiv abstract page}
}

@article{botosaru2019role,
  title = {On the Role of Covariates in the Synthetic Control Method},
  author = {Botosaru, Irene and Ferman, Bruno},
  journal = {The Econometrics Journal},
  volume = {22},
  number = {2},
  pages = {117--130},
  year = {2019},
  doi = {10.1093/ectj/utz001}
}

@article{benmichael2022synthetic,
  title = {Synthetic Controls with Staggered Adoption},
  author = {Ben-Michael, Eli and Feller, Avi and Rothstein, Jesse},
  journal = {Journal of the Royal Statistical Society Series B: Statistical Methodology},
  volume = {84},
  number = {2},
  pages = {351--381},
  year = {2022},
  doi = {10.1111/rssb.12448},
  note = {Estimation-mechanics contribution (partially pooled SCM weights, augsynth package) under conditional parallel trends within adoption cohorts -- does not model self-selected/endogenous adoption timing; does not fill the selection-on-unobservables gap this review otherwise addresses}
}

@book{cunningham2021causal,
  title = {Causal Inference: The Mixtape},
  author = {Cunningham, Scott},
  publisher = {Yale University Press},
  year = {2021},
  note = {Chapter 9 (Difference-in-Differences) checked directly, 2026-08-06: contains no specific discussion of self-selected vs. externally-imposed treatment timing as a distinct identification category -- reported here as a negative search result, not an omission}
}

@misc{cima2024greatban_recheck,
  title = {The Great Ban: Efficacy and Unintended Consequences of a Massive Deplatforming Operation on Reddit},
  author = {Cima, Lorenzo and Trujillo, Amaury and Avvenuti, Marco and Cresci, Stefano},
  year = {2024},
  eprint = {2401.11254},
  archivePrefix = {arXiv},
  note = {Full text re-checked 2026-08-06 specifically for a self-selection/externally-imposed-timing discussion: none found. Uses a within-user before/after design with NO control group; explicitly disclaims causal language. Already cited in this project's main lit review (lit_review_reddit_ai_content_bans_engagement.md) for its DiD companion paper -- this entry is for the re-verified absence-of-discussion finding specifically.}
}
```
