import AppKit

// v80 (27.12.2026, VV5), Marko: "As with any of my apps, you're building API door, API door built to the V."
// THE API DOOR, 127.0.0.1:8987 (API.md). Everything the mini web page does is a call here, and nothing else changes a setting:
// the page, a session and the tests use one path. The settings are ONE table (`all`): the page draws itself from it, so a new
// setting is one new line here. The voice itself stays with MANTRA_VOICE (:8837), the outputs with its tools/voiceout.py.
let VOICEOUT = ProcessInfo.processInfo.environment["VE_VOICEOUT"] ?? HOME + "/Developer/MANTRA_VOICE/tools/voiceout.py"

/// one setting: where it is read and written, and what the page needs to draw it
struct Setting {
    enum Kind { case toggle, range(Double, Double, Double, String), choice([(String, Any)]), colour([(String, String)]) }
    let key: String, group: String, label: String, kind: Kind
    var why = ""                    // not empty: cannot be changed now, and the reason
    let get: () -> Any
    let set: (Any) -> Bool

    /// the value as this setting takes it, nil = not a value for it; a number past the end is held at the end
    func clean(_ v: Any) -> Any? {
        func isBool(_ x: Any) -> Bool { CFGetTypeID(x as CFTypeRef) == CFBooleanGetTypeID() }
        switch kind {
        case .toggle: return isBool(v) ? v as? Bool : nil
        case .range(let lo, let hi, _, _): return isBool(v) ? nil : (v as? NSNumber).map { min(hi, max(lo, $0.doubleValue)) }
        case .choice(let o): return o.first { ($0.1 as? NSObject) == (v as? NSObject) }?.1
        case .colour(let o): return o.first { $0.1 == v as? String }?.1
        }
    }
    var json: [String: Any] {
        var j: [String: Any] = ["key": key, "group": group, "label": label, "value": get()]
        if !why.isEmpty { j["why"] = why }
        switch kind {
        case .toggle: j["kind"] = "switch"
        case .range(let lo, let hi, let step, let unit): j["kind"] = "range"; j["min"] = lo; j["max"] = hi; j["step"] = step; j["unit"] = unit
        case .choice(let o): j["kind"] = "choice"; j["options"] = o.map { ["name": $0.0, "value": $0.1] }
        case .colour(let o): j["kind"] = "colour"; j["options"] = o.map { ["name": $0.0, "value": $0.1] }
        }
        return j
    }
}

final class Api {
    static let shared = Api()
    let port = UInt16(ProcessInfo.processInfo.environment["VE_DOOR_PORT"] ?? "") ?? 8987
    private lazy var door = Door(port: port) { [weak self] r in self?.answer(r) ?? Answer(404, [:]) }
    private let lock = NSLock(), out = DispatchQueue(label: "outputs")
    private var outputs: [[String: Any]] = [], outputsAt = Date.distantPast, scanning = false
    private var closing = false, drawn = false

    func start() { door.start(); scan() }
    func pageClosed() { lock.lock(); drawn = false; lock.unlock() }

    // ---- the voice server
    private func voice(_ path: String, _ body: [String: Any]? = nil) -> [String: Any]? {
        var r = URLRequest(url: URL(string: VOICE_URL + path)!, timeoutInterval: 3)
        if let body {
            r.httpMethod = "POST"; r.httpBody = try? JSONSerialization.data(withJSONObject: body)
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        var got: [String: Any]?; let done = DispatchSemaphore(value: 0)
        URLSession.shared.dataTask(with: r) { d, _, _ in
            got = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }; done.signal()
        }.resume()
        done.wait()
        return got
    }

