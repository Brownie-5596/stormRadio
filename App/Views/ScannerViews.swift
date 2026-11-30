import SwiftUI
import UIKit
import StormRadioCore

/// Police, fire and Skywarn scanners for warned counties, your county and the counties around you.
struct ScannerView: View {
    @EnvironmentObject var model: AppModel
    @State private var search = ""
    @State private var adding = false

    var body: some View {
        List {
            if model.scanner.isPlaying {
                Section { ScannerNowPlaying() }
            }
            if !search.trimmingCharacters(in: .whitespaces).isEmpty {
                Section("Counties") {
                    let found = CountyDirectory.search(search)
                    if found.isEmpty { Text("No county matches \"\(search)\".").foregroundStyle(.secondary) }
                    ForEach(found) { c in CountyScannerRow(county: c, detail: distanceText(c)) }
                }
            } else {
                warnedSection
                hereSection
                favoritesSection
                nearbySection
                Section {
                    Button { model.scanner.showBrowser() } label: { Label("Browse Broadcastify", systemImage: "safari") }
                    NavigationLink { ScannerSettingsView() } label: { Label("Scanner settings", systemImage: "gearshape") }
                } footer: {
                    Text("Live audio comes from Broadcastify (free, a short ad plays first). It keeps playing in the background and pauses while Storm Radio talks. Long-press a county for police & fire only, ham radio / Skywarn, or Safari.")
                }
            }
        }
        .searchable(text: $search, prompt: "Find a county (e.g. Cleveland OK)")
        .navigationTitle("Scanners")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { adding = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Add a feed or stream")
            }
        }
        .sheet(isPresented: $adding) { AddScannerFeedView() }
    }

    /// Counties under warnings you're tracking (in range), most important first.
    private var warned: [(County, ActiveAlertInfo)] {
        var out: [(County, ActiveAlertInfo)] = []
        let infos = model.activeAlerts.filter { $0.inRange && $0.alert.event.hasSuffix("Warning") }
        for info in infos {
            for c in CountyDirectory.counties(for: info.alert) where !out.contains(where: { $0.0 == c }) { out.append((c, info)) }
        }
        let ref = model.currentReferencePoint
        return out.sorted { a, b in
            if a.1.priority != b.1.priority { return a.1.priority > b.1.priority }
            guard let r = ref else { return a.0.name < b.0.name }
            return Geo.distanceMiles(r, a.0.point) < Geo.distanceMiles(r, b.0.point)
        }
    }

    @ViewBuilder private var warnedSection: some View {
        let list = warned
        if !list.isEmpty {
            Section("Warned counties") {
                ForEach(Array(list.prefix(15)), id: \.0.fips) { item in
                    CountyScannerRow(county: item.0, detail: distanceText(item.0),
                                     badge: item.1.alert.event.replacingOccurrences(of: " Warning", with: ""),
                                     badgeColor: Theme.color(forEvent: item.1.alert.event))
                }
            }
        }
    }

    @ViewBuilder private var hereSection: some View {
        Section("Your county") {
            if let c = model.yourCounty {
                CountyScannerRow(county: c, detail: model.profile.location.mode == .fixed ? "Fixed point" : "Where you are")
                Button { model.scanner.openState(c.stateFIPS) } label: {
                    Label("Statewide feeds (\(c.state))", systemImage: "map")
                }
            } else {
                Text("Waiting for your location…").foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var favoritesSection: some View {
        let favs = model.settings.general.scanner.favorites
        if !favs.isEmpty {
            Section("Saved feeds") {
                ForEach(favs) { f in
                    Button { model.scanner.play(f) } label: {
                        HStack {
                            Image(systemName: f.isDirectStream ? "play.circle.fill" : "star.fill").foregroundStyle(f.isDirectStream ? Color.green : Color.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.name).foregroundStyle(.primary)
                                Text(f.isDirectStream ? "Audio stream" : (URL(string: f.url)?.host ?? f.url)).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .onDelete { idx in model.settings.general.scanner.favorites.remove(atOffsets: idx) }
                .onMove { from, to in model.settings.general.scanner.favorites.move(fromOffsets: from, toOffset: to) }
            }
        }
    }

    @ViewBuilder private var nearbySection: some View {
        if let ref = model.currentReferencePoint {
            let here = model.yourCounty
            let warnedSet = Set(warned.map { $0.0.fips })
            let near = CountyDirectory.within(miles: model.settings.general.scanner.nearbyMiles, of: ref)
                .filter { $0.county != here && !warnedSet.contains($0.county.fips) }
                .prefix(30)
            Section("Within \(Int(model.settings.general.scanner.nearbyMiles)) miles") {
                if near.isEmpty { Text("No other counties that close.").foregroundStyle(.secondary) }
                ForEach(Array(near), id: \.county.fips) { item in
                    CountyScannerRow(county: item.county, detail: distanceText(item.county))
                }
            }
        }
    }

    private func distanceText(_ c: County) -> String? {
        guard let ref = model.currentReferencePoint else { return nil }
        let d = Geo.distanceMiles(ref, c.point)
        if d < 3 { return "here" }
        return "\(Int(d.rounded())) mi \(Compass.abbreviation(for: Geo.bearing(from: ref, to: c.point)))"
    }
}

/// One county: tap for its Broadcastify feeds; long-press for police/fire only, ham radio, Safari or the whole state.
struct CountyScannerRow: View {
    @EnvironmentObject var model: AppModel
    let county: County
    var detail: String?
    var badge: String?
    var badgeColor: Color = .red

    var body: some View {
        Button { model.scanner.open(county) } label: {
            HStack(spacing: 10) {
                Image(systemName: "antenna.radiowaves.left.and.right").foregroundStyle(.blue).frame(width: 24)
                VStack(alignment: .leading, spacing: 3) {
                    Text(county.displayName).foregroundStyle(.primary)
                    HStack(spacing: 6) {
                        if let b = badge { Pill(text: b, color: badgeColor) }
                        if let d = detail { Text(d).font(.caption).foregroundStyle(.secondary) }
                        if let f = model.scanner.directory.feedSummary(county) {
                            Text(f).font(.caption).foregroundStyle(f == "No feeds listed" ? Color.orange : Color.green)
                        }
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button { model.scanner.open(county, genre: .publicSafety) } label: { Label("Police & fire", systemImage: "light.beacon.max") }
            Button { model.scanner.open(county, genre: .amateur) } label: { Label("Ham radio / Skywarn", systemImage: "person.wave.2") }
            Button { model.scanner.open(county) } label: { Label("All feeds", systemImage: "list.bullet") }
            Button { model.scanner.openState(county.stateFIPS) } label: { Label("Statewide feeds", systemImage: "map") }
            Button { UIApplication.shared.open(model.scanner.directory.url(for: county)) } label: { Label("Open in Safari", systemImage: "safari") }
        }
    }
}

/// "Scanner: Oklahoma City Area Police and Fire" with stop / show buttons.
struct ScannerNowPlaying: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let s = model.scanner
        HStack(spacing: 12) {
            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.title2)
                .foregroundStyle(.green)
                .symbolEffect(.variableColor.iterative, isActive: s.isPlaying)
            VStack(alignment: .leading, spacing: 2) {
                Text("Scanner").font(.caption).foregroundStyle(.secondary)
                Text(s.nowPlayingTitle ?? "Scanner").font(.subheadline.weight(.semibold)).lineLimit(2)
                if model.settings.general.scanner.pauseDuringSpeech {
                    Text("Pauses while Storm Radio talks").font(.caption2).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if s.streamPlaying {
                Button { s.toggleStream() } label: { Image(systemName: "pause.fill") }.buttonStyle(.bordered)
            } else if s.webPlaying {
                Button { s.showBrowser() } label: { Image(systemName: "rectangle.on.rectangle") }.buttonStyle(.bordered)
                    .accessibilityLabel("Show the scanner page")
            }
            Button(role: .destructive) { s.stopAll() } label: { Image(systemName: "stop.fill") }
                .buttonStyle(.bordered)
                .accessibilityLabel("Stop the scanner")
        }
    }
}

/// The in-app browser for Broadcastify. Closing it keeps the audio playing.
struct ScannerBrowserView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let s = model.scanner
        NavigationStack {
            VStack(spacing: 0) {
                if let n = s.notice {
                    HStack(alignment: .top, spacing: 8) {
                        if s.pendingCounty != nil { ProgressView() } else { Image(systemName: "info.circle") }
                        Text(n).font(.caption)
                        Spacer()
                        Button { s.notice = nil } label: { Image(systemName: "xmark").font(.caption) }
                    }
                    .padding(10)
                    .background(Color.yellow.opacity(0.18))
                }
                ScannerWebView(service: s)
            }
            .navigationTitle(s.pageTitle.isEmpty ? "Scanners" : Broadcastify.cleanTitle(s.pageTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { s.browserPresented = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if s.loading { ProgressView() } else if s.webPlaying {
                        Label("Playing", systemImage: "speaker.wave.2.fill").labelStyle(.iconOnly).foregroundStyle(.green)
                    }
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button { s.goBack() } label: { Image(systemName: "chevron.backward") }.disabled(!s.canGoBack)
                    Button { s.goForward() } label: { Image(systemName: "chevron.forward") }.disabled(!s.canGoForward)
                    Spacer()
                    Button { s.reload() } label: { Image(systemName: "arrow.clockwise") }
                    Spacer()
                    if let feed = s.currentFeed {
                        let saved = model.isSavedScannerFeed(feed.url)
                        Button { model.saveScannerFeed(feed) } label: { Image(systemName: saved ? "star.fill" : "star") }
                            .disabled(saved)
                            .accessibilityLabel(saved ? "Saved" : "Save this feed")
                        Spacer()
                    }
                    if s.webPlaying {
                        Button { s.stopWeb() } label: { Image(systemName: "stop.fill") }.accessibilityLabel("Stop audio")
                        Spacer()
                    }
                    Button { s.openCurrentInSafari() } label: { Image(systemName: "safari") }.accessibilityLabel("Open in Safari")
                }
            }
        }
    }
}

/// Add a web page or a direct audio stream (an .mp3/.m3u/.pls/.m3u8 link) to your saved feeds.
struct AddScannerFeedView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var url = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name (e.g. Cleveland County Fire)", text: $name)
                    TextField("Link", text: $url)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if url.isEmpty {
                        PasteButton(payloadType: String.self) { strings in
                            if let first = strings.first { url = first.trimmingCharacters(in: .whitespacesAndNewlines) }
                        }
                    }
                } footer: {
                    Text("A Broadcastify feed page (tap ☆ in the scanner browser to save one), any web page, or a direct audio stream link (.mp3, .m3u, .pls, .m3u8 — e.g. a Broadcastify Premium stream or a club's Icecast feed). Streams play inside Storm Radio and are turned down while it talks.")
                }
            }
            .navigationTitle("Add a feed")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let link = url.trimmingCharacters(in: .whitespacesAndNewlines)
                        let title = name.trimmingCharacters(in: .whitespaces)
                        model.saveScannerFeed(ScannerFeed(name: title.isEmpty ? (URL(string: link)?.host ?? "Scanner") : title, url: link))
                        dismiss()
                    }
                    .disabled(URL(string: url.trimmingCharacters(in: .whitespacesAndNewlines))?.scheme?.hasPrefix("http") != true)
                }
            }
        }
    }
}

