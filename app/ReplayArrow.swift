import AppKit

// v71 (17.12.2026), Marko: "This icon ... is actually literally repeating ... repeating the last text ... I'm not at my
// room, you say something, I didn't hear you, I come and press this arrow." v69/v70 opened an answer box — wrong: the
// copper circular arrow REPEATS the last reading. v40's replay (POST /speak with the saved clips) returns as ONE item:
// the thin copper circle-arrow; while the repeat plays it turns to a copper stop square, a click stops it. v70's glyph
// was cropped in the bar: the symbol is now drawn into a fixed 18x18 box with a margin, so nothing can clip it.
// v72: the arrow stands ALL the time the app runs (Marko: "I can reply anytime, even after I have toilet"); while a
// reading is on, ▶ ■ SUB stand to its left (MenuControls). Nothing read yet: the arrow stands dimmed, not pressable.
// It never takes focus.
// The record: MANTRA_VOICE voiced.py writes every finished reading to ~/.voice_engine/last/<id>.json (text, clips with
// file, lang, words; newest three kept). Clips present: the very same audio plays again, free. Clips gone: the text is
// read again through the engine — his own click, "user": true, so the global switch does not silence it.
final class ReplayArrow: NSObject {
    static let shared = ReplayArrow()
    let dir = NSString(string: "~/.voice_engine/last").expandingTildeInPath
    var item: NSStatusItem?
    var record: [String: Any]?
    var replaying = false, startedAt = Date.distantPast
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
    private func clips(_ r: [String: Any]) -> [[String: Any]] { (r["clips"] as? [[String: Any]]) ?? [] }
    private func text(_ r: [String: Any]) -> String { (r["text"] as? String) ?? "" }
    private func available(_ r: [String: Any]) -> Bool {
        let c = clips(r)
        return !c.isEmpty && c.allSatisfy { FileManager.default.fileExists(atPath: ($0["file"] as? String) ?? "") }
    }

    // every answer of GET /speaking, through MenuControls.heard
    // v72 (Marko, 17.12.2026: "The copper arrow should be all the time there while the engine is running ... It's just
    // when it's speaking, give more controls. But I can reply anytime, even after I have toilet"): the arrow NEVER
    // leaves while the app runs. While a reading is on, ▶ ■ SUB stand to its left; the arrow stays pressable.
    func tick(_ st: Speaking) {
        if replaying && !st.on && Date().timeIntervalSince(startedAt) > 2 { replaying = false }
        if record == nil { record = newest() }
        show()
    }

    // v71: the glyph drawn into a fixed box with a margin — the menu bar can never crop it (v70 was clipped)
    private func face(_ symbol: String, _ desc: String, dim: Bool = false) -> NSImage? {
        guard let base = NSImage(systemSymbolName: symbol, accessibilityDescription: desc) else { return nil }
        let sym = base.withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 14, weight: .regular))
        let colour = dim ? ReplayArrow.copper.withAlphaComponent(0.35) : ReplayArrow.copper
        let tinted = sym?.withSymbolConfiguration(NSImage.SymbolConfiguration(paletteColors: [colour]))
        let side: CGFloat = 18
        let out = NSImage(size: NSSize(width: side, height: side), flipped: false) { r in
            (tinted ?? sym ?? base).draw(in: r.insetBy(dx: 1.5, dy: 1.5))
            return true
        }
        out.isTemplate = false
        return out
    }

    private func show() {
        if item == nil {
            let s = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            s.autosaveName = "VoiceEngineREPLAY"
            s.button?.target = self; s.button?.action = #selector(pressed)
            s.button?.setAccessibilityIdentifier("replay-last")
            item = s
            HoverCard.attach(to: s) { [weak self] in
                let last = (self?.record?["text"] as? String) ?? ""
                let playing = self?.replaying == true
                return HoverCard.Content(name: "Voice Engine (Mantra)",
                                         what: "Repeat the last thing the voice read",
                                         state: playing ? "PLAYING" : "REPLAY", stateColor: ReplayArrow.copper,
                                         lines: ["Last: " + String(last.prefix(60)),
                                                 playing ? "Click: stop" : "Click: hear it again"])
            }
        }
        guard let b = item?.button else { return }
        let ready = replaying || !((record?["text"] as? String) ?? "").isEmpty
        b.image = face(replaying ? "stop.fill" : "arrow.counterclockwise", replaying ? "STOP" : "REPLAY", dim: !ready)
        b.isEnabled = ready
        b.toolTip = replaying ? "Playing the last message again. Click: stop"
                  : ready ? "Repeat the last message: " + String(((record?["text"] as? String) ?? "").prefix(80))
                  : "Nothing has been read yet"
        b.setAccessibilityLabel(replaying ? "STOP" : "REPLAY")
        b.setAccessibilityValue(replaying ? "playing" : ready ? "ready" : "empty")
    }

    func remove() {
        if let s = item { NSStatusBar.system.removeStatusItem(s) }
        item = nil; record = nil
    }

    // ONE click, ANY time (v72): hear the last message again — a reading that is on now stops first, so the repeat
    // is heard at once, not queued behind it. A second click while the repeat plays: stop.
    @objc func pressed() {
        if replaying { post("/speak/stop"); replaying = false; show(); return }
        guard let r = record ?? newest(), !text(r).isEmpty else { return }
        record = r
        stopNow()
        var body: [String: Any] = ["user": true, "from": "replay-arrow"]
        if available(r) {
            body["clips"] = clips(r).map { ["text": $0["text"] ?? "", "file": $0["file"] ?? "", "lang": $0["lang"] ?? "en"] }
        } else {
            body["text"] = text(r)                 // the saved audio is gone: read the words again
        }
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return }
        var q = URLRequest(url: URL(string: VOICE_URL + "/speak")!, timeoutInterval: 5)
        q.httpMethod = "POST"; q.httpBody = data; q.setValue("application/json", forHTTPHeaderField: "Content-Type")
        replaying = true; startedAt = Date(); show()
        URLSession.shared.dataTask(with: q) { _, _, err in
            if err != nil { DispatchQueue.main.async { self.replaying = false; self.show() } }
        }.resume()
    }

    // a synchronous stop, so the repeat is not queued behind the reading that is on now (stopAndExit's pattern)
    private func stopNow() {
        var r = URLRequest(url: URL(string: VOICE_URL + "/speak/stop")!, timeoutInterval: 1.5)
        r.httpMethod = "POST"; r.httpBody = Data("{\"clear\": true}".utf8)
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let done = DispatchSemaphore(value: 0)
        URLSession.shared.dataTask(with: r) { _, _, _ in done.signal() }.resume()
        _ = done.wait(timeout: .now() + 1.5)
    }

    func removeAll() { remove() }
}
