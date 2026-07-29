# Literature Review: Yelp Penetration & Product Variety

**Date:** 2026-07-26
**Query:** Broad first-pass literature review for the "Yelp Penetration & Product Variety" project — a micro-founded theory model + Gardner (2022) 2SDiD empirical strategy on how Yelp platform penetration affects restaurant product variety. Scope (per user selection): online platforms/reviews & consumer demand; product variety/differentiation in IO theory; restaurant-industry/local-retail economics.

**Status:** Post-Flight Verified (PASS) — see verification block at the end.

## Summary

Three literatures bear on this project. First, an empirical literature establishes that online review platforms — Yelp specifically — causally affect restaurant demand, and that this effect is concentrated among *independent* restaurants rather than chains, because reviews substitute for the brand reputation chains already have (Luca; Anderson & Magruder; Fang). This is the demand-side mechanism the project's DiD strategy will need to isolate, and it already suggests a channel from Yelp penetration to product variety: if Yelp disproportionately helps independents survive and be discovered, and independents are more likely to supply differentiated/niche cuisines than chains, Yelp penetration could mechanically raise measured variety by changing the *composition* of surviving/entering restaurants, not only by changing incumbents' product choices. A companion strand studies platform integrity — review manipulation intensifies exactly where reputation stakes are highest (Luca & Zervas) — which matters for interpreting `yelp_rating`/`yelp_sentiment` as clean quality signals in the data.

Second, the IO theory of product variety runs from the foundational monopolistic-competition models (Spence 1976; Dixit & Stiglitz 1977) — which already contain the tension the project's micro-founded model will need to take a position on: fixed costs plus love-of-variety preferences pin down whether market-provided variety is above or below the social optimum — through empirical applications that estimate variety effects of a market-structure shock (Berry & Waldfogel's radio mergers; Fan's newspaper ownership consolidation) and through structural entry models with endogenous product-type choice (Mazzeo; Seim) that are the closest existing empirical template for "what determines the *type* of restaurant that enters a market," directly relevant background for a restaurant-variety application.

