import SwiftUI
import UIKit
import WebKit
import AVFoundation
import StormRadioCore

/// Live scanner audio.
///
/// Broadcastify's own pages (feeds list, player and ads) run in one web view that lives as long as the app, so audio
/// keeps playing after you close the browser sheet or lock the phone. Direct stream URLs you add play in AVPlayer.
/// While Storm Radio talks, web audio is paused and streams are turned down (optional).
@MainActor
final class ScannerService: NSObject, ObservableObject {
    @Published var browserPresented = false
    @Published private(set) var pageTitle = ""
    @Published private(set) var pageURL: URL?
    @Published private(set) var loading = false
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var webPlaying = false
    @Published private(set) var streamPlaying = false
    @Published private(set) var streamTitle: String?
    /// Title of the page that started playing.
    @Published private(set) var webPlayingTitle: String?
    /// Message shown at the top of the browser ("Finding Cleveland County…").
    @Published var notice: String?
    @Published private(set) var directory: ScannerDirectory
    @Published private(set) var pendingCounty: County?
    /// Feeds linked from the page that's open (for "play without ads" with Premium).
    @Published private(set) var pageFeeds: [Broadcastify.FeedLink] = []
    /// A Broadcastify Premium login is saved (Keychain).
    @Published private(set) var premiumConfigured = false

    var settings = ScannerSettings() {
        didSet { if !settings.pauseDuringSpeech { speechActivity(false) } }
    }
    /// Called when something starts or stops playing (the speech center keeps the audio session up meanwhile).
    var onPlayingChanged: ((Bool) -> Void)?

    private var pendingGenre: Broadcastify.Genre = .all
    private var webViewStorage: WKWebView?
    private var observations: [NSKeyValueObservation] = []
    private var player: AVPlayer?
    private var itemObservation: NSKeyValueObservation?
    private var stateTimer: Timer?
    private var speaking = false
    private var suspendedForSpeech = false
    private var lastReportedPlaying = false

    override init() {
        directory = Self.loadDirectory()
        super.init()
        premiumConfigured = premiumHeader != nil
    }

    // MARK: Broadcastify Premium

    private static let userKey = "broadcastify.username"
    private static let passKey = "broadcastify.password"

    var premiumUsername: String { KeychainStore.get(Self.userKey) ?? "" }

    /// Saves (or with empty values, removes) the Premium login in the Keychain.
    func setPremium(username: String, password: String) {
        let u = username.trimmingCharacters(in: .whitespaces)
        KeychainStore.set(u.isEmpty ? nil : u, for: Self.userKey)
        if !password.isEmpty || u.isEmpty { KeychainStore.set(u.isEmpty ? nil : password, for: Self.passKey) }
        premiumConfigured = premiumHeader != nil
    }

    private var premiumHeader: String? {
        guard let u = KeychainStore.get(Self.userKey), !u.isEmpty, let p = KeychainStore.get(Self.passKey), !p.isEmpty else { return nil }
        return Broadcastify.basicAuthHeader(username: u, password: p)
    }

    /// The feed shown in the browser right now, if it's a feed page.
    var currentFeedID: Int? { pageURL.flatMap(Broadcastify.feedID(from:)) }

    /// Plays a feed's direct audio with your Premium login: no web page, no ads, turned down (not paused) while the radio talks.
    func playPremium(feedID: Int, title: String) {
        guard let header = premiumHeader else {
            notice = "Add your Broadcastify Premium login in Settings › Scanners to play feeds without the web page."
            return
        }
        playStream(Broadcastify.premiumStreamURL(feedID: feedID), title: title, headers: ["Authorization": header])
    }

