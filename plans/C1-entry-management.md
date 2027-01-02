# C1 — Food logging core: entries, foods and meals

_Phase C (features, local + Simulator), run 1 of 8. Two sub-runs, in order, as separate PRs:
**C1a** (entries) then **C1b** (foods, meals, amounts, recents). Consumed by
requirements-elicitation + planning at run start. Expanded 2027-01-01 from "entry management"
with the owner's food-logging decisions; the filename is unchanged so links keep working._

## Goal
Users can log anything they eat, quickly, and fix their mistakes. Today they cannot: the app offers
three seeded foods, and `MealCard` shows them only while that meal is empty, so a day tops out at
four entries. The owner's reference point is MacroFactor's food logger, in Orbit's own style.

The run also closes two greenfield gaps: nothing below account erasure can be edited or deleted
(GDPR Art. 16 rectification), and a network retry can save the same entry twice.

## Terms
- **Food:** one item (a bun) with calories and macros for a stated amount.
- **Saved meal:** a reusable, named group of foods with amounts (a cheeseburger = bun + cheese +
  patty).
- **Entry:** a food eaten on a given day, in an amount.
- **Meal group:** Breakfast, Lunch, Snacks or Dinner (the existing `meal_group`). Never call this a
  "meal" in code or UI copy, where it would collide with saved meals. The Fuel screen's existing
  "Meals" tab label needs a decision for the same reason.

## Decisions already made (owner, 2027-01-01)
- At least 10 entries a day, in any mix of meal groups.
- Saved entries can be edited, not only deleted and re-added.
- Both foods and saved meals exist, and both are reusable.
- Amounts in grams and ounces (the owner uses a food scale), fluid ounces for liquids, or servings.
- Recent foods and adjustable servings are included.
- A logged meal shows as one line that expands to its foods when tapped.
- Removing something from a day's log and deleting it from the food list are separate actions, and
  neither one causes the other.
- Deleting a food that saved meals use names those meals and asks for confirmation first.

## C1a — Entries
- **Add a food by hand (build first).** An "Add food" button on every meal group that stays visible
  once the group has entries. Form: name, calories, protein, carbs, fat, meal group, time.
- **Only name and calories are required.** `POST /fuel/entries` requires all three macros today, so
  this needs a schema change and nullable columns. A blank macro shows as "not entered", never 0,
  and a day containing one marks its macro totals as incomplete.
- **Entry cap:** keep the backend's 200/day. The limit to remove is in the iOS screen.
- **Edit: `PATCH /fuel/entries/{id}`.** Tapping an entry opens the same form, prefilled. Same
  validation as create; the entry's day does not change.
- **Delete: `DELETE /fuel/entries/{id}`** and **`DELETE /weight/{id}`** (a mistyped weight distorts
  the 30-day trend). Hard deletes. iOS: swipe-to-delete with matching VoiceOver actions.
- **Idempotency keys** (api-edge-conventions) on `POST /fuel/entries` + `POST /weight`: a
  client-generated UUID header; a replay returns the original row (200), never a duplicate. C1b's
  log-a-meal call uses the same mechanism.
- **Past-day set un-toggle?** A decision for elicitation. The Train UI exposes only today, but the
  API already accepts past `day_key`s (AC15) and the score/week strip recompute retroactively.
  Options: surface it in the UI, tighten the API to today-only, or leave as-is.
- **Forgot-password flow** (roadmap small item): a reset link on the sign-in screen, tested against
  the Auth emulator, with the same message whether or not the account exists. Independent; can be
  its own PR.

## C1b — Foods, saved meals, amounts and recents
- **Food list:** create, edit and delete your own foods. A food typed into C1a's form can be saved
  to the list.
- **Saved meals:** build one from foods, or save entries just logged as a meal. Create, edit,
  delete.
- **Amounts:** grams, ounces, milliliters, fluid ounces or servings. Calories and macros recalculate
  as the amount is typed.
  - Each food stores its nutrition against a base amount that is a weight, a volume or a serving.
  - Convert only within a type (g ⇄ oz, mL ⇄ fl oz). Never convert weight ⇄ volume unless the food
    lists both, because density differs. A label serving such as "8 fl oz (240 mL)" is the normal
    source for liquids.
  - Store canonical g/mL plus the unit the user chose. Put the factors and rounding in one place.
- **Log a saved meal:** change amounts, skip a food or add one for that day only. The saved meal is
  not changed. The whole meal saves, or none of it does.
