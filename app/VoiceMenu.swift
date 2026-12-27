import AppKit

// v78 (27.12.2026, VV3), Marko: "So V, when I press it, it's turned on or off, it's toggling, but it also opens up a drop-down
// menu where I can have reply the last message or last talk."
// The drop-down of the letter V: the state, Replay the last talk (Stop the replay while it plays), the words it would read.
// A panel, not an NSMenu: an NSMenu swallows the next press on the V, and that press must switch back (he may have pressed only to
// reach Replay). So it stays open over a second press, and goes on a click elsewhere or by itself. It never takes the focus.
final class VoiceMenu: NSObject {
    static let shared = VoiceMenu()
    private static let stay: TimeInterval = 8            // seconds without the mouse on it, then it goes
    private static let width: CGFloat = 250
    private var panel: NSPanel?, monitors: [Any] = [], timer: Timer?
    private var leaveAt = Date()
    private weak var letter: NSStatusBarButton?
    private let state = VoiceMenu.label(13, .semibold), last = VoiceMenu.label(11, .regular)
    private let replay = MenuRow()

    private static func label(_ size: CGFloat, _ weight: NSFont.Weight) -> NSTextField {
        let l = NSTextField(labelWithString: "")
        l.font = .systemFont(ofSize: size, weight: weight); l.lineBreakMode = .byTruncatingTail
        return l
    }

