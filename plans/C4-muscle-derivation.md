# C4 — Muscle levels (from strength standards)

_Phase C (features, local + Simulator). **Runs after [C5](C5-tier-percentile.md)**, whose strength
standards and estimated-max calculation it reuses; the numbers keep their names. Also needs
[C3](C3-program-builder.md)'s performed sets (weight × reps). Consumed by requirements-elicitation +
planning at run start._

## Goal
The Body screen's 13 muscle groups show how strong the user is for their gender and body weight,
replacing the seeded placeholder levels, with level-up moments.

## Decisions already made (owner, 2027-01-01)
- **Levels come from strength standards, not training volume.** Volume measures work done, not
  strength, and would hold everyone to the same numbers.
- Standards depend on gender and body weight.
- This run follows C5, which supplies the standards.
- **A muscle with no standard of its own is colored from the compound lifts it takes part in.**
  Reverse or hammer curls are the preferred lifts for forearms if standards for them can be used.

## How a level is calculated (planning formalizes)
1. For each lift with a standard, take C5's estimated one-rep max (e1RM).
2. Compare it with the standard for the user's gender and body weight → level 1–6 (Beginner, Novice,
   Intermediate, Advanced, Elite, World Class). This is the same six-step ladder C5 uses.
3. Each muscle takes the first of these that applies:
   1. **Measured:** the level of a lift that trains it directly and has a standard.
   2. **Estimated:** the level of a compound lift it takes part in, labelled "Estimated from
      deadlift", for example.
   3. **Not enough data.**

**Starting map, using C5's three open standards** (planning reviews it):

| Muscle | Measured from | Estimated from | Better lift, if a usable standard is found |
|---|---|---|---|
| Chest | Bench | | |
| Quads | Squat | | |
| Glutes | Squat, deadlift | | |
| Lower back | Deadlift | | |
| Hamstrings | | Deadlift | Romanian deadlift, leg curl |
| Triceps | | Bench | Triceps pushdown |
| Shoulders | | Bench | Overhead press |
| Traps | | Deadlift | Shrug |
| Lats | | Deadlift | Row, pull-up, pulldown |
| Forearms | | Deadlift (grip) | Reverse curl, hammer curl |
| Core | | Squat, deadlift | |
| Calves | | Squat (weak link) | Calf raise |
| Biceps | | None of the three | Curl, row, pull-up |

- **Forearms:** reverse and hammer curls replace the deadlift estimate as soon as C5 has a standard it
  may use. Until then they are logged and their e1RM is shown, but they do not set the color. A
  deadlift with straps says little about grip, so the app notes this.
- **Biceps** work in rows and pull-ups, not in the three lifts with open standards, so they stay "Not
  enough data" until a usable standard is found. Never make up a ratio to fill the gap.
- **Estimates look different:** the same level color with a dashed outline or similar mark, plus the
  word "Estimated" in the row and VoiceOver. They do not trigger level-up moments.
- **No guessing.** A muscle with neither kind of rating shows **"Not enough data"** in a neutral color. That
  includes sets logged without a weight, and custom exercises not linked to a standard lift.
- Unrated groups say why and suggest a lift that would rate them, where one exists.
- Every level explains itself: tapping a muscle shows the lift, the estimated max, and the weight
  needed for the next level.

## Open questions for run start
- **Old lifts.** Lean: after about 12 weeks without a qualifying lift, keep the level but mark it out
  of date, rather than lowering it on a guess.
- **Body-weight changes** can move a level with no change in lifting. Lean: allow it and say why.
  Never celebrate one as a level-up.

## Color
- Unchanged: the six shades come from the user's color theme and are the same for everyone. Only the
  weight needed for each level differs by gender and body weight.
- "Not enough data" needs its own neutral style. `Theme.levelScaleStop(forLevel:)` stops the app on
  any level outside 1–6, so the API and iOS models must make a level optional, and the figure,
  `MuscleRow` and `LevelSegments` must handle a missing one.
- Color is never the only signal: the row and VoiceOver name the level or "not enough data".

## Data & schema
- `muscle_base_levels` becomes `muscle_levels`: a nullable level, the lift it came from and
  `computed_at`. **Drop the seeded levels** instead of using them as a floor; they are placeholders
  and would pass as real results.
- Computed on read, following the approach C5 sets, within a bounded window.
- Optional `level_events(owner_uid, muscle_group, level, day_key)` for [C8](C8-rank-progression.md).
  A level-up is a gamification event, not a B1 audit event. No push notifications.
- Both tables: `erase.py` cascade + owner_uid registry (standing rule 1); classification rows and
  B1/B2 controls (standing rule 2).
- **Ripples, all in this run:** `POST /me/bootstrap` seeding (AC4's "13 muscle base levels"), the
  `GET /profile` and `GET /body` shapes, and the `erase.py` table list.

## Acceptance sketch
- The same lifts at different body weights, and under the men's and women's standards, give the
  levels the dataset predicts.
- Many light sets do not raise a level; one heavier qualifying set does.
- New user, no weigh-in, or no weighted sets → "Not enough data", no crash, no invented level.
- A rated deadlift and no other data gives forearms an "Estimated from deadlift" level; biceps stay
  unrated. A measured level always replaces an estimate.
- A new best lift crossing a threshold triggers one level-up; a body-weight change does not.
- The M/W figure switch changes the drawing only, never a level.
- The trained-today glow is unchanged and works on unrated muscles.
- Cases live in JSON under `tests/fixtures/` (standing rule 6).

## Size
Medium: backend mapping, one migration, and iOS work for the unrated state and the explanation view.
