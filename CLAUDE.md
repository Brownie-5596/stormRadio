# Storm Radio — notes for coding sessions

Personal iOS/iPadOS storm-alert "radio" (sideloaded with Sideloadly; single user). Reads NWS alerts, SPC products,
AFDs and storm reports aloud, filtered by a per-profile configuration. See README.md for the feature list.

## Layout
- `Packages/StormRadioCore` — all logic, Foundation-only (builds/tests on Linux). Public API used by the app.
  - `WeatherAlert.swift` (NWS CAP JSON → model, IBW tags, storm motion), `VTEC.swift`, `Geo.swift`
  - `AlertTracker.swift` — groups messages by VTEC event key (watches keyed nationally `SPC.TO.A.0123`),
    emits lifecycle events (initial/issued/updated/partiallyCancelled/cancelled/expired/ended/upgraded) + `AlertChange` diffs.
  - `AlertPhraser.swift` + `Announcement.swift` — wording (template blocks or `{placeholder}` custom format), update/cancel text,
    `StormPath` ETA math, `AlertGeo` distances.
  - `StormMonitor.swift` — **actor**; polls feeds via `WeatherClient`, applies profile rules (range, per-type distance, polygon area),
    produces `Announcement`s. `process(alerts:now:)` / `process(reports:now:)` are network-free entry points for tests.
  - `Settings.swift`, `ProductCatalog.swift` (default rules + built-in profiles), `SettingsIO.swift` (lenient import: deep-merge onto defaults).
  - `StormReports.swift` (IEM LSR GeoJSON, SpotterNetwork placefile, mPING), `SPCProducts.swift` (MD, SEL watch, outlook text + GeoJSON, AFD).
  - `ThreatWording.swift` — traditional threat wording ("Radar indicated tornado with…"), `SourceInfo` (parses SOURCE… lines into
    who/verb/detail), `TimeText` ("946 PM CDT" → "9:46 PM"), situation line, rain totals, emergency area.
  - `NWSTextProduct.swift` — raw NWS text warning parser (VTEC segments, LAT…LON, TIME…MOT…LOC, IBW tags), `EventReplay`
    (what /alerts/active would have shown over time), `IEMArchive` (IEM AFOS text archive), `PastEvent.all` (curated replays).
  - `Counties.swift` + generated `CountyData.swift` (Census 2020 gazetteer via `tools/make_county_table.py`; 2020 keeps CT's
    8 counties, matching NWS/scanner sites): `CountyDirectory` lookups by FIPS, UGC (`OKC027`), SAME (`040027`), distance, name.
  - `Scanners.swift` — `Broadcastify` URLs (state page = `/listen/stid/<state FIPS>`, county page = `/listen/ctid/<RR id>`),
    `harvestScript` (JS run on a state page → county links), `ScannerDirectory` (learned ctids, saved by the app), `ScannerFeed`.
  - `ResourceLinks.swift` — built-in link templates (all checked to load) + `{placeholder}` filling, IEM event page URL.
  - `HazardousWeatherOutlook.swift` — HWO parser (segments by UGC, day one / days 2–7 / spotter statement), spoken text.
  - `Awareness.swift` — `ConnectionWatch` (no-data warning), `SunTimes` (NOAA sunrise/sunset).
  - `SpeechText.swift` — `SpeechRewriter` (pronunciations + weather jargon with position mapping for highlights), sentence splitter.
  - `ToneSynth.swift` — built-in tones generated as PCM. `ToneID` is string-backed; `custom:<file>` = user sound in Documents/Sounds
    (played by the app's `TonePlayer` via AVAudioPlayer, falls back to double beep if missing).
- `App/` — SwiftUI app (iOS 17+). Tabs: Radio, Feed, Products (MD/watch/outlook/AFD/report browser), Map, Settings.
  `ReadableText` = tap-a-word-to-read text with spoken-word highlight (SpeechCenter.read / readingHighlight).
  `SpeechCenter` speaks one sentence per utterance (pause, slower first sentence), applies pronunciations/jargon via
  `SpeechRewriter`, and picks voices through `VoiceCatalog` (best installed Premium/Enhanced voice when none chosen).
  Settings › Replay a real past event (`ReplayView`) runs `PastEvent`s through a separate `StormMonitor`. `AppModel` (@MainActor) owns the monitor loop, `SpeechCenter` (priority queue, interrupts,
  AVSpeechSynthesizer, audio session ducking), `TonePlayer` (AVAudioEngine + silent keep-alive), `LocationService`, `NotificationService`, `Storage`.
  `ScannerService` keeps ONE persistent `WKWebView` (parked invisibly in the window when the sheet closes so audio continues),
  learns Broadcastify county IDs from state pages, plays direct streams with AVPlayer, and pauses/ducks during speech
  (`SpeechCenter.onActivityChanged`). While it plays, `SpeechCenter.holdSession` keeps the audio session active and never
  deactivates/reconfigures it (that would stop the scanner). `App/Intents/StormRadioShortcuts.swift` = Siri/App Shortcuts using `AppModel.shared`.
- `project.yml` — XcodeGen; `.xcodeproj` is generated and git-ignored.
- `tools/settings-editor.src.html` → `tools/settings-editor.html` via `tools/build_settings_editor.py <defaults.json>` (embeds defaults).

## Build & test
- Linux: Swift toolchain may need installing (swift.org tarball, Ubuntu 24.04). Then `cd Packages/StormRadioCore && swift test`.
- Live check: `swift run stormradio-cli simulate --lat 35.22 --lon -97.44 [--radius 150]`.
- Wording check against real events: `swift run stormradio-cli iem --pils TORTSA,SVSTSA --start 2024-05-07T01:30:00Z
  --end 2024-05-07T03:30:00Z --lat 36.7473 --lon -95.9808 --tz America/Chicago --quiet` (see `PastEvent.all` for more).
  Review every sentence after wording changes; `WordingTests` pin the key phrasings.
- iOS build only happens in GitHub Actions (`.github/workflows/build-ios.yml`, macos-15, Xcode 16.4): runs core tests,
  `xcodegen generate`, unsigned `xcodebuild`, zips `Payload/` → `StormRadio.ipa`, uploads the artifact and publishes the
  `latest` release (see below). Compile errors are printed by the "Show compile errors" step.
- App target uses Swift 5 language mode (minimal concurrency checking).
- Each CI build gets version `0.2.<run number>` / build `<run number>` and is published to the fixed `latest` release
  (`StormRadio.ipa`, `altstore-source.json` made by `tools/make_altstore_source.py`, `icon.png`). The app's `UpdateChecker`
  reads that source file to show "update available".

## Conventions / gotchas
- Settings are Codable with no per-field defaults in decoding; **always go through `SettingsIO.decode`** (it merges onto defaults).
  When adding a setting: add it to the struct + init default, and (optionally) a label in `tools/settings-editor.src.html` LABELS,
  then rebuild the editor HTML.
- New `PhraseBlockKind` cases are appended disabled to old templates by `MessageTemplate.normalize()`.
- NWS `/alerts/active` includes CAN/EXP messages briefly; events missing for 2 polls are treated as ended/expired.
- Keep spoken text TTS-friendly (spell "N W S", avoid URLs; use `Spoken.normalizeForSpeech`).
- No paid-account entitlements (CarPlay, critical alerts, push) — sideloaded with a free Apple ID.