    // ---- where it speaks: voiceout's list (it probes the phones, so it runs behind and the last answer stands meanwhile)
    @discardableResult private func voiceout(_ args: [String]) -> Bool {
        out.sync {
            let p = Process(), pipe = Pipe()
            p.executableURL = URL(fileURLWithPath: PYTHON); p.arguments = [VOICEOUT] + args + ["--json"]
            p.standardOutput = pipe; p.standardError = FileHandle.nullDevice
            guard (try? p.run()) != nil else { return false }
            let d = pipe.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
            guard p.terminationStatus == 0, let rows = try? JSONSerialization.jsonObject(with: d) as? [[String: Any]] else { return false }
            lock.lock(); outputs = rows; outputsAt = Date(); lock.unlock()
            return true
        }
    }
    private func scan(olderThan s: TimeInterval = 0) {
        lock.lock(); let go = !scanning && Date().timeIntervalSince(outputsAt) > s; if go { scanning = true }; lock.unlock()
        guard go else { return }
        DispatchQueue.global(qos: .utility).async { self.voiceout(["scan"]); self.lock.lock(); self.scanning = false; self.lock.unlock() }
    }
    private func targets() -> [[String: Any]] {
        lock.lock(); let rows = outputs; lock.unlock()
        var list: [[String: Any]] = rows.map { r in
            let up = r["up"] as? Bool ?? false, id = r["id"] as? String ?? ""
            var t: [String: Any] = ["id": id, "name": id == "mac" ? "This Mac" : (r["name"] as? String ?? id).capitalized, "on": r["on"] as? Bool ?? false, "up": up]
            if !up { t["why"] = "Not reached: the phone is off, not on Tailscale or Wi-Fi, or Termux is closed" }
            return t
        }
        if !rows.isEmpty, !list.contains(where: { $0["id"] as? String == "pixel1" }) {
            list.insert(["id": "pixel1", "name": "Pixel 1", "on": false, "up": false, "why": "Not set up: this Mac has no address for it and it has no voice program yet"], at: 1)
        }
        return list
    }
    private func setTarget(_ id: String, _ on: Bool) -> Answer {
        func row() -> [String: Any]? { targets().first { $0["id"] as? String == id } }
        guard row() != nil else { return Answer(404, ["ok": false, "error": "no such target"]) }
        if on, row()?["up"] as? Bool != true { voiceout(["scan"]) }            // it may have come back since the last look
        if on, let r = row(), r["up"] as? Bool != true { return Answer(409, ["ok": false, "error": r["why"] ?? "not reached"]) }
        return voiceout([on ? "on" : "off", id]) ? Answer(200, ["ok": true, "targets": targets()]) : Answer(500, ["ok": false, "error": "voiceout did not answer"])
    }

