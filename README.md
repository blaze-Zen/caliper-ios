# Caliper — iOS

Your personal nutrition + training tracker. Orange & black, seeded with your own
Cronometer targets and 5-day split. This is the **native iOS app** that delivers the
features the web version can't: live **barcode scanning**, **AI photo → macros**, an
**online food database**, **Apple Health** sync, and a **home-screen widget** with your
next exercise and calories left.

> Original work — no MacroFactor/Cronometer code or assets. The adaptive-maintenance,
> coaching, and progression logic is the same engine verified in the web build, ported to Swift.

---

## What's in here

```
caliper-ios/
├─ project.yml                 # XcodeGen project (app + widget targets)
├─ Caliper/                    # the app
│  ├─ CaliperApp.swift         # @main, tab bar, theme
│  ├─ Models/                  # Models, SeedData, Engine (the math), Store (state + persistence)
│  ├─ Views/                   # Today, Train, Trends, Plan, You + components & theme
│  └─ Services/                # BarcodeScanner, Networking (OpenFoodFacts + AI), HealthKit, RestTimer
├─ CaliperWidget/              # home-screen widget (WidgetKit)
├─ Shared/                     # WidgetSnapshot — shared via App Group between app & widget
└─ README.md
```

## Features

- **Food** — searchable local database (seeded) + Open Food Facts barcode lookup, macros,
  net carbs, 12 micronutrients, water, per-item photo, and "Suggest" (recommends foods to
  hit your remaining calories/protein).
- **Barcode scan** — live camera via VisionKit; unknown codes are fetched from Open Food
  Facts and cached so the next scan is instant. *(Real device only — the Simulator has no camera.)*
- **AI photo → macros** — pick/snap a meal photo; it's sent to a vision model you configure
  and parsed into macros. Disabled until you add a key (see below).
- **Train** — your 5-day split by weekday, per-set weight/reps logging, automatic
  progression hints (hit the top of the rep range → it suggests adding a plate), exercise
  swaps (your straight-arm pulldown alternatives are already in), week-over-week history.
- **Rest timer** — starts when you log a set (2–3 min compounds, 1–2 min isolation),
  with a local notification + haptic when rest is up.
- **Trends** — weight trend (EWMA) vs. your goal line, intake vs. adaptive maintenance,
  and a coach verdict ("on track / eat ~X more / cut ~X") read from your real data.
- **Plan** — targets, goal, weekly auto-adapt toggle, full program view.
- **Health** — reads weight/workouts, writes weigh-ins back to Apple Health.
- **Widget** — small & medium: calories left, protein, and your next unfinished exercise.

---

## Setup

### 1. Generate the Xcode project

This repo uses [XcodeGen](https://github.com/yonaskolb/XcodeGen) so the project file
stays readable. Install it and generate:

```bash
brew install xcodegen
```

```bash
cd "caliper-ios" && xcodegen generate
```

```bash
open Caliper.xcodeproj
```

> No Homebrew? Install XcodeGen via Mint, or create the project manually in Xcode: make an
> iOS App target **Caliper** + a Widget Extension **CaliperWidget**, add all files under
> `Caliper/`, `CaliperWidget/`, and `Shared/` (Shared goes in **both** targets), and apply
> the entitlements/Info.plist in each folder.

### 2. Signing & capabilities

In Xcode, select each target → **Signing & Capabilities**:

- Set your **Team** (both targets). Bundle ids are `com.rohit.Caliper` and
  `com.rohit.Caliper.widget`. The widget id **must** be the app id followed by `.widget`
  (Xcode errors if the embedded extension isn't prefixed with the parent app's id).
  Change the `com.rohit` prefix to something unique to you if Xcode says the id is taken.
- Both targets must have the **App Group** `group.com.caliper.shared` (already in the
  entitlements files — just tick it so your provisioning profile includes it). This is how
  the widget reads the app's data.
- The app target has **HealthKit** (already in `Caliper.entitlements`).

### 3. Run

- **Simulator** is fine for everything except the camera (barcode scan & live photo capture).
  For those, run on a real iPhone (iOS 17+).
- First launch is seeded with your profile and targets, so Today/Plan/Train are populated
  immediately.

### 4. AI photo (optional)

The food-photo feature needs a vision API key — it's **off until you add one**:

- In the app: **You → (your data note)**, or set `AIVisionAPIKey` in `Caliper/Info.plist`.
- Optionally set `AIVisionModel` in `Info.plist` to pin a current model id
  (defaults to `claude-sonnet-4-5` — check the model is current when you set this up).
- The default implementation calls the Anthropic Messages API directly from the device.
  That's fine for personal use, but **a key in an app bundle is extractable**. For anything
  you'd distribute, proxy the call through a small server you own and point
  `FoodPhotoAI.estimate` at that instead. Your photos and key are only sent to the endpoint
  you configure; nothing else leaves the device.

---

## Building without a local Xcode (cloud build)

If you can't finish Xcode's first-launch step locally (it needs an admin password once),
you can still compile Caliper on a free cloud macOS runner. `.github/workflows/build.yml`
does exactly that — it installs XcodeGen, generates the project, and builds the app + widget
for the iOS Simulator (unsigned, no Apple account needed).

1. Create a GitHub repo and push this folder to it.
2. The build runs automatically on every push. See results under the repo's **Actions** tab —
   green ✅ means it compiles; click a run to read the full log and any errors.
3. You can also trigger it by hand: **Actions → Build Caliper (iOS) → Run workflow**.

This gives you a compile check and error list without local Xcode. It does **not** run the
app in a Simulator — for that you still need the one-time admin step on a Mac (yours, a
friend's, or by asking IT/a teacher to type the password once).

## Notes

- **Units** — stored internally in kg/cm; display follows your Imperial/Metric setting.
- **Data** — everything lives on-device (app Documents + the App Group container). "Export
  backup" in **You** copies a full JSON snapshot to the clipboard.
- **Barcode DB** — Open Food Facts is a free, keyless, crowd-sourced database; coverage is
  good but not total. Misses fall back to manual entry and are saved for next time.
- Couldn't compile-verify here (no full Xcode on the build machine) — open in Xcode and it'll
  surface anything environment-specific (signing, capabilities). The code is organized so each
  file maps to one screen or service if you want to tweak.