- **Display:** one line with the meal's total, expanding to its foods; each can be edited or
  deleted. Expansion works with VoiceOver, and the By-hour view follows the same rule.
- **Recents:** recently logged foods and saved meals, prefilled with the last amount used. They take
  over from the three seeded quick-adds once the user has history.
- **Two different removals, worded differently:**
  - **"Remove from log"** (on a day's entry, a logged meal, or one food inside a logged meal) affects
    that day only. The food and saved meal stay available, including in recents.
  - **"Delete food" / "Delete saved meal"** exists only in the food list and saved-meal screens, and
    asks for confirmation. Days already logged keep their entries.
- **History never changes.** Entries copy the name, amount and nutrition when logged, so editing or
  deleting a food or saved meal leaves past days alone.

## Data & schema touchpoints (planning finalizes)
- `foods`: owner, name, base amount + type, kcal, nullable macros, optional serving label and size.
  C2 adds its source, external id and barcode.
- `saved_meals` and `saved_meal_items` (food, amount, unit).
- `food_entries` gains amount and unit, and an optional link to a **logged-meal** row holding the
  meal's name, day, meal group and time. Existing rows stay valid.
- **Editing a food** updates the saved meals that use it. **Deleting a food** in use names
  the affected meals, asks for confirmation, then removes it from them.
- **Bounded:** caps on foods per user, saved meals per user and foods per meal, with a hard LIMIT on
  each list, recents included. Each food in a logged meal counts toward the 200/day
  cap.
- **Recents must survive a log removal.** Entries are hard-deleted, so keep the last-used time and
  amount on the food and saved meal instead of deriving recents from `food_entries`. An entry typed
  in without saving it to the food list needs the same protection; decide how in-run (lean: every
  typed-in food is added to the food list automatically).
- **Idempotency storage:** `UNIQUE(owner_uid, idempotency_key)` on the written tables (nullable
  column), or a shared keys table. Decide in-run.

## Security / compliance notes
- **Standing rule 1 applies to every new owner-scoped table here:** the `erase.py` cascade, the AC5
  erasure test and the owner_uid registry. Unless B2 already built the registry and its
  export ∪ erase parity test, **C1b builds them**.
- **Standing rule 2:** classification rows, with B2 encryption for food names, nutrition and amounts
  (the same class as `food_entries`). Encrypted names cannot be searched in SQL, so filter the
  bounded list in the app.
- **B1 audit events** for reads, creates, updates and deletes of entries, foods and saved meals: ids
  only, no values.
- Every edit, delete and reference is owner-scoped: using another user's food or meal id → 404,
  including a food id inside a saved meal.
- Names are free text: length-bound, never logged. Amounts are positive with an upper bound.
- Tier-2 rate limit on all writes.

## Shared calculation cases (standing rule 6)
Unit conversion, scaling by amount, meal totals, blank-macro handling and rounding go in JSON under
`tests/fixtures/`, for P1 to reuse.

## Acceptance sketch
**C1a**
- Ten different typed-in foods in one day, several in the same meal group: all saved, shown, counted
  in the totals, and still there after a relaunch (XCUITest).
- A food with calories only saves, and shows its macros as not entered.
- Edit → the entry and day totals update with no duplicate row; invalid values → 4xx.
- Delete → row gone; day totals or weight trend update; audit event in the B1 sink.
- Same-key replay → one row + the same response.
- Cross-owner edit or delete → 404; unauthenticated → 401.

**C1b**
- Build a cheeseburger from a bun, cheese and a patty; log it with a heavier patty: the day shows one
  line with the right total, it expands to three foods, and the saved meal is unchanged.
- Editing the saved patty afterwards changes the saved meal but not the logged day.
- Log a burger meal with fries, then remove the fries from the log: the day's total drops, and the
  fries are still in the food list, the saved meal and recents the next day.
- Delete fries from the food list: days that already include them do not change.
- The same food logged in grams, ounces and servings gives matching nutrition within rounding; fluid
  ounces work for a liquid; weight → volume is refused when the food lists only one.
- A recent food is logged again in about three taps.
- A failure midway through logging a meal saves nothing.
- Account deletion removes foods, saved meals and logged meals (AC5 extended).
- p95 still < 300 ms at ~10 concurrent, with a full day of entries and decryption.

## Out of scope
- Search, barcode and label reading (C2)
- Copying a previous day or meal group (possible later small item)
- Sharing foods or meals between users

## Size
C1a: small-medium. C1b: medium-large.