Third, restaurant-specific IO work (Jin & Leslie's hygiene-grade-card study) shows the general pattern this project extends to online reviews: better public information about restaurant quality changes firm behavior and market outcomes, with effects concentrated where information was previously scarcest — the same logic Anderson & Magruder and Fang find for Yelp itself (larger effects near highway exits / for travelers, where consumers have the least outside information).

Fourth, added 2026-07-28 while interpreting this project's own empirical results: a fourth, adjacent literature on digital platforms and product variety splits into two opposing views that this project's finding directly engages. Anderson (2006) popularized the *long-tail* thesis — digital shelf space and low search costs let niche products find viable audiences, expanding variety. Brynjolfsson, Chen & Gao (2025) offer recent, well-identified confirmation of this view (product titles nearly doubled on a large e-commerce platform, with disproportionate welfare gains from niche products). Fleder & Hosanagar (2009) — the source of this project's theory model's algorithmic/attention-burial mechanism — offer the counterpoint: recommender/discovery systems can instead *concentrate* sales on already-popular items through path-dependent reinforcement, reducing aggregate diversity even as individual consumers find each purchase more novel. This project's own empirical result (Section on functional-form robustness, `explorations/did-main-spec/`) lands on the concentration side of this tension, but at a *specific density threshold* rather than as a blanket effect — see the Discussion draft (`explorations/did-main-spec/discussion_draft_concentration_bias_boundary.md`) for the full positioning.

## Key Papers

### Luca (2016, rev.; first circulated 2011) — "Reviews, Reputation, and Revenue: The Case of Yelp.com"
- **Main contribution:** Foundational paper on the causal effect of Yelp ratings on restaurant revenue.
- **Method:** Regression discontinuity around Yelp's rounding thresholds for star ratings; combines Yelp reviews with Washington State Department of Revenue restaurant sales data.
- **Key finding:** A one-star increase in Yelp rating increases revenue by 5–9%; the effect is driven by *independent* restaurants — chain-affiliated restaurants show no rating effect. Chain market share declines as Yelp penetration rises.
- **Relevance:** Direct precedent for the project's mechanism (Yelp reallocates demand toward independents) and for using rating/penetration variables from a similar data structure.
- **Note:** Harvard Business School Working Paper No. 12-016 — flagging that I could not confirm a separate peer-reviewed journal placement; cite as a working paper unless you have a published version on hand.

### Anderson & Magruder (2012) — "Learning from the Crowd: Regression Discontinuity Estimates of the Effects of an Online Review Database"
- **Main contribution:** Companion RD design to Luca, using reservation availability (OpenTable "sold out" status) rather than revenue.
- **Method:** RD at Yelp's half-star rounding thresholds.
- **Key finding:** An extra half-star causes restaurants to sell out 19 percentage points (49%) more often; effect is larger where alternative information is scarcer.
- **Relevance:** The "larger effect where information is scarcer" result is the same logic the project needs for identifying where Yelp penetration should matter most for variety (e.g., newer/less-known cuisines, non-downtown markets).

### Fang (2022) — "The Effects of Online Review Platforms on Restaurant Revenue, Consumer Learning, and Welfare"
- **Main contribution:** Extends the Luca/Anderson–Magruder result with a broader Texas dataset spanning multiple review platforms, and separates a *learning* channel from a pure reputation channel.
- **Method:** Panel analysis of review activity and restaurant revenue/survival, Texas.
- **Key finding:** Doubling review activity raises high-quality independent restaurants' revenue 5–19% and lowers low-quality ones' by a similar margin (a *sorting*/learning result, not just a level shift); effects are twice as large near highway exits (travelers vs. locals); effects fade as restaurants age; chains and long-established independents are unaffected.
- **Relevance:** Very close to this project's setting (Texas restaurant data, review-platform effects) — worth checking whether this paper's data source or sample overlaps with `Data/regdata0626_variety.csv`, and whether its highway/age heterogeneity results should inform the DiD's heterogeneity analysis (the dataset already has `near_highway_unadj`/`hwy_rest`).

### Luca & Zervas (2016) — "Fake It Till You Make It: Reputation, Competition, and Yelp Review Fraud"
- **Main contribution:** Documents Yelp review manipulation and its economic determinants.
- **Method:** Yelp's own fraud-filter flags as a proxy for manipulated reviews; ~16% of restaurant reviews are filtered.
- **Key finding:** Review fraud rises when reputation is weak (few reviews, or a recent run of bad reviews) and with local competitive pressure.
- **Relevance:** A measurement-validity caveat for the project's `yelp_rating`/`yelp_sentiment` variables — manipulation is not random noise, it's correlated with exactly the competitive conditions (entry, weak incumbents) the DiD will study.

### Fleder & Hosanagar (2009) — "Blockbuster Culture's Next Rise or Fall: The Impact of Recommender Systems on Sales Diversity"
- **Main contribution:** Reconciles two incompatible intuitions about recommender/discovery systems — that they help consumers find niche products (raising sales diversity) versus that they reinforce already-popular items (concentrating sales) — via analytical modeling of path-dependent recommendation dynamics plus simulation combining choice models with actual recommender implementations.
- **Method:** Theoretical model + simulation; no restaurant/local-market application.
- **Key finding:** Recommender systems can *decrease* aggregate sales diversity even while making each individual consumer's purchases more novel — popularity-based recommendation logic reinforces already-prominent items over time, a path-dependent concentration effect.
- **Relevance:** This project's theory model's primary mechanism (algorithmic/attention burial) is adapted directly from this paper. Added 2026-07-28 alongside Anderson (2006) and Brynjolfsson, Chen & Gao (2025) — see "Platform variety: two sides of an active tension" below.

### Anderson (2006) — *The Long Tail: Why the Future of Business Is Selling Less of More*
- **Main contribution:** Popularized the "long tail" thesis — digital platforms remove physical shelf-space constraints, so niche products that couldn't survive in brick-and-mortar retail find viable audiences online, shifting aggregate demand away from blockbusters toward a long tail of niches.
- **Method:** Trade book; extends Anderson's October 2004 *Wired* article of the same name. Popular economics, not a peer-reviewed empirical paper.
- **Key finding:** Digital retailers' effectively unlimited catalog size + low search costs let niche-product demand aggregate across a much larger potential audience than physical retail allows, producing a "long tail" of viable niche sales.
- **Relevance:** The optimistic baseline this project's finding sits in tension with — see "Platform variety: two sides of an active tension" below. Cite as the canonical statement of the discovery/variety-expansion view, not as a peer-reviewed empirical result.

### Brynjolfsson, Chen & Gao (2025) — "Gains from Product Variety: Evidence from a Large Digital Platform"
- **Main contribution:** Quantifies welfare gains from product-variety growth on a large Chinese e-commerce platform, and shows accounting for the niche demand elasticity of new products matters far more than price effects.
- **Method:** Sales data on three book categories, 2015 vs. 2019, on a large digital platform; demand estimation with variety/welfare accounting.
- **Key finding:** Product titles nearly doubled 2015→2019 while prices fell slightly; most new products are niche with less elastic demand; properly accounting for this generates welfare gains ~40× larger than the gains from lower prices alone; rural/low-income consumers benefit most.
- **Relevance:** A direct, recent, well-identified confirmation of the long-tail/discovery-gains view in digital markets — found while interpreting this project's own functional-form results (2026-07-28). Explicitly framed alongside Fleder & Hosanagar (2009) and Anderson (2006), not presented as a standalone contrast — see below.

### Jin & Leslie (2003) — "The Effect of Information on Product Quality: Evidence from Restaurant Hygiene Grade Cards"
- **Main contribution:** Canonical result that public disclosure of restaurant quality information changes both consumer behavior and firm quality investment.
- **Method:** 1998 Los Angeles County hygiene-grade-card mandate as a natural experiment (mandatory vs. earlier voluntary disclosure).
- **Key finding:** Grade cards raise hygiene scores, make demand sensitive to hygiene quality, and reduce foodborne-illness hospitalizations.
- **Relevance:** The template result for "information disclosure → restaurant quality/behavior response" that this project's Yelp-penetration story generalizes to a privately-provided (not regulatory) information platform.

### Dixit & Stiglitz (1977) — "Monopolistic Competition and Optimum Product Diversity"
- **Main contribution:** The workhorse monopolistic-competition model of endogenous product variety.
- **Method:** CES love-of-variety preferences + fixed-cost/increasing-returns production; theory.
- **Key finding:** Market-provided variety need not equal the socially optimal variety; the gap's sign depends on preference and cost parameters.
- **Relevance:** Foundational building block for the project's micro-founded model — any restaurant-variety model choosing between "more sellers of more varieties" vs. "welfare-optimal variety" will sit on this framework or a close relative.

### Spence (1976) — "Product Selection, Fixed Costs, and Monopolistic Competition"
- **Main contribution:** Companion/contemporaneous monopolistic-competition variety model (product selection under fixed costs, without the CES restriction).
- **Method:** Theory.
- **Key finding:** Characterizes when monopolistically competitive product selection over- or under-provides variety relative to the planner's problem.
- **Relevance:** Alternative micro-foundation to Dixit–Stiglitz worth comparing against if the project's restaurant-variety model needs asymmetric/non-CES product space (cuisines are not naturally symmetric substitutes).

### Berry & Waldfogel (2001) — "Do Mergers Increase Product Variety? Evidence from Radio Broadcasting"
- **Main contribution:** First clean empirical test of whether a market-structure shock (station mergers after the 1996 Telecommunications Act) changes product variety (format diversity).
- **Method:** Natural experiment (deregulation-driven merger wave); station-format data.
- **Key finding:** Consolidation reduced entry but *increased* format variety, operating through reduced product-space crowding (jointly owned stations differentiate from each other rather than compete head-on).
- **Relevance:** Directly analogous outcome variable to this project's `V_ct`/`HHI_ct`/`variety` — a template for how a market-structure/technology shock can raise measured variety through a composition/crowding channel rather than more entry per se. Yelp penetration could operate similarly if it lets restaurants credibly differentiate into niche cuisines instead of crowding into "safe" popular formats.

### Fan (2013) — "Ownership Consolidation and Product Characteristics: A Study of the US Daily Newspaper Market"
- **Main contribution:** Structural model of a merger's effect on both price *and* endogenous product characteristics (a second product-repositioning application).
- **Method:** Structural demand/supply model; Minneapolis newspaper merger simulation.
- **Key finding:** Ignoring firms' ability to reposition characteristics post-merger substantially biases estimated merger welfare effects.
- **Relevance:** Methodological warning transferable to this project: if Yelp penetration changes restaurants' *incentive* to reposition cuisine/offerings (not just enter/exit), a reduced-form DiD on `variety` needs to be interpreted with this repositioning channel in mind, and a structural extension of the theory model may eventually want Fan's product-repositioning machinery.

### Mazzeo (2002) — "Product Choice and Oligopoly Market Structure"
- **Main contribution:** Empirical entry model where firms choose both *whether* to enter and *which product type* to offer (motel quality tier), in a discrete-choice oligopoly framework.
- **Method:** Interstate-highway motel market data; structural entry-with-product-choice model.
- **Key finding:** Product-type choice is a first-order strategic margin — firms differentiate to soften competition, and market structure (number of competitors) shapes the *type* distribution, not just the count of entrants.
- **Relevance:** The closest existing empirical template for modeling which restaurant "type" (cuisine) enters a market — directly informs how the project's theory model could micro-found `cuisine_final`/`V_ct` as an endogenous entry-with-type-choice outcome.

### Seim (2006) — "An Empirical Model of Firm Entry with Endogenous Product-Type Choices"
- **Main contribution:** Incomplete-information game of entry with endogenous, differentiated product-type choice (video rental store locations).
- **Method:** Nested fixed-point structural estimation.
- **Key finding:** Substantial returns to differentiation; markets with more scope for product-type differentiation support more entrants overall.
- **Relevance:** A second, more recent structural template (alongside Mazzeo) for endogenous product-type entry — useful if the project's theory model is estimated structurally rather than purely calibrated, and directly speaks to why greater information (Yelp) might raise *both* entry and variety together rather than trading them off.

## Thematic Organization

### Theoretical Contributions
Dixit & Stiglitz (1977) and Spence (1976) are the two canonical micro-foundations for product variety under monopolistic competition — CES love-of-variety vs. a more general product-selection formulation. Mazzeo (2002) and Seim (2006) extend the entry-with-product-choice idea to an estimable discrete-choice/game-theoretic form, which is the more direct ancestor for a restaurant-cuisine application than the continuous CES setup.

### Empirical Findings
Two empirical sub-literatures converge on this project: (a) Yelp/review-platform effects on restaurant demand (Luca; Anderson & Magruder; Fang), consistently finding effects concentrated among independents and where information was previously scarce; (b) market-structure shocks and measured product variety (Berry & Waldfogel; Fan), both finding that variety responds to a structural shock through a *composition/repositioning* channel, not simply a count-of-entrants channel. The project's contribution is combining these: Yelp penetration is the "shock," and product variety (not merger-driven consolidation) is the outcome.

### Platform variety: two sides of an active tension (added 2026-07-28)
Anderson (2006) and Brynjolfsson, Chen & Gao (2025) document digital platforms *expanding* product variety via lower search costs and near-unlimited catalog space — a supply-side, catalog-growth story, largely about whether niche products can exist and find an audience at all. Fleder & Hosanagar (2009) document the opposite mechanism operating on the same broad phenomenon: popularity-driven recommendation/discovery *concentrates* attention on already-prominent items, a demand-side, path-dependent reinforcement story. The two are not simply contradictory results in the same setting — they describe different margins (catalog existence vs. attention allocation among a fixed set of competitors) that can both be true depending on market structure and platform maturity. This project's theory model adopts the Fleder & Hosanagar mechanism as its primary channel; the functional-form robustness check (`explorations/did-main-spec/diagnostic_hhi_breakpoint_estimation.R`, `diagnostic_vct_functional_form_and_breakpoint.R`) finds empirical support for it specifically *above* a critical local-penetration threshold (`yelp_penetration ≈ 1.1–1.2`), not as a uniform effect — i.e., this project's contribution is evidence on *when* concentration-bias dynamics take over from (or coexist with) discovery-driven variety gains, not a claim that one view is wrong and the other right.

### Methodological Innovations
The empirical strategy (Gardner 2022 two-stage DiD, implemented via the `did2s` package — Butts & Gardner 2022, *The R Journal*) is a general staggered-DiD estimator, not restaurant/platform-specific; see `.claude/rules/did-conventions.md` for the project's estimator conventions (Gardner 2SDiD as headline, Callaway–Sant'Anna as robustness). None of the substantive papers above use a comparably rigorous staggered-adoption design for Yelp penetration timing — Luca and Anderson & Magruder use RD at rating thresholds (a different identification strategy, not adoption timing), which is a genuine methodological gap this project's design fills.

