# Literature Review: Self-Selection into Treatment as a Cause of Parallel-Trends Failure in DiD

**Date:** 2026-08-06
**Query:** Methodological literature on self-selection into treatment causing parallel-trends violations in difference-in-differences designs, and proposed econometric solutions (diagnostics, sensitivity analysis, IV corrections). Motivated by the Reddit AI-ban project's pre-trend surviving ~8 specification checks — consistent with subreddits selecting into the AI ban based on their own trajectory (selection-on-trends) rather than a mechanical confound.

## Summary

This is a genuinely active, mostly-2019-onward literature, and it splits cleanly into three layers that map onto three different things you could do next. The **theoretical layer** (Ghanem/Sant'Anna/Wüthrich; Marx/Tamer/Tang; Kahn-Lang & Lang) formalizes exactly your suspicion: parallel trends is not a assumption-free "identification-by-design" property of DiD, it is itself a restriction on how units select into treatment, and if that selection is driven by anticipated or past outcome dynamics (a subreddit banning AI content *because* its engagement is declining, or because moderators anticipate a decline), parallel trends fails mechanically, not by accident. The **diagnostic layer** (Roth 2022; Bilinski & Hatfield; Marcus & Sant'Anna; and Freyaldenhoven-Hansen-Shapiro's own diagnostic implication) tells you that a visual pre-trends check — even one replicated 8 ways — is a weak test: standard pretests are underpowered and get the error-cost asymmetry backwards. The **correction layer** (Freyaldenhoven-Hansen-Shapiro's IV; Rambachan & Roth's HonestDiD; Ban & Kédagni's bounds) is the part most directly actionable for you: FHS's 2SLS solution is architecturally the closest published precedent to what your shift-share IV work is already attempting, and HonestDiD gives you a fallback that doesn't require an instrument at all if the IV work stalls.

