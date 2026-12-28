// THE SUBTITLE ITSELF (v8, 13.10.2026). Marko: "We are quitting the Lua, no more Lua, only Swift". Until v7 the
// subtitle was drawn by the star (MANTRA_STAR apps/voice.lua, VOICEBUBBLE); now this app draws it, exactly as voice.lua
// did, and runs as the subtitle engine for as long as it runs.
//
// What it is (Marko, 3.10.2026): on EVERY screen a band across the whole width, translucent grey, the sentence being
// spoken in big letters, centred and wrapped like a film's subtitle, never cut short. At its left end − and +, big
// (the letters smaller or larger, live, kept in ~/.config/subtitle.json); at its right end PREVIOUS NEXT REPLAY CLOSE.
// The word being said turns from the sentence's colour to the word's colour, timed by the server's word timings
// (GET /speaking: pos, words) on MA Reader's clock. When the voice ends the last sentence stays for `linger` seconds
// (0: at once). v75: a click anywhere on the band that is not on a button closes it at once
// and ends the reading and the queue (the app stays). `bandmain` false: no band
// on the main screen, letters only (13.10.2026).
//
// How it knows a reading started: voice.lua was told by voiced.py (`hs -c VOICEBUBBLE.show()`); this engine asks
// GET /speaking once a second while nothing shows, and five times a second while it does. It never starts the voice.
import AppKit

let VOICE_URL = ProcessInfo.processInfo.environment["VE_VOICE_URL"] ?? "http://127.0.0.1:8837"   // v76: a test may name its own
let FONT = "Helvetica Neue"
let KW: CGFloat = 0              // v43: no keys at the right any more; the group is one centred row under the text (alignment.md)
let ROWW: [CGFloat] = [484]   // v54: ONE row of nine controls (Marko, 15.11.2026: "Make all buttons in one line")
let ROWH: CGFloat = 52
// v63 (Marko, 17.11.2026): the number of readings waiting, "(N)", at the end of the row of keys, in the main window and on the band.
// ONE source: GET /speaking `queue`, written by whichever poll hears it (Switch.look, SubtitleEngine.heard); both places draw queueText().
var QUEUE_N = 0
func queueText() -> String { "(\(QUEUE_N))" }
let LW: CGFloat = 24             // v29: no keys on the left any more (− + gone, Marko: "font size is good")
let LEAD = 0.05                  // MA Reader's WORD_LEAD: a word lit a breath early reads as on time
let HIDE_NOTE = "community.auroville.subtitle.hide"     // the answer box says: the subtitle closes

func nscolour(_ hex: String, _ alpha: CGFloat = 1) -> NSColor? {
    let h = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
    guard !h.isEmpty, let v = UInt32(h, radix: 16) else { return nil }
    return NSColor(calibratedRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: alpha)
}

struct SubWord: Decodable { var s: Int?; var e: Int?; var t: Double?; var d: Double? }
struct Speaking: Decodable {
    var on: Bool; var speed: Double?; var queue: Int?; var paused: Bool?; var phase: String?; var i: Int?; var n: Int?; var sentence: String?; var pos: Double?; var words: [SubWord]?
    var from: String?        // v50: who is talking (a Claude Code session name), written at the top of the blob
    var held: String?        // v21: why the engine holds this reading ('' when it does not)
    var state: String?       // v68: the engine's one state: idle | speaking | interrupted | error (MANTRA_VOICE EngineState)
    var state_why: String?   // v68: why it is in that state
    var error: String?       // v68: the reading's last error, shown as one short line in the band
    var reading: Int?        // v84: which reading this is (the server's number), so a restarted one is told from the next
}

/// v68 (Marko, 14.12.2026: "They are stuck on the screen ... make the application enterprise grade"): the band's ONE state,
/// owned by SubtitleEngine alone (nothing else opens or closes a panel). Every transition is logged to subtitle.log.
enum BandState: String { case hidden, live, lingering, notice, test }

// v30 (Marko, 4.11.2026: "When I press Stop ... the sub icon is left on the title bar. Everything should exit"; his v29
// words: "Stop stops the talking completely. It exits the engine"). The subtitle's STOP ends the reading, waits for the
// voice server's answer (1.5 s at most, post() alone was fire-and-forget), takes ▶ ■ SUB out of the menu bar and quits.
// v75: the end of the reading and of the queue (POST /speak/stop, clear): STOP's request and the band click's
func stopReading(_ done: @escaping () -> Void = {}) {
    var r = URLRequest(url: URL(string: VOICE_URL + "/speak/stop")!, timeoutInterval: 1.5)
    r.httpMethod = "POST"; r.httpBody = Data("{\"clear\": true}".utf8); r.setValue("application/json", forHTTPHeaderField: "Content-Type")
    URLSession.shared.dataTask(with: r) { _, _, _ in done() }.resume()
}

func stopAndExit() {
    var done = false
    let finish = { DispatchQueue.main.async {
        if done { return }; done = true
        MenuControls.shared.removeAll()
        NSApp.terminate(nil)
    } }
    stopReading { finish() }              // v43: STOP ends the reading and the queue
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { finish() }
}

func subLog(_ m: String) {
    let f = NSString(string: "~/.voice_engine/subtitle.log").expandingTildeInPath
    let line = ISO8601DateFormatter().string(from: Date()) + " " + m + "\n"
    if let h = FileHandle(forWritingAtPath: f) { h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close() }
    else { try? FileManager.default.createDirectory(atPath: (f as NSString).deletingLastPathComponent, withIntermediateDirectories: true); try? line.write(toFile: f, atomically: true, encoding: .utf8) }
}

func post(_ path: String) {
    var r = URLRequest(url: URL(string: VOICE_URL + path)!)
    r.httpMethod = "POST"; r.httpBody = Data("{}".utf8); r.setValue("application/json", forHTTPHeaderField: "Content-Type")
    URLSession.shared.dataTask(with: r).resume()
}

// MARK: one screen's subtitle: a borderless panel across the screen, above full-screen apps, never taking the focus