## Gaps and Opportunities

1. **No existing paper directly estimates Yelp-penetration effects on product variety.** The demand literature (Luca, Anderson & Magruder, Fang) studies ratings/review-volume effects on revenue/survival, not variety/cuisine composition. The variety literature (Berry & Waldfogel, Fan) studies merger/consolidation shocks, not information-platform shocks. This project sits at the unstudied intersection — worth stating explicitly as the contribution in the introduction.
2. **Composition vs. repositioning is not yet distinguished for restaurants.** Does Yelp penetration raise variety by (a) changing which restaurants survive/enter (composition), or (b) inducing incumbents to reposition their cuisine/menu (repositioning, à la Fan 2013)? The panel's entry/exit fields (`entry_month`, `exit_month`) plus `cuisine_final` could support decomposing this, which none of the reviewed papers do for restaurants specifically.
3. **Chain vs. independent heterogeneity is well established for revenue but not tested for variety.** Given Luca's chain/independent asymmetry, a natural extension is testing whether Yelp penetration's variety effect (if any) is concentrated among independents — the `chain` variable in the data supports this directly.
4. **Review-fraud endogeneity (Luca & Zervas) is a threat to measurement, not yet addressed in a variety context.** If manipulation intensifies with competitive pressure, and competitive pressure also drives entry/repositioning, `yelp_rating`/`yelp_sentiment` may not be exogenous quality proxies — worth a robustness check using `yelp_num_review`/penetration measures that are less manipulable than star ratings.

