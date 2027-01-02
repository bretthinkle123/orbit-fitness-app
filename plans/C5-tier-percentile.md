# C5 — Strength tier & percentile engine

_Phase C (features, local + Simulator), run 5 of 9. **Runs before [C4](C4-muscle-derivation.md)**, which uses its
standards for muscle levels (owner decision, 2027-01-01). Hard dependency on
[C3](C3-program-builder.md)'s performed-set data (weight × reps); uses bodyweight from
`weight_entries`. Consumed by requirements-elicitation + planning at run start._

## Goal
"Intermediate II", "Top 22% @ 183 lb" and the %-to-next-tier bar are computed from the
user's actual lifts instead of stored display defaults.

## Mechanics (planning formalizes)
- **Estimated one-rep max (e1RM): the Brzycki formula.** `weight × 36 ÷ (37 − reps)`, so 185 lb × 8
  reps → about 230 lb.
  - Source: Matt Brzycki, "Strength Testing: Predicting a One-Rep Max from Reps-to-Fatigue", JOPERD
    64(1), 1993, pp. 88–90.
  - Why this one: a single rep returns exactly the weight lifted, and below 10 reps it is slightly
    more cautious than the main alternative, Epley (1985): `weight × (1 + reps ÷ 30)`. The two agree
    at 10 reps.
  - **Limits, stated in the app:** it is an estimate. Neither formula was published with a formal
    study. Later testing (LeSuer et al., 1997, 67 untrained students) reportedly found that all seven
    formulas tested underestimated the deadlift. Accuracy falls above about 10 reps, and a set
    stopped well short of failure reads low.
  - **Rules:** use sets of 1–10 reps only, including isolation lifts, so a usual set of 12–15 is logged
    but not rated (the app says a heavier set of 10 or fewer will be); take the best e1RM in the window; handle per-hand dumbbell
    weights and body-weight lifts using C3's load type.