    // ---- the settings
    private func sub<T>(_ key: String, _ group: String, _ label: String, _ kind: Setting.Kind, _ path: WritableKeyPath<SubtitleSettings, T>) -> Setting {
        Setting(key: key, group: group, label: label, kind: kind, get: { SubtitleSettings.load()[keyPath: path] }, set: { v in
            guard let v = v as? T else { return false }
            DispatchQueue.main.sync { var c = SubtitleSettings.load(); c[keyPath: path] = v; c.save() }     // one writer at a time
            return true
        })
    }
    private func all(_ voices: [String: Any]?, _ volume: [String: Any]?, _ speaking: [String: Any]?) -> [Setting] {
        let cur = voices?["current"] as? [String: Any] ?? [:], off = voices == nil ? "The voice server is stopped" : ""
        let engine = cur["engine"] as? String ?? "", clone = engine == "beatrice" ? "Used only with the cloned voice" : off
        let names = (voices?["voices"] as? [[String: Any]] ?? []).compactMap { v in (v["name"] as? String).map { (v["label"] as? String ?? $0, $0 as Any) } }
        let models = (voices?["models"] as? [[String: Any]] ?? []).filter { $0["downloaded"] as? Bool == true }.compactMap { m in (m["key"] as? String).map { ($0, $0 as Any) } }
        let post: (String, String) -> (Any) -> Bool = { path, key in { v in self.voice(path, [key: v])?["ok"] as? Bool == true } }
        let letters = [("Orange", "#E8A33D"), ("White", "#FFFFFF"), ("Yellow", "#F5E663"), ("Sand", "#F2DDB4"), ("Green", "#33D17A"), ("Cyan", "#7FDBFF")]
        let word = [("Red", "#FF3B30"), ("White", "#FFFFFF"), ("Yellow", "#F5E663"), ("Orange", "#E8A33D"), ("Green", "#33D17A"), ("Cyan", "#7FDBFF")]
        let marker = [("None", ""), ("Yellow", "#F5E663"), ("Red", "#FF3B30"), ("White", "#FFFFFF"), ("Black", "#000000")]
        return [
            Setting(key: "engine", group: "voice", label: "Voice from", kind: .choice([("Speechify", "beatrice"), ("Cloned voice", "clone")]), why: off, get: { engine }, set: post("/current", "engine")),
            Setting(key: "speed", group: "voice", label: "Speed", kind: .range(0.8, 1.6, 0.1, "×"), why: off, get: { speaking?["speed"] ?? 1 }, set: post("/speak/rate", "rate")),
            Setting(key: "volume", group: "voice", label: "Volume", kind: .range(-60, 12, 1, "dB"), why: off, get: { volume?["db"] ?? 0 }, set: post("/volume", "db")),
            Setting(key: "voice", group: "voice", label: "Cloned voice", kind: .choice(names), why: clone, get: { cur["voice"] ?? "" }, set: post("/current", "voice")),
            Setting(key: "model", group: "voice", label: "Cloning model", kind: .choice(models), why: clone, get: { cur["model"] ?? "" }, set: post("/current", "model")),
            Setting(key: "duck", group: "targets", label: "Lower other sound while it speaks", kind: .toggle, get: { OtherSound.enabled }, set: { OtherSound.enabled = $0 as! Bool; return true }),
            sub("subtitles", "subtitles", "Show subtitles", .toggle, \.subtitles),
            sub("size", "subtitles", "Letter size", .range(2, 14, 0.5, "%"), \.size),
            sub("bold", "subtitles", "Bold", .toggle, \.bold),
            sub("colour", "subtitles", "Letters", .colour(letters), \.colour),
            sub("word", "subtitles", "Spoken word", .colour(word), \.word),
            sub("wordbg", "subtitles", "Marker behind it", .colour(marker), \.wordbg),
            sub("offset", "subtitles", "Word lit earlier or later", .range(-400, 400, 10, "ms"), \.offset),
            sub("linger", "subtitles", "Stays after the voice", .choice([("2 s", 2.0), ("30 s", 30.0), ("2 min", 120.0), ("10 min", 600.0)]), \.linger),
            sub("alwaysOn", "subtitles", "Last sentence always stays", .toggle, \.alwaysOn),
            sub("benq", "place", "BenQ, whole width", .toggle, \.benq),
            Setting(key: "position", group: "place", label: "Height", kind: .choice([("Top", "top"), ("Middle", "middle"), ("Bottom", "bottom")]),
                    get: { SubPos.load() == nil ? SubtitleSettings.load().position : "" },       // "" = where he dragged it
                    set: { v in DispatchQueue.main.sync {
                        for k in ["subCX", "subCY", "subDisplay"] { PREFS.removeObject(forKey: k) }
                        var c = SubtitleSettings.load(); c.ypos = -1; c.position = v as! String; c.save(); SubtitleEngine.shared.rebuild()
                    }; return true }),
            sub("column", "place", "Column width", .range(20, 100, 0.1, "%"), \.column),
            sub("band", "place", "Background solid", .range(0, 100, 1, "%"), \.band),
            sub("grey", "place", "Background light", .range(0, 60, 1, "%"), \.grey),
            sub("bandmain", "place", "Background on the main screen", .toggle, \.bandmain),
            Setting(key: "pin", group: "engine", label: "Keep this page open", kind: .toggle, get: { PREFS.bool(forKey: "pagePinned") }, set: { PREFS.set($0 as! Bool, forKey: "pagePinned"); return true }),
        ]
    }
    private func settings() -> [Setting] { all(voice("/voices"), voice("/volume"), voice("/speaking")) }

    private func state() -> Answer {
        let v = voice("/voices"), s = v == nil ? nil : voice("/speaking"), vol = v == nil ? nil : voice("/volume")
        scan(olderThan: 20)
        let (last, replaying, open) = DispatchQueue.main.sync { (ReplayLast.shared.lastWords, ReplayLast.shared.replaying, VoicePage.shared.isOpen) }
        lock.lock(); let c = closing, d = drawn; lock.unlock()
        return Answer(200, ["ok": true, "version": VERSION, "on": GlobalVoice.fileOn(), "closing": c, "last": last, "replaying": replaying,
            "queue": s?["queue"] ?? 0, "speaking": s?["on"] ?? false, "from": s?["from"] ?? "",
            "server": ["up": v != nil, "cloned": v?["server"] ?? false], "page": ["open": open, "ready": d],
            "targets": targets(), "dictation": Dictation.shared.json, "settings": all(v, vol, s).map(\.json)])
    }

    private func file(_ name: String, _ type: String) -> Answer {
        guard let u = Bundle.main.resourceURL?.appendingPathComponent("web/" + name), let d = try? Data(contentsOf: u) else { return Answer(404, ["ok": false]) }
        return Answer(file: d, type: type)
    }

