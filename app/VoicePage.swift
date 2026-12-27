import AppKit
import WebKit

// v80 (27.12.2026, VV5), Marko: "create mini web page menu for my V icon ... Now it's not more on/off button, it open web page, mini
// web page with settings when I can on/off and have all other settings."
// The panel under the V with the app's own page (web/index.html, served by Api). It goes on a click elsewhere, a second press on
// the V or Esc; "Keep this page open" (the old TOP) holds it. It takes the keyboard only when he clicks into it.
final class VoicePage: NSObject, WKNavigationDelegate {
    static let shared = VoicePage()
    private static let size = NSSize(width: 420, height: 680)
    private final class Panel: NSPanel { override var canBecomeKey: Bool { true } }
    private final class Web: WKWebView { override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true } }
    private var panel: Panel?, web: Web?, monitors: [Any] = []
    var isOpen: Bool { panel?.isVisible ?? false }

    func toggle() { isOpen ? close() : open() }

    /// `panel`: that one panel fills the page (targets, voice, subtitles, place, engine)
    func open(on panelName: String? = nil) {
        if panel == nil { make() }
        guard let p = panel, !p.isVisible else { return }
        place(p)
        web?.load(URLRequest(url: URL(string: "http://127.0.0.1:\(Api.shared.port)/" + (["targets", "voice", "subtitles", "place", "engine"].contains(panelName) ? "#" + panelName! : ""))!, cachePolicy: .reloadIgnoringLocalCacheData))
        p.orderFrontRegardless()
        let downs: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let g = NSEvent.addGlobalMonitorForEvents(matching: downs, handler: { [weak self] _ in self?.elsewhere() }) { monitors.append(g) }
        if let l = NSEvent.addLocalMonitorForEvents(matching: downs, handler: { [weak self] e in
            // the V stands in the bar of every display, each its own window: its press decides, not this
            let bar = e.window.map { String(describing: type(of: $0)).contains("StatusBar") } ?? false
            if let self, e.window !== self.panel, !bar { self.elsewhere() }
            return e
        }) { monitors.append(l) }
    }
    private func elsewhere() { if !PREFS.bool(forKey: "pagePinned") { close() } }

    func close() {
        monitors.forEach(NSEvent.removeMonitor); monitors = []
        panel?.orderOut(nil)
        web?.loadHTMLString("", baseURL: nil)          // a closed page asks nothing
        Api.shared.pageClosed()
    }

    private func make() {
        let p = Panel(contentRect: NSRect(origin: .zero, size: Self.size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.level = .popUpMenu; p.hidesOnDeactivate = false; p.isReleasedWhenClosed = false; p.becomesKeyOnlyIfNeeded = false
        p.backgroundColor = .clear; p.isOpaque = false; p.hasShadow = true
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        p.title = "Voice Engine"; p.setAccessibilityLabel("Voice Engine")
        let box = NSView(frame: NSRect(origin: .zero, size: Self.size))
        box.wantsLayer = true; box.layer?.cornerRadius = 12; box.layer?.masksToBounds = true
        box.layer?.backgroundColor = NSColor(srgbRed: 0x17 / 255, green: 0x14 / 255, blue: 0x11 / 255, alpha: 1).cgColor
        box.layer?.borderWidth = 1; box.layer?.borderColor = NSColor(srgbRed: 0x3b / 255, green: 0x32 / 255, blue: 0x29 / 255, alpha: 1).cgColor
        let w = Web(frame: box.bounds, configuration: WKWebViewConfiguration())
        w.autoresizingMask = [.width, .height]; w.navigationDelegate = self
        w.setValue(false, forKey: "drawsBackground")
        box.addSubview(w); p.contentView = box
        panel = p; web = w
    }

    /// only our own page lives in here
    func webView(_ v: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let u = a.request.url
        decisionHandler(u?.scheme == "about" || (u?.host == "127.0.0.1" && u?.port == Int(Api.shared.port)) ? .allow : .cancel)
    }
    func webViewWebContentProcessDidTerminate(_ v: WKWebView) { v.reload() }

    private static func id(_ s: NSScreen) -> CGDirectDisplayID {
        (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    // v78's: under the V he clicked: with two displays the V stands in both bars and the button's window is only one of them. Opened
    // without the mouse (the door, a test, the star): on the MacBook's own display, the V stands as far from its right edge.
    private func place(_ p: NSPanel) {
        guard let b = VoiceLetter.shared.button, let win = b.window else { p.center(); return }
        var at = win.convertToScreen(b.convert(b.bounds, to: nil))
        let m = NSEvent.mouseLocation
        func bar(_ s: NSScreen, _ midX: CGFloat) -> NSRect { NSRect(x: midX - at.width / 2, y: s.visibleFrame.maxY, width: at.width, height: at.height) }
        if let e = NSApp.currentEvent, [.leftMouseUp, .leftMouseDown].contains(e.type),
           let s = NSScreen.screens.first(where: { NSMouseInRect(m, $0.frame, false) }), m.y > s.frame.maxY - 40 {
            if !at.insetBy(dx: -2, dy: -4).contains(m) { at = bar(s, m.x) }
        } else if let home = win.screen, CGDisplayIsBuiltin(Self.id(home)) == 0, let s = NSScreen.screens.first(where: { CGDisplayIsBuiltin(Self.id($0)) != 0 }) {
            at = bar(s, s.frame.maxX - (home.frame.maxX - at.midX))
        }
        var f = NSRect(origin: .zero, size: Self.size)
        f.origin.x = at.minX
        if let s = NSScreen.screens.first(where: { $0.frame.insetBy(dx: 0, dy: -2).contains(NSPoint(x: at.midX, y: at.midY)) }) {
            f.size.height = min(Self.size.height, at.minY - s.visibleFrame.minY - 12)
            f.origin.x = min(max(at.minX, s.frame.minX + 6), s.frame.maxX - f.width - 6)
        }
        f.origin.y = at.minY - f.height - 4
        p.setFrame(f, display: true)
    }
}