    /// Checks the login against a feed's audio server: "Works", "Wrong username or password"...
    func testPremium(feedID: Int = 318) async -> String {
        guard let header = premiumHeader else { return "Enter your username and password first." }
        var req = URLRequest(url: Broadcastify.premiumStreamURL(feedID: feedID))
        req.setValue(header, forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 20
        do {
            let (bytes, response) = try await URLSession.shared.bytes(for: req)
            bytes.task.cancel()
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            switch code {
            case 200..<300: return "Works. Premium feeds will play without the web page."
            case 401, 403: return "The audio server didn't accept that login (HTTP \(code)). Check the username, password and Premium status."
            case 404: return "Login looks fine, but that test feed is offline."
            default: return "The audio server answered HTTP \(code)."
            }
        } catch {
            return "Couldn't reach the audio server: \(error.localizedDescription)"
        }
    }

    var isPlaying: Bool { webPlaying || streamPlaying }

    var nowPlayingTitle: String? {
        if streamPlaying { return streamTitle }
        if webPlaying { return webPlayingTitle ?? (pageTitle.isEmpty ? "Scanner" : Broadcastify.cleanTitle(pageTitle)) }
        return nil
    }

    /// True while the browser is open or audio plays: the audio session must stay active.
    var needsAudioSession: Bool { isPlaying || browserPresented }

    var webView: WKWebView {
        if let w = webViewStorage { return w }
        let w = makeWebView()
        webViewStorage = w
        return w
    }

    // MARK: Opening things

    /// Opens Broadcastify's feed list for a county (finding its page through the state list the first time).
    func open(_ county: County, genre: Broadcastify.Genre = .all) {
        notice = nil
        let lookup = directory.lookup(county)
        if settings.openInSafari {
            UIApplication.shared.open(directory.url(for: county, genre: genre))
            return
        }
        prepareSession()
        if case .county(let e) = lookup {
            pendingCounty = nil
            load(Broadcastify.countyURL(ctid: e.ctid, genre: genre))
        } else {
            pendingCounty = county
            pendingGenre = genre
            notice = "Finding \(county.displayName) on Broadcastify…"
            load(Broadcastify.stateURL(stateFIPS: county.stateFIPS))
        }
        browserPresented = true
    }

    /// Opens a state's feed list (statewide feeds like highway patrol, and every county with feeds).
    func openState(_ stateFIPS: String) {
        notice = nil
        pendingCounty = nil
        let url = Broadcastify.stateURL(stateFIPS: stateFIPS)
        if settings.openInSafari { UIApplication.shared.open(url); return }
        prepareSession()
        load(url)
        browserPresented = true
    }

    /// A saved feed: streams play right away; web pages open in the browser.
    func play(_ feed: ScannerFeed) {
        guard let url = URL(string: feed.url.trimmingCharacters(in: .whitespaces)) else { notice = "That link isn't valid."; return }
        if premiumConfigured, let id = Broadcastify.feedID(from: url) {
            playPremium(feedID: id, title: feed.name)
        } else if feed.isDirectStream {
            playStream(url, title: feed.name)
        } else if settings.openInSafari {
            UIApplication.shared.open(url)
        } else {
            notice = nil
            prepareSession()
            load(url)
            browserPresented = true
        }
    }

    func showBrowser() {
        if webViewStorage?.url == nil { load(URL(string: Broadcastify.site + "/listen/")!) }
        prepareSession()
        browserPresented = true
    }

    func load(_ url: URL) {
        webView.load(URLRequest(url: url))
        startStateTimer()
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func reload() { webView.reload() }

    func openCurrentInSafari() {
        guard let u = webViewStorage?.url else { return }
        UIApplication.shared.open(u)
    }

    /// The feed on the current page, ready to save.
    var currentFeed: ScannerFeed? {
        guard let u = webViewStorage?.url, Broadcastify.feedID(from: u) != nil || !Broadcastify.isBroadcastify(u) else { return nil }
        let name = Broadcastify.cleanTitle(pageTitle)
        return ScannerFeed(name: name.isEmpty ? (u.host ?? "Scanner") : name, url: u.absoluteString)
    }

    // MARK: Stopping

    func stopAll() {
        stopStream()
        stopWeb()
    }

    func stopWeb() {
        guard let w = webViewStorage else { return }
        w.pauseAllMediaPlayback(completionHandler: nil)
        suspendedForSpeech = false
        webPlaying = false
        reportPlaying()
    }

    func stopStream() {
        player?.pause()
        player = nil
        itemObservation = nil
        streamPlaying = false
        streamTitle = nil
        reportPlaying()
    }

    func toggleStream() {
        guard let p = player else { return }
        if p.timeControlStatus == .paused { prepareSession(); p.play(); streamPlaying = true } else { p.pause(); streamPlaying = false }
        reportPlaying()
    }

    // MARK: Streams

    func playStream(_ url: URL, title: String, headers: [String: String] = [:]) {
        stopWeb()
        stopStream()
        notice = nil
        Task {
            var target = url
            let ext = url.pathExtension.lowercased()
            if ext == "pls" || ext == "m3u" {
                if let result = try? await URLSession.shared.data(from: url),
                   let u = StreamPlaylist.firstURL(in: String(decoding: result.0, as: UTF8.self)) {
                    target = u
                }
            }
            // Premium streams need the login header ("AVURLAssetHTTPHeaderFieldsKey" is the long-standing AVFoundation option for it).
            let asset = headers.isEmpty ? AVURLAsset(url: target) : AVURLAsset(url: target, options: ["AVURLAssetHTTPHeaderFieldsKey": headers])
            let item = AVPlayerItem(asset: asset)
            itemObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
                let failed = item.status == .failed
                let message = item.error?.localizedDescription
                Task { @MainActor in
                    guard let self, failed else { return }
                    self.streamPlaying = false
                    self.notice = "Couldn't play \(title): \(message ?? "unknown error")"
                    self.reportPlaying()
                }
            }
            let p = AVPlayer(playerItem: item)
            player = p
            streamTitle = title
            prepareSession()
            p.volume = speaking && settings.pauseDuringSpeech ? 0.15 : 1
            p.play()
            streamPlaying = true
            reportPlaying()
        }
    }

    // MARK: Talking over the scanner

    /// Storm Radio started (true) or finished (false) talking.
    func speechActivity(_ active: Bool) {
        speaking = active
        if active && settings.pauseDuringSpeech {
            if webPlaying, let w = webViewStorage {
                w.setAllMediaPlaybackSuspended(true, completionHandler: nil)
                suspendedForSpeech = true
            }
            player?.volume = 0.15
        } else {
            if suspendedForSpeech, let w = webViewStorage {
                w.setAllMediaPlaybackSuspended(false, completionHandler: nil)
            }
            suspendedForSpeech = false
            player?.volume = 1
        }
    }

    // MARK: Audio session

    func prepareSession() {
        let s = AVAudioSession.sharedInstance()
        if s.category != .playback || !s.categoryOptions.contains(.mixWithOthers) {
            try? s.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        }
        try? s.setActive(true)
        lastReportedPlaying = true
        onPlayingChanged?(true)
    }

    private func reportPlaying() {
        let now = needsAudioSession
        guard now != lastReportedPlaying else { return }
        lastReportedPlaying = now
        onPlayingChanged?(now)
    }

    func browserClosed() {
        reportPlaying()
        if !isPlaying { stopStateTimer() }
    }

    // MARK: Web view

    private static let mediaScript = """
    (function () {
      function post(s) { try { window.webkit.messageHandlers.scanner.postMessage(s); } catch (e) {} }
      document.addEventListener('playing', function () { post('playing'); }, true);
      document.addEventListener('pause', function () { post('paused'); }, true);
      document.addEventListener('ended', function () { post('paused'); }, true);
    })();
    """

    private func makeWebView() -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.allowsAirPlayForMediaPlayback = true
        cfg.applicationNameForUserAgent = "Version/17.0 Mobile/15E148 Safari/604.1"
        let ucc = WKUserContentController()
        ucc.addUserScript(WKUserScript(source: Self.mediaScript, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        ucc.add(ScriptMessageProxy { [weak self] body in
            Task { @MainActor in self?.mediaEvent(body) }
        }, name: "scanner")
        cfg.userContentController = ucc
        let w = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 600), configuration: cfg)
        w.navigationDelegate = self
        w.allowsBackForwardNavigationGestures = true
        observations = [
            w.observe(\.title, options: [.new]) { [weak self] wv, _ in
                let t = wv.title ?? ""
                Task { @MainActor in self?.pageTitle = t }
            },
            w.observe(\.url, options: [.new]) { [weak self] wv, _ in
                let u = wv.url
                Task { @MainActor in self?.pageURL = u }
            },
            w.observe(\.isLoading, options: [.new]) { [weak self] wv, _ in
                let l = wv.isLoading
                Task { @MainActor in self?.loading = l }
            },
            w.observe(\.canGoBack, options: [.new]) { [weak self] wv, _ in
                let b = wv.canGoBack
                Task { @MainActor in self?.canGoBack = b }
            },
            w.observe(\.canGoForward, options: [.new]) { [weak self] wv, _ in
                let f = wv.canGoForward
                Task { @MainActor in self?.canGoForward = f }
            },
        ]
        return w
    }