final class KeyLabel: NSView {
    let text: String; let size: CGFloat; let action: () -> Void
    var row = 0
    var slot: CGFloat = 0        // v42: x inside the keys' group
    var display: String?         // v42: the speed's text (1.0x), the name stays SPEED
    var symbol: String?          // v29: an SF Symbol (Apple's symbol font) instead of the word; the word stays its name
    init(_ text: String, _ size: CGFloat, _ frame: NSRect, symbol: String? = nil, _ action: @escaping () -> Void) {
        self.text = text; self.size = size; self.action = action; self.symbol = symbol; super.init(frame: frame)
        toolTip = text.capitalized
        setAccessibilityElement(true); setAccessibilityRole(.button); setAccessibilityLabel(text.capitalized)
        setAccessibilityIdentifier("subtitle-" + text.lowercased())
    }
    /// v38: PAUSE turns into CONTINUE (and back): word, symbol, tooltip and AX label follow
    func rename(_ t: String, _ sym: String) {
        symbol = sym; toolTip = t.capitalized; setAccessibilityLabel(t.capitalized); needsDisplay = true
    }
    override func accessibilityPerformPress() -> Bool { action(); return true }
    required init?(coder: NSCoder) { fatalError() }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    // v73: the (N) count is a number, not a button: a click on it is a click on the band
    override func hitTest(_ p: NSPoint) -> NSView? { text == "COUNT" ? nil : super.hitTest(p) }
    // v44: a drag that starts on a key moves the band (vertically only) and never presses the key
    private var downP = NSPoint.zero, dragged = false
    override func mouseDown(with e: NSEvent) {
        downP = NSEvent.mouseLocation; dragged = false
        (superview as? BandView)?.pressBegan(with: e)
    }
    override func mouseDragged(with e: NSEvent) {
        let m = NSEvent.mouseLocation; if abs(m.y - downP.y) > 3 || abs(m.x - downP.x) > 3 { dragged = true }
        (superview as? BandView)?.mouseDragged(with: e)
    }
    override func mouseUp(with e: NSEvent) {
        if dragged { dragged = false; (superview as? BandView)?.mouseUp(with: e); return }
        action()
    }
    // v51 (Marko, 14.11.2026: "professional look ... with the style of my black icons"): the keys are black round icons as in
    // Voice to Text (Mantra): a dark disc with a hairline, a white SF Symbol; PAUSE is the blue disc (the SEND of Voice to
    // Text); SPEED is a small dark display with mono digits. No shadows, no orange.
    static let blue = NSColor(calibratedRed: 0x3D / 255, green: 0x7B / 255, blue: 0xF7 / 255, alpha: 1)
    override func draw(_ r: NSRect) {
        let white = NSColor(white: 0.95, alpha: 1)
        if let name = symbol, let base = NSImage(systemSymbolName: name, accessibilityDescription: text) {
            let d: CGFloat = 40
            let c = NSRect(x: (bounds.width - d) / 2, y: (bounds.height - d) / 2, width: d, height: d)
            let primary = text == "PAUSE"
            (primary ? KeyLabel.blue : NSColor(calibratedRed: 0x3A / 255, green: 0x3A / 255, blue: 0x3C / 255, alpha: 1)).setFill(); NSBezierPath(ovalIn: c).fill()
            if !primary { NSColor(white: 1, alpha: 0.12).setStroke(); let o = NSBezierPath(ovalIn: c.insetBy(dx: 0.5, dy: 0.5)); o.lineWidth = 1; o.stroke() }
            let cfg = NSImage.SymbolConfiguration(pointSize: 15, weight: .bold).applying(.init(paletteColors: [white]))
            let img = base.withSymbolConfiguration(cfg) ?? base
            let sz = img.size
            img.draw(in: NSRect(x: c.midX - sz.width / 2, y: c.midY - sz.height / 2, width: sz.width, height: sz.height))
            return
        }
        if text == "COUNT" {      // plain text, no pill: it is a number, not a key
            let p = NSMutableParagraphStyle(); p.alignment = .center
            let font = NSFont.monospacedSystemFont(ofSize: 15, weight: .bold)
            (display ?? text).draw(in: NSRect(x: 0, y: bounds.midY - font.boundingRectForFont.height / 2, width: bounds.width, height: font.boundingRectForFont.height), withAttributes: [.font: font, .foregroundColor: white, .paragraphStyle: p])
            return
        }
        let pill = NSRect(x: (bounds.width - 60) / 2, y: (bounds.height - 30) / 2, width: 60, height: 30)
        NSColor(white: 0.17, alpha: 1).setFill(); NSBezierPath(roundedRect: pill, xRadius: 15, yRadius: 15).fill()
        NSColor(white: 1, alpha: 0.12).setStroke(); let o = NSBezierPath(roundedRect: pill.insetBy(dx: 0.5, dy: 0.5), xRadius: 15, yRadius: 15); o.lineWidth = 1; o.stroke()
        let p = NSMutableParagraphStyle(); p.alignment = .center
        let font = NSFont.monospacedSystemFont(ofSize: 13, weight: .bold)
        let str = (display ?? text) as NSString
        let h = font.boundingRectForFont.height
        str.draw(in: NSRect(x: pill.minX, y: pill.midY - h / 2, width: pill.width, height: h), withAttributes: [.font: font, .foregroundColor: white, .paragraphStyle: p])
    }
}

