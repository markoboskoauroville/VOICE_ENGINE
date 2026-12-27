import AppKit
import SQLite3

// v82 (27.12.2026, VD1), Marko: "build an app voice engines which you can actually nest under V ... it can run Speechify, it can run my
// Vox2Text, and it can now run Handy ... I am switching there which I'm using, and they all react to the same keyboard shortcut, F1."
// ONE ENGINE ALIVE = ONE ENGINE ON F1: each takes F1 only while it runs (Vox a Carbon hot key, Handy and Speechify an event tap), so
// choosing one quits the others first and then starts it. Coordinator's OneOfThree keeps the same rule for a start by hand
// (~/.mantra/dictation-apps.txt); then the choice here follows the newest. Right after the Mac starts the kept choice wins instead:
// Speechify is a Login Item and would take F1 every morning.
final class Dictation {
    static let shared = Dictation()
    struct Engine { let id: String, name: String, bundle: String, path: String }
    enum Failure: Error { case said(Int, String) }

    private static let env = ProcessInfo.processInfo.environment
    private static let test = env["VE_DICTATION_TEST"]            // a folder with stand-in apps (tests/test_dictation.py)
    private let engines: [Engine] = [("vox", "Vox to Txt", "com.mantra.voicetotext", "/Applications/Vox to Txt (Mantra).app"),
                                     ("handy", "Handy", "com.pais.handy", "/Applications/Handy.app"),
                                     ("speechify", "Speechify", "com.cliffweitzman.speechifymacagent", "/Applications/Speechify Voice AI.app")]
        .map { e in test.map { Engine(id: e.0, name: e.1, bundle: "test.mantra.dictation\(Api.shared.port).\(e.0)", path: "\($0)/\(e.0).app") }
                    ?? Engine(id: e.0, name: e.1, bundle: e.2, path: e.3) }
    private let handyStore = (test ?? HOME + "/Library/Application Support/com.pais.handy") + "/settings_store.json"
    private let lock = NSLock()
    private var switching = false, seen = Set<String>(), listening: pid_t = -1, startedAt = Date(), morning = false, watch: NSKeyValueObservation?

    private var chosen: String {
        get { PREFS.string(forKey: "dictationEngine") ?? "" }
        set { PREFS.set(newValue, forKey: "dictationEngine") }
    }
    private func apps(_ e: Engine) -> [NSRunningApplication] {
        NSWorkspace.shared.runningApplications.filter { $0.bundleIdentifier == e.bundle && !$0.isTerminated }
    }
    private func alive() -> [Engine] { engines.filter { !apps($0).isEmpty } }
    private func installed(_ e: Engine) -> Bool { FileManager.default.fileExists(atPath: e.path) }