    private func mediaEvent(_ body: String) {
        switch body {
        case "playing":
            webPlaying = true
            webPlayingTitle = Broadcastify.cleanTitle(pageTitle)
            if streamPlaying { stopStream() }
            if speaking && settings.pauseDuringSpeech { speechActivity(true) }
        case "paused":
            if !suspendedForSpeech { refreshPlaybackState() }
        default: break
        }
        reportPlaying()
    }

    private func startStateTimer() {
        guard stateTimer == nil else { return }
        stateTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refreshPlaybackState() }
        }
    }

    private func stopStateTimer() {
        stateTimer?.invalidate()
        stateTimer = nil
    }

    /// Asks WebKit whether anything is playing (catches players that don't send media events).
    func refreshPlaybackState() {
        guard let w = webViewStorage else { return }
        w.requestMediaPlaybackState { [weak self] state in
            Task { @MainActor in
                guard let self else { return }
                let playing = state == .playing || state == .suspended
                if playing && !self.webPlaying { self.webPlayingTitle = Broadcastify.cleanTitle(self.pageTitle) }
                self.webPlaying = playing
                self.reportPlaying()
                if !playing && !self.browserPresented && !self.streamPlaying { self.stopStateTimer() }
            }
        }
    }

    /// After a page loads: learn county IDs from state pages, and finish "open this county".
    private func pageFinished() {
        guard let w = webViewStorage, let url = w.url else { return }
        pageFeeds = []
        if Broadcastify.isBroadcastify(url) {
            w.evaluateJavaScript(Broadcastify.feedHarvestScript) { [weak self] result, _ in
                let json = result as? String
                Task { @MainActor in
                    guard let self else { return }
                    var links = Broadcastify.feedLinks(fromJSON: json ?? "[]")
                    // On a feed's own page, offer that feed first.
                    if let id = Broadcastify.feedID(from: url), !links.contains(where: { $0.id == id }) {
                        links.insert(Broadcastify.FeedLink(id: id, name: Broadcastify.cleanTitle(self.pageTitle)), at: 0)
                    }
                    self.pageFeeds = links
                }
            }
        }
        if let st = Broadcastify.stateFIPS(from: url) {
            w.evaluateJavaScript(Broadcastify.harvestScript) { [weak self] result, _ in
                let json = result as? String
                Task { @MainActor in self?.harvested(json ?? "[]", stateFIPS: st) }
            }
        } else if pendingCounty != nil, Broadcastify.countyID(from: url) != nil || !Broadcastify.isBroadcastify(url) {
            pendingCounty = nil
            notice = nil
        }
    }

    private func harvested(_ json: String, stateFIPS: String) {
        let entries = Broadcastify.entries(fromJSON: json)
        if !entries.isEmpty {
            directory.record(stateFIPS: stateFIPS, entries: entries)
            saveDirectory()
        }
        guard let c = pendingCounty, c.stateFIPS == stateFIPS else { return }
        switch directory.lookup(c) {
        case .county(let e):
            pendingCounty = nil
            notice = nil
            load(Broadcastify.countyURL(ctid: e.ctid, genre: pendingGenre))
        case .noFeeds:
            pendingCounty = nil
            let near = directory.countiesWithFeeds(near: c).map(\.shortName)
            notice = "Broadcastify has no feeds for \(c.displayName). Showing statewide feeds"
                + (near.isEmpty ? "." : ". Nearby counties with feeds: \(near.joined(separator: ", ")).")
        case .unknown:
            notice = "Tap \(c.shortName) in the county list below."
        }
    }

    func forgetCountyPages() {
        directory = ScannerDirectory()
        saveDirectory()
    }

    // MARK: Saving what was learned

    private static var directoryURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("scanner-directory.json")
    }

    private static func loadDirectory() -> ScannerDirectory {
        guard let data = try? Data(contentsOf: directoryURL) else { return ScannerDirectory() }
        return (try? JSONDecoder().decode(ScannerDirectory.self, from: data)) ?? ScannerDirectory()
    }

    private func saveDirectory() {
        let url = Self.directoryURL
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(directory) { try? data.write(to: url, options: .atomic) }
    }
}