    func open(under b: NSStatusBarButton) {
        letter = b
        leaveAt = Date().addingTimeInterval(Self.stay)
        refresh()
        if panel != nil { return }
        let p = make()
        place(p, under: b)
        p.orderFrontRegardless()
        panel = p
        let downs: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let g = NSEvent.addGlobalMonitorForEvents(matching: downs, handler: { [weak self] _ in self?.close() }) { monitors.append(g) }
        if let l = NSEvent.addLocalMonitorForEvents(matching: downs, handler: { [weak self] e in
            if let self, e.window !== self.panel, e.window !== self.letter?.window { self.close() }     // the V itself: its press decides
            return e
        }) { monitors.append(l) }
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common); timer = t
    }

    func close() {
        timer?.invalidate(); timer = nil
        monitors.forEach(NSEvent.removeMonitor); monitors = []
        panel?.orderOut(nil); panel = nil
    }

    private func tick() {
        guard let p = panel else { return }
        if p.frame.insetBy(dx: -4, dy: -4).contains(NSEvent.mouseLocation) { leaveAt = Date().addingTimeInterval(Self.stay) }
        if Date() > leaveAt { close(); return }
        refresh()
    }

    /// what the lines say now: the switch may change elsewhere, a talk may end, while the drop-down is open
    func refresh() {
        let on = GlobalVoice.shared.on, r = ReplayLast.shared, words = r.lastWords
        state.stringValue = on ? "Voice is on" : "Voice is off"
        state.textColor = VoiceLetter.colour(on)
        replay.show(r.replaying ? "Stop the replay" : "Replay the last talk", r.replaying ? "stop.fill" : "arrow.counterclockwise",
                    enabled: r.replaying || !words.isEmpty)
        last.stringValue = words.isEmpty ? "Nothing has been read yet" : words.replacingOccurrences(of: "\n", with: " ")
        last.toolTip = words.isEmpty ? nil : String(words.prefix(400))
    }

    @objc private func pressed() {
        leaveAt = Date().addingTimeInterval(Self.stay)
        ReplayLast.shared.pressed()
        refresh()
    }

    private func make() -> NSPanel {
        let w = Self.width, h: CGFloat = 96
        let p = NSPanel(contentRect: NSRect(x: 0, y: 0, width: w, height: h), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.level = .popUpMenu; p.hidesOnDeactivate = false; p.isReleasedWhenClosed = false
        p.backgroundColor = .clear; p.isOpaque = false; p.hasShadow = true
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        p.setAccessibilityLabel("Voice")
        let box = NSView(frame: NSRect(x: 0, y: 0, width: w, height: h))
        box.wantsLayer = true
        box.layer?.backgroundColor = NSColor(white: 0.11, alpha: 0.98).cgColor
        box.layer?.cornerRadius = 10; box.layer?.borderWidth = 0.5; box.layer?.borderColor = HoverCard.pipeColor.cgColor
        state.frame = NSRect(x: 14, y: h - 30, width: w - 28, height: 18)
        state.setAccessibilityIdentifier("voice-menu-state")
        replay.frame = NSRect(x: 6, y: h - 66, width: w - 12, height: 28)
        replay.target = self; replay.action = #selector(pressed)
        replay.setAccessibilityIdentifier("replay-last")
        last.frame = NSRect(x: 14, y: 10, width: w - 28, height: 15)
        last.textColor = NSColor(white: 1, alpha: 0.6)
        last.setAccessibilityIdentifier("voice-menu-last")
        [state, replay, last].forEach(box.addSubview)
        p.contentView = box
        return p
    }

    private static func id(_ s: NSScreen) -> CGDirectDisplayID {
        (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    // Under the V he clicked: with two displays the V stands in both bars and the button's window is only one of them. Pressed
    // without the mouse (a test, Accessibility): on the MacBook's own display, the V stands as far from its right edge.
    private func place(_ p: NSPanel, under b: NSStatusBarButton) {
        guard let win = b.window else { return }
        var at = win.convertToScreen(b.convert(b.bounds, to: nil))
        let m = NSEvent.mouseLocation
        func bar(_ s: NSScreen, _ midX: CGFloat) -> NSRect { NSRect(x: midX - at.width / 2, y: s.visibleFrame.maxY, width: at.width, height: at.height) }
        if let e = NSApp.currentEvent, [.leftMouseUp, .leftMouseDown].contains(e.type),
           let s = NSScreen.screens.first(where: { NSMouseInRect(m, $0.frame, false) }), m.y > s.frame.maxY - 40 {
            if !at.insetBy(dx: -2, dy: -4).contains(m) { at = bar(s, m.x) }
        } else if let home = win.screen, CGDisplayIsBuiltin(Self.id(home)) == 0, let s = NSScreen.screens.first(where: { CGDisplayIsBuiltin(Self.id($0)) != 0 }) {
            at = bar(s, s.frame.maxX - (home.frame.maxX - at.midX))
        }
        var x = at.minX
        if let s = NSScreen.screens.first(where: { $0.frame.contains(NSPoint(x: at.midX, y: at.midY)) }) {
            x = min(max(x, s.frame.minX + 6), s.frame.maxX - p.frame.width - 6)
        }
        p.setFrameOrigin(NSPoint(x: x, y: at.minY - p.frame.height - 4))
    }
}

/// one line of the drop-down that can be pressed: lit under the mouse, pressed with the first click
final class MenuRow: NSButton {
    private var over = false { didSet { needsDisplay = true } }
    init() {
        super.init(frame: .zero)
        isBordered = false; imagePosition = .imageLeading; alignment = .left; imageHugsTitle = true
        setButtonType(.momentaryChange)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }
    required init?(coder: NSCoder) { fatalError() }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func mouseEntered(with e: NSEvent) { over = true }
    override func mouseExited(with e: NSEvent) { over = false }
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); over = false }
    override func draw(_ r: NSRect) {
        if over && isEnabled {
            NSColor(white: 1, alpha: 0.12).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6).fill()
        }
        super.draw(r)
    }
    func show(_ words: String, _ symbol: String, enabled: Bool) {
        guard title != words || isEnabled != enabled else { return }
        let c = NSColor(white: 1, alpha: enabled ? 0.95 : 0.35)
        attributedTitle = NSAttributedString(string: words, attributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: c])
        // the symbol in a fixed box with a margin, so both faces keep the words in one place (the lesson of v70)
        let sym = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .regular).applying(.init(paletteColors: [c])))
        image = NSImage(size: NSSize(width: 28, height: 18), flipped: false) { _ in
            if let s = sym { s.draw(in: NSRect(x: 8 + (14 - s.size.width) / 2, y: (18 - s.size.height) / 2, width: s.size.width, height: s.size.height)) }
            return true
        }
        isEnabled = enabled
        setAccessibilityLabel(words); setAccessibilityTitle(words)
    }
}