final class BandView: NSView {
    var fill = NSColor.clear
    var text = NSAttributedString()
    var textRect = NSRect.zero
    // v50: who is talking, in parentheses at the band's top: written, never spoken, wrapped, smaller and dimmer than the subtitle
    var source = "" { didSet { if source != oldValue { needsDisplay = true } } }
    var srcRect = NSRect.zero
    var onClick: () -> Void = {}
    // v18 (Marko, 31.10.2026: "I clicked on the subtitle itself and it disappeared ... add a feature that I can click on the
    // subtitle and pull it vertically only on the screen, wherever I want to, with my mouse while it's reading"): a drag
    // moves the band up or down only (every screen follows, the place is kept in subtitle.json `ypos`); (until v72 a
    // click never hid it and a double-click opened the answer box; v73 below is his newer word).
    // v57 (Marko, 15.11.2026: "I can move the blob ... only up and down. Please free it completely ... then I can move it where I want
    // and then you remember the last position"): a drag anywhere on the card moves the window in every direction, onto any screen.
    var onDrag: (NSPoint) -> Void = { _ in }            // the window's new origin, in screen points
    var onDragEnd: () -> Void = {}
    private var grab: NSPoint?, startOrigin = NSPoint.zero, moved = false
    override var isFlipped: Bool { true }                // top-left, as voice.lua laid it out
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    // v59: the card's own resize zones (a borderless panel gets no system handles): 8 pt along each edge, 14 pt squares at the corners
    static let EDGE: CGFloat = 8, CORNER: CGFloat = 14
    enum Zone { case none, l, r, t, b, tl, tr, bl, br }
    func zone(at p: NSPoint) -> Zone {            // p in view coordinates (flipped: y down)
        let w = bounds.width, h = bounds.height, e = BandView.EDGE, c = BandView.CORNER
        let nl = p.x < c, nr = p.x > w - c, nt = p.y < c, nb = p.y > h - c
        if nl && nt { return .tl }; if nr && nt { return .tr }; if nl && nb { return .bl }; if nr && nb { return .br }
        if p.x < e { return .l }; if p.x > w - e { return .r }; if p.y < e { return .t }; if p.y > h - e { return .b }
        return .none
    }
    override func resetCursorRects() {
        let w = bounds.width, h = bounds.height, e = BandView.EDGE, c = BandView.CORNER
        addCursorRect(bounds, cursor: .openHand)
        addCursorRect(NSRect(x: 0, y: c, width: e, height: h - 2 * c), cursor: .resizeLeftRight)
        addCursorRect(NSRect(x: w - e, y: c, width: e, height: h - 2 * c), cursor: .resizeLeftRight)
        addCursorRect(NSRect(x: c, y: 0, width: w - 2 * c, height: e), cursor: .resizeUpDown)
        addCursorRect(NSRect(x: c, y: h - e, width: w - 2 * c, height: e), cursor: .resizeUpDown)
        for r in [NSRect(x: 0, y: 0, width: c, height: c), NSRect(x: w - c, y: h - c, width: c, height: c),
                  NSRect(x: w - c, y: 0, width: c, height: c), NSRect(x: 0, y: h - c, width: c, height: c)] { addCursorRect(r, cursor: .crosshair) }
    }
    override func layout() { super.layout(); window?.invalidateCursorRects(for: self) }
    private var rz = Zone.none, rzStart = NSRect.zero, rzMouse = NSPoint.zero
    /// the frame of the card for a drag of dx, dy (screen points, y up) from the zone: the edge under the pointer follows it
    static func resized(_ f: NSRect, _ z: Zone, _ dx: CGFloat, _ dy: CGFloat, _ mn: NSSize, _ mx: NSSize) -> NSRect {
        var x0 = f.minX, x1 = f.maxX, y0 = f.minY, y1 = f.maxY
        switch z { case .l, .tl, .bl: x0 = min(f.maxX - mn.width, max(f.maxX - mx.width, f.minX + dx)); default: break }
        switch z { case .r, .tr, .br: x1 = max(f.minX + mn.width, min(f.minX + mx.width, f.maxX + dx)); default: break }
        switch z { case .t, .tl, .tr: y1 = max(f.minY + mn.height, min(f.minY + mx.height, f.maxY + dy)); default: break }
        switch z { case .b, .bl, .br: y0 = min(f.maxY - mn.height, max(f.maxY - mx.height, f.minY + dy)); default: break }
        return NSRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }
    // v73 (Marko, 22.12.2026: "If I click anywhere outside the buttons, it should be closed immediately"): a click on the band
    // that is not on a button closes it; v75 (26.12.2026: "I want that it vanish and it stop talking"): and ends the reading. The whole-width band has a fixed place, so it goes as the mouse goes down; the card
    // can be dragged and resized, so it goes when the mouse comes up without having moved. A press on a key never gets here.
    var closeOnDown = false
    override func mouseDown(with e: NSEvent) {
        if closeOnDown { onClick(); return }
        pressBegan(with: e)
    }
    /// the start of a drag or a resize, from the band itself or from a key
    func pressBegan(with e: NSEvent) {
        onDragEnd()          // v45: a drag whose release was lost is saved now
        rz = zone(at: convert(e.locationInWindow, from: nil))
        if rz != .none, let w = window { rzStart = w.frame; rzMouse = NSEvent.mouseLocation; grab = nil; return }
        grab = NSEvent.mouseLocation; startOrigin = window?.frame.origin ?? .zero; moved = false
    }
    override func mouseDragged(with e: NSEvent) {
        if rz != .none, let w = window {          // v59: the edge follows the pointer, from where the button went down
            let m = NSEvent.mouseLocation
            w.setFrame(BandView.resized(rzStart, rz, m.x - rzMouse.x, m.y - rzMouse.y, w.minSize, w.maxSize), display: true)
            return
        }
        guard let g = grab else { return }
        let m = NSEvent.mouseLocation, dx = m.x - g.x, dy = m.y - g.y
        if abs(dx) > 3 || abs(dy) > 3 { moved = true }
        if moved { onDrag(NSPoint(x: startOrigin.x + dx, y: startOrigin.y + dy)) }
    }
    override func mouseUp(with e: NSEvent) {
        if rz != .none {
            let still = window?.frame == rzStart
            rz = .none
            if still { onClick() } else { onDragEnd() }
            return
        }
        guard grab != nil else { return }      // the release of a press that did not begin here
        let wasDrag = moved; grab = nil; moved = false
        if wasDrag { onDragEnd() } else { onClick() }
    }
    // v51: the window of Voice to Text (Mantra): a dark rounded card, a hairline, a small status display at the top that says
    // where the speech comes from, a hairline above the black icons. The sentence is drawn without a shadow.
    var live = false { didSet { if live != oldValue { needsDisplay = true } } }
    var ctrlTop: CGFloat = 0
    override func draw(_ r: NSRect) {
        let card = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 20, yRadius: 20)
        NSColor(calibratedRed: 0x1E / 255, green: 0x1E / 255, blue: 0x20 / 255, alpha: 0.8).setFill(); card.fill()   // v55: 80 % opaque, 20 % see-through; text and icons opaque   // v53: TTT's MaSubtitleBackground 0xFF1E1E20, radius 20
        NSColor(white: 1, alpha: 0.10).setStroke(); card.lineWidth = 1; card.stroke()
        if text.length > 0 {                                 // v59: the sentence lives in its own rectangle, clipped to it, centred in it
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(rect: textRect).addClip()
            let bh = ceil(text.boundingRect(with: NSSize(width: textRect.width, height: 10000), options: [.usesLineFragmentOrigin, .usesFontLeading]).height)
            text.draw(with: NSRect(x: textRect.minX, y: textRect.minY + max(0, (textRect.height - bh) / 2), width: textRect.width, height: min(bh, textRect.height)), options: [.usesLineFragmentOrigin, .usesFontLeading])
            NSGraphicsContext.restoreGraphicsState()
        }
        NSColor(white: 1, alpha: 0.08).setFill()
        NSRect(x: 28, y: ctrlTop - 2, width: bounds.width - 56, height: 1).fill()
        if source.isEmpty { return }
        let fs = srcFont(size: srcRect.height), p = NSMutableParagraphStyle(); p.alignment = .center
        let f = NSFont.monospacedSystemFont(ofSize: fs, weight: .semibold)
        let at: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: NSColor(white: 1, alpha: 0.78), .paragraphStyle: p]
        let s = "(" + source + ")" as NSString
        let tw = max(40, srcRect.width - 56)
        let bb = s.boundingRect(with: NSSize(width: tw, height: 1000), options: [.usesLineFragmentOrigin], attributes: at)
        let w = min(srcRect.width, ceil(bb.width) + 40), h = ceil(bb.height) + 10
        let pill = NSRect(x: srcRect.midX - w / 2, y: srcRect.minY, width: w, height: h)
        NSColor(white: 0, alpha: 0.55).setFill(); NSBezierPath(roundedRect: pill, xRadius: min(14, h / 2), yRadius: min(14, h / 2)).fill()
        NSColor(white: 1, alpha: 0.10).setStroke(); let o = NSBezierPath(roundedRect: pill.insetBy(dx: 0.5, dy: 0.5), xRadius: min(14, h / 2), yRadius: min(14, h / 2)); o.lineWidth = 1; o.stroke()
        (live ? NSColor(srgbRed: 0xE9 / 255, green: 0x85 / 255, blue: 0x3B / 255, alpha: 1) : NSColor(white: 0.45, alpha: 1)).setFill()
        NSBezierPath(ovalIn: NSRect(x: pill.minX + 12, y: pill.midY - 3, width: 6, height: 6)).fill()
        s.draw(with: NSRect(x: pill.minX + 24, y: pill.minY + 5, width: pill.width - 36, height: bb.height), options: [.usesLineFragmentOrigin], attributes: at)
    }
    func srcFont(size h: CGFloat) -> CGFloat { max(11, (h - 6) / 2 / 1.25) }
}