    func start() {
        // the Mac has just started: this app lives within ten minutes of it (VE_DICTATION_BOOT: a test says so)
        morning = Self.env["VE_DICTATION_BOOT"] != nil || (Self.test == nil && ProcessInfo.processInfo.systemUptime < 600)
        watch = NSWorkspace.shared.observe(\.runningApplications) { [weak self] _, _ in self?.look(after: 2) }
        look(after: 3)
    }
    /// what runs now against the choice; waits a little, because one engine starting makes another one quit
    private func look(after s: TimeInterval) {
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + s) { [self] in
            lock.lock(); let busy = switching; lock.unlock()
            let now = alive()
            if busy { return }
            if morning, Date().timeIntervalSince(startedAt) < 180, !chosen.isEmpty {
                if now.map(\.id) != [chosen] { NSLog("[Dictation] the Mac has started: back to %@", chosen); _ = try? use(chosen) }
            } else if now.count == 1 {
                if now[0].id != chosen { chosen = now[0].id }
            } else if now.count > 1, let new = now.first(where: { !seen.contains($0.id) }) {      // opened by hand beside another: the newest stays
                _ = try? use(new.id)
            }
            lock.lock(); seen = Set(alive().map(\.id)); lock.unlock()
        }
    }

    // ---- which key each has in its own settings (nil = it could not be read)
    private func key(_ e: Engine) -> String? {
        switch e.id {
        case "vox": return UserDefaults(suiteName: e.bundle)?.string(forKey: "hotkey") ?? "F1"
        case "handy":
            let b = (((read(handyStore)?["settings"] as? [String: Any])?["bindings"] as? [String: Any])?["transcribe"] as? [String: Any])?["current_binding"] as? String
            return b == "fn+f1" ? "F1" : b ?? "its own key"
        default:
            guard let j = speechify(), let c = (j["dictation.handsFreeShortcut"] as? [String: Any])?["keyCombo"] as? [String: Any], let k = c["keyCode"] as? Int else { return nil }
            return k == 122 && c["modifiers"] as? Int == 0 ? "F1" : "another key"
        }
    }
    private func read(_ path: String) -> [String: Any]? {
        FileManager.default.contents(atPath: path).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }
    /// Speechify keeps its settings in a small database per account; only read, never written
    private func speechify() -> [String: Any]? {
        let fm = FileManager.default, root = HOME + "/Library/Application Support/com.cliffweitzman.speechifymacagent/storage"
        let files = Self.test.map { [$0 + "/app.db"] } ?? ((try? fm.contentsOfDirectory(atPath: root)) ?? []).filter { $0 != "anonymous" }.map { "\(root)/\($0)/app.db" }
        func age(_ p: String) -> Date { (try? fm.attributesOfItem(atPath: p))?[.modificationDate] as? Date ?? .distantPast }
        guard let f = files.max(by: { age($0) < age($1) }) else { return nil }
        var db: OpaquePointer?, q: OpaquePointer?
        defer { sqlite3_finalize(q); sqlite3_close(db) }
        guard sqlite3_open_v2(f, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              sqlite3_prepare_v2(db, "select settings_json from user_profile_settings_snapshot limit 1", -1, &q, nil) == SQLITE_OK,
              sqlite3_step(q) == SQLITE_ROW, let t = sqlite3_column_text(q, 0) else { return nil }
        return try? JSONSerialization.jsonObject(with: Data(String(cString: t).utf8)) as? [String: Any]
    }
    /// Handy reads its file at its start only, so this is done while it is not running. "fn+f1": the F1 key itself carries the fn
    /// flag on a Mac and Handy compares it exactly; a plain "f1" would never answer.
    private func handyOnF1() {
        guard key(engines[1]) != "F1" else { return }
        var all = read(handyStore) ?? [:], s = all["settings"] as? [String: Any] ?? [:], b = s["bindings"] as? [String: Any] ?? [:]
        var t = b["transcribe"] as? [String: Any] ?? ["id": "transcribe", "name": "Transcribe", "description": "Converts your speech into text.", "default_binding": "option+space"]
        t["current_binding"] = "fn+f1"; b["transcribe"] = t; s["bindings"] = b; all["settings"] = s
        try? FileManager.default.createDirectory(atPath: (handyStore as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        if let d = try? JSONSerialization.data(withJSONObject: all, options: [.prettyPrinted, .sortedKeys]) { try? d.write(to: URL(fileURLWithPath: handyStore), options: .atomic) }
    }

    /// Handy takes its shortcut only when it has Microphone and Accessibility, and then writes one line in its log (times in UTC)
    private func handyListens(_ e: Engine) -> Bool {
        guard let a = apps(e).first else { return false }
        lock.lock(); let known = listening == a.processIdentifier; lock.unlock()
        if known { return true }
        let path = (Self.test ?? HOME + "/Library/Logs/com.pais.handy") + "/handy.log"
        guard let h = FileHandle(forReadingAtPath: path) else { return false }
        defer { try? h.close() }
        let end = (try? h.seekToEnd()) ?? 0; try? h.seek(toOffset: end > 400_000 ? end - 400_000 : 0)
        let text = String(decoding: (try? h.readToEnd()) ?? Data(), as: UTF8.self)
        guard let line = text.split(separator: "\n").last(where: { $0.contains("Shortcuts initialized successfully") }) else { return false }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "'['yyyy-MM-dd']['HH:mm:ss']'"
        guard let at = f.date(from: String(line.prefix(22))), at.addingTimeInterval(1) >= a.launchDate ?? .distantPast else { return false }
        lock.lock(); listening = a.processIdentifier; lock.unlock()
        return true
    }

    // ---- the door
    var json: [String: Any] {
        let now = Set(alive().map(\.id))
        let rows: [[String: Any]] = engines.map { e in
            let k = key(e), there = installed(e), waits = e.id == "handy" && now.contains(e.id) && !handyListens(e)
            var r: [String: Any] = ["id": e.id, "name": e.name, "installed": there, "running": now.contains(e.id), "key": k ?? "", "f1": now.contains(e.id) && k == "F1" && !waits]
            if !there { r["why"] = "Not installed" }
            else if waits { r["why"] = "Does not hear F1 yet: allow Microphone and Accessibility in its window" }
            else if k == nil { r["why"] = "Its key could not be read: set F1 in its own settings" }
            else if e.id != "handy", k != "F1" { r["why"] = "Its key is \(k!): set F1 in its own settings" }      // Handy's is set at the switch
            return r
        }
        lock.lock(); let s = switching; lock.unlock()
        return ["engine": now.count == 1 && !s ? now.first! : chosen, "switching": s, "engines": rows]
    }

    /// quits the others, starts this one; when it does not start, the one before comes back: he is never left without dictation
    func use(_ id: String) throws -> Bool {
        guard let e = engines.first(where: { $0.id == id }) else { throw Failure.said(400, "engine: vox, handy or speechify") }
        guard installed(e) else { throw Failure.said(409, "\(e.name) is not installed") }
        lock.lock()
        if switching { lock.unlock(); throw Failure.said(409, "Still switching, one moment") }
        switching = true; lock.unlock()
        defer { lock.lock(); switching = false; lock.unlock(); look(after: 2) }
        let before = alive()
        if before.map(\.id) == [id] { chosen = id; return true }
        if before.contains(where: { $0.id == "vox" }), id != "vox", voxBusy() { throw Failure.said(409, "Vox to Txt is taking a dictation now") }
        for o in before where o.id != id { quit(o) }
        if let still = alive().first(where: { $0.id != id }) { throw Failure.said(503, "\(still.name) did not quit") }
        if id == "handy", apps(e).isEmpty { handyOnF1() }
        if open(e) { chosen = id; return true }
        if let b = before.first(where: { $0.id != id }) { _ = open(b) }
        throw Failure.said(503, "\(e.name) did not start")
    }
    private func voxBusy() -> Bool {
        guard Self.test == nil, let d = try? Data(contentsOf: URL(string: "http://127.0.0.1:8865/debug/state")!),
              let s = (try? JSONSerialization.jsonObject(with: d) as? [String: Any])?["state"] as? String else { return false }
        return s != "idle"
    }
    private func wait(_ s: TimeInterval, _ ok: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(s)
        while !ok() { if Date() > end { return false }; usleep(100_000) }
        return true
    }
    private func quit(_ e: Engine) {
        apps(e).forEach { $0.terminate() }
        if !wait(5, { apps(e).isEmpty }) { apps(e).forEach { $0.forceTerminate() }; _ = wait(2) { apps(e).isEmpty } }
    }
    private func open(_ e: Engine) -> Bool {
        let c = NSWorkspace.OpenConfiguration(); c.activates = false; c.addsToRecentItems = false
        NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: e.path), configuration: c) { _, err in if let err { NSLog("[Dictation] %@: %@", e.name, "\(err)") } }
        return wait(10) { !apps(e).isEmpty }
    }
}