The throughline across all of this: **none of these papers "fix" a failed pre-trends test by finding a better control group.** They either (a) formally model the selection process and derive what estimand DiD actually identifies under it, (b) bound the answer using the size of the observed pre-trend as information about the unobserved post-trend, or (c) instrument the treatment using a variable correlated with the same unobserved confound but not itself a channel for the treatment effect — which is precisely the logic your shift-share/diffusion IV design already invokes. This literature gives you the formal vocabulary and the citation backing to defend that design choice, plus a cheap fallback (HonestDiD) and a sharper falsification test (Roth's pretest-power critique, applied against your existing 8 checks) worth running regardless of which correction you ultimately lead with.

## Key Papers

### Ghanem, Sant'Anna & Wüthrich (2022) — "Selection and Parallel Trends"
- **Main contribution:** Derives necessary and sufficient conditions on the *selection-into-treatment mechanism* for parallel trends to hold, for both separable and nonseparable outcome models.
- **Method:** Theoretical/econometric; no new estimator, but a decomposition of DiD bias into selection components.
- **Key finding:** Parallel trends is not assumption-free — it implicitly restricts how units are allowed to select into treatment. Provides an interpretable menu of sufficient selection conditions and simple strategies for benchmarking how much of DiD bias comes from each component.
- **Relevance:** The formal foundation for your working hypothesis. If you want to argue rigorously that your pre-trend reflects selection-on-trends rather than a mechanical confound, this paper's bias decomposition is the right framework to cite and, ideally, apply directly to your data (it gives concrete, implementable diagnostics, not just a theorem).

### Marx, Tamer & Tang (2024) — "Parallel Trends and Dynamic Choices," *JPE Microeconomics* 2(1): 129–171
- **Main contribution:** Connects parallel trends to structural models of dynamic choice — treatment as a decision made by a forward-looking agent (here, subreddit moderators) rather than an exogenous shock.
- **Method:** Theoretical, grounded in dynamic discrete-choice modeling.
- **Key finding:** Characterizes exactly when dynamic selection motives (agents choosing treatment timing partly based on anticipated or realized outcome paths) violate parallel trends, and what alternative identifying assumptions remain available in that case.
- **Relevance:** Directly applicable framing device: subreddit moderators plausibly decide to ban AI content *in response to* declining community health/engagement trends, which is exactly the "dynamic choice" selection story this paper formalizes. Useful for the advisor-facing writeup of *why* the pre-trend is a selection story, not a data problem.

### Kahn-Lang & Lang (2020) — "The Promise and Pitfalls of Differences-in-Differences," *JBES* 38(3): 613–620 (NBER WP 24857, 2018)
- **Main contribution:** An influential conceptual critique arguing pre-treatment parallel trends is neither necessary nor sufficient for the counterfactual parallel-trends assumption DiD actually needs.
- **Method:** Conceptual/expository, illustrated via "16 and Pregnant" and other applied examples.
- **Key finding:** Any credible DiD paper must explain *why* treatment and control groups differ in levels pre-treatment, and argue why that same reason wouldn't also generate differential trends — a pre-trends test alone doesn't discharge this burden.
- **Relevance:** The right paper to cite when explaining to reviewers/advisors why passing (or failing) a pre-trends test doesn't settle the identification question on its own — reframes the burden of proof as "why did banned and non-banned subreddits differ to begin with."

### Roth (2022) — "Pretest with Caution: Event-Study Estimates after Testing for Parallel Trends," *AER: Insights* 4(3): 305–322
- **Main contribution:** Formally shows two failure modes of standard pre-trends testing: low statistical power to detect real violations, and distorted post-pretest inference (bias + undercoverage) when estimation is conditioned on having passed the test.
- **Method:** Theoretical + simulations calibrated to a survey of published DiD papers.
- **Key finding:** Conventional pre-trends tests are weaker evidence than practitioners treat them as, in both directions — a "clean" pre-trends plot doesn't prove parallel trends, and even a genuinely failing test, if it's the *n*-th test run, needs the multiple-testing/selection-on-the-test-outcome problem addressed.
- **Relevance:** Directly bears on interpreting your 8 separate robustness checks — worth explicitly checking whether the *persistence* of the pre-trend across 8 specifications is itself evidence against pure "underpowered test" explanations (an underpowered test failing 8 times independently is informative), and whether any of the 8 checks implicitly conditioned on a prior pretest outcome.

### Bilinski & Hatfield — "Nothing to See Here? A Non-Inferiority Approach to Parallel Trends," *Statistics in Medicine* (2026; arXiv:1805.03273)
- **Main contribution:** Argues the standard parallel-trends pretest inverts the appropriate error-cost asymmetry — it tightly controls the chance of *falsely rejecting* parallel trends, when what matters is tightly controlling the chance of *missing* a real, effect-sized violation.
- **Method:** Proposes a non-inferiority/equivalence test as an alternative, calibrated on the scale of the treatment effect itself.
- **Key finding:** A pre-trends test can "pass" by construction under low power even when the true pre-trend is large enough to bias the treatment-effect estimate meaningfully.
- **Relevance:** A sharper diagnostic than a standard visual/coefficient pre-trends check — worth running as a formal test of whether your surviving pre-trend is large enough, relative to your estimated ATT, to be a first-order threat (as opposed to a statistically-detectable-but-substantively-small nuisance).

### Marcus & Sant'Anna (2021) — "The Role of Parallel Trends in Event Study Settings," *JAERE* 8(2) (arXiv:2009.01963)
- **Main contribution:** Shows that different staggered-DiD/event-study estimators (TWFE, Callaway-Sant'Anna, etc.) rely on different — not interchangeable — parallel-trends assumptions, and identify different causal parameters even when all "pass" a pre-trends check.
- **Method:** Theoretical comparison across staggered-adoption DiD estimators.
- **Key finding:** A robustness-vs-efficiency tradeoff: stronger PT assumptions buy more precision but are more fragile; practitioners should be explicit about which PT variant their chosen estimator (here, Callaway-Sant'Anna) actually requires.
- **Relevance:** Useful for precisely stating *which* parallel-trends assumption your CS specification requires (vs. a weaker or stronger alternative), which matters for correctly framing what the persistent pre-trend is actually violating.

### Freyaldenhoven, Hansen & Shapiro (2019) — "Pre-event Trends in the Panel Event-Study Design," *AER* 109(9): 3307–3338
- **Main contribution:** The closest published precedent to your own shift-share/diffusion IV strategy. Proposes a 2SLS solution when pre-trends arise from an unobserved confound correlated with both the outcome and treatment timing.
- **Method:** Requires an auxiliary covariate that is related to the same confound as the outcome, but is *not itself affected by the treatment* — this covariate instruments out the confound, and causal inference remains valid even in the presence of genuine pre-event trends (i.e., it doesn't require parallel trends to hold at all).
- **Key finding:** Under their exclusion restriction, treatment effects are point-identified via 2SLS without needing pre-trends to vanish — pre-trends become informative about the confound's strength rather than disqualifying the design.
- **Relevance:** **Most directly actionable paper in this review.** This is architecturally almost exactly your shift-share IV logic: an instrument correlated with the same underlying driver of subreddit-level engagement trends and AI-ban adoption, but excluded from directly causing the engagement outcome except through the ban. Worth explicitly citing as the methodological template and checking your instrument against their exact exclusion-restriction language and their diagnostic approach (they show how to test instrument relevance/validity in this exact setting).

### Rambachan & Roth (2023) — "A More Credible Approach to Parallel Trends," *Review of Economic Studies* 90(5): 2555–2591
- **Main contribution:** "HonestDiD" (the accompanying package's name, not the paper's own term) — a sensitivity-analysis / partial-identification approach that bounds plausible post-treatment parallel-trends violations using the *magnitude of the observed pre-treatment violation* as a restriction, rather than assuming it away.
- **Method:** Partial identification; researcher specifies how much worse the post-treatment violation could plausibly be relative to the pre-treatment one (e.g., no worse, or bounded by some multiple), and the method returns a robust confidence set for the ATT under that restriction.
- **Key finding:** Even with a nontrivial pre-trend, a bounded and interpretable robust confidence set for the ATT is still recoverable, without requiring exact parallel trends or an instrument.
- **Relevance:** The natural fallback if the shift-share IV work doesn't fully resolve within your timeline — HonestDiD lets you report "the ATT sign is robust up to X magnitude of PT violation" using your own persistent pre-trend's estimated size as the calibration input, and is now close to a referee-expected robustness check in top marketing/IS/econ outlets for exactly this situation.

### Ban & Kédagni (2022/2023, working paper) — "Robust Difference-in-Differences Models" (arXiv:2211.06710)
- **Main contribution:** Reinterprets parallel trends through the lens of selection bias directly, using multiple pre-treatment periods and baseline covariates to bound the ATT.
- **Method:** Partial identification. The core assumption is that the **post-treatment selection bias lies in the convex hull of the pre-treatment selection biases** (i.e., extrapolates plausible bounds on post-period selection from the pattern of selection bias visible across multiple pre-periods) — not a purely "contextual knowledge" assumption.
- **Key finding:** Yields an identified set for the ATT that is guaranteed to contain both the true treatment effect and the conventional (potentially biased) DiD estimand.
- **Relevance:** A second bounds-based alternative to HonestDiD, worth comparing since it uses the *shape* of the multi-period pre-trend (which you already have across 8 specifications) as its main identifying input rather than requiring a single sensitivity parameter to be chosen by the researcher. Note: still a working paper, no journal publication located as of this review.

### Rathnayake, Negi, Bartalotti & Zhao — "Difference-in-Differences with Sample Selection" (arXiv:2411.09221)
- **Main contribution:** A related but *distinct* mechanism — endogenous **sample selection** (whether an outcome is observed at all post-treatment, e.g., attrition) rather than selection into treatment itself.
- **Method:** Partial identification/bounds on the ATT for the always-observed subpopulation, extended to covariates, repeated cross-sections, and staggered adoption designs.
- **Key finding:** Conventional DiD fails to recover a causally meaningful effect under this kind of selection even when treatment assignment itself is independent of the selection process.
- **Relevance:** Flagged for completeness but likely a secondary concern for you — relevant only if subreddits that ban AI content are also differentially likely to *stop reporting/exist* in your panel post-ban (attrition-style selection), as opposed to the treatment-timing selection story that's the primary suspect here.

## Thematic Organization

### Theoretical Contributions
Ghanem/Sant'Anna/Wüthrich and Marx/Tamer/Tang are the two papers that formally characterize *when* selection into treatment breaks parallel trends — the former via general nonparametric selection conditions, the latter via structural dynamic-choice modeling. Kahn-Lang & Lang is the accessible, non-technical version of the same warning, useful for a methods appendix aimed at non-specialist readers (e.g., a marketing-journal audience per your target outlets).

### Diagnostics
Roth (2022) and Bilinski & Hatfield attack the *test itself*, not the design — showing standard pre-trends tests are underpowered and miscalibrated for the error you actually care about. Marcus & Sant'Anna clarify that different staggered estimators (including Callaway-Sant'Anna) test different PT variants, so "passing a pre-trends check" needs to specify which estimator's assumption is being tested. None of these three papers offer a fix; they narrow what a failed (or passed) pre-trends check is actually evidence of.

### Corrections / Instruments
Three genuinely different remedies, not mutually exclusive: (1) Freyaldenhoven-Hansen-Shapiro's IV approach — instrument the treatment using a covariate sharing the confound but not the treatment channel, closest to your shift-share design; (2) Rambachan & Roth's HonestDiD — no instrument needed, bounds the ATT using the pre-trend's own magnitude; (3) Ban & Kédagni — bounds using the pattern across multiple pre-periods. A credible paper facing your exact problem would likely lead with (1) as the primary identification strategy and report (2) as a no-instrument-required robustness check, which matches your project's current shift-share-IV-primary / diffusion-IV-secondary structure.

### Open Debates
1. **Is a persistent-across-specifications pre-trend evidence of selection, or evidence of an underpowered test that keeps failing to reject non-parallel trends for the same statistical reason each time?** Roth (2022) and Bilinski & Hatfield don't fully resolve this; it likely requires explicitly computing the power of each of your 8 checks against a plausible effect-sized violation (Bilinski & Hatfield's framework is built for exactly this calculation).
2. **When is an IV-based fix (FHS) preferable to a bounds-based fix (Rambachan-Roth / Ban-Kédagni)?** The literature doesn't rank these — FHS requires a defensible exclusion restriction (a real cost), while HonestDiD/Ban-Kédagni require no instrument but only deliver a bounded, not point-identified, answer. This is a judgment call the project will need to make explicit, not one the literature settles.

## Gaps and Opportunities

1. **No paper in this set applies these frameworks to a platform-governance/staggered-community-adoption setting like yours** — all the selection-focused theory papers use canonical policy-adoption examples (state minimum wage laws, etc.), not decentralized moderator decisions across thousands of independent communities. Applying Ghanem/Sant'Anna/Wüthrich's selection-mechanism taxonomy explicitly to "why does a subreddit's moderation team adopt an AI ban" would be a genuine methodological contribution layered on top of your substantive one.
2. **Freyaldenhoven-Hansen-Shapiro's framework has, as far as this search found, not previously been paired with a shift-share instrument construction** — worth checking explicitly whether your shift-share IV satisfies their exact exclusion restriction (the auxiliary covariate must share the confound but not be affected by treatment) as a formal robustness step, not just an analogy.
3. **No direct empirical test of Roth's pretest-power critique against a design that already ran 8 independent robustness checks** — computing the joint/implied power of your 8-method pre-trend battery (rather than treating each as an independent piece of evidence) is a novel diagnostic step this literature suggests but no paper here executes.

## Suggested Next Steps

- Read Freyaldenhoven, Hansen & Shapiro (2019) in full and explicitly map your shift-share instrument onto their exclusion-restriction requirements — this is the paper to cite as the identification-strategy precedent in the methods section.
- Run Rambachan & Roth's HonestDiD sensitivity analysis (R package `HonestDiD`) as a parallel, no-instrument-required robustness check regardless of how the shift-share IV work resolves — cheap to implement given you already have the pre-trend coefficients from the CS event-study output.
- Apply Bilinski & Hatfield's non-inferiority test to at least your primary specification, to get a calibrated answer to "is the surviving pre-trend large enough, relative to the estimated ATT, to be a first-order threat" rather than relying on statistical significance alone.
- Consider a short subsection explicitly invoking Ghanem/Sant'Anna/Wüthrich's selection-mechanism framework to formalize the "moderators ban AI content in response to declining engagement" story as the specific selection mechanism at work — this both strengthens the shift-share IV's motivating narrative and gives referees a citation trail showing the pre-trend was investigated rigorously, not glossed over.

## Post-Flight Verification

**Claims extracted:** 10 (one citation + content-claim pair per Key Paper)
**Verified independently:** 10 (forked `claim-verifier` agent, fresh context, did not see this draft)
**Outcome:** PASS — 8 MATCH, 2 PARTIAL (both corrected below and in the entries above)

### Corrections applied
- **Bilinski & Hatfield** — corrected title from an early working-paper variant ("...and other model assumptions") to the current published title, "Nothing to See Here? A Non-Inferiority Approach to Parallel Trends" (*Statistics in Medicine*, 2026, DOI 10.1002/sim.70296).
- **Ban & Kédagni** — corrected arXiv ID to 2211.06710, flagged as still a working paper (no journal publication located), and corrected the identifying-assumption description from "contextual/institutional knowledge" to the paper's actual assumption (post-treatment selection bias lies in the convex hull of pre-treatment selection biases).
- **Marx, Tamer & Tang** — upgraded from "forthcoming" to the confirmed published citation, *JPE Microeconomics* 2(1): 129–171 (2024).

## BibTeX Entries

```bibtex
@misc{ghanem2022selection,
  title = {Selection and Parallel Trends},
  author = {Ghanem, Dalia and Sant'Anna, Pedro H. C. and W\"uthrich, Kaspar},
  year = {2022},
  eprint = {2203.09001},
  archivePrefix = {arXiv}
}

@article{marx2024parallel,
  title = {Parallel Trends and Dynamic Choices},
  author = {Marx, Philip and Tamer, Elie and Tang, Xun},
  journal = {Journal of Political Economy Microeconomics},
  volume = {2},
  number = {1},
  pages = {129--171},
  year = {2024},
  eprint = {2207.06564},
  archivePrefix = {arXiv}
}

@article{marcus2021role,
  title = {The Role of Parallel Trends in Event Study Settings: An Application to Environmental Economics},
  author = {Marcus, Michelle and Sant'Anna, Pedro H. C.},
  journal = {Journal of the Association of Environmental and Resource Economists},
  volume = {8},
  number = {2},
  year = {2021},
  doi = {10.1086/711509},
  eprint = {2009.01963},
  archivePrefix = {arXiv}
}

@article{freyaldenhoven2019preevent,
  title = {Pre-event Trends in the Panel Event-Study Design},
  author = {Freyaldenhoven, Simon and Hansen, Christian and Shapiro, Jesse M.},
  journal = {American Economic Review},
  volume = {109},
  number = {9},
  pages = {3307--3338},
  year = {2019},
  doi = {10.1257/aer.20180609}
}

@article{rambachan2023more,
  title = {A More Credible Approach to Parallel Trends},
  author = {Rambachan, Ashesh and Roth, Jonathan},
  journal = {Review of Economic Studies},
  volume = {90},
  number = {5},
  pages = {2555--2591},
  year = {2023},
  note = {Companion software package: HonestDiD}
}

@article{roth2022pretest,
  title = {Pretest with Caution: Event-Study Estimates after Testing for Parallel Trends},
  author = {Roth, Jonathan},
  journal = {American Economic Review: Insights},
  volume = {4},
  number = {3},
  pages = {305--322},
  year = {2022},
  doi = {10.1257/aeri.20210236}
}

@article{bilinski2026nothing,
  title = {Nothing to See Here? A Non-Inferiority Approach to Parallel Trends},
  author = {Bilinski, Alyssa and Hatfield, Laura A.},
  journal = {Statistics in Medicine},
  year = {2026},
  doi = {10.1002/sim.70296},
  eprint = {1805.03273},
  archivePrefix = {arXiv}
}

@article{kahnlang2020promise,
  title = {The Promise and Pitfalls of Differences-in-Differences: Reflections on '16 and Pregnant' and Other Applications},
  author = {Kahn-Lang, Ariella and Lang, Kevin},
  journal = {Journal of Business \& Economic Statistics},
  volume = {38},
  number = {3},
  pages = {613--620},
  year = {2020},
  note = {NBER Working Paper 24857, 2018}
}

@misc{ban2022robust,
  title = {Robust Difference-in-Differences Models},
  author = {Ban, Kevin and K\'edagni, D\'esir\'e},
  year = {2022},
  eprint = {2211.06710},
  archivePrefix = {arXiv},
  note = {Working paper as of this review; no journal publication located}
}

@misc{rathnayake2024differenceindifferences,
  title = {Difference-in-Differences with Sample Selection},
  author = {Rathnayake, Gayani and Negi, Akanksha and Bartalotti, Otavio and Zhao, Xueyan},
  year = {2024},
  eprint = {2411.09221},
  archivePrefix = {arXiv}
}
```
