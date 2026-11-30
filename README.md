# ⛈️ Storm Radio

A personal weather radio for iPhone and iPad, built for storm chasing and staying weather-aware.
Unlike a NOAA weather radio, it only reads what matters to **you**: alerts and reports near your
location (or a place or area you choose), in the order and wording you want. It also tells you when
something **changes**.

> Not an official warning system. Always have more than one way to receive warnings.

## What it does

**Radio tab (home screen)**
- A power button, your profile and location, the local NOAA radio station, what's being read, the scanner, and the alerts in range.
- **Your buttons**: pick the few you use most (Settings › Home screen, or More › Choose the Radio tab buttons) — repeat last,
  stop talking, nearby alerts, scanners, storm reports, nearest MD, Day 1 outlook, snooze to start. Everything else is under **More**.
- **New warnings flash** a banner across the top of the screen (on any tab) a few times in the warning's color: red for tornado,
  orange for severe, green for flash flood… Tap it to open the message. You pick the minimum priority.
- A **scrolling ticker** of the alerts you're in range of ("Tornado Warning · you're in it · until 9:45 PM").

**Warnings & watches (NWS)**
- Reads new alerts in your area in traditional NWS / broadcast style, e.g.:
  *"A P D S tornado warning was issued for your location. At 9:35 PM, a confirmed large and extremely dangerous tornado was
  located 3 miles southwest of Barnsdall, moving northeast at 35 miles per hour. Radar confirmed tornado with golf ball size hail.
  It expires in 40 minutes, at 10:15."*
  *"A destructive severe thunderstorm warning was issued for your location. … Trained weather spotters reported 3 inch hail near
  Duke. Radar indicated 60 mile per hour wind gusts."*
