# C5 — Strength tier & percentile engine

_Phase C (features, local + Simulator). **Runs before [C4](C4-muscle-derivation.md)**, which uses its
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
- **Provisional standards for isolation and machine lifts** (owner decision, 2027-01-02), so that more
  muscles can be rated. C4 lists the lifts.
  - Each one is Orbit's own table, set from at least one published study that reports one-rep maxes by
    sex along with body weight. Record the study, its sample size and how the six levels were set. **A
    lift with no source gets no standard**; it is tracked only.
  - Always labelled "Estimated". They feed C4's muscle levels only, never the headline tier or the
    percentile, because small studies cannot support "Top 22%".
  - **Leads found on 2027-01-02, from search summaries only. Read each paper before using a number:**

    | Lift | Lead | Concern |
    |---|---|---|
    | Hip thrust | Trained men averaged a 189 kg max at 78.8 kg body weight (19 men); another study, 164 kg at 73.3 kg (7 men) | Tiny samples; women's figures not found |
    | Leg press | Single-leg study of adults 20–80: about 1.3 × body weight for men and 1.2 × for women aged 20–39 | One leg at a time; machines differ |
    | Curl, triceps pushdown, lat pulldown, leg extension, leg curl | PMC9219326, one-rep maxes on Keiser machines | Column labels unconfirmed; one machine brand |
    | Calf raise, shrug, reverse curl, hammer curl, lateral raise, others | None found yet | Keep searching, or get permission from a source below |
  - **Machines and cables are not equal.** Pulleys and sled angles change the real load, so the same
    number can mean different strength at two gyms. Say so on the lift's detail view.
- **Not used without permission:** Strength Level (has reverse-curl, calf-raise and shrug tables built
  from its users' lifts) and ExRx (Lon Kilgore's tables). No reuse licence was found for either. A paid
  licence needs the owner's explicit approval. Never copy or scrape their numbers.
- **Confirm at run start.** These facts came from search results on 2027-01-02; the original pages
  were blocked by the WebFetch allowlist. Read the OpenPowerlifting licence and column definitions,
  the LeSuer and Brzycki papers, and Strength Level's and ExRx's terms before relying on them.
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
- The standards table can be rebuilt from the committed script and named snapshot.
- Formula and dataset provenance/licence recorded in docs and shown in the app.
- UI strings unchanged in shape.

## Size
Medium-large once C3 exists; dataset sourcing/licensing is the long pole.