## Suggested Next Steps

- Confirm the exact published status of Luca's paper (working paper vs. a specific journal placement) before citing it in the manuscript — flagged as uncertain above.
- Pull Fang (2022) in full — its Texas setting and highway-exit heterogeneity are close enough to this project's data (`near_highway_unadj`, `hwy_rest`, Texas TABC records) that it may be a direct empirical predecessor to benchmark against, not just background.
- Read Mazzeo (2002) and Seim (2006) in full before finalizing the theory model's functional form — they're the most direct structural templates for "entry with endogenous product type."
- Consider a targeted follow-up lit-review pass (not run in this broad first pass) on: (a) two-sided/platform economics specifically (Rochet–Tirole-style), if the theory model treats Yelp itself as a strategic platform rather than an exogenous information shock; (b) recent (2023–2026) papers citing Fang (2022) or Luca (2016), to catch anything published after this search's training/search-index cutoff that directly overlaps.

## BibTeX Entries

```bibtex
@techreport{Luca2016_yelp_reviews,
  author      = {Luca, Michael},
  title       = {Reviews, Reputation, and Revenue: The Case of Yelp.com},
  institution = {Harvard Business School},
  type        = {Working Paper},
  number      = {12-016},
  year        = {2016}
}

@article{AndersonMagruder2012_learning_crowd,
  author  = {Anderson, Michael and Magruder, Jeremy},
  title   = {Learning from the Crowd: Regression Discontinuity Estimates of the Effects of an Online Review Database},
  journal = {The Economic Journal},
  volume  = {122},
  number  = {563},
  pages   = {957--989},
  year    = {2012},
  doi     = {10.1111/j.1468-0297.2012.02512.x}
}

@article{Fang2022_online_review_platforms,
  author  = {Fang, Limin},
  title   = {The Effects of Online Review Platforms on Restaurant Revenue, Consumer Learning, and Welfare},
  journal = {Management Science},
  volume  = {68},
  number  = {11},
  pages   = {8116--8143},
  year    = {2022},
  doi     = {10.1287/mnsc.2021.4279}
}

@article{LucaZervas2016_fake_it,
  author  = {Luca, Michael and Zervas, Georgios},
  title   = {Fake It Till You Make It: Reputation, Competition, and Yelp Review Fraud},
  journal = {Management Science},
  volume  = {62},
  number  = {12},
  pages   = {3412--3427},
  year    = {2016},
  doi     = {10.1287/mnsc.2015.2304}
}

@article{FlederHosanagar2009_blockbuster_culture,
  author  = {Fleder, Daniel M. and Hosanagar, Kartik},
  title   = {Blockbuster Culture's Next Rise or Fall: The Impact of Recommender Systems on Sales Diversity},
  journal = {Management Science},
  volume  = {55},
  number  = {5},
  pages   = {697--712},
  year    = {2009},
  doi     = {10.1287/mnsc.1080.0974}
}

@book{Anderson2006_long_tail,
  author    = {Anderson, Chris},
  title     = {The Long Tail: Why the Future of Business Is Selling Less of More},
  publisher = {Hyperion},
  year      = {2006}
}

@article{BrynjolfssonChenGao2025_gains_product_variety,
  author  = {Brynjolfsson, Erik and Chen, Long and Gao, Xijie},
  title   = {Gains from Product Variety: Evidence from a Large Digital Platform},
  journal = {Information Systems Research},
  volume  = {36},
  number  = {4},
  pages   = {2298--2308},
  year    = {2025},
  doi     = {10.1287/isre.2023.0410}
}

@article{JinLeslie2003_hygiene_grade,
  author  = {Jin, Ginger Zhe and Leslie, Phillip},
  title   = {The Effect of Information on Product Quality: Evidence from Restaurant Hygiene Grade Cards},
  journal = {The Quarterly Journal of Economics},
  volume  = {118},
  number  = {2},
  pages   = {409--451},
  year    = {2003}
}

@article{DixitStiglitz1977_monopolistic_competition,
  author  = {Dixit, Avinash K. and Stiglitz, Joseph E.},
  title   = {Monopolistic Competition and Optimum Product Diversity},
  journal = {American Economic Review},
  volume  = {67},
  number  = {3},
  pages   = {297--308},
  year    = {1977}
}

@article{Spence1976_product_selection,
  author  = {Spence, A. Michael},
  title   = {Product Selection, Fixed Costs, and Monopolistic Competition},
  journal = {The Review of Economic Studies},
  volume  = {43},
  number  = {2},
  pages   = {217--235},
  year    = {1976}
}

@article{BerryWaldfogel2001_radio_mergers,
  author  = {Berry, Steven T. and Waldfogel, Joel},
  title   = {Do Mergers Increase Product Variety? Evidence from Radio Broadcasting},
  journal = {The Quarterly Journal of Economics},
  volume  = {116},
  number  = {3},
  pages   = {1009--1025},
  year    = {2001}
}

@article{Fan2013_newspaper_consolidation,
  author  = {Fan, Ying},
  title   = {Ownership Consolidation and Product Characteristics: A Study of the US Daily Newspaper Market},
  journal = {American Economic Review},
  volume  = {103},
  number  = {5},
  pages   = {1598--1628},
  year    = {2013},
  doi     = {10.1257/aer.103.5.1598}
}

@article{Mazzeo2002_product_choice_oligopoly,
  author  = {Mazzeo, Michael J.},
  title   = {Product Choice and Oligopoly Market Structure},
  journal = {RAND Journal of Economics},
  volume  = {33},
  number  = {2},
  pages   = {221--242},
  year    = {2002}
}

@article{Seim2006_endogenous_product_type,
  author  = {Seim, Katja},
  title   = {An Empirical Model of Firm Entry with Endogenous Product-Type Choices},
  journal = {RAND Journal of Economics},
  volume  = {37},
  number  = {3},
  pages   = {619--640},
  year    = {2006}
}

@techreport{Gardner2022_2sdid,
  author = {Gardner, John},
  title  = {Two-Stage Differences in Differences},
  year   = {2022},
  note   = {arXiv:2207.05943},
  eprint = {2207.05943},
  archivePrefix = {arXiv}
}

@article{ButtsGardner2022_did2s,
  author  = {Butts, Kyle and Gardner, John},
  title   = {{did2s}: Two-Stage Difference-in-Differences},
  journal = {The R Journal},
  volume  = {14},
  number  = {3},
  pages   = {162--173},
  year    = {2022},
  doi     = {10.32614/RJ-2022-048}
}
```

