// WebWallpaper — live website as macOS desktop background
// When Wi-Fi is up: renders a website behind the desktop icons.
// When offline:     the system wallpaper (set on first launch) shows through.

import Cocoa
import WebKit
import Network

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Configuration  ← the only section you need to edit
// ─────────────────────────────────────────────────────────────────────────────

enum Config {
    // The URL displayed as the live wallpaper.
    static let websiteURL =
        "https://earth.nullschool.net/#current/ocean/surface/currents/annot=fires/overlay=primary_waves/conic_equidistant=9.00,50.40,3011/loc=6.330,62.472"

    // First path that exists on disk is used as the static fallback wallpaper.
    static let fallbackWallpapers: [String] = [
        "/System/Library/Desktop Pictures/Sonoma.heic",
        "/System/Library/Desktop Pictures/Mac Blue.heic",
        "/System/Library/Desktop Pictures/Radial Sky Blue.heic",
        "/Library/Desktop Pictures/Sequoia.heic",
        "/Library/Desktop Pictures/Ventura.heic",
        "/System/Library/CoreServices/DefaultDesktop.heic",   // always present
    ]

    // true  → only activates when the Wi-Fi interface is up.
    // false → activates on any internet connection (Ethernet, USB tethering…).
    static let requireWiFi = true
}

// ─────────────────────────────────────────────────────────────────────────────

// Single-file entry point (no @main needed for swiftc compilation).
let app = NSApplication.shared
app.setActivationPolicy(.accessory)    // no Dock icon; allows menu bar item
let delegate = AppDelegate()
app.delegate = delegate
app.run()

// MARK: - AppDelegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    // Keyed by the persistent CGDirectDisplayID integer for each screen.
    private var windows: [Int: WallpaperWindow] = [:]
    private var monitor: NWPathMonitor?
    private var isShowingWeb = false

    private var statusItem: NSStatusItem?
    private var statusMenuItem: NSMenuItem?

    func applicationDidFinishLaunching(_: Notification) {
        applyStaticWallpaper()
        rebuildWindows()
        startNetworkMonitor()
        setupMenuBar()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensDidChange),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    // MARK: Menu bar

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem?.button?.image = NSImage(systemSymbolName: "globe", accessibilityDescription: "WebWallpaper")
        rebuildMenu(online: false)
    }

    private func rebuildMenu(online: Bool) {
        let menu = NSMenu()

        let header = NSMenuItem(title: "WebWallpaper", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        menu.addItem(.separator())

        let status = NSMenuItem(
            title: online ? "● Connected" : "○ Offline",
            action: nil,
            keyEquivalent: ""
        )
        status.isEnabled = false
        statusMenuItem = status
        menu.addItem(status)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Reload", action: #selector(reloadWallpaper), keyEquivalent: "r"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit WebWallpaper", action: #selector(quitApp), keyEquivalent: "q"))

        statusItem?.menu = menu
    }

    @objc private func reloadWallpaper() {
        windows.values.forEach { $0.reload() }
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    // MARK: Screen management

    private func displayID(for screen: NSScreen) -> Int {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? Int) ?? 0
    }

    private func rebuildWindows() {
        let live = Dictionary(uniqueKeysWithValues: NSScreen.screens.map { ($0, displayID(for: $0)) })

        // Remove windows whose screen no longer exists.
        windows.keys
            .filter { id in !live.values.contains(id) }
            .forEach { windows.removeValue(forKey: $0) }

        // Create windows for newly attached screens.
        for (screen, id) in live where windows[id] == nil {
            windows[id] = WallpaperWindow(screen: screen)
        }
    }

    @objc private func screensDidChange() {
        rebuildWindows()
        if isShowingWeb { windows.values.forEach { $0.show() } }
    }

    // MARK: Network monitor

    private func startNetworkMonitor() {
        let m = NWPathMonitor()
        monitor = m
        m.pathUpdateHandler = { [weak self] path in
            let online = Config.requireWiFi
                ? path.status == .satisfied && path.usesInterfaceType(.wifi)
                : path.status == .satisfied
            DispatchQueue.main.async { self?.apply(online: online) }
        }
        m.start(queue: DispatchQueue(label: "net.webwallpaper.monitor", qos: .utility))
    }

    private func apply(online: Bool) {
        guard online != isShowingWeb else { return }
        isShowingWeb = online
        windows.values.forEach { online ? $0.show() : $0.hide() }
        statusMenuItem?.title = online ? "● Connected" : "○ Offline"
    }

    // MARK: Static wallpaper

    private func applyStaticWallpaper() {
        guard
            let path = Config.fallbackWallpapers.first(where: {
                FileManager.default.fileExists(atPath: $0)
            })
        else { return }

        let url = URL(fileURLWithPath: path)
        for screen in NSScreen.screens {
            try? NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [:])
        }
    }
}

// MARK: - WallpaperWindow

final class WallpaperWindow: NSWindow, WKNavigationDelegate {
    private let webView: WKWebView
    private var pendingShow = false

    init(screen: NSScreen) {
        webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())

        super.init(
            contentRect: screen.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        // Sit between the raw wallpaper layer and the Finder desktop icons.
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))

        // Visible on every Space; never shows in Mission Control or Exposé.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        isOpaque = true
        hasShadow = false
        backgroundColor = .black
        ignoresMouseEvents = true   // clicks pass through to desktop icons

        webView.navigationDelegate = self
        webView.frame = contentView!.bounds
        webView.autoresizingMask = [.width, .height]
        contentView = webView
    }

    func show() {
        if webView.url != nil {
            orderFront(nil)
        } else {
            pendingShow = true
            loadSite()
        }
    }

    func hide() {
        pendingShow = false
        orderOut(nil)
    }

    func reload() {
        pendingShow = true
        loadSite()
    }

    private func loadSite() {
        guard let url = URL(string: Config.websiteURL) else { return }
        webView.load(URLRequest(url: url))
    }

    // Reveal the window only once the page is fully painted — no black flash.
    func webView(_: WKWebView, didFinish _: WKNavigation!) {
        guard pendingShow else { return }
        pendingShow = false
        orderFront(nil)
    }

    // On failure stay hidden; the static wallpaper shows through cleanly.
    func webView(_: WKWebView, didFail _: WKNavigation!, withError _: Error) {
        pendingShow = false
    }

    func webView(_: WKWebView, didFailProvisionalNavigation _: WKNavigation!, withError _: Error) {
        pendingShow = false
    }

    // Swallow close events — the window must never be dismissed.
    override func close() {}
}
