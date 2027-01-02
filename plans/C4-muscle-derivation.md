# C4 — Muscle levels (from strength standards)

_Phase C (features, local + Simulator), run 6 of 9. **Runs after [C5](C5-tier-percentile.md)**, whose strength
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
   1. **Measured:** a lift that trains it directly and has a full standard (C5's three open ones).
   2. **Estimated from another barbell, dumbbell, cable or body-weight lift** with a C5 provisional standard.
   3. **Estimated from a compound lift** it takes part in.
   4. **Not enough data.**

   Within a step, use the best-rated lift, except as noted for cables below. Name the lift: "Estimated from hip thrust".

**Lifts that can rate each muscle** (owner decisions, 2027-01-02: more isolation work; keep cables and
dumbbells; leave out machines that differ between gyms; planning reviews the list):

| Muscle | Measured | Barbell, dumbbell, cable and body-weight lifts | Compound fallback |
|---|---|---|---|
| Chest | Bench | Dumbbell press, incline press, dumbbell fly, cable fly | |
| Shoulders | | Overhead press, dumbbell shoulder press, dumbbell or cable lateral raise, rear-delt raise, face pull | Bench |
| Triceps | | Triceps pushdown, close-grip bench, skull crusher, dumbbell or cable overhead extension | Bench |
| Biceps | | Barbell, dumbbell, preacher (free weight) and cable curls | Row, pull-up* |
| Forearms | | Reverse curl, hammer curl, wrist curl | Deadlift (grip) |
| Traps | | Barbell or dumbbell shrug, upright row | Deadlift |
| Lats | | Lat pulldown, pull-up, barbell row, dumbbell row, seated cable row | Deadlift |
| Lower back | Deadlift | Good morning | |
| Core | | Cable crunch, weighted sit-up | Squat, deadlift |
| Glutes | Squat, deadlift | Barbell hip thrust, barbell glute bridge, cable kickback | |
| Quads | Squat | Front squat, split squat | |
| Hamstrings | | Romanian deadlift | Deadlift |
| Calves | | Barbell or dumbbell calf raise | Squat (weak link) |

\* Counts only once rows or pull-ups have a provisional standard themselves.

- **Machines never rate a muscle:** leg press, hack squat, leg extension, leg curl, chest press machine,
  pec deck, machine calf raises, ab machine and Smith machine. Sled angles and leverage differ between
  gyms, so the same number can mean different strength. They can still be logged and count as
  workouts, with their own progress history.
- **Cables count as estimates.** Pulley setups also vary, so the detail view says a cable rating can
  shift between gyms. Among estimates, prefer a barbell or dumbbell lift over a cable lift.
- **A listed lift sets a color only when C5 has a standard for it.** Until then it is logged with its
  e1RM and personal progress, and the muscle uses the next step down.
- **Grip:** a deadlift with straps says little about forearms, so the app notes this.
- **Estimates look different:** the same level color with a dashed outline or similar mark, plus the
  word "Estimated" in the row and VoiceOver. They do not trigger level-up moments.
- **No guessing.** A muscle with neither kind of rating shows **"Not enough data"** in a neutral color. That
  includes sets logged without a weight, and custom exercises not linked to a standard lift.
- Unrated groups say why and suggest a lift that would rate them, where one exists.
- Every level explains itself: tapping a muscle shows the lift, the estimated max, and the weight
  needed for the next level.

## Open questions for run start
- **Old lifts.** Lean: after about 12 weeks without a qualifying lift, keep the level but mark it out
  of date, rather than lowering it on a guess. This needs the last rated level,
  its lift and its date stored, because that lift falls outside the calculation window.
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
  `GET /profile` and `GET /body` shapes, the `erase.py` table list, and CLAUDE.md's seed-data line.

## Acceptance sketch
- The same lifts at different body weights, and under the men's and women's standards, give the
  levels the dataset predicts.
- Many light sets do not raise a level; one heavier qualifying set does.
- New user, no weigh-in, or no weighted sets → "Not enough data", no crash, no invented level.
- A rated deadlift and no other data gives forearms an "Estimated from deadlift" level.
- With provisional standards in place, a barbell curl rates biceps and a front squat rates quads for
  someone who never back squats. Adding a back squat then replaces that estimate.
- A pushdown with a provisional standard rates triceps; a heavy leg press or other machine set never
  changes a level.
- With both a dumbbell and a cable rating for a muscle, the dumbbell one is used.
- A lift with no standard never sets a color, but its progress is still shown.
- A new best lift crossing a threshold triggers one level-up; a body-weight change does not.
- The M/W figure switch changes the drawing only, never a level.
- The trained-today glow is unchanged and works on unrated muscles.
- Cases live in JSON under `tests/fixtures/` (standing rule 6).

## Size
Medium-large: backend mapping, one migration, and iOS work for the unrated state and the explanation view.