## Post-Flight Verification

**Claims extracted:** 13 (bibliographic identity + core paraphrased finding for each of the 13 sources cited above)
**Verified independently:** 13 (forked `claim-verifier` agent, no access to this draft — checked each against publisher/DOI/RePEc pages directly)
**Outcome:** PASS — 13 CONFIRMED, 0 CONTRADICTED, 0 CANNOT-VERIFY

### Verified

| ID | Claim | Evidence |
|----|-------|----------|
| C1 | Luca, HBS WP 12-016, "Reviews, Reputation, and Revenue" — 5–9% revenue effect, independents only | HBS working-paper page; abstract matches verbatim |
| C2 | Anderson & Magruder (2012), *Econ. J.* 122(563):957–989 — half-star → 19pp sellout increase | Wiley/RePEc; DOI confirmed |
| C3 | Fang (2022), *Mgmt. Sci.* 68(11):8116–8143 — 5–19% revenue effect, 2x near highways | INFORMS DOI page; published abstract matches exactly (note: an earlier *working-paper* version circulated "8–20%" — the report cites the published 5–19% figure, correctly) |
| C4 | Luca & Zervas (2016), *Mgmt. Sci.* 62(12):3412–3427 — ~16% filtered reviews, fraud rises with weak reputation | INFORMS DOI + EBSCO index confirm vol/issue/pages |
| C5 | Jin & Leslie (2003), *QJE* 118(2):409–451 — hygiene cards raise scores, cut hospitalizations | Oxford Academic abstract confirms |
| C6 | Dixit & Stiglitz (1977), *AER* 67(3):297–308 | RePEc + AEA top-20 reprint confirm |
| C7 | Spence (1976), *ReStud* 43(2):217–235 | Oxford Academic + RePEc confirm |
| C8 | Berry & Waldfogel (2001), *QJE* 116(3):1009–1025 — consolidation ↓entry, ↑format variety | Oxford Academic abstract confirms |
| C9 | Fan (2013), *AER* 103(5):1598–1628 | AEA page confirms, DOI matches |
| C10 | Mazzeo (2002), *RAND JE* 33(2):221–242 — interstate motel markets | RePEc + Kellogg-hosted PDF confirm |
| C11 | Seim (2006), *RAND JE* 37(3):619–640 — video retail entry | Wiley/RePEc confirm |
| C12 | Gardner (2022), arXiv:2207.05943, "Two-Stage Differences in Differences" | arXiv abstract page confirms, submitted 13 Jul 2022 |
| C13 | Butts & Gardner (2022), *The R Journal* 14(3):162–173, `did2s` | R Journal RJ-2022-048 + author's institutional repo confirm; DOI added: 10.32614/RJ-2022-048 |