extension ScannerService: WKNavigationDelegate {
    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in self.pageFinished() }
    }

    nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        let text = error.localizedDescription
        Task { @MainActor in self.notice = "Couldn't load the page: \(text)" }
    }

    nonisolated func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let ns = error as NSError
        guard ns.code != NSURLErrorCancelled else { return }
        let text = error.localizedDescription
        Task { @MainActor in self.notice = "Couldn't load the page: \(text)" }
    }
}

/// Forwards web page messages without the web view keeping the service alive forever.
private final class ScriptMessageProxy: NSObject, WKScriptMessageHandler {
    let handler: (String) -> Void

    init(_ handler: @escaping (String) -> Void) {
        self.handler = handler
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        handler(message.body as? String ?? "")
    }
}

/// The persistent web view, shown in the browser sheet.
struct ScannerWebView: UIViewRepresentable {
    let service: ScannerService

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .systemBackground
        attach(to: container)
        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        if service.webView.superview !== uiView { attach(to: uiView) }
    }

    private func attach(to container: UIView) {
        let w = service.webView
        w.removeFromSuperview()
        ScannerParking.unpark(w)
        w.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(w)
        NSLayoutConstraint.activate([
            w.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            w.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            w.topAnchor.constraint(equalTo: container.topAnchor),
            w.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: ()) {
        // Keep the web view (and its audio) alive in the window while the sheet is closed.
        ScannerParking.park(uiView.subviews.compactMap { $0 as? WKWebView }.first)
    }
}

/// Keeps the web view in the window (tiny and invisible) so WebKit keeps playing audio after the sheet closes.
@MainActor
enum ScannerParking {
    static func park(_ webView: WKWebView?) {
        guard let w = webView else { return }
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow } ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.windows.first
        guard let win = window else { return }
        w.removeFromSuperview()
        w.translatesAutoresizingMaskIntoConstraints = true
        w.frame = CGRect(x: 0, y: 0, width: 2, height: 2)
        w.alpha = 0.01
        w.isUserInteractionEnabled = false
        win.insertSubview(w, at: 0)
    }

    static func unpark(_ webView: WKWebView) {
        webView.alpha = 1
        webView.isUserInteractionEnabled = true
    }
}