/// v58: the size of the subtitle card (UserDefaults subW, subH)
enum SubSize {
    static func load() -> NSSize? {
        let d = UserDefaults.standard
        guard d.object(forKey: "subW") != nil, d.object(forKey: "subH") != nil else { return nil }
        return NSSize(width: d.double(forKey: "subW"), height: d.double(forKey: "subH"))
    }
    static func save(_ s: NSSize) { let d = UserDefaults.standard; d.set(Double(s.width), forKey: "subW"); d.set(Double(s.height), forKey: "subH") }
}

/// v57: the last place of the subtitle window: its centre and the display it was on (UserDefaults of this app)
enum SubPos {
    static func load() -> NSPoint? {
        let d = PREFS
        guard d.object(forKey: "subCX") != nil, d.object(forKey: "subCY") != nil else { return nil }
        return NSPoint(x: d.double(forKey: "subCX"), y: d.double(forKey: "subCY"))
    }
    static func displayID(_ s: NSScreen) -> UInt32 { (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0 }
    static func save(_ c: NSPoint, _ s: NSScreen) {
        let d = PREFS
        d.set(Double(c.x), forKey: "subCX"); d.set(Double(c.y), forKey: "subCY"); d.set(Int(displayID(s)), forKey: "subDisplay")
    }
    /// the saved screen if it is still there, else the MacBook's own screen, else the first
    static func homeScreen() -> NSScreen? {
        if SubtitleSettings.load().benq {      // v67: the BenQ = the display that is not the built-in one; unplugged: the built-in screen
            return NSScreen.screens.first(where: { CGDisplayIsBuiltin(displayID($0)) == 0 }) ?? NSScreen.screens.first(where: { CGDisplayIsBuiltin(displayID($0)) != 0 }) ?? NSScreen.screens.first
        }
        let id = UInt32(PREFS.integer(forKey: "subDisplay"))
        if id != 0, let s = NSScreen.screens.first(where: { displayID($0) == id }) { return s }
        return NSScreen.screens.first(where: { CGDisplayIsBuiltin(displayID($0)) != 0 }) ?? NSScreen.screens.first
    }
}

final class ScreenSub {
    var screen: NSScreen
    let panel: NSPanel
    let band = BandView()
    var size: CGFloat = 40
    init(_ screen: NSScreen, _ engine: SubtitleEngine) {
        self.screen = screen
        panel = NSPanel(contentRect: screen.visibleFrame, styleMask: [.borderless, .resizable, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.overlayWindow)))
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false   // v54: a 20 % card casts no shadow
        panel.hidesOnDeactivate = false; panel.becomesKeyOnlyIfNeeded = true
        panel.contentView = band
        panel.ignoresMouseEvents = false          // v73: the whole band takes the click, its see-through places too
        // v58: a resize by the edges or corners (or from outside, by AX) re-lays the card: the font follows, the keys stay put
        NotificationCenter.default.addObserver(forName: NSWindow.didResizeNotification, object: panel, queue: .main) { [weak self, weak engine] _ in
            guard let self = self, !self.laying else { return }
            self.applyGeometry()
            engine?.placeKeys(self); engine?.paint(engine?.lit ?? -1)
            let f = self.panel.frame
            subLog("geometry w=\(Int(f.width)) h=\(Int(f.height)) font=\(Int(self.size)) text=\(self.band.textRect) ctrlTop=\(self.band.ctrlTop) srcBottom=\(self.band.srcRect.maxY)")
            SubSize.save(f.size); SubPos.save(NSPoint(x: f.midX, y: f.midY), self.screen)
        }
        band.onClick = { [weak engine] in engine?.hideByClick("a click on the band"); stopReading() }   // v75: it vanishes AND the voice stops
        band.onDrag = { [weak engine, weak self] o in if let s = self { engine?.dragTo(o, on: s) } }
        band.onDragEnd = { [weak engine] in engine?.dragDone() }
        // v29 (Marko, 4.11.2026: "Hide hides the subtitle, so I don't need to reach for the menu bar. Stop stops the talking
        // completely ... These two controls I need on the right side. All other controls can just disappear ... They can
        // also be symbolic"): two SF Symbols on the right. HIDE (captions crossed out): the subtitle goes, the voice reads
        // on (the menu bar's SUB brings subtitles back). STOP (a square): the reading ends completely.
        // v38 (Marko, 8.11.2026: "There is a stop, there is a hide, but there is no pause to continue later"): PAUSE first
        // (POST /speak/pause holds the voice at the word being said; the same button then reads CONTINUE).
        // v42 (Marko, 13.11.2026: "more action buttons ... arrows to speed up or slow down reading ... simple skip buttons,
        // like in any player ... the last sentence, then the next thing in queue is playing"): one group in player order,
        // mouse only: previous sentence, PAUSE, next sentence (on the last one: the next reading in the queue), skip to the
        // next reading, speed - / speed / speed +, then HIDE and STOP.
        // v43 (Marko, 13.11.2026: "center them and make controls in multiple lines, in three lines"): three centred rows under
        // the text: playback / speed / HIDE STOP. (name, symbol, row, x in the row, width, action)
        let right: [(String, String?, Int, CGFloat, CGFloat, () -> Void)] = [
            ("PREVIOUS", "backward.end.fill", 0, 0, 48, { post("/speak/previous") }),
            ("PAUSE", "pause.fill", 0, 48, 48, { [weak engine] in engine?.togglePause() }),
            ("NEXT", "forward.end.fill", 0, 96, 48, { post("/speak/next") }),
            ("SKIP", "forward.fill", 0, 144, 48, { post("/speak/skip") }),
            ("SLOWER", "minus.circle", 0, 192, 48, { [weak engine] in engine?.nudgeSpeed(-0.1) }),
            ("SPEED", nil, 0, 240, 60, {}),
            ("FASTER", "plus.circle", 0, 300, 48, { [weak engine] in engine?.nudgeSpeed(0.1) }),
            ("HIDE", "captions.bubble.fill", 0, 348, 48, { [weak engine] in engine?.hideByClick() }),   // v43: HIDE only hides; /speak/close ended the reading (found by the click test)
            ("STOP", "stop.fill", 0, 396, 48, { [weak engine] in engine?.hide(); stopAndExit() }),
            ("COUNT", nil, 0, 444, 40, {})]      // v63: a count, not a button
        for (t, sym, row, x, w, f) in right {
            let k = KeyLabel(t, sym == nil ? 24 : 26, NSRect(x: x, y: 0, width: w, height: 48), symbol: sym, f)
            k.slot = x; k.row = row
            if t == "SPEED" { k.display = "1.0x" }
            if t == "COUNT" { k.display = queueText() }
            band.addSubview(k)
        }
    }
    var keyViews: [KeyLabel] { band.subviews.compactMap { $0 as? KeyLabel } }

