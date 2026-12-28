import AppKit

// Replay the last talk. v71 (17.12.2026), Marko: "literally repeating ... repeating the last text ... I'm not at my room, you say
// something, I didn't hear you, I come and press this arrow." Until v77 a copper arrow of its own in the menu bar; v78 (VV3,
// 27.12.2026: "These 2 icons should be part of one system"): v80: a key on the page of the letter V.
// The record: MANTRA_VOICE voiced.py writes every finished reading to ~/.voice_engine/last/<id>.json (text, clips with
// file, lang, words; newest three kept). Clips present: the very same audio plays again, free. Clips gone: the text is
// read again through the engine. His own click, "user": true: it plays with the switch off too, and leaves the switch off.
final class ReplayLast: NSObject {
    static let shared = ReplayLast()
    let dir = ProcessInfo.processInfo.environment["VE_LAST_DIR"] ?? NSString(string: "~/.voice_engine/last").expandingTildeInPath   // a test names its own
    private(set) var replaying = false
    private var startedAt = Date.distantPast
    private var restarted: Int?          // v84: the reading the arrow started again; nil for a replay of a saved one
    /// the words Replay would read now; always the newest file (until v77 the first one found was kept for the app's whole life)
    var lastWords: String { newest().map(text) ?? "" }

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

    // every answer of GET /speaking, through MenuControls.heard: the end of the replay
    func tick(_ st: Speaking) {
        if replaying && !st.on && Date().timeIntervalSince(startedAt) > 2 { replaying = false }
        if replaying && restarted != nil && st.reading != restarted { replaying = false }   // the next one in the queue
    }

    // ONE click, ANY time (v72): hear the last message again. A second click while the repeat plays: stop.
    // v84: the last message is the newest one he has begun to hear, so while a reading is on it is THAT one: it starts
    // again from its first sentence (POST /speak/top), once, and the ones waiting behind it still follow.
    @objc func pressed() {
        let now = sync("/speaking").flatMap { try? JSONDecoder().decode(Speaking.self, from: $0) }
        if let st = now, st.on {
            if replaying && (restarted == nil || restarted == st.reading) { post("/speak/stop"); replaying = false; return }
            // nothing sounds yet ("making"): it is about to be read from its first sentence anyway
            if st.phase == "playing" { _ = sync("/speak/top", "{}"); restarted = st.reading; replaying = true; startedAt = Date() }
            return
        }
        if replaying { post("/speak/stop"); replaying = false; return }
        guard let r = newest(), !text(r).isEmpty else { return }
        restarted = nil
        stopNow()
        var body: [String: Any] = ["user": true, "from": "replay"]
        if available(r) {
            body["clips"] = clips(r).map { ["text": $0["text"] ?? "", "file": $0["file"] ?? "", "lang": $0["lang"] ?? "en"] }
        } else {
            body["text"] = text(r)                 // the saved audio is gone: read the words again
        }
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return }
        var q = URLRequest(url: URL(string: VOICE_URL + "/speak")!, timeoutInterval: 5)
        q.httpMethod = "POST"; q.httpBody = data; q.setValue("application/json", forHTTPHeaderField: "Content-Type")
        replaying = true; startedAt = Date()
        URLSession.shared.dataTask(with: q) { _, _, err in
            if err != nil { DispatchQueue.main.async { self.replaying = false } }
        }.resume()
    }

    // a synchronous stop, so the repeat is not queued behind a reading that began a moment ago (stopAndExit's pattern)
    private func stopNow() { _ = sync("/speak/stop", "{\"clear\": true}") }

    // one request to the voice server, waited for (1.5 s at most); body nil = GET
    private func sync(_ path: String, _ body: String? = nil) -> Data? {
        var r = URLRequest(url: URL(string: VOICE_URL + path)!, timeoutInterval: 1.5)
        if let body {
            r.httpMethod = "POST"; r.httpBody = Data(body.utf8)
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let done = DispatchSemaphore(value: 0)
        var out: Data?
        URLSession.shared.dataTask(with: r) { d, _, _ in out = d; done.signal() }.resume()
        _ = done.wait(timeout: .now() + 1.5)
        return out
    }
}
