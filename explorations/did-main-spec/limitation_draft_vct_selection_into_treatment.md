# Limitation-section draft: V_ct selection-into-treatment

**Status:** DRAFT — prose for `Paper/manuscript.tex`'s Limitations section, once the manuscript exists. Not yet inserted anywhere.

**Note on framing:** I searched the repo for the exact phrase "penetration intensity is not randomly assigned" to match its existing wording and couldn't find it verbatim — the closest existing framing is the general identification-threat language already used elsewhere in this project's diagnostics (e.g. `diagnostic_pretrend_predicts_timing.R`'s framing of "endogenous treatment targeting"). The draft below is written to be consistent with that standing concern rather than quoting text that may not exist as stated; if there's a specific passage you had in mind, point me to it and I'll match it exactly.

**Source finding:** `explorations/did-main-spec/diagnostic_pretrend_predicts_timing.R`.

---

## Draft prose

A standard threat to this design's identification is that `yelp_penetration` — and, more specifically here, *which* counties ever accumulate enough sustained platform activity to be treated at all — is not randomly assigned across markets. We test this directly for `V_ct` by asking whether a county's pre-period variety growth predicts its subsequent treatment status.

We find two distinct results, not one. Regressing *time-to-treatment* among counties that are eventually treated on their pre-period `V_ct` growth slope yields a statistically null, wrong-signed coefficient (estimate +442.9, SE 479.2, p=0.36) — pre-period growth does not predict *how quickly* a county crosses the treatment threshold once it is on that trajectory. But regressing the *probability of ever being treated* (across all 186 counties, using a comparable early-window growth measure for treated and never-treated counties alike) on the same pre-period growth measure yields a significant, correctly-signed positive coefficient (estimate 1.561, SE 0.551, p=0.0051): counties with faster pre-existing growth in restaurant variety are significantly more likely to ever cross the sustained-penetration threshold that defines treatment in this design.

This is a selection margin, not a timing margin, and the distinction matters for how to read it. It is consistent with a straightforward endogenous-targeting story — Yelp's platform growth (whether through the company's own market-entry decisions, organic user adoption, or some correlate of both) reaches already-thriving restaurant markets before it reaches stagnant ones — rather than with penetration timing itself being driven by pre-existing trends within a market that was always going to be treated. We cannot rule out that some part of the estimated relationship between `yelp_penetration` and `V_ct` reflects this selection rather than a causal effect of penetration on variety: markets selected into treatment partly *because* their restaurant variety was already growing will mechanically show higher `V_ct` among treated counties even absent any causal channel running from penetration to variety.

We do not attempt to correct for this here. The corrected-treatment-definition and functional-form robustness checks reported in the main results (see [cross-reference to the relevant results/methods section]) hold `yelp_penetration`'s treatment-timing construction fixed and ask questions about functional form and mechanism conditional on that construction; neither addresses the deeper selection concern documented in this section, and neither was designed to. `HHI_ct` was not found to have the same problem under the equivalent test — its result is not exempt from this caveat by extension, but the diagnostic evidence for a selection threat is specific to `V_ct`, not a blanket concern about every outcome in this design.

Consequently, we present the `V_ct` results throughout this paper as suggestive rather than as a validated causal estimate, and we flag this explicitly wherever `V_ct` is discussed rather than only here. A credible resolution would require an instrument for treatment (timing and/or intensity) that is plausibly unrelated to a county's pre-existing variety trajectory — for example, following Bao, Fang & Osborne's (SSRN 4804928) use of broadband/wireless infrastructure investment to instrument for Yelp penetration in a closely related empirical setting. We have not pursued this; it is future work, contingent on whether the gain in identification is judged worth the investment relative to this paper's other contributions.

---

## Notes for whoever revises this draft

- The bracketed cross-reference needs a real target once the manuscript/results section exists.
- If IV work is undertaken later, this section should be rewritten to report the IV result rather than only flagging the concern — don't let this draft's "future work" framing survive past the point where it's actually done.
- Consider whether this belongs in the main Limitations section or as a dedicated subsection under the V_ct results themselves — the current draft assumes the latter is preferable (flagged "wherever V_ct is discussed," not just once), but that's a structural call for whoever assembles the manuscript.