    // v58 (Marko, 16.11.2026: "resize the window itself ... only thing which is changing size is the text size of the subtitles"):
    // the card is a resizable window; its size is kept (subW, subH). Only the sentence's font follows the card; the strip at the top,
    // the row of controls, the paddings and the highlight style keep their size.
    static let SH: CGFloat = 59                       // the strip at the top for who is talking (fixed)
    static let KH: CGFloat = ROWH + 8                 // the row of keys under the text (fixed)
    static let minW: CGFloat = ROWW[0] + 56, minH: CGFloat = 59 + ROWH + 8 + 64
    var laying = false
    /// v59: the sentence's own rectangle: between the top strip and the control row, 24 pt at the sides, 8 pt above and below
    static func textArea(_ w: CGFloat, _ h: CGFloat) -> NSRect {
        NSRect(x: 24, y: SH + 8, width: max(60, w - 48), height: max(20, h - SH - KH - 16))
    }
    /// the largest font size at which the whole chunk fits the rectangle, words whole (binary search on the measured height)
    static func fit(_ str: String, _ r: NSRect, bold: Bool) -> CGFloat {
        func font(_ z: CGFloat) -> NSFont { NSFont(name: bold ? FONT + " Bold" : FONT, size: z) ?? .systemFont(ofSize: z) }
        let p = NSMutableParagraphStyle(); p.alignment = .center; p.lineBreakMode = .byWordWrapping
        let words = str.split(separator: " ").map(String.init)
        func fits(_ z: CGFloat) -> Bool {
            let at: [NSAttributedString.Key: Any] = [.font: font(z), .paragraphStyle: p]
            for w in words where (w as NSString).size(withAttributes: at).width > r.width { return false }      // a word is never broken
            let bh = (str as NSString).boundingRect(with: NSSize(width: r.width, height: 100000), options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: at).height
            return ceil(bh) <= r.height
        }
        var lo: CGFloat = 8, hi: CGFloat = 400
        if !fits(lo) { return lo }
        while hi - lo > 0.5 { let m = (lo + hi) / 2; if fits(m) { lo = m } else { hi = m } }
        return floor(lo)
    }
    /// the font follows the card: the text area's height holds two lines, its width about seven letters per size unit
    func applyGeometry() {
        let w = panel.frame.width, h = panel.frame.height
        let room = max(120, w - 48)
        let areaH = h - ScreenSub.SH - ScreenSub.KH
        size = max(12, floor(min(areaH / 2.94, room / 7)))
        band.ctrlTop = h - ScreenSub.KH
        band.srcRect = NSRect(x: 24, y: 12, width: room, height: ScreenSub.SH - 12)
        band.textRect = ScreenSub.textArea(w, h)
        for k in keyViews { k.frame.origin.y = h - ScreenSub.KH + CGFloat(k.row) * ROWH + 4 }
        band.needsDisplay = true
    }
    func layout(_ c: SubtitleSettings, _ text: String) {
        let vf = screen.visibleFrame
        var w: CGFloat, h: CGFloat
        if let sz = SubSize.load() { w = sz.width; h = sz.height }
        else {                                            // the first time: the size the card always had
            let s0 = max(14, floor(vf.height * CGFloat(c.size) / 100))
            w = max(max(260, floor(vf.width * CGFloat(c.column) / 100)) + 48, ScreenSub.minW)
            h = ceil(2 * s0 * 1.22 + s0 * 0.5 + ScreenSub.KH) + ScreenSub.SH
        }
        if c.benq { w = vf.width }                                      // v67: the whole width of the screen
        w = min(max(w, ScreenSub.minW), max(ScreenSub.minW, vf.width)); h = min(max(h, ScreenSub.minH), max(ScreenSub.minH, vf.height))
        var y = vf.minY + floor((vf.height - h) / 2)                  // Cocoa's y grows upward
        if c.position == "bottom" { y = vf.minY } else if c.position == "top" { y = vf.maxY - h }
        var x = vf.minX + floor((vf.width - w) / 2)
        if c.benq { x = vf.minX; y = vf.minY }                         // v67: whole width, at the bottom
        else if let cen = SubPos.load() {                                   // v57: the place he dragged it to
            let r = ScreenSub.clampRect(NSRect(x: cen.x - w / 2, y: cen.y - h / 2, width: w, height: h), vf)
            x = r.minX; y = r.minY
        }
        laying = true
        panel.minSize = NSSize(width: ScreenSub.minW, height: ScreenSub.minH)
        panel.maxSize = NSSize(width: max(ScreenSub.minW, vf.width), height: max(ScreenSub.minH, vf.height))
        let f = NSRect(x: x, y: y, width: w, height: h)
        if panel.frame != f { panel.setFrame(f, display: false) }
        laying = false
        band.closeOnDown = c.benq
        applyGeometry()
    }
    /// v59: the text rectangle is fixed by the card's size; `place` is gone (the text is centred in it when drawn)
    func place(_ chunk: String, _ c: SubtitleSettings) { size = ScreenSub.fit(chunk, band.textRect, bold: c.bold) }
    static func clampY(_ y: CGFloat, _ h: CGFloat, _ vf: NSRect) -> CGFloat { min(max(y, vf.minY), vf.maxY - h) }
    /// v57: the rectangle moved so that it lies completely inside the visible frame
    static func clampRect(_ r: NSRect, _ vf: NSRect) -> NSRect {
        NSRect(x: min(max(r.minX, vf.minX), max(vf.minX, vf.maxX - r.width)), y: clampY(r.minY, r.height, vf), width: r.width, height: r.height)
    }
    /// v18: the band moved so its centre is at this fraction of the screen's height (0 bottom, 1 top), height kept
    func moveTo(fraction f: CGFloat) {
        let vf = screen.visibleFrame, h = panel.frame.height
        panel.setFrameOrigin(NSPoint(x: panel.frame.minX, y: ScreenSub.clampY(vf.minY + f * vf.height - h / 2, h, vf)))
    }
    func show() { panel.orderFrontRegardless() }
    func close() { panel.orderOut(nil); panel.close() }
}

// MARK: the engine

final class SubtitleEngine {
    static let shared = SubtitleEngine()
    var subs: [ScreenSub] = []
    var conf = SubtitleSettings.load()
    var text = ""; var words: [SubWord] = []; var lit = -2
    var chunkOf: [Int] = []; var chunkRanges: [(Int, Int)] = []; var chunkIdx = 0   // v43: at most 4 words at a time
    var testTimer: Timer?; var lingerTimer: Timer?; var tick: Timer?
    var following = false; var polling = false
    var pollSince = Date()   // v23 (2.11.2026): a poll that never answered left `polling` true for ever: no blob, no subtitle, no ✕
    var quiet = 0; var shownI = -1
    var dismissed = false; var dismissedN = -1      // clicked away: the voice goes on unseen until the next reading
    // MA Reader's clock: predicted between answers, eased toward each answer, snapped when far off
    var pred = -1.0, wall = 0.0, sentence = -1, playing = false
    // v68: the band's state machine and its watchdog
    private(set) var band: BandState = .hidden
    var lastOn = Date()                  // the last answer that said a reading is on
    var lastAnswer = Date()              // the last answer at all (the server may be down or restarting)
    var noticeTimer: Timer?
    var shownError = ""                  // the error line already shown for this reading
    func setBand(_ b: BandState, _ why: String) {
        if b == band { return }
        subLog("band: \(band.rawValue) -> \(b.rawValue) (\(why))")
        band = b
    }
    /// the voice is gone and the band is still up longer than linger + 3 s: clear it (the watchdog of v68)
    var watchdogLimit: Double { max(conf.linger, 0) + 3 }