/// Settings › Scanners.
struct ScannerSettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var confirmForget = false

    var body: some View {
        Form {
            Section {
                Toggle("Pause scanner while Storm Radio talks", isOn: $model.settings.general.scanner.pauseDuringSpeech)
                Toggle("Open Broadcastify in Safari", isOn: $model.settings.general.scanner.openInSafari)
                VStack(alignment: .leading) {
                    Text("Nearby counties: within \(Int(model.settings.general.scanner.nearbyMiles)) miles")
                    Slider(value: $model.settings.general.scanner.nearbyMiles, in: 10...150, step: 5)
                }
            } footer: {
                Text("Inside the app, Broadcastify keeps playing after you close the page or lock the phone, and pauses while Storm Radio speaks. In Safari it keeps playing too, and Storm Radio turns it down while it talks.")
            }
            Section {
                ForEach(model.settings.general.scanner.favorites) { f in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(f.name)
                        Text(f.url).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                .onDelete { model.settings.general.scanner.favorites.remove(atOffsets: $0) }
                .onMove { model.settings.general.scanner.favorites.move(fromOffsets: $0, toOffset: $1) }
                if model.settings.general.scanner.favorites.isEmpty {
                    Text("Save feeds with ☆ in the scanner browser, or + on the Scanners page.").foregroundStyle(.secondary)
                }
            } header: {
                HStack { Text("Saved feeds"); Spacer(); EditButton().font(.caption) }
            }
            Section {
                let known = model.scanner.directory.states.count
                LabeledContent("States learned", value: "\(known)")
                Button("Forget county pages", role: .destructive) { confirmForget = true }
            } footer: {
                Text("Broadcastify numbers its county pages its own way. Storm Radio learns them from each state's page the first time you open a county there, then goes straight to the county.")
            }
        }
        .navigationTitle("Scanners")
        .confirmationDialog("Forget the county pages Storm Radio learned?", isPresented: $confirmForget, titleVisibility: .visible) {
            Button("Forget", role: .destructive) { model.scanner.forgetCountyPages() }
        }
    }
}

/// "Listen to scanners" buttons for the counties in a warning.
struct AlertScannerButtons: View {
    let alert: WeatherAlert

    var body: some View {
        let counties = CountyDirectory.counties(for: alert)
        if !counties.isEmpty {
            GroupBox {
                VStack(spacing: 8) {
                    ForEach(counties.prefix(10)) { c in
                        CountyScannerRow(county: c)
                        if c != counties.prefix(10).last { Divider() }
                    }
                }
            } label: {
                Label("Listen to scanners", systemImage: "antenna.radiowaves.left.and.right")
            }
        }
    }
}
