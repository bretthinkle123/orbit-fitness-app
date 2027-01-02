# P1 — Orbit Personal (on-device build for the owner's iPhone)

_Phase P (personal build), run 1 of 1. Runs after Phase C, before Phase D. Consumed by
requirements-elicitation + planning at run start. Needs no AWS, Firebase or App Store; cost $0
with a free Apple ID._

## Goal
A second app, **Orbit Personal**, that the owner installs on their own iPhone from Xcode. All data
lives on the phone: no login, no backend, and no Mac needed day to day. The App Store app
("Orbit", AWS backend) continues unchanged beside it.

## Decisions already made (owner, 2027-01-01)
- **Timing: after Phase C.** Build it once against finished features, rather than adding a Swift
  version of the data logic in every C run.
- **One repo, two Xcode targets on `main`.** Not a fork, a second repo or a long-lived branch.
- **Never published.** Personal use only.
- **Food search and barcode scans ask USDA directly from the phone**, using the owner's own free API
  key, entered in Settings and kept in the Keychain. Never commit a key. New lookups need internet;
  saved foods, saved meals, recents and remembered barcodes work offline.

## Structure
```
ios/Orbit/
  Screens/, Components/, Space/, ...   shared by both targets
  Cloud/       API client + Firebase login       -> Orbit only
  Personal/    on-device store, no login         -> Orbit Personal only
```
- The seam already exists: `AppStore` reads and writes only through `APIClientProtocol`
  (`Core/APIClient.swift`). Personal supplies its own implementation.
- Roadmap standing rule 6 keeps that seam intact through Phase C.
- `HomeView` and `SettingsSheet` also read the name and email from `AuthServiceProtocol`; give them
  a small profile/account abstraction so Personal needs no fake login.
- Move the Firebase and HTTP code out of the shared `Core/` and `App/` folders into `Cloud/` first,
  with no behavior change to Orbit.
- Shared screens never check which app they are in. Differences (e.g. hiding sign-out) are set once
  at startup.
- Separate bundle ID and display name, so both apps can be installed with their data kept apart.

## Scope
- On-device persistence (lean: SwiftData) for everything Phase C stores.
- Swift versions of the backend logic the screens rely on: daily totals, unit
  conversion, meal totals, score, weight trend, C3.5's
  weekly totals and averages, and the C4, C5, C7 and C8 calculations, including C7's safety floor and under-eating guard. Check
  them against the shared JSON cases in `tests/fixtures/` (standing rule 6) so the two agree.
- Seed data bundled with the app: starter foods, Push Day, C3's exercise library and C5's strength
  standards. No seeded muscle levels; C4 removes them.
- Data stays on the device, so the B1 audit trail, B2 field encryption and consent flow, rate limits
  and D1 export are not ported. Use iOS file protection for the store instead.
- The app icon and bundled fonts, if no Phase C run has added them yet (roadmap small item).
- Export and restore of a backup file. The phone holds the only live copy, and deleting the app
  erases it.
- "Erase all data" in Settings, replacing account deletion.
- CI has no macOS lane today, so nothing builds the iOS app automatically. Add one that builds both
  targets, or document a Mac check to run before each iOS merge.
- An install guide covering signing, Developer Mode and reinstalling.

## Open questions for run start
- **HealthKit (C6).** Confirm that a free Apple ID can sign the HealthKit capability.
- **Which Phase C features to include.** Any can be dropped from Personal.
- **Moving data to the App Store app later.** Out of scope unless asked for; keep the backup format
  versioned so an importer stays possible.

## Constraints
- A free Apple ID install stops opening after 7 days and must be reinstalled from Xcode. Installing
  over the top keeps the data. The paid program ($99/yr) extends this to about a year.
- Building and installing need the Mac.
- Swift is reduced-assurance: never claim this run is gate-verified.
- This is not offline sync. Personal never talks to the backend, so the roadmap's exclusion of an
  offline queue/local sync still stands for Orbit.

## Acceptance sketch
- On the owner's iPhone in airplane mode: log 10 typed-in foods, edit one, delete one,
  log a saved meal with one weight changed, scan a remembered barcode, log a workout, log weight, open
  Progress and the rated Body map, change theme, relaunch, and everything is still there.
- Online: an unknown barcode is looked up through USDA with the owner's key.
- Reinstalling over the top keeps the data; export, delete the app, reinstall and restore recovers it.
- Orbit Personal contains no Firebase SDK, Orbit backend URL or login screen. Orbit contains no
  `Personal/` code.
- Orbit's existing test suites still pass after the `Cloud/` move.
- Both apps are installed on one device at once without sharing data.

## Size
Medium-large. The Swift versions of the C3.5, C4, C5, C7 and C8 logic are the bulk of it.