### Unverifiable (user review recommended)

- None.

### Notes flagged by the verifier (not discrepancies, but worth keeping in mind)

- **C1 (Luca):** confirmed as a Harvard Business School working paper (Sept 2011, No. 12-016) — the verifier did not find evidence of a separate peer-reviewed journal placement either. Cite as a working paper in the manuscript unless you locate a published version.
- **C3 (Fang):** the draft correctly uses the *published* Management Science figures (5–19%); an earlier working-paper draft of the same paper circulated a different figure (8–20%). Don't let a later edit drift toward the working-paper number.
- **C4 (Luca & Zervas):** the "16%" is a *filtered-review share* (Yelp's fraud-filter proxy), not a directly measured fraud rate — the report's phrasing preserves this distinction; keep it precise in the manuscript too.

### Addendum (2026-07-28): 3 entries added post-hoc, not yet independently verified

Fleder & Hosanagar (2009), Anderson (2006), and Brynjolfsson, Chen & Gao (2025) were added while interpreting this project's own functional-form robustness results, via direct `WebSearch` lookups (not the forked `claim-verifier` agent used for the original 13). Bibliographic details (journal/volume/pages/DOI) were cross-checked against publisher pages (INFORMS, Wiley/RePEc equivalents) at add-time and look solid, but these 3 have not been through the independent fresh-context verification pass the rest of this document has. Run `/verify-claims` on this addendum before treating it as equally load-bearing as the original 13, or before submission.