    func start() {
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name(HIDE_NOTE), object: nil, queue: .main) { [weak self] _ in self?.hide("hide notification") }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self, !self.subs.isEmpty else { return }
            self.drop(); self.open(); self.show(self.text, self.words)      // a display plugged in or out
        }
        // v41 (Marko, 13.11.2026: "I am pressing subtitles ten fifty times. And nothing's happening"): after sleep, wake or a
        // Space change the window server can keep cached panels off screen for good; rebuild them while a reading is on.
        let ws = NSWorkspace.shared.notificationCenter
        for n in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification, NSWorkspace.activeSpaceDidChangeNotification] {
            ws.addObserver(forName: n, object: nil, queue: .main) { [weak self] note in
                guard let self = self, self.following || !self.subs.isEmpty else { return }
                subLog("rebuild on " + note.name.rawValue)
                self.rebuild()
            }
        }
        Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.pollOnce() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.selfTest() }    // v68
    }

    // the right keys are laid at the screen's right edge, the left ones at its left
    func placeKeys(_ s: ScreenSub) {
        let w = s.panel.frame.width, keys = s.keyViews
        for k in keys { k.frame.origin.x = floor((w - ROWW[k.row]) / 2) + k.slot }
    }

    func open() {
        conf = SubtitleSettings.load()
        guard conf.subtitles else { return }                    // v10: the blob's CC turns the subtitle off
        if !subs.isEmpty {                                      // v41: panels kept from before: order them front again, check them
            subs.forEach { $0.show() }; verifyShown(retry: true); return
        }
        subs = [ScreenSub(SubPos.homeScreen() ?? NSScreen.screens[0], self)]   // v57: ONE window on ONE screen
        subs.forEach { $0.show() }
        verifyShown(retry: true)
    }
    /// v41: drop and recreate the panels, put the sentence back
    func rebuild() {
        drop(); open()
        if !subs.isEmpty { show(text, words) }
    }
    /// v41: within 0.5 s every panel must be on screen (the window server says so); if not, rebuild once and log it
    func verifyShown(retry: Bool) {
        let wanted = subs.map { $0.panel.windowNumber }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self = self, !self.subs.isEmpty, self.conf.subtitles else { return }
            if self.subs.map({ $0.panel.windowNumber }) != wanted { return }      // already rebuilt by someone else
            let info = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? []
            let on = Set(info.compactMap { $0[kCGWindowNumber as String] as? Int })
            let bad = self.subs.filter { !on.contains($0.panel.windowNumber) }
            if bad.isEmpty { return }
            subLog("panels not on screen (\(bad.count) of \(self.subs.count)); " + (retry ? "recreating" : "giving up"))
            if !retry {                               // v58: the second failure: the process itself is stale; start it afresh, at most once in 10 minutes
                let d = UserDefaults.standard, last = d.double(forKey: "subRelaunchAt"), now = Date().timeIntervalSince1970
                if now - last > 600 {
                    d.set(now, forKey: "subRelaunchAt"); d.synchronize()
                    subLog("relaunching the app (voicectl start)")
                    let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sh")
                    p.arguments = ["-c", "sleep 3; \"$HOME/.local/bin/voicectl\" start"]
                    try? p.run()
                    NSApp.terminate(nil)
                }
            }
            if retry {
                self.drop(); self.subs = [ScreenSub(SubPos.homeScreen() ?? NSScreen.screens[0], self)]   // v57: ONE window on ONE screen
                self.show(self.text, self.words)
                self.subs.forEach { $0.show() }
                self.verifyShown(retry: false)
            }
        }
    }
    func drop() { subs.forEach { $0.close() }; subs = [] }
    // v10, the blob's CC: on, the subtitle comes back at once with the sentence being said; off, it goes and stays gone
    func setSubtitles(_ on: Bool) {
        var c = SubtitleSettings.load(); c.subtitles = on; c.save(); conf = c
        if on { bringBack() } else { drop() }          // v18: on brings it back at once, following or not
    }

    /// v43 (Marko, 13.11.2026: "maximum 4 words at one time on the screen. That's it."): the sentence in chunks of at most four
    /// words, broken at punctuation first, each clause split evenly (5 = 3+2, never one word stranded when 2+2 fits).
    func makeChunks() {
        chunkOf = []; chunkRanges = []
        guard !words.isEmpty else { return }
        let sc = Array(text.unicodeScalars)
        var clauses: [[Int]] = [[]]
        for (i, w) in words.enumerated() {
            clauses[clauses.count - 1].append(i)
            if let e = w.e, e > 0, e <= sc.count, ",;:.!?—–".unicodeScalars.contains(sc[e - 1]) { clauses.append([]) }
        }
        // phrase boundaries (research, 13.11.2026): never break after an article, preposition or conjunction ("the | drum",
        // "on | the chair"); a natural 2-4 word phrase is preferred; the cost is minimal for few, balanced chunks.
        let binders: Set<String> = ["a", "an", "the", "of", "to", "in", "on", "at", "for", "with", "by", "from", "as", "into", "onto",
                                    "and", "or", "but", "that", "than", "if", "my", "your", "his", "her", "its", "our", "their", "this",
                                    "these", "those", "is", "are", "was", "be", "not", "no", "so", "about", "over", "under", "through"]
        func binder(_ i: Int) -> Bool {
            guard let st = words[i].s, let en = words[i].e, st >= 0, en <= sc.count, st < en else { return false }
            let w = String(String.UnicodeScalarView(sc[st..<en])).lowercased().trimmingCharacters(in: .punctuationCharacters)
            return binders.contains(w)
        }
        for cl in clauses where !cl.isEmpty {
            let n = cl.count
            var best = [Double](repeating: 1e9, count: n + 1), from = [Int](repeating: 0, count: n + 1)
            best[0] = 0
            if n >= 1 { for e in 1...n {
                for L in 1...min(4, e) {
                    let st = e - L
                    guard best[st] < 1e9 else { continue }
                    var c = 10.0 + Double(4 - L) * 0.6 + (L == 1 && n > 1 ? 12 : 0)
                    if e < n, binder(cl[e - 1]) { c += 30 }                   // a break after an article or preposition
                    if best[st] + c < best[e] { best[e] = best[st] + c; from[e] = st }
                }
            } }
            var cuts: [(Int, Int)] = []; var e = n
            while e > 0 { let st = from[e]; cuts.append((cl[st], cl[e - 1])); e = st }
            chunkRanges.append(contentsOf: cuts.reversed())
        }
        // a stranded single word joins its neighbour when that stays within four
        var j = 0
        while j < chunkRanges.count {
            let (a, b) = chunkRanges[j]
            if a == b, chunkRanges.count > 1 {
                if j > 0, chunkRanges[j - 1].1 - chunkRanges[j - 1].0 + 1 + 1 <= 4 { chunkRanges[j - 1].1 = b; chunkRanges.remove(at: j); continue }
                if j + 1 < chunkRanges.count, chunkRanges[j + 1].1 - chunkRanges[j + 1].0 + 1 + 1 <= 4 { chunkRanges[j + 1].0 = a; chunkRanges.remove(at: j); continue }
            }
            j += 1
        }
        chunkOf = Array(repeating: 0, count: words.count)
        for (ci, r) in chunkRanges.enumerated() { for i in r.0...r.1 { chunkOf[i] = ci } }
    }
    func styled(_ s: ScreenSub, _ k: Int) -> NSAttributedString {
        let p = NSMutableParagraphStyle(); p.alignment = .center; p.lineBreakMode = .byWordWrapping
        let col = nscolour(conf.colour) ?? nscolour("#E8A33D")!
        // v37 (Marko, 8.11.2026: "they don't have shadow. So if something is in the background I don't see make a hard
        // shadow"): a hard black shadow, no blur, offset down and right by 7 % of the letter size (at least 2 pt).
        // NSShadow's offset is in screen space (not flipped with the view): a negative height moves it down.
        
        // v43: only the chunk holding the word being said (the first chunk before the first word, the last one stays at the end)
        let scalars = Array(text.unicodeScalars)
        var base = 0, shown = text
        if !chunkRanges.isEmpty {
            if k >= 0, k < chunkOf.count { chunkIdx = chunkOf[k] }
            chunkIdx = min(max(chunkIdx, 0), chunkRanges.count - 1)
            let r = chunkRanges[chunkIdx]
            if let a = words[r.0].s, let b = words[r.1].e, a >= 0, b <= scalars.count, a < b {
                base = a; shown = String(String.UnicodeScalarView(scalars[a..<b]))
            }
        }
        s.place(shown, conf)          // v59: the largest size that fits the card's text rectangle
        let font = NSFont(name: conf.bold ? FONT + " Bold" : FONT, size: s.size) ?? .systemFont(ofSize: s.size)
        let a = NSMutableAttributedString(string: shown, attributes: [.font: font, .foregroundColor: col, .paragraphStyle: p])
        if k >= 0, k < words.count, let st = words[k].s, let en = words[k].e {
            // the server counts characters (code points), NSString counts UTF-16: convert
            if st >= base, en <= base + shown.unicodeScalars.count, st < en {
                let sc2 = Array(shown.unicodeScalars)
                let pre = String(String.UnicodeScalarView(sc2[0..<(st - base)])).utf16.count
                let len = String(String.UnicodeScalarView(sc2[(st - base)..<(en - base)])).utf16.count
                var at: [NSAttributedString.Key: Any] = [.foregroundColor: nscolour(conf.word) ?? nscolour("#FF3B30")!]
                if let bg = nscolour(conf.wordbg, 0.9) { at[.backgroundColor] = bg }
                a.addAttributes(at, range: NSRange(location: pre, length: len))
            }
        }
        return a
    }
    func paint(_ k: Int) { for s in subs { s.band.text = styled(s, k); s.band.needsDisplay = true } }
    func show(_ t: String, _ ws: [SubWord]) {
        text = t; words = ws; lit = -2; chunkIdx = 0
        makeChunks()
        conf = SubtitleSettings.load()                 // the settings window's changes, live
        for s in subs { s.layout(conf, t); placeKeys(s) }
        paintPause(); paintSpeed()
        paint(-1)
    }
    func resize(_ step: Double) {
        var c = SubtitleSettings.load(); c.size = max(2, min(14, c.size + step)); c.save(); conf = c
        for s in subs { s.layout(conf, text); placeKeys(s) }
        paint(lit)
    }

    /// v43: HIDE (the button): the subtitle goes and stays gone until the reading ends; the voice reads on
    func hideByClick(_ why: String = "hide") { dismissed = true; hide(why) }
    func hide(_ why: String = "hide") {
        tick?.invalidate(); tick = nil
        lingerTimer?.invalidate(); lingerTimer = nil
        noticeTimer?.invalidate(); noticeTimer = nil
        testTimer?.invalidate(); testTimer = nil
        following = false; playing = false
        drop()
        setBand(.hidden, why)
    }
    /// v68 (no silent failure): one short line in the band, then it clears by itself
    func notice(_ line: String, _ seconds: Double = 4) {
        hide("a notice replaces it")
        subLog("notice: " + line)
        open(); show(line, [])
        if subs.isEmpty { return }                      // subtitles switched off: the log has it
        setBand(.notice, line)
        noticeTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in
            self?.noticeTimer = nil; self?.hide("the notice ends")
        }
    }
    /// v68: at launch: the settings file, the screens and the voice server are checked and the result logged; a server that
    /// still does not answer after 15 s is said in the band
    func selfTest(_ attempt: Int = 1) {
        let c = SubtitleSettings.load()
        var r = URLRequest(url: URL(string: VOICE_URL + "/health")!); r.timeoutInterval = 2
        URLSession.shared.dataTask(with: r) { d, _, e in
            let ok = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }?["ok"] as? Bool ?? false
            DispatchQueue.main.async {
                subLog("selftest #\(attempt): v\(VERSION) health=\(ok ? "ok" : "FAIL " + (e?.localizedDescription ?? "no answer")) subtitles=\(c.subtitles) alwaysOn=\(c.alwaysOn) linger=\(c.linger) benq=\(c.benq) screens=\(NSScreen.screens.count) band=\(self.band.rawValue)")
                if ok { return }
                if attempt < 3 { DispatchQueue.main.asyncAfter(deadline: .now() + 7) { self.selfTest(attempt + 1) } }
                else { self.notice("Voice server is not answering") }
            }
        }.resume()
    }
    // a look without a reading: the subtitle with this text for some seconds (for testing the design)
    func test(_ t: String, _ seconds: Double = 8) {
        drop(); open(); show(t, [])
        setBand(.test, "test for \(Int(seconds)) s")
        testTimer?.invalidate()
        testTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in
            self?.testTimer = nil; if self?.following == false { self?.hide("the test ends") }
        }
    }
    func follow() {
        lingerTimer?.invalidate(); lingerTimer = nil
        dismissed = false
        if subs.isEmpty || !following { quiet = 0; shownI = -1; text = "" }
        noticeTimer?.invalidate(); noticeTimer = nil
        open()
        following = true
        setBand(subs.isEmpty ? .hidden : .live, "a reading is on")
        if tick == nil { tick = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.frame() } }
    }
    // v57: free dragging of the one window. The centre is saved while dragging (at most every 0.1 s) and at the release, with the
    // screen it lies on; the window is then put fully on that screen.
    var lastDragSave = 0.0
    func dragTo(_ origin: NSPoint, on s: ScreenSub) {
        s.panel.setFrameOrigin(origin)
        let now = Date().timeIntervalSince1970
        if now - lastDragSave > 0.1 { lastDragSave = now; SubPos.save(NSPoint(x: s.panel.frame.midX, y: s.panel.frame.midY), s.screen) }
    }
    func dragDone() {
        guard let s = subs.first else { return }
        let f = s.panel.frame, c = NSPoint(x: f.midX, y: f.midY)
        if let scr = NSScreen.screens.first(where: { $0.frame.contains(c) }) ?? SubPos.homeScreen() { s.screen = scr }
        let r = ScreenSub.clampRect(f, s.screen.visibleFrame)
        s.panel.setFrame(r, display: true)
        SubPos.save(NSPoint(x: r.midX, y: r.midY), s.screen)
    }
    /// v18: the blob brings the subtitle back while she reads: CC on, dismissal forgotten, following again
    func bringBack() {
        var c = SubtitleSettings.load()
        if !c.subtitles { c.subtitles = true; c.save(); conf = c }
        dismissed = false
        follow()
        if !text.isEmpty { show(text, words) }
    }

    // GET /speaking: five times a second while following, once a second while idle
    var idleCount = 0
    func pollOnce() {
        if polling && Date().timeIntervalSince(pollSince) < 3 { return }
        if !following { idleCount += 1; if idleCount < 5 { return } }
        idleCount = 0
        var r = URLRequest(url: URL(string: VOICE_URL + "/speaking")!); r.timeoutInterval = 1
        polling = true; pollSince = Date()
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let st = d.flatMap { try? JSONDecoder().decode(Speaking.self, from: $0) }
            DispatchQueue.main.async {
                self.polling = false
                if let st = st { self.lastAnswer = Date(); self.heard(st) } else { self.noAnswer() }
            }
        }.resume()
    }
    var pause = PauseSync()          // v39: the rule lives in VOICE_ENGINE_UNIVERSAL (SPEC.md §3), shared with the phones
    var paused: Bool { pause.paused }
    func togglePause() {
        _ = pause.press()
        paintPause()
        playing = playing && !paused; wall = Date().timeIntervalSince1970
        let q = pause.request
        var r = URLRequest(url: URL(string: VOICE_URL + q.path)!, timeoutInterval: 1.5)
        r.httpMethod = "POST"; r.httpBody = Data(q.body.utf8)
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        URLSession.shared.dataTask(with: r).resume()
    }
    var speed = 1.0
    func nudgeSpeed(_ d: Double) {
        speed = max(0.8, min(1.6, (((speed + d) * 10).rounded()) / 10))
        paintSpeed()
        postJSON("/speak/rate", "{\"rate\": \(speed)}")
    }
    func paintSpeed() {
        for s in subs { for k in s.keyViews where k.text == "SPEED" { k.display = String(format: "%.1fx", speed); k.needsDisplay = true } }
    }
    func paintPause() {
        for s in subs { for k in s.keyViews where k.text == "PAUSE" { k.rename(pause.label, pause.symbol) } }
    }
    /// v68: the server did not answer (down, restarting, hung): a band left up goes within 3 s, with one line saying why
    func noAnswer() {
        guard !subs.isEmpty, band == .live || band == .lingering else { return }
        if Date().timeIntervalSince(lastAnswer) >= 3 { notice("Voice server stopped answering", 3) }
    }
    func heard(_ st: Speaking) {
        // v68 (Marko, 14.12.2026: "When you read to the end, subtitles go by themselves"): the voice was interrupted
        // (he dictates: F1), it is gone at once, no linger
        if st.state == "interrupted" && !st.on {
            if band == .live || band == .lingering { hide("interrupted: " + (st.state_why ?? "")) }
            dismissed = false
        }
        // v68: an error is one short line, then it clears
        if st.state == "error", let e = st.error, !e.isEmpty, e != shownError {
            shownError = e
            notice("Voice error: " + String(e.prefix(60)))
            return
        }
        if st.on { lastOn = Date(); if st.state != "error" { shownError = "" } }
        // v68 THE WATCHDOG: the voice is off and the band is still up (a missed linger, a lost timer, a restart, a test that
        // never ended): gone within linger + 3 s. alwaysOn (his explicit choice in the settings) is the only exception.
        if !st.on, !subs.isEmpty, band != .notice, band != .test, !conf.alwaysOn,
           Date().timeIntervalSince(lastOn) > watchdogLimit {
            hide("watchdog: the voice is idle, the band was still up")
        }
        if band == .test, testTimer == nil, !st.on { hide("watchdog: a test band without its timer") }
        if pause.sync(st.paused ?? false) { paintPause() }
        if let sp = st.speed, abs(sp - speed) > 0.01 { speed = sp; paintSpeed() }
        QUEUE_N = st.queue ?? 0
        for s in subs { for k in s.keyViews where k.text == "COUNT" && k.display != queueText() { k.display = queueText(); k.needsDisplay = true } }
        for s in subs { s.band.live = st.on && !(st.paused ?? false) }
        if st.on, let f = st.from { for s in subs { s.band.source = f } }     // v50: who is talking, kept while the last sentence lingers
        MenuControls.shared.heard(st)       // v24: ▶ ■ in the menu bar instead of the blob (Marko 2.11.2026)
        if !following {
            // a reading began (or goes on after he clicked it away: then only a new reading brings it back)
            guard st.on else { dismissed = false; return }
            if band == .notice && noticeTimer != nil { return }      // v68: a notice keeps its seconds, then the reading shows
            if dismissed && (st.n ?? -1) == dismissedN { return }
            follow()
        }
        if !st.on {
            playing = false
            if lit != -1 { lit = -1; paint(-1) }
            quiet += 1
            // the voice has ended: the last sentence stays a while, so PREVIOUS can still be pressed (0: until clicked)
            if quiet == 3 && lingerTimer == nil && !conf.alwaysOn {
                setBand(.lingering, "the voice ended, \(conf.linger) s")
                // v68: linger 0 used to mean "until clicked": that is how a band stayed stuck; now 0 = it goes at once
                lingerTimer = Timer.scheduledTimer(withTimeInterval: max(conf.linger, 0.1), repeats: false) { [weak self] _ in
                    self?.lingerTimer = nil; self?.hide("linger over")
                }
            }
            return
        }
        dismissedN = st.n ?? -1
        quiet = 0
        lingerTimer?.invalidate(); lingerTimer = nil
        if band == .lingering || band == .hidden, !subs.isEmpty { setBand(.live, "the voice goes on") }
        let sent = st.sentence ?? ""
        if st.phase == "making" && sent.isEmpty { if text != "…" { show("…", []) }; return }
        if (st.i ?? -1) != shownI || text != sent { shownI = st.i ?? -1; show(sent, st.words ?? []) }
        if paused { playing = false; return }      // v38: paused, the lit word stands still (the clock does not run on)
        sample(st.pos ?? -1, st.i ?? -1)
    }
    func sample(_ observed: Double, _ s: Int) {
        let now = Date().timeIntervalSince1970
        if s != sentence || observed < 0 { sentence = s; pred = observed; wall = now; playing = observed >= 0; return }
        pred += now - wall; wall = now
        let err = observed - pred
        if abs(err) > 0.35 { pred = observed } else { pred += err * 0.5 }
        playing = true
    }
    func frame() {
        guard playing, !subs.isEmpty else { return }
        let now = Date().timeIntervalSince1970
        pred += now - wall; wall = now
        let t = pred + LEAD + conf.offset / 1000
        var k = -1, lo = 0, hi = words.count - 1
        while lo <= hi {                                   // the last word started at t: a binary search
            let m = (lo + hi) / 2
            if (words[m].t ?? 0) <= t { k = m; lo = m + 1 } else { hi = m - 1 }
        }
        if k == words.count - 1, k >= 0, let d = words[k].d, t > (words[k].t ?? 0) + d + 0.12 { k = -1 }   // the last word lets go
        if k != lit { lit = k; paint(k) }
    }
}
