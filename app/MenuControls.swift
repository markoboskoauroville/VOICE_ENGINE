import AppKit

// v24 (2.11.2026), Marko: "Let's forget the blob. Make a triangle when you are playing at the menu bar and then I can just
// stop you ... two buttons, one is square to stop completely and the triangle to pause."
// While the voice reads (GET /speaking on), two items stand in the menu bar: ■ stops the reading completely
// (POST /speak/stop), ▶ pauses it and plays it on (POST /speak/pause); paused, the triangle is orange. When the engine
// holds a reading (Voice to Text recording him), the triangle is orange too and its click is READ ANYWAY
// (POST /micguard/skip). Both go a moment after the reading ends. The blob no longer shows.
final class MenuControls: NSObject {
    static let shared = MenuControls()
    var stopItem: NSStatusItem?, playItem: NSStatusItem?, subItem: NSStatusItem?
    var paused = false, held = "", quiet = 0
    var clickedAt = Date.distantPast      // v30: a click wins over the next poll for 1.5 s (no flicker back)

    /// pipes (kit menubar-hover): the group reads PLAY ■ SUB, so a thin pipe stands before the leftmost and after the rightmost item
    private func piped(_ img: NSImage?, left: Bool, right: Bool) -> NSImage? {
        guard let img else { return nil }
        let tmpl = img.isTemplate, pad: CGFloat = 4
        let out = NSImage(size: NSSize(width: img.size.width + pad * 2, height: max(img.size.height, 16)), flipped: false) { r in
            (tmpl ? NSColor(white: 0, alpha: 0.5) : HoverCard.pipeColor).setFill()
            if left { NSRect(x: 0, y: (r.height - 14) / 2, width: 1, height: 14).fill() }
            if right { NSRect(x: r.width - 1, y: (r.height - 14) / 2, width: 1, height: 14).fill() }
            img.draw(in: NSRect(x: pad, y: (r.height - img.size.height) / 2, width: img.size.width, height: img.size.height))
            return true
        }
        out.isTemplate = tmpl
        return out
    }

    private func card(_ what: String, _ state: String, _ color: NSColor = .white, _ lines: [String]) -> HoverCard.Content {
        HoverCard.Content(name: "Voice Engine (Mantra)", what: what, state: state, stateColor: color, lines: lines)
    }
    private func engineLines() -> [String] {
        let c = SubtitleEngine.shared
        return ["Voice: Marko's clone on :8837", "Reading: " + (paused ? "paused" : held.isEmpty ? "speaking" : "held (" + held + ")"),
                "Subtitles: " + (c.conf.subtitles ? "on" : "off")]
    }

    private func symbol(_ name: String, _ desc: String) -> NSImage? {
        let img = NSImage(systemSymbolName: name, accessibilityDescription: desc)
        img?.isTemplate = true
        return img
    }

    // v28 (Marko, 4.11.2026: "I want to switch it on/off like a display switch: Subtitles on/off, and the icon is always
    // there"): a click switches the subtitles on (filled, orange) or off (outlined). Since v32 SUB comes and goes with
    // ▶ ■ (Marko, 5.11.2026), standing to their right while a reading plays.
    func startSub() {
        if subItem != nil { return }
        let u = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        u.autosaveName = "VoiceEngineSUB"
        u.isVisible = true
        u.button?.target = self; u.button?.action = #selector(sub)
        u.button?.setAccessibilityLabel("SUB")
        u.button?.setAccessibilityIdentifier("sub")
        subItem = u
        HoverCard.attach(to: u) { [weak self] in
            guard let self else { return HoverCard.Content(name: "Voice Engine (Mantra)", what: "", state: "") }
            return self.card("Subtitles for what the cloned voice reads", SubtitleEngine.shared.conf.subtitles ? "SUBTITLES ON" : "SUBTITLES OFF", .systemOrange, self.engineLines()) }
        paint()
    }

    private func make() {
        if stopItem != nil { return }
        startSub()
        // Marko 2.11.2026: "The order is triangle, square, and then sub." The newest item stands left: ■ then ▶ -> ▶ ■ SUB
        let s = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        s.button?.image = symbol("stop.fill", "STOP")
        s.button?.toolTip = "Stop the reading completely"
        s.button?.target = self; s.button?.action = #selector(stop)
        s.button?.setAccessibilityLabel("STOP")
        let p = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        p.button?.image = symbol("pause.fill", "PAUSE")
        p.button?.target = self; p.button?.action = #selector(play)
        p.button?.setAccessibilityLabel("PAUSE")
        stopItem = s; playItem = p
        HoverCard.attach(to: s) { [weak self] in
            guard let self else { return HoverCard.Content(name: "Voice Engine (Mantra)", what: "", state: "") }
            return self.card("The cloned voice reads answers aloud (Speechify, Marko's clone)", "SPEAKING", NSColor(srgbRed: 0xE9 / 255, green: 0x85 / 255, blue: 0x3B / 255, alpha: 1), self.engineLines() + ["Click: stop the reading"]) }
        HoverCard.attach(to: p) { [weak self] in
            guard let self else { return HoverCard.Content(name: "Voice Engine (Mantra)", what: "", state: "") }
            return self.card("The cloned voice reads answers aloud (Speechify, Marko's clone)", self.paused ? "PAUSED" : "SPEAKING", self.paused ? NSColor(srgbRed: 0x7A / 255, green: 0x80 / 255, blue: 0x87 / 255, alpha: 1) : NSColor(srgbRed: 0xE9 / 255, green: 0x85 / 255, blue: 0x3B / 255, alpha: 1), self.engineLines() + ["Click: " + (self.paused ? "play on" : "pause")]) }
        paint()
    }