- **Strength standards: built from OpenPowerlifting** (https://www.openpowerlifting.org), a database of
  powerlifting meet results. Its FAQ says all of its data is released into the public domain. Credit
  it in the app anyway.
  - **Filter:** adults, raw (no supportive suits or shirts), drug-tested meets, each lifter's best
    result per lift. Group by sex and body weight, and turn the results into percentiles.
  - **Cross-check** against the published norms from similar data: van den Hoek et al., 2024, J Sci Med
    Sport 27(10):734–742 (https://pubmed.ncbi.nlm.nih.gov/39060209/).
  - **It covers only squat, bench press and deadlift.** Other lifts use provisional standards, below.
  - **It describes people who enter meets**, who are stronger than most gym-goers. Say "compared with
    drug-tested competitors", and set the six level cut-offs in-run so a normal trainee does not sit
    at Beginner for years. The cut-offs are our own choice; document them as that.
  - Ships as a small static table via migration. Commit the script, the snapshot date and the
    filters, not the full download.
- **Provisional standards for more lifts** (owner decision, 2027-01-02), so that more muscles can be
  rated: barbell, dumbbell, cable and body-weight lifts. C4 lists them. **No machine lifts, and no
  machine-based studies.**
  - Each one is Orbit's own table, set from at least one published study that reports one-rep maxes by
    sex along with body weight. Record the study, its sample size and how the six levels were set. **A
    lift with no source gets no standard**; it is tracked only.
  - Always labelled "Estimated". They feed C4's muscle levels only, never the headline tier or the
    percentile, because small studies cannot support "Top 22%".
  - **Leads found on 2027-01-02, from search summaries only. Read each paper before using a number:**

    | Lift | Lead | Concern |
    |---|---|---|
    | Hip thrust | Trained men averaged a 189 kg max at 78.8 kg body weight (19 men); another study, 164 kg at 73.3 kg (7 men) | Tiny samples; women's figures not found |
    | Lat pulldown | PMC4234755 (open access): 8 men averaged an 81 kg max at 82 kg body weight, 11 women 44 kg at 60 kg. A second study (35 men, 23 women): 0.93 × and 0.55 × body weight | Small samples |
    | Curl | The PMC4234755 table also lists a biceps curl max | Value and equipment not seen yet; drop it if a machine |
    | Up to 15 lifts | Zenodo dataset 3253731 (https://zenodo.org/records/3253731): 3–7 rep maxes and body measurements for 28 people | Licence, lifts, equipment and sex split unconfirmed |
    | Overhead press | 15 men and 15 women, maxes relative to body weight | Push press and jerks, not a strict press, so not usable as is |
    | Pushdown, row, dumbbell lifts, calf raise, shrug, reverse and hammer curls, lateral raise, others | No usable figures by sex found yet | Keep searching free sources |
  - **Expect few at first.** Muscles without a sourced lift use C4's compound fallback.
- **Free sources only** (owner decision, 2027-01-02): openly licensed or public-domain data, and
  published studies. No paid data, and no asking companies for permission. That rules out Strength
  Level and ExRx: free to read, but no reuse licence was found. Never copy or scrape their numbers.
- **Confirm at run start.** These facts came from search results on 2027-01-02; the original pages
  were blocked by the WebFetch allowlist. Read the OpenPowerlifting licence and column definitions,
  the LeSuer and Brzycki papers, the Zenodo licence and every study above before relying on them.
  **Owner step first:** allow these sites for WebFetch, or supply the pages: openpowerlifting.org,
  openpowerlifting.gitlab.io, zenodo.org, pmc.ncbi.nlm.nih.gov, pubmed.ncbi.nlm.nih.gov and unm.edu.
- **"How is this calculated?"** screen: the formula, the data source and date, who the user is being
  compared with, and the limits above.
- **Choosing the standards.** `profiles.gender` defaults to "m" for everyone, and Body's M/W switch
  overwrites it, so neither is a real answer today. Ask the user once which standards to use (men's
  or women's), keep it in Settings, and show no rating until it is answered. Separate it from the
  figure switch, which should change only the drawing.
- **Lazy, on-read compute.** This is the first derived-on-read calculation, so its approach sets the
  precedent for C4, C7 and C8.
- **Tier ladder** (one six-step ladder shared with C4: Beginner, Novice, Intermediate, Advanced,
  Elite, World Class, with sub-tiers), percentile interpolation and
  %-to-next-tier. Gender comes from the standards setting above; bodyweight from the latest weight entry,
  which needs a staleness rule.
- **Honesty rule**: users without performed-set data (toggle-only) keep a "log weights to
  unlock" state. Never fake a percentile.

## Key decisions / open questions
- Whether all three of squat, bench and deadlift are required for a headline tier
- How per-lift tiers combine into the single headline tier. Lean: average the
  rated lifts among squat, bench and deadlift.
- Percentile phrasing honesty: "of lifters in reference dataset", not "of all humans"
- Imperial display — the existing units setting handles it

## Data & schema
- Seeded `strength_standards`: global, via migration, no owner, outside the cascade.
- Computed `strength_scores(owner_uid, lift, e1rm, tier, percentile, computed_at)`:
  owner-scoped, bounded, lazy-computed on Train read.
- `strength_scores` is derived personal-fitness data, so it gets a classification row and
  the B1/B2 controls (standing rule 2) and joins the `erase.py` cascade + owner_uid
  registry (standing rule 1).
- Profile display fields switch from a static to a computed source.

## Acceptance sketch
- Nobody is rated until they choose which standards to use; the M/W figure switch never changes a
  rating.
- Fixture lifter profiles → expected e1RM/tier/percentile against the seeded dataset.
- No data → locked state (never fabricated).
- Bodyweight-staleness rule enforced.
- e1RM cases: 1 rep returns the weight lifted; 185 × 8 → about 230; 11+ reps give no estimate.
- Every provisional standard names its source; none feeds the headline tier or percentile.
- Calculation cases live in JSON under `tests/fixtures/` (standing rule 6).
- The standards table can be rebuilt from the committed script and named snapshot.
- Formula and dataset provenance/licence recorded in docs and shown in the app.
- UI strings unchanged in shape.

## Size
Medium-large once C3 exists; dataset sourcing/licensing is the long pole.