- Threat wording styles: traditional ("radar indicated tornado", "confirmed tornado, reported by the public"), full sentences, or short tags.
- Tornado emergencies lead with the area ("Tornado emergency for Rural Far Eastern Osage County!"), PDS as "P D S tornado warning" or spelled out.
- The NWS "At 9:35 PM, a tornado was located near…" line, rain totals for flash flood warnings, and the pathcast ("This storm will be near Kaufman around 6:45 AM").
- Tags: PDS, tornado/flash flood emergency, considerable, destructive, catastrophic.
- "Issued X minutes ago" (only when it isn't brand new; can be turned off), distance + direction (to the nearest edge, the center, or the storm), threats and how they were detected, who reported it, expiration (minutes left and clock time), optional cities, counties, storm motion, NWS headline, instructions.
- **Updates**: hail/wind size changed, tornado now radar-indicated or observed, tags raised/lowered, became PDS/emergency, time extended, area reduced or expanded, part of it cancelled, cancelled (with the reason), expired or "will be allowed to expire", no longer in effect, moved in/out of range.
- **You entered / left a warning** while driving (GPS mode).
- **In the path**: uses the storm location and motion in each warning to estimate whether a storm will reach you and when. Has a 1–5 risk index (so a 1" hail / 60 mph storm doesn't bother you) and warns at lead times you pick (e.g. 30, 15 and 5 minutes out).

**Products tab**
- Browse recent mesoscale discussions, SPC watches, Day 1–3 outlooks, your office's AFD and storm reports, with SPC's graphics (tap to zoom), a map, and links to the SPC/NWS pages.
- **Tap any word** in a product (or a warning's text) to start reading aloud from there; the word being read is highlighted and the text follows along.

**SPC & forecast products**
- Mesoscale discussions (nationwide or near you), with the area, concern, watch probability and distance from you.
- New tornado / severe thunderstorm watches nationwide, including PDS watches, with primary threats.
- Day 1–3 convective outlooks with the highest risk and the risk at your location.
- Area Forecast Discussions from your office (and others you add), with chosen sections read aloud.
- Hazardous Weather Outlook from your office: today's hazards, the week ahead and the **spotter activation** statement.
  New outlooks go to the feed quietly, but *"Spotter activation is likely this evening"* is spoken. (Not every office issues a text outlook.)

**Feed › NWS offices**
- A timeline of everything the NWS offices around you put out: the warnings themselves (automated), warning updates,
  special weather statements, short-term forecasts, public information statements, storm reports, outlooks, forecast
  discussions, watch counties, and winter/wind/fire products. Filter by type; choose the radius or add/hide offices.
- **Damage surveys** are pulled apart: each tornado's rating, peak wind, path length and width, start and end, drawn on a map,
  and read aloud ("Barnsdall and Bartlesville tornado, rated E F 4, peak winds 165 to 175 miles per hour…"). New ones can be announced.
- Tap any product to read it (tap a word to start reading there).

**Chasers tab**
- Reed Timmer, Brandon Copic, Connor Croff, Corey Gerken, Vince Waelti, Tornado Paigeyy, Freddy & John McKinney, Max Velocity,
  Ryan Hall Y'all, StormRunner Media, Live Storms Media, Tornado Titans, Severe Studios, Aaron Jayjack and Bryce Shelton to start
  (add anyone by @handle; new built-in chasers are added once and stay removed if you remove them).
- Scheduled streams don't fool it: a stream that hasn't started yet (no views) shows under *Going live soon*, not *Live now*,
  and when someone has several live/scheduled streams the one actually running (most viewers) is shown.
- **Live now** tiles with the latest frame from each stream (tap *New frames* to refresh them all at once), viewer counts,
  and how far away the chaser is. **Going live soon** with start times. Tap to watch in the app or the YouTube app.
- **Spotters near you** from SpotterNetwork, with their stream link when they list one, and on the Map.
  Followed chasers who share their position on SpotterNetwork show where they are.
- Each chaser's latest streams and videos, plus links to their live page, posts, X and website.
- Optional: "<name> is live" announcements. Optional free YouTube API key for exact live/upcoming status and viewer counts
  (without it, live is guessed from titles like "🔴 LIVE…").

**Scanners (police, fire, Skywarn)**
- Radio tab › **Scanners**: Broadcastify feeds for the counties under warnings near you, your county, every county within
  40 miles (you choose), or any county you search for. Long-press a county for police & fire only, ham radio / Skywarn, or the whole state.
- Also from a warning's page (*Listen to scanners* for each county in it) and the Map (tap anywhere for that county's scanners).
- Feeds play in Broadcastify's own player inside the app (a short ad plays first). It **keeps playing in the background** and with
  the screen locked, and **pauses while Storm Radio talks** so you never miss an alert. A "Scanner" bar on the Radio tab shows what's playing.
- **Broadcastify Premium**: enter your login once (Settings › Scanners, kept in the Keychain). Feeds then play straight from
  Broadcastify's audio server: no web page, no ads, and Storm Radio just turns them down while it talks. Green ▶ buttons appear
  above every Broadcastify page for the feeds on it; saved feeds play directly too.
- Save favorite feeds with ☆; add direct stream links (.mp3/.m3u/.pls, e.g. a club's stream) which play in the
  app and are turned down while it talks. Prefer Safari? Settings › Scanners › Open Broadcastify in Safari.
- **Mixer: several feeds at once** (Premium feeds and direct streams). Tap feeds to add them; the list is in priority order.
  When a feed has traffic, every feed below it is turned down until it's quiet (like a scanner's priority channel), so with
  EMS on top you hear EMS over police. One tap reorders everything: **EMS first**, **Fire first**, **Police first**,
  **Skywarn first**; or drag, or ⤒ to make one the top. Mute a feed, or listen to one **for 30 min / 1 h / 2 h** (it drops
  off by itself). Hold a feed for "only this feed". Mark saved feeds as your **usual lineup** and start them all with one tap.
  The Radio tab's scanner bar has the same priority buttons and shows who's talking.
- **Who's talking**: the scanner bar on the Radio tab shows which feed is on the air right now (in green) and, when the feed
  sends it, the talkgroup or unit ("OKC PD Dispatch · radio 1234567"; most trunked-system feeds do). When it's quiet it shows
  who talked last and how long ago. Each feed in the mixer shows its talkgroup, and **Recent traffic** lists every
  transmission with the time, feed, talkgroup and length. (Talkgroup names come from the feed and can trail the audio by a few seconds.)
- **Local scanner news accounts** (like Omaha Scanner on X) for the state you're in, on the Scanners page; add your own.
- Shows how many feeds each county has once Storm Radio has learned that state's list (the first time you open a county there).

**Your radio (NOAA, ham, GMRS) — for a handheld like a Baofeng UV-5R**
- The NOAA Weather Radio stations that broadcast for the county you're in (from the NWS coverage list), best signal first,
  with WX channel, call sign, power, distance and outages; the Radio tab always shows the local one ("NOAA radio 162.400 (WX2) ·
  Oklahoma City"). Optional heads-up when you drive into a new county.
- Ham repeaters near you (RepeaterBook, with offsets and tones) and the county's analog fire/police/EMS frequencies (RadioReference).
- Chaser and calling channels (146.520, 146.550, 446.000), FRS/GMRS 1–22, MURS and WX1–7, plus your own channels.

**Links**
- Radio tab › **Links**: one tap to your NWS office, the point forecast, your nearest radar, the HWO / storm report / damage survey text,
  SPC outlooks, MDs, watches, storm reports and mesoanalysis, College of DuPage, Pivotal Weather, IEM, SpotterNetwork and more.
- Add your own (TV station stream, county EM page, chat…) with placeholders like `{lat}`, `{lon}`, `{office}`, `{radar}`, `{county}`.
- Each warning page also links to its IEM page (polygon, text, storm reports and every update).

**Storm reports**
- NWS Local Storm Reports, SpotterNetwork, and mPING (needs a free token).
- Per report type: on/off, speak or tone, minimum hail size or wind gust.
- Handles late reports: skips old ones and says when it actually happened (*"Delayed report. It happened at 6:05, 40 minutes ago."*).

**Hear it before you need it**
- Settings › Test alerts plays sample warnings, reports and path alerts with your settings.
- Settings › Replay a real past event runs a whole night of real NWS warnings, updates and cancellations through the radio
  (Barnsdall tornado emergency, Greenfield, Rolling Fork, Sulphur, Altus hail, Dallas winds) as if you were in that town.

**The radio**
- Priority queue: a tornado warning can cut off a storm report mid-sentence (you choose what can interrupt what, with boosts for PDS, destructive, observed tornado and emergencies).
- Speak, tone + speak, tone only (a different sound per type), or silent (feed only).
- **Your own sounds**: Settings › Sounds › Add a sound file (m4a, mp3, wav…), then pick it for any warning or report type. Settings › Test alerts plays sample announcements with your current settings.
- **Repeat last**, stop, skip, snooze (priority 9+ still speaks), and buttons to read nearby alerts, the latest/nearest MD, SPC watches, Day 1/2 outlooks, the AFD, and recent storm reports.
- Feed tab: a notification center with everything announced (even silent ones), full text, links to the event page, speak again, share.
- Map tab: warning polygons, storm reports, MDs and your monitoring area.
- Works in the background, with the screen locked and through CarPlay or Bluetooth audio, ducking your music like a navigation app.
- **No-signal warning**: if alerts can't be downloaded for 3 minutes (you choose), it says so, and again when the connection is back,
  so silence is never mistaken for "all clear".
- **Sunset**: the Radio tab shows sunset time and time left; a profile can also say *"Sunset in 30 minutes, at 8:21 PM."*
- **Siri / Shortcuts, hands-free**: "Repeat the last alert in Storm Radio", "What's near me in Storm Radio", "Stop talking in Storm Radio",
  "Start / Turn off Storm Radio", "Read the outlook in Storm Radio", "Stop the scanner in Storm Radio",
  "Play my scanners in Storm Radio" (your usual lineup), "EMS first in Storm Radio" (or fire, police, Skywarn). They're also in the Shortcuts app
  (put one on the Action Button or the Lock Screen).

**Profiles & settings**
- Settings: the gear on the Radio tab. Profiles (Chase, Home, Quiet, Overnight + your own). Switch from the Radio tab.
- Location: follow GPS or a fixed point (search a town, use current location or tap the map). Area: a radius, or a polygon or box you draw on the map.
- Every warning type has its own on/off, mode, sound, distance (so a Special Weather Statement 100 miles away stays quiet), priority, interrupt, update and notification settings.
- **Message builder**: reorder and toggle the building blocks, or write your own format like
  `{tags} {event} {distance}. {threats}. {expires}`. Live preview + "speak preview".
- Voice speed, pitch, voice choice, volumes, pause between messages.
- **Export/import settings** as a JSON file: AirDrop between iPhone and iPad, save to iCloud Drive, or edit on a computer with the web editor (below).

## Installing and updating

Every push builds the app and publishes it to the **[latest release](https://github.com/Brownie-5596/stormRadio/releases/tag/latest)**.
The links never change:

- App file: `https://github.com/Brownie-5596/stormRadio/releases/download/latest/StormRadio.ipa`
- SideStore / AltStore source: `https://github.com/Brownie-5596/stormRadio/releases/download/latest/altstore-source.json`

The app checks for new builds and shows a banner on the Radio tab (Settings › App updates has the details and buttons).

### Option A: SideStore or AltStore (one-tap updates)
Add the source link above once (Sources › + in SideStore/AltStore, or Settings › App updates › *Add to SideStore* in Storm Radio).
After that, new builds show up with an **Update** button: no downloading files. SideStore also re-signs apps on the phone,
so after its one-time setup you don't need a computer for updates or the 7-day refresh. AltStore Classic needs AltServer running on a computer on the same Wi-Fi.

### Option B: Sideloadly (what you use now)
1. Download `StormRadio.ipa` from the link above (or Settings › App updates › *Download latest*).
2. In Sideloadly, drag the file in and press Start. **Install over the existing app** (don't delete it first) so your settings and sounds stay.
3. First time only: Settings › General › VPN & Device Management → trust your Apple ID; on iOS 16+ also turn on Developer Mode.
4. With a free Apple ID, apps must be re-signed every 7 days (Sideloadly can auto-refresh).

## First run

1. Open Storm Radio and allow **Location** ("While Using" is enough; "Always" makes background more robust) and **Notifications**.
2. Pick a profile (top right of the Radio tab) and tap the **power button**.
3. Optional: Settings → Data sources → put your email as the NWS contact (they ask apps to identify themselves).

**While chasing:** leave monitoring on. The app can be in the background or the screen locked. Don't swipe it away
(force-quitting stops it). If iOS ever suspends it (most likely with a fixed location), turn on
*Settings → Data sources → Keep app alive with silent audio*.

## Making the voice sound natural

1. Download a better voice: iOS **Settings › Accessibility › Spoken Content › Voices › English**, then download
   **Ava (Premium)** or **Zoe (Premium)** (or Evan / Nathan Enhanced). Siri's own voices can't be used by other apps.
2. Storm Radio automatically uses the best voice you have. Choose a specific one, and hear each, in **Settings › Voice & sounds › Voice**.
3. Pick a speaking style (Natural, Brisk, Calm, Weather radio) and fine-tune speed, pitch and the pause between sentences.
   Storm Radio speaks one sentence at a time with a short pause, which sounds much less robotic.
4. Optional: a second voice for storm reports and SPC products, your Personal Voice, and **Pronunciations** for town names the voice gets wrong.

## Moving settings between devices / editing on a computer

- **Phone ↔ iPad:** Settings → Import / export → *Share settings file* → AirDrop → on the other device, save it to Files and use *Import*.
- **On a computer (or iPad browser):** open [`tools/settings-editor.html`](tools/settings-editor.html) in any browser (download the file and double-click it).
  It opens with the default settings; load your exported file to edit yours. Change anything (every profile, rule table, building blocks…),
  then *Save settings file* and import it in the app. Everything stays in your browser.
- **Same device:** in the editor press *Copy settings*, then in the app use *Import from clipboard* (works with Universal Clipboard from a Mac too).
- The app also keeps `settings.json` in **Files → On My iPhone → Storm Radio**.

Older settings files keep working: anything missing is filled in with defaults.

## Data sources

| Source | Used for |
|---|---|
| api.weather.gov (NWS) | Alerts, your NWS office/county/zone, AFDs, SPC text products (MDs, watches, outlooks) |
| spc.noaa.gov | Outlook risk areas (GeoJSON) |
| Iowa Environmental Mesonet | NWS Local Storm Reports (GeoJSON) |
| SpotterNetwork | Spotter reports placefile |
| mPING | Crowd-sourced reports (optional, needs an API token) |
| YouTube channel feeds (+ optional YouTube Data API key) | Chasers' latest streams and live status |
| SpotterNetwork positions | Where spotters and chasers are (only those sharing publicly) |
| Broadcastify | Scanner feeds (web pages; Premium direct audio with your login) |
| NWS NOAA Weather Radio coverage list | Which transmitters serve each county (built in; can be refreshed) |
| RepeaterBook / RadioReference | Links: repeaters near you, county frequencies |

Alert downloads are limited to your state + neighbors by default to save cellular data.

**Data Saver**
- Alerts always come first and are never slowed down. Settings › Data use: **On cellular** (default), Always or Off; iOS Low
  Data Mode always counts. While saving, storm reports, SPC products, forecast discussions and chaser checks run less often.
- Things you aren't looking at don't load: the NWS office feed (unless you turn it on in the background; damage surveys
  are still checked every 15 minutes if they're announced), chaser stream frames (they load when you open the Chasers tab),
  and spotter positions (only while the map shows them).

## Known limitations / ideas for later

- Hasn't been tested on a real device yet. Please report anything odd (what you heard vs. what you expected).
- CarPlay: speech plays through CarPlay audio, but a CarPlay *screen* needs an Apple entitlement that sideloaded apps can't get.
- iOS can't play "critical alert" sounds through silent mode without an Apple entitlement; keep the ringer/volume up.
- Scanner audio comes from Broadcastify's website (their player and ads). Their direct stream links need Broadcastify Premium;
  if you have it, paste a feed's direct link under Scanners › + to play it without the web page.
- The mixer's "who's talking" detection measures each stream's audio. If iOS won't let it measure a stream, that feed still
  plays but can't turn the others down.
- Ideas: storm-track based (radar) ETAs, quiet hours, an iOS widget, Live Activities, directions relative to where you're driving ("ahead and to your left").

## For developers

```
Packages/StormRadioCore/   Swift package with all the logic (parsing, tracking, wording, settings) – runs on Linux/macOS
  Sources/StormRadioCore/  Geo, VTEC, WeatherAlert, AlertTracker, AlertPhraser, StormMonitor, Settings, …
  Sources/stormradio-cli/  Command-line simulator (run the engine against live data)
  Tests/                   Unit tests using real feed samples
App/                       SwiftUI iOS app (services + views)
project.yml                XcodeGen spec (the .xcodeproj is generated)
tools/                     Web settings editor
.github/workflows/         Builds the unsigned IPA on macOS
```

```bash
cd Packages/StormRadioCore
swift test                                                    # unit tests
swift run stormradio-cli simulate --lat 35.22 --lon -97.44   # run the radio against live data
swift run stormradio-cli simulate --lat 35.22 --lon -97.44 --minutes 30   # keep polling
swift run stormradio-cli defaults                             # print default settings JSON
# Replay a past event from the IEM text archive (hear what the radio would have said):
swift run stormradio-cli iem --pils TORTSA,SVSTSA --start 2024-05-07T01:30:00Z --end 2024-05-07T03:30:00Z \
    --lat 36.7473 --lon -95.9808 --tz America/Chicago --quiet
swift run stormradio-cli hwo --office TSA --zone OKZ060          # read a hazardous weather outlook
swift run stormradio-cli offices --lat 35.22 --lon -97.44       # the NWS office feed around a point
swift run stormradio-cli chasers [--key YOUTUBE_API_KEY]         # who's live, latest streams, SpotterNetwork
```

The county and NWS office tables (`CountyData.swift`, `NWSOfficeData.swift`) are generated from the Census gazetteer and the
NWS county/office shapefile tables with `tools/make_county_table.py`; the NOAA Weather Radio table (`NWRData.swift`) from the
NWS coverage file with `tools/make_nwr_table.py`.

On a Mac: `brew install xcodegen && xcodegen generate && open StormRadio.xcodeproj`.