    // v32 (Marko, 5.11.2026: "The sub icon is part of the play and stop buttons. The play and stop buttons should be gone
    // at the same time"): SUB comes with ▶ ■ when a reading starts and goes with them when it ends (v28 kept it always)
    private func remove() {
        if let s = stopItem { NSStatusBar.system.removeStatusItem(s) }
        if let p = playItem { NSStatusBar.system.removeStatusItem(p) }
        if let u = subItem { NSStatusBar.system.removeStatusItem(u) }
        stopItem = nil; playItem = nil; subItem = nil
    }

    // v30: quitting the engine takes every item out
    func removeAll() { remove(); ReplayArrow.shared.removeAll(); VoiceLetter.shared.remove() }

    // v28: drawn in real colours. Until v27 "on" was a BLACK filled box (not a template, so the system did not tint it):
    // on the dark menu bar it vanished, the bug Marko saw ("If I press Subtitle, then this icon ... disappears").
    // ON = an orange box with the word cut out; OFF = a template outline (white on a dark bar, black on a light one).
    private func subImage(_ on: Bool) -> NSImage {
        let font = NSFont.systemFont(ofSize: 10, weight: .bold)
        let txt = NSAttributedString(string: "SUB", attributes: [.font: font])
        let sz = NSSize(width: ceil(txt.size().width) + 8, height: 15)
        let img = NSImage(size: sz, flipped: false) { r in
            let box = NSBezierPath(roundedRect: r.insetBy(dx: 0.5, dy: 0.5), xRadius: 3, yRadius: 3)
            if on { NSColor.systemOrange.setFill(); box.fill() } else { NSColor.black.setStroke(); box.lineWidth = 1; box.stroke() }
            let t = NSAttributedString(string: "SUB", attributes: [.font: font, .foregroundColor: NSColor.black])
            if on { NSGraphicsContext.current?.compositingOperation = .destinationOut }   // the word cut out of the orange
            t.draw(at: NSPoint(x: 4, y: (r.height - t.size().height) / 2))
            return true
        }
        img.isTemplate = !on
        return img
    }

    // v30 (Marko, 4.11.2026: "I'm missing the pause button ... play/pause must be a toggle"): one button, two faces.
    // Playing: ⏸ (white, template); a click pauses. Paused or held: ▶ in orange; a click plays on (or reads anyway).
    private func playImage(_ orange: Bool) -> NSImage? {
        guard orange else { return symbol("pause.fill", "PAUSE") }
        let cfg = NSImage.SymbolConfiguration(paletteColors: [NSColor.systemOrange])
        let img = NSImage(systemSymbolName: "play.fill", accessibilityDescription: "PLAY")?.withSymbolConfiguration(cfg)
        img?.isTemplate = false
        return img
    }

    private func paint() {
        if let ub = subItem?.button {
            let on = SubtitleEngine.shared.conf.subtitles
            ub.image = piped(subImage(on), left: false, right: true)
            ub.contentTintColor = nil
            ub.toolTip = on ? "Subtitles ON. Click: off" : "Subtitles OFF. Click: on"
            ub.setAccessibilityValue(on ? "on" : "off")
        }
        guard let b = playItem?.button else { return }
        let orange = paused || !held.isEmpty
        b.image = piped(playImage(orange), left: true, right: false); b.contentTintColor = nil
        b.toolTip = !held.isEmpty ? "Held: \(held). Click: read anyway"
                  : paused ? "Paused. Click: play on" : "Playing. Click: pause"
        b.setAccessibilityLabel(!held.isEmpty ? "READ ANYWAY" : paused ? "PLAY" : "PAUSE")
    }

    // every answer of GET /speaking (SubtitleEngine's poll)
    func heard(_ st: Speaking) {
        ReplayArrow.shared.tick(st)       // v71: the copper REPLAY arrow when the voice has stopped
        if st.on || !(st.held ?? "").isEmpty {
            quiet = 0
            if Date().timeIntervalSince(clickedAt) > 1.5 { paused = st.paused ?? false }
            held = st.held ?? ""
            make(); paint()
        } else if stopItem != nil || subItem != nil {
            quiet += 1
            if quiet >= 3 { remove() }
        }
    }

    @objc func stop() {
        post("/speak/stop")
        SubtitleEngine.shared.hide()
        remove()
    }

    @objc func sub() {
        let e = SubtitleEngine.shared
        e.setSubtitles(!e.conf.subtitles)
        paint()
    }

    @objc func play() {
        if !held.isEmpty { postJSON("/micguard/skip", "{}"); held = ""; paint(); return }
        paused.toggle(); clickedAt = Date()
        postJSON("/speak/pause", paused ? "{\"paused\": true}" : "{\"paused\": false}")
        paint()
    }
}