    func answer(_ r: Door.Request) -> Answer {
        let own = ["127.0.0.1:\(port)", "localhost:\(port)"]
        guard own.contains(r.host), r.origin.isEmpty || own.contains(where: { r.origin == "http://" + $0 }) else { return Answer(403, ["ok": false, "error": "only this Mac's own page"]) }
        let ok = Answer(200, ["ok": true])
        if r.method == "GET" {
            switch r.path {
            case "/": return file("index.html", "text/html; charset=utf-8")
            case "/mantra.css", "/panels.css": return file(String(r.path.dropFirst()), "text/css; charset=utf-8")
            case "/panels.js": return file("panels.js", "text/javascript; charset=utf-8")
            case "/health": return Answer(200, ["ok": true, "app": APP_NAME, "version": VERSION])
            case "/state": return state()
            case "/dictation": return Answer(200, Dictation.shared.json.merging(["ok": true]) { a, _ in a })
            default: return Answer(404, ["ok": false, "error": "no such address"])
            }
        }
        guard r.method == "POST" else { return Answer(404, ["ok": false]) }
        let on = r.json["on"] as? Bool
        switch r.path {
        case "/on", "/off", "/toggle":
            DispatchQueue.main.sync { let g = GlobalVoice.shared; g.read(); g.set(r.path == "/toggle" ? !g.on : r.path == "/on") }
            return Answer(200, ["ok": true, "on": GlobalVoice.fileOn()])
        case "/replay":
            DispatchQueue.main.sync { ReplayLast.shared.pressed() }
            return ok
        case "/queue/clear":
            guard let a = voice("/speak/queue/clear", [:]) else { return Answer(503, ["ok": false, "error": "The voice server is stopped"]) }
            return Answer(200, ["ok": true, "cleared": a["cleared"] ?? 0])
        case "/hear":
            guard voice("/speak", ["text": "Marko, this is how I sound now.", "here": true, "user": true]) != nil else { return Answer(503, ["ok": false, "error": "The voice server is stopped"]) }
            return ok
        case "/subtitle/test":
            DispatchQueue.main.async { SubtitleEngine.shared.test("Marko, this is how I will be written while I speak to you.", 4) }
            return ok
        case "/set":
            let table = settings()
            var todo: [(Setting, Any)] = []
            for (k, v) in r.json {                                     // all are looked at first: one bad value changes nothing
                guard let s = table.first(where: { $0.key == k }) else { return Answer(400, ["ok": false, "error": "no setting \(k)"]) }
                guard let c = s.clean(v) else { return Answer(400, ["ok": false, "error": "\(k) does not take this value"]) }
                todo.append((s, c))
            }
            for (s, c) in todo where !s.set(c) { return Answer(503, ["ok": false, "error": "\(s.key) was not taken"]) }
            return ok
        case "/target":
            guard let id = r.json["id"] as? String, let on else { return Answer(400, ["ok": false, "error": "id and on"]) }
            return setTarget(id, on)
        case "/dictation":
            guard let id = r.json["engine"] as? String else { return Answer(400, ["ok": false, "error": "engine: vox, handy or speechify"]) }
            do { _ = try Dictation.shared.use(id); return Answer(200, Dictation.shared.json.merging(["ok": true]) { a, _ in a }) }
            catch Dictation.Failure.said(let code, let words) { return Answer(code, ["ok": false, "error": words]) }
            catch { return Answer(503, ["ok": false, "error": "\(error)"]) }
        case "/targets/scan": voiceout(["scan"]); return Answer(200, ["ok": true, "targets": targets()])
        case "/server":
            guard let on else { return Answer(400, ["ok": false, "error": "on: true or false"]) }
            if on { Switch.startNow() } else { Switch.stopNow() }      // off: this app ends 8 s later too (Owner)
            return ok
        case "/page":
            guard let open = r.json["open"] as? Bool else { return Answer(400, ["ok": false, "error": "open: true or false"]) }
            DispatchQueue.main.sync { open ? VoicePage.shared.open(on: r.json["panel"] as? String) : VoicePage.shared.close() }
            return ok
        case "/page/ready": lock.lock(); drawn = true; lock.unlock(); return ok
        case "/update": return Answer(200, ["ok": true, "message": Updater.updateNow()])
        case "/quit":
            lock.lock(); closing = true; lock.unlock()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { NSApp.terminate(nil) }
            return Answer(200, ["ok": true, "closing": true])
        default: return Answer(404, ["ok": false, "error": "no such address"])
        }
    }
}
