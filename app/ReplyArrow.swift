import AppKit

// v69 (17.12.2026), Marko: "When voice stops running, everything disappears. When voice stops running, I want to have
// a circular arrow which reminds me of reply in my color of copper, and then I can reply to the last talk."
// v40 kept a replay player (play + stop) after a reading; v66 took it away ("I don't want to see it"). v69 replaces
// both: while the voice reads, its own ▶ ■ SUB stand (MenuControls); the moment it stops, ONE copper circular arrow
// stands: REPLY. A click opens Answer Claude (Mantra).app with the last spoken text above the input — the same box a
// click on the subtitle opens (SubtitleEngine.answer); Enter there sends the answer to ~/.voice/replies/<time>.txt
// for the Claude Code session. The arrow never takes focus; a new reading takes it away and brings it back at its end.
// The record: MANTRA_VOICE voiced.py writes every finished reading to ~/.voice_engine/last/<id>.json (text, clips,
// words; newest three kept). Only the text is needed here, so the arrow stands even when the audio is already gone.
final class ReplyArrow: NSObject {
    static let shared = ReplyArrow()
    let dir = NSString(string: "~/.voice_engine/last").expandingTildeInPath
    var item: NSStatusItem?
    var record: [String: Any]?
    // COPPER, the design language (MANTRA_MANIFEST modules/copper-design-language.md, accent #e8a07a)
    static let copper = nscolour("#e8a07a") ?? .systemOrange

    private func newest() -> [String: Any]? {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: dir) else { return nil }
        var best: (Date, String)?
        for n in names where n.hasSuffix(".json") {
            let p = dir + "/" + n
            if let d = (try? fm.attributesOfItem(atPath: p))?[.modificationDate] as? Date, best == nil || d > best!.0 { best = (d, p) }
        }
        guard let b = best, let data = fm.contents(atPath: b.1),
              let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return o
    }

    private func text(_ r: [String: Any]) -> String { (r["text"] as? String) ?? "" }

    // every answer of GET /speaking, through MenuControls.heard
    func tick(_ st: Speaking) {
        if st.on || !(st.held ?? "").isEmpty { remove(); return }   // a reading is on: its own ▶ ■ SUB stand
        if record == nil { record = newest() }
        guard let r = record, !text(r).isEmpty else { remove(); return }
        show(r)
    }

    private func show(_ r: [String: Any]) {
        if item == nil {
            let s = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            s.autosaveName = "VoiceEngineREPLY"
            s.button?.target = self; s.button?.action = #selector(replyPressed)
            s.button?.setAccessibilityIdentifier("reply-last")
            item = s
            HoverCard.attach(to: s) { [weak self] in
                let last = (self?.record?["text"] as? String) ?? ""
                return HoverCard.Content(name: "Voice Engine (Mantra)",
                                         what: "Answer the last thing the voice read",
                                         state: "REPLY", stateColor: ReplyArrow.copper,
                                         lines: ["Last: " + String(last.prefix(60)),
                                                 "Click: the answer box, Enter sends to Claude"])
            }
        }
        guard let b = item?.button else { return }
        // v70 (Marko, 17.12.2026: "very ugly icon ... backward arrow, simple. It's a thin arrow which is like a
        // circle, and it has an arrow"): a THIN circular backward arrow with an arrowhead, copper, no filled badge.
        // Drawn in its real colour (not a template: the system would tint it white).
        let cfg = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [ReplyArrow.copper]))
        let img = NSImage(systemSymbolName: "arrow.counterclockwise", accessibilityDescription: "REPLY")?
            .withSymbolConfiguration(cfg)
        img?.isTemplate = false
        b.image = img
        b.toolTip = "Reply to the last talk: " + String(text(r).prefix(80))
        b.setAccessibilityLabel("REPLY")
        b.setAccessibilityValue("ready")
    }

    func remove() {
        if let s = item { NSStatusBar.system.removeStatusItem(s) }
        item = nil; record = nil
    }

    // the same launch as a click on the subtitle (SubtitleEngine.answer): one box only, the last text above the input
    @objc func replyPressed() {
        guard let r = record ?? newest(), !text(r).isEmpty else { return }
        record = r
        guard NSRunningApplication.runningApplications(withBundleIdentifier: "community.auroville.answerclaude").isEmpty else { return }
        let cfg = NSWorkspace.OpenConfiguration()
        cfg.createsNewApplicationInstance = true
        cfg.arguments = ["--said", text(r)]
        NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: "/Applications/Answer Claude (Mantra).app"), configuration: cfg)
    }

    func removeAll() { remove() }
}
