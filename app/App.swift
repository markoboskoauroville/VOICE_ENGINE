// VOICE ENGINE (Mantra): the voice of the whole Mac in one app, its switch, its voice and its subtitles.
// v20 (Marko, 1.11.2026: "Please unite both applications into one. Voice of Claude Mantra and Claude to Marko Voice Mantra
// should be one app ... we need to call it voice engine ... We need to call what's appearing on the on the screen
// subtitles ... I don't understand this control panel. So the band on the big screen. this confusing word"): Voice of
// Claude's switch (start / stop MANTRA_VOICE through launchd, its three parts RUNNING / STOPPED) is the first row here;
// the controls are named for what they do (SUBTITLES, BACKGROUND, MAIN SCREEN); "OFF, ANSWERS NOT READ" is gone (it fed
// only the Stop hook subtitle_answer.py, taken out on 31.10.2026). Before v20 this app was Claude to Marko Voice.
//
// v65 (30.11.2026, Marko: "while it talks that it ducks the audio currently playing, same as our transcription app has"): THE DUCK, Duck.swift. While she speaks every other sound on the default output goes 20 dB down (a CoreAudio process tap without the voice, played again quieter), back in 1 s after the last reading; the Mac's volume is never touched. LOWER OTHER SOUND ON / OFF in the SPEAKERS tab (UserDefaults duckOthers, on by default), AX buttons duck-on / duck-off.
// v63 (17.11.2026): the count "(N)" of waiting readings at the end of the main window's first row and of the band's keys (QUEUE_N / queueText() in Subtitle.swift, one source).
// v64 (21.11.2026, Marko: "put the voice engine switch on off. And then all session speaks or all sessions are quiet. Very simple. I am missing the button at the top"): ONE button at the very top, VOICE ENGINE ON (green) / VOICE ENGINE OFF (grey), AX button `voice-engine-switch`. It reads and writes ~/.mantra/voice_engine_state ("on" / "off", missing = on), the file langsay, phonesay and MANTRA_VOICE POST /speak obey; it follows `voiceengine on|off` from a terminal within a second; switching off also stops the reading and empties the queue. The app being open or closed changes nothing, the file rules. The old ON / OFF row (the server process) stays, its label is now SERVER.
// v62 (17.11.2026): CLEAR QUEUE (N) next to ON/OFF in the main window (Switch.clearQueue, SwitchRow), POST /speak/queue/clear; one place only (the v61 key on the subtitle band is gone).
// v50 (14.11.2026, Marko: "when it is talking, the message at the top to be written, not read ... where from is this talk coming? ... the session name, so I know who is talking"): the subtitle band (the player: PREVIOUS, PAUSE, NEXT ... STOP) shows (SOURCE) at its top, from GET /speaking `from` (POST /speak `from`, langsay sends the Claude Code session name); never spoken. And it now asks to update at start (Updater.swift).
// v26 (2.11.2026): the order ▶ ■ SUB. v25: SUB beside ▶ ■ turns the subtitles on/off, off by default. v24: no blob; while she reads ▶ (pause/play) and ■ (stop) stand in the menu bar (MenuControls.swift). v23: a stuck GET /speaking poll is dropped after 3 s, so the blob (✕ stops her) always comes. v22: the notice as wide as its words. v21 (1.11.2026): a held reading says why under the blob, with READ ANYWAY (Blob.swift showHeld); the engine holds
// only for Voice to Text (Mantra) and Speechify listening to him (MANTRA_VOICE voiced.py MicGuard.LISTENERS).
//
// CLAUDE TO MARKO VOICE (until v19): the speaking subtitle and its settings.
// Marko, 3.10.2026: "In the star menu you can call it Claude to Marko voice, and then I can adjust parameters of
// this subtitle display"; "any settings are now Swift applications, and this is the rule."
// v8 (13.10.2026, "no more Lua, only Swift"): the subtitle itself is drawn by this app (Subtitle.swift), no longer by
// the star's voice.lua. The app is the engine for as long as it runs; this window, opened on demand (at launch and
// at every reopen), writes ~/.config/subtitle.json and shows a preview on the screens after every change.
import SwiftUI
import AppKit

// v19 (31.10.2026, Marko: "Each needs to have the same user interface elements. On, off and top. Please build it in
// every application."): TOP on the settings window's ON / OFF row before the ✕, orange = the window stays above every
// other window (NSWindow.level .floating), kept in UserDefaults "onTop" and applied when the window opens; TOP and ✕
// are Accessibility buttons `top`, `close`. ON / OFF themselves are left as they were. Answer Claude (Mantra) got its
// own first row: ON OFF · ANSWER CLAUDE · TOP ✕ (reply/main.swift).
// v74 (23.12.2026, VE1): the app ending (a quit event, STOP on the band, an update, its own relaunch) never stops the
// voice server; only the OFF switch (Switch.stop), `--off` and `voicectl stop` do. Test: tests/test_quit_keeps_server.py
// v76 (27.12.2026, VV1): the letter V in the menu bar, green = voice on, white = off (v77: orange / gray), a click switches (VoiceLetter.swift).
// Test: tests/test_letter_v.py (VE_STATE_FILE and VE_VOICE_URL point a test copy at its own switch file and server).
// v78 (27.12.2026, VV3): one standing menu-bar item, the V: a press switches and opens a drop-down with Replay the last talk
// (VoiceMenu.swift, ReplayLast.swift); `voiceengine say en|hr "text"`: on, speak to the end, off. Tests: test_letter_v.py, test_say.py.
// v79 (27.12.2026, VV4): the V stands right of Macro Recorder's item, so a macro can click it. Test: test_letter_v.py --clicks.
let VERSION = 79
let APP_NAME = "Voice Engine (Mantra)"

struct SubtitleSettings: Codable, Equatable {
    var size: Double = 6.0          // letter height, % of the screen's height
    var colour: String = "#E8A33D"  // the letters
    var band: Double = 62           // the grey band's opacity, %
    var grey: Double = 18           // the band's grey, % white
    var position: String = "middle" // middle, bottom, top
    var bold: Bool = false
    var word: String = "#FF3B30"    // v2: the word being said (MA Reader web's word highlight)
    var wordbg: String = ""         // v2: a block behind that word, "" for none
    var linger: Double = 2          // v2: seconds the last sentence stays after the voice ends; 0 = until clicked (v3); 2 s by default (Marko, 13.10.2026)
    var offset: Double = 0          // v2: ms, the highlight earlier (−) or later (+) than the voice
    var bandmain: Bool = true       // v7: the band on the main (big) screen; off = letters only there (Marko, 13.10.2026)
    var subtitles: Bool = true      // v10: the blob's CC, the subtitle on or off (Marko, 19.10.2026)
    var voice: Bool = true          // v13: THE VOICE ENGINE ON / OFF; off, the Stop hook reads no answer (Marko, 19.10.2026)
    var alwaysOn: Bool = false      // v67 made it true; v68 (Marko, 14.12.2026: "When you read to the end, subtitles go by themselves. They are stuck on the screen"): false, the band lingers `linger` s and goes
    var benq: Bool = true           // v67: the subtitle on the BenQ (the external display), the whole width, at the bottom; no BenQ: the built-in screen, whole width
    var column: Double = 38.2       // v43: the text and the keys live in one centred column, this % of the screen's width (the golden minor part; Marko, 13.11.2026)
    var ypos: Double = -1           // v18: where he dragged the band, its centre as a fraction of the screen's height from
                                    // the bottom (0..1); -1 = `position` decides (Marko, 31.10.2026)

    init() {}
    // a file from an older version lacks the new keys: each one missing takes its default
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        let z = SubtitleSettings()
        size = (try? c.decode(Double.self, forKey: .size)) ?? z.size
        colour = (try? c.decode(String.self, forKey: .colour)) ?? z.colour
        band = (try? c.decode(Double.self, forKey: .band)) ?? z.band
        grey = (try? c.decode(Double.self, forKey: .grey)) ?? z.grey
        position = (try? c.decode(String.self, forKey: .position)) ?? z.position
        bold = (try? c.decode(Bool.self, forKey: .bold)) ?? z.bold
        word = (try? c.decode(String.self, forKey: .word)) ?? z.word
        wordbg = (try? c.decode(String.self, forKey: .wordbg)) ?? z.wordbg
        linger = (try? c.decode(Double.self, forKey: .linger)) ?? z.linger
        offset = (try? c.decode(Double.self, forKey: .offset)) ?? z.offset
        bandmain = (try? c.decode(Bool.self, forKey: .bandmain)) ?? z.bandmain
        subtitles = (try? c.decode(Bool.self, forKey: .subtitles)) ?? z.subtitles
        voice = (try? c.decode(Bool.self, forKey: .voice)) ?? z.voice
        ypos = (try? c.decode(Double.self, forKey: .ypos)) ?? z.ypos
        column = (try? c.decode(Double.self, forKey: .column)) ?? z.column
        alwaysOn = (try? c.decode(Bool.self, forKey: .alwaysOn)) ?? z.alwaysOn
        benq = (try? c.decode(Bool.self, forKey: .benq)) ?? z.benq
    }

    static let file = URL(fileURLWithPath: NSHomeDirectory() + "/.config/subtitle.json")
    static func load() -> SubtitleSettings {
        guard let d = try? Data(contentsOf: file), let s = try? JSONDecoder().decode(SubtitleSettings.self, from: d) else { return SubtitleSettings() }
        return s
    }
    func save() {
        try? FileManager.default.createDirectory(at: Self.file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let d = try? e.encode(self) { try? d.write(to: Self.file, options: .atomic) }
    }
}

// the CAMERA language: words, orange on, grey off, amber the value
let ORANGE = Color(red: 0xE9/255, green: 0x85/255, blue: 0x3B/255)   // v77: on = the kit's copper #e9853b, off = GREY
let GREY = Color(red: 0x7A/255, green: 0x80/255, blue: 0x87/255)
let AMBER = Color(red: 0xE8/255, green: 0xA3/255, blue: 0x3D/255)
let INK = Color(red: 0x0B/255, green: 0x0D/255, blue: 0x10/255)
let SAND = Color(red: 0xF2/255, green: 0xDD/255, blue: 0xB4/255)

func colour(_ hex: String) -> Color {
    let h = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
    let v = UInt32(h, radix: 16) ?? 0xE8A33D
    return Color(red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255)
}

let WORD_SWATCHES: [(String, String)] = [("RED", "#FF3B30"), ("WHITE", "#FFFFFF"), ("YELLOW", "#F5E663"), ("ORANGE", "#E8A33D"), ("GREEN", "#33D17A"), ("CYAN", "#7FDBFF")]
let BG_SWATCHES: [(String, String)] = [("NONE", ""), ("YELLOW", "#F5E663"), ("RED", "#FF3B30"), ("WHITE", "#FFFFFF"), ("BLACK", "#000000")]
let SWATCHES: [(String, String)] = [("ORANGE", "#E8A33D"), ("WHITE", "#FFFFFF"), ("YELLOW", "#F5E663"), ("SAND", "#F2DDB4"), ("GREEN", "#33D17A"), ("CYAN", "#7FDBFF")]

final class Model: ObservableObject {
    @Published var s = SubtitleSettings.load() { didSet { if s != oldValue && !outside { var t = s; if s.ypos == oldValue.ypos { t.ypos = SubtitleSettings.load().ypos }; t.save();   /* v45: a stale copy never overwrites the position dragged since */ if s.voice == oldValue.voice { schedulePreview() } } } }
    private var pending: DispatchWorkItem?
    private var outside = false
    private var watch: Timer?
    // the − and + on the subtitle itself change the same file: the window follows it, without a preview of its own
    init() {
        watch = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let f = SubtitleSettings.load()
            if f != self.s { self.outside = true; self.s = f; self.outside = false }
        }
    }
    func schedulePreview() {
        pending?.cancel()
        let w = DispatchWorkItem { Self.preview() }
        pending = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: w)
    }
    static func preview() {
        SubtitleEngine.shared.test("Marko, this is how I will be written while I speak to you.", 4)
    }
}

struct Word: View {
    let text: String; let on: Bool; let action: () -> Void
    var body: some View {
        Text(text).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(on ? ORANGE : GREY)
            .padding(.horizontal, 6).padding(.vertical, 4).contentShape(Rectangle()).onTapGesture(perform: action)
    }
}

struct Row<Content: View>: View {
    let name: String; let value: String; @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name).font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(GREY)
                Spacer()
                Text(value).font(.system(size: 15, weight: .bold, design: .monospaced)).foregroundColor(AMBER)
            }
            content
        }
    }
}

struct Swatches: View {
    let list: [(String, String)]; @Binding var value: String
    var body: some View {
        HStack(spacing: 10) {
            ForEach(list, id: \.1) { sw in
                ZStack {
                    if sw.1.isEmpty { Circle().stroke(GREY, lineWidth: 1.5); Text("—").foregroundColor(GREY) }
                    else { Circle().fill(colour(sw.1)) }
                }
                .frame(width: 26, height: 26)
                .overlay(Circle().stroke(value == sw.1 ? ORANGE : Color.clear, lineWidth: 3).padding(-4))
                .onTapGesture { value = sw.1 }
            }
        }.padding(.vertical, 4)
    }
}

// 0 is forever: the subtitle stays until a click on its text (Marko, 3.10.2026: "for now it's forever")
func lingerName(_ v: Double) -> String { v <= 0 ? "AT ONCE" : v >= 60 ? "\(Int(v / 60)) MIN" : "\(Int(v)) S" }

struct BigKey: View {
    let text: String; let action: () -> Void
    var body: some View {
        Text(text).font(.system(size: 34, weight: .regular)).foregroundColor(SAND)
            .frame(width: 54, height: 44).contentShape(Rectangle()).onTapGesture(perform: action)
    }
}

// THE ENGINE (v6). Marko, 13.10.2026: "there must also be options for which engine to use. Now we can add the original
// Speechify engine to talk with me". The choice lives in MANTRA_VOICE (~/.voice/voice.json) and is changed only
// through its API (API.md): GET /voices for the list and the current one, POST /current to change it. Beatrice is
// the Speechify voice (paid); CLONE is one of the cloned voices. The app never starts the voice: off, it says so.
let VOICE_API = "http://127.0.0.1:8837"

final class Engine: ObservableObject {
    @Published var up = false
    @Published var engine = ""          // "clone" or "beatrice"
    @Published var voice = ""
    @Published var voices: [String] = []
    @Published var busy = false
    private var timer: Timer?
    init() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.refresh() }
    }
    func refresh() {
        var r = URLRequest(url: URL(string: VOICE_API + "/voices")!); r.timeoutInterval = 2
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let j = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            DispatchQueue.main.async {
                guard let j = j else { self.up = false; return }
                self.up = true
                let cur = j["current"] as? [String: Any] ?? [:]
                self.engine = cur["engine"] as? String ?? ""
                self.voice = cur["voice"] as? String ?? ""
                self.voices = (j["voices"] as? [[String: Any]] ?? []).compactMap { $0["name"] as? String }
            }
        }.resume()
    }
    func post(_ path: String, _ body: [String: Any], then: (() -> Void)? = nil) {
        var r = URLRequest(url: URL(string: VOICE_API + path)!)
        r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: body)
        busy = true
        URLSession.shared.dataTask(with: r) { _, _, _ in
            DispatchQueue.main.async { self.busy = false; self.refresh(); then?() }
        }.resume()
    }
    func use(engine e: String, voice v: String? = nil) {
        var b: [String: Any] = ["engine": e]; if let v = v { b["voice"] = v }
        engine = e; if let v = v { voice = v }            // the window answers at once; refresh() confirms
        post("/current", b)
    }
    func hear() { post("/speak", ["text": "Marko, this is how I sound now.", "here": true, "user": true]) }
}

// THE SWITCH (v20, from Voice of Claude v6, 8.10.2026: "make [a Swift app] ... in which I can easily turn on and off the
// engine"). The engine is three processes: voiced.py (the HTTP API on :8837), ears.py (Whisper) and clone.py (the cloned
// voice). ON asks launchd to start voiced (com.mantra.voiced, no KeepAlive) and remembers it (the agent enabled, so
// login starts it); OFF stops all three and remembers it (the agent disabled). The window stays either way.
let HOME = NSHomeDirectory()
let VOICE_DIR = HOME + "/Developer/MANTRA_VOICE"
let PYTHON = HOME + "/.pyenv/versions/3.10.14/bin/python3"
let AGENT = "com.mantra.voiced"

@discardableResult
func sh(_ cmd: String) -> (Int32, String) {
    let p = Process(); let pipe = Pipe()
    p.executableURL = URL(fileURLWithPath: "/bin/sh"); p.arguments = ["-c", cmd]
    p.standardOutput = pipe; p.standardError = pipe
    do { try p.run() } catch { return (-1, "") }
    let d = pipe.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
    return (p.terminationStatus, String(data: d, encoding: .utf8) ?? "")
}
func alive(_ pattern: String) -> Bool { sh("/usr/bin/pgrep -f '\(pattern)' >/dev/null").0 == 0 }

struct Part: Identifiable { let id: String; let what: String; let pattern: String }
let PARTS = [
    Part(id: "SPEAKING SERVER", what: "the door every app talks to, 127.0.0.1:8837", pattern: "^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/voiced[.]py"),
    Part(id: "LISTENING", what: "Whisper, speech to text; wakes when asked", pattern: "^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/ears[.]py serve"),
    Part(id: "CLONED VOICE", what: "the voice model on the Mac; wakes when asked", pattern: "^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/clone[.]py serve"),
]

final class Switch: ObservableObject {
    @Published var up: [String: Bool] = [:]
    @Published var busy: String? = nil          // "STARTING" / "STOPPING" while the switch works
    private var timer: Timer?
    private let q = DispatchQueue(label: "switch")
    var on: Bool { up[PARTS[0].id] ?? false }   // the engine is on when its server answers
    init() {
        look()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.look() }
    }
    // v62 (Marko, 17.11.2026: 62 readings piled up): CLEAR QUEUE (N) beside ON / OFF, N = GET /speaking `queue`, polled with look().
    // A click posts /speak/queue/clear (the reading now playing is left alone) and shows "Cleared N" for 2.5 s.
    @Published var queueLabel = "Clear queue"
    @Published var queueCount = "(0)"
    private var clearedUntil = Date.distantPast
    private func call(_ path: String, post: Bool) -> [String: Any]? {
        var r = URLRequest(url: URL(string: VOICE_URL + path)!, timeoutInterval: 2)
        if post { r.httpMethod = "POST"; r.httpBody = Data("{}".utf8); r.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        var out: [String: Any]?; let sem = DispatchSemaphore(value: 0)
        URLSession.shared.dataTask(with: r) { d, _, _ in out = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }; sem.signal() }.resume()
        _ = sem.wait(timeout: .now() + 2.5)
        return out
    }
    func clearQueue() {
        q.async {
            let n = self.call("/speak/queue/clear", post: true)?["cleared"] as? Int
            DispatchQueue.main.async {
                self.queueLabel = n.map { "Cleared \($0)" } ?? "Not cleared"
                self.clearedUntil = Date().addingTimeInterval(2.5)
            }
        }
    }
    func look() {
        q.async {
            var u: [String: Bool] = [:]
            for p in PARTS { u[p.id] = alive(p.pattern) }
            let n = (u[PARTS[0].id] ?? false) ? (self.call("/speaking", post: false)?["queue"] as? Int ?? 0) : 0
            DispatchQueue.main.async {
                self.up = u
                QUEUE_N = n; self.queueCount = queueText()
                if Date() >= self.clearedUntil { self.queueLabel = n > 0 ? "Clear queue (\(n))" : "Clear queue" }
            }
        }
    }
    func start() { busy = "STARTING"; q.async { Switch.startNow(); DispatchQueue.main.async { self.busy = nil; self.look() } } }
    func stop() { busy = "STOPPING"; q.async { Switch.stopNow(); DispatchQueue.main.async { self.busy = nil; self.look() } } }
    static func startNow() {
        let uid = getuid()
        sh("launchctl enable gui/\(uid)/\(AGENT)")
        if sh("launchctl kickstart gui/\(uid)/\(AGENT)").0 != 0 {
            sh("launchctl bootstrap gui/\(uid) '\(HOME)/Library/LaunchAgents/\(AGENT).plist'")
        }
        for _ in 0..<40 where !alive(PARTS[0].pattern) { usleep(250_000) }
    }
    static func stopNow() {
        sh("launchctl disable gui/\(getuid())/\(AGENT)")
        // v31: anchored on the python binary, so a shell or a session whose command line only MENTIONS voiced.py is never hit
        sh("/usr/bin/pkill -f '^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/voiced[.]py'")
        sh("'\(PYTHON)' '\(VOICE_DIR)/clone.py' stop; '\(PYTHON)' '\(VOICE_DIR)/ears.py' stop")
        for _ in 0..<20 where PARTS.contains(where: { alive($0.pattern) }) { usleep(250_000) }
        sh("/usr/bin/pkill -f '^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/(ears|clone)[.]py serve'")
    }
}

// v64: THE GLOBAL SWITCH. The state is the file ~/.mantra/voice_engine_state, nothing else; this object only mirrors it.
final class GlobalVoice: ObservableObject {
    static let shared = GlobalVoice()      // v76: one object for the window's button and the letter V
    static let path = ProcessInfo.processInfo.environment["VE_STATE_FILE"] ?? HOME + "/.mantra/voice_engine_state"
    @Published var on = true
    private var timer: Timer?
    init() {
        read()
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in self?.read() }
        RunLoop.main.add(t, forMode: .common)      // v76: also while a menu is open; always within a second
        timer = t
    }
    static func fileOn() -> Bool {
        ((try? String(contentsOfFile: path, encoding: .utf8)) ?? "on").trimmingCharacters(in: .whitespacesAndNewlines).lowercased() != "off"
    }
    func read() { let v = GlobalVoice.fileOn(); if v != on { on = v } }
    func toggle() {
        let v = !on
        try? FileManager.default.createDirectory(atPath: (GlobalVoice.path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try? ((v ? "on" : "off") + "\n").write(toFile: GlobalVoice.path, atomically: true, encoding: .utf8)
        on = v
        if !v {    // what plays now stops at once and the queue is emptied
            var r = URLRequest(url: URL(string: VOICE_URL + "/speak/stop")!, timeoutInterval: 2)
            r.httpMethod = "POST"; r.httpBody = Data("{\"clear\": true}".utf8); r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            URLSession.shared.dataTask(with: r) { _, _, _ in }.resume()
        }
    }
}

struct GlobalSwitchButton: View {
    @ObservedObject var g: GlobalVoice
    var body: some View {
        let label = g.on ? "VOICE ENGINE ON" : "VOICE ENGINE OFF"
        Text(label)
            .font(.system(size: 22, weight: .bold, design: .monospaced))
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundColor(g.on ? INK : GREY)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(RoundedRectangle(cornerRadius: 12).fill(g.on ? ORANGE : Color.white.opacity(0.08)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(g.on ? ORANGE : GREY.opacity(0.5), lineWidth: 1))
            .contentShape(Rectangle()).onTapGesture { g.toggle() }
            .axButton(label, id: "voice-engine-switch", value: g.on ? "on" : "off") { g.toggle() }
    }
}

// The first row (v20): ON OFF · VOICE ENGINE · TOP ✕, then the three parts. ON / OFF start and stop the engine itself.
struct SwitchRow: View {
    @ObservedObject var sw: Switch
    var header = true         // v49: false = only the three parts (the ENGINE tab)
    var parts = true          // v49: the first row stays above the tabs; the three parts live in the ENGINE tab
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if header { HStack(spacing: 0) {
                if let b = sw.busy {
                    Text(b).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(AMBER).padding(.horizontal, 6)
                } else {
                    Word(text: "ON", on: sw.on) { if !sw.on { sw.start() } }
                        .axButton("Voice engine on", id: "engine-on", value: sw.on ? "on" : "off") { if sw.busy == nil && !sw.on { sw.start() } }
                    Word(text: "OFF", on: false) { if sw.on { sw.stop() } }
                        .axButton("Voice engine off", id: "engine-off", value: sw.on ? "on" : "off") { if sw.busy == nil && sw.on { sw.stop() } }
                }
                Text("SERVER").font(.system(size: 15, weight: .bold, design: .monospaced)).foregroundColor(SAND).padding(.leading, 12)
                Text(sw.queueLabel).font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundColor(SAND)
                    .padding(.horizontal, 10).padding(.vertical, 5).background(Capsule().fill(Color.white.opacity(0.12)))
                    .padding(.leading, 14).contentShape(Rectangle()).onTapGesture { sw.clearQueue() }
                    .axButton("Clear queue", id: "clear-queue", value: sw.queueLabel) { sw.clearQueue() }
                Spacer()
                TopWord()
                CloseX()
                Text(sw.queueCount).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(SAND).padding(.leading, 6)
            } }
            if parts { ForEach(PARTS) { p in
                let u = sw.up[p.id] ?? false
                HStack(spacing: 10) {
                    Circle().fill(u ? ORANGE : GREY).frame(width: 8, height: 8)
                    Text(p.id).font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(u ? ORANGE : GREY).frame(width: 128, alignment: .leading)
                    Text(p.what).font(.system(size: 11)).foregroundColor(SAND.opacity(0.7)).lineLimit(1)
                    Spacer()
                    Text(u ? "RUNNING" : "STOPPED").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(u ? ORANGE : GREY)
                }
            } }
        }
    }
}

// v46 (14.11.2026) SPEAKS ON. Marko: "I want to see all the Voice Engine available ... next to each engine, there will be a
// speaker icon. If I enable that speaker icon, you are speaking to that engine from this computer. Also in the list is
// local computer ... so I can also disable the local computer not to be used in the speaking of anything." The list and
// its speakers live in ~/.voice/outputs.json, written only by voiceout (VOICE_ENGINE_ANDROID/mac/voiceout.py), read by
// langsay, phonesay and voiced.py's /speak. THIS MAC first, then every phone with Voice Engine Android (an adb scan when
// the window opens and every 20 s while it is open). Each speaker is an AX button `speaker-<id>`.
let VOICEOUT = HOME + "/Developer/VOICE_ENGINE_ANDROID/mac/voiceout.py"

struct Output: Identifiable, Equatable { let id: String; let name: String; let on: Bool; let up: Bool; let addrs: [String] }

final class Outputs: ObservableObject {
    @Published var list: [Output] = []
    @Published var busy: String? = nil
    private var timer: Timer?
    private let q = DispatchQueue(label: "outputs")
    init() {
        run("list"); run("scan")
        timer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in self?.run("scan") }
    }
    func run(_ args: String, id: String? = nil) {
        q.async {
            let (_, out) = sh("'\(PYTHON)' '\(VOICEOUT)' \(args) --json 2>/dev/null")
            let rows = (try? JSONSerialization.jsonObject(with: Data(out.utf8)) as? [[String: Any]]) ?? nil
            DispatchQueue.main.async {
                if let rows = rows {
                    self.list = rows.map { Output(id: $0["id"] as? String ?? "", name: $0["name"] as? String ?? "",
                                                  on: $0["on"] as? Bool ?? false, up: $0["up"] as? Bool ?? false,
                                                  addrs: $0["addrs"] as? [String] ?? []) }
                }
                if id != nil { self.busy = nil }
            }
        }
    }
    func toggle(_ o: Output) {
        guard busy == nil else { return }
        busy = o.id
        // the speaker answers at once; voiceout confirms
        list = list.map { $0.id == o.id ? Output(id: o.id, name: o.name, on: !o.on, up: o.up, addrs: o.addrs) : $0 }
        run("\(o.on ? "off" : "on") '\(o.id)'", id: o.id)
    }
}

struct SpeakersRow: View {
    @ObservedObject var o: Outputs
    var heard: String {
        let on = o.list.filter { $0.on }.map { $0.name }
        return on.isEmpty ? "NOWHERE, SILENT" : on.joined(separator: " + ")
    }
    var body: some View {
        Row(name: "SPEAKS ON", value: heard) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(o.list) { d in
                    HStack(spacing: 10) {
                        Image(systemName: d.on ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            .font(.system(size: 17, weight: .bold)).foregroundColor(d.on ? ORANGE : GREY)
                            .frame(width: 34, height: 28).contentShape(Rectangle())
                            .onTapGesture { o.toggle(d) }
                            .axButton("Speaker \(d.name)", id: "speaker-\(d.id)", value: d.on ? "on" : "off") { o.toggle(d) }
                            .help(d.on ? "On: the voice speaks here. Click to switch it off." : "Off: nothing is spoken here. Click to switch it on.")
                        Text(d.name).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(d.on ? SAND : GREY)
                            .frame(width: 170, alignment: .leading)
                        Circle().fill(d.up ? ORANGE : GREY).frame(width: 7, height: 7)
                        Text(d.id == "mac" ? "THIS COMPUTER'S SPEAKERS" : d.up ? "VOICE ENGINE ANSWERS" : "NOT REACHED NOW")
                            .font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(d.up ? ORANGE : GREY)
                        Spacer()
                        if o.busy == d.id { Text("…").foregroundColor(AMBER) }
                    }
                }
                if o.list.isEmpty {
                    Text("Looking for the Voice Engines…").font(.system(size: 11, design: .monospaced)).foregroundColor(GREY)
                }
            }
        }
    }
}

// v65: the duck's one setting (Duck.swift). Marko asked for it on; OFF leaves every other sound as it is while she speaks.
struct DuckRow: View {
    @State var on = OtherSound.enabled
    var body: some View {
        Row(name: "LOWER OTHER SOUND WHILE SHE SPEAKS", value: on ? "ON, 20 dB DOWN" : "OFF") {
            HStack {
                Word(text: "ON", on: on) { set(true) }.axButton("Lower other sound on", id: "duck-on", value: on ? "on" : "off") { set(true) }
                Word(text: "OFF", on: false) { set(false) }.axButton("Lower other sound off", id: "duck-off", value: on ? "off" : "on") { set(false) }
                Spacer()
            }
        }
    }
    func set(_ v: Bool) { OtherSound.enabled = v; on = v }
}

// v13 (19.10.2026). Marko: "in that window at the top voice engine on off so I can turn it off": OFF stops the reading
// now (/speak/stop) and is kept in subtitle.json as `voice: false`, which the Stop hook subtitle_answer.py obeys, so no
// answer is read until ON. The voice server itself keeps running (this app never starts or stops it).
struct EngineRow: View {
    @ObservedObject var e: Engine
    var body: some View {
        // v20: which voice speaks; the switch above starts and stops the engine itself
        Row(name: "WHICH VOICE SPEAKS", value: !e.up ? "ENGINE OFF" : engineName(e.engine, e.voice)) {
            HStack(spacing: 0) {
                Word(text: "SPEECHIFY", on: e.up && e.engine == "beatrice") { e.use(engine: "beatrice") }
                Text("|").font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(AMBER)
                Word(text: "CLONED VOICE ON THE MAC", on: e.up && e.engine == "clone") { e.use(engine: "clone", voice: e.voice.isEmpty ? e.voices.first : e.voice) }
                Spacer()
                if e.up { Word(text: e.busy ? "…" : "HEAR IT", on: false) { e.hear() } }
            }
            if !e.up {
                Text("The engine is off: ON above starts it.")
                    .font(.system(size: 11, design: .monospaced)).foregroundColor(GREY)
            } else if e.engine == "clone" {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach(e.voices, id: \.self) { v in
                            Word(text: v.uppercased(), on: e.voice == v) { e.use(engine: "clone", voice: v) }
                        }
                    }
                }
            }
        }
    }
}

// v14 (19.10.2026). Marko: "please unify the position of the close button on every application. It's far upper right
// corner. There is X to close the dialog in every dialog, same." The ✕ closes the window; the app stays on.
struct CloseX: View {
    var body: some View {
        Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundColor(GREY)
            .frame(width: 30, height: 30).contentShape(Rectangle())
            .onTapGesture { (NSApp.delegate as? Delegate)?.window?.performClose(nil) }
            .axButton("Close window", id: "close") { (NSApp.delegate as? Delegate)?.window?.performClose(nil) }
            .help("Close")
    }
}

// v19 (31.10.2026): TOP, orange = the settings window stays above every other window; remembered in "onTop"
struct TopWord: View {
    @AppStorage("onTop") private var onTop = false
    var body: some View {
        Word(text: "TOP", on: onTop) { onTop.toggle(); TopWord.float(onTop) }
            .axButton("Top", id: "top", value: onTop ? "on" : "off") { onTop.toggle(); TopWord.float(onTop) }
            .help("Always on top: orange, the window stays above every other window")
            .onAppear { DispatchQueue.main.async { TopWord.float(onTop) } }
    }
    static func float(_ on: Bool) {
        for w in NSApp.windows where w.title.hasPrefix("Voice Engine") { w.level = on ? .floating : .normal }
    }
}

// every control an Accessibility button (MANTRA_MANIFEST swift-apps.md, "Accessibility built in")
extension View {
    func axButton(_ label: String, id: String, value: String? = nil, _ action: @escaping () -> Void) -> some View {
        accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityIdentifier(id)
            .accessibilityValue(value ?? "")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, action)
    }
}

let TABS = ["ENGINE", "SPEAKERS", "VOICE", "SUBTITLES", "BACKGROUND"]

struct Settings: View {
    @ObservedObject var m: Model
    @StateObject var engine = Engine()
    @StateObject var sw = Switch()
    @StateObject var outputs = Outputs()
    @StateObject var gv = GlobalVoice.shared
    @AppStorage("tab") var tab = "ENGINE"
    var body: some View {
        // v47 (14.11.2026): the rows scroll inside a window no taller than the screen; v46's SPEAKS ON made the content taller
        // than the BenQ and the window was cut at the top (the switch and the speakers were above the screen's edge)
        ScrollView(.vertical, showsIndicators: true) { content }
            .frame(minWidth: 560, idealWidth: 560, minHeight: 360, idealHeight: 760)
            .background(INK)
            .preferredColorScheme(.dark)
    }
    // v49 (14.11.2026, Marko: "change this user interface into tabs because there are too many things on the screen"): the
    // v72 (Marko, 17.12.2026: "an update button so it restarts itself and then gets updated. We don't need to do
    // this work"): one press checks, downloads and the app restarts itself into the new version. Its own subview:
    // inline in the big VStack the Swift type-checker timed out (run 50073851095).
    private var versionRow: some View {
        HStack(spacing: 12) {
            Spacer()
            Button(action: { Updater.updateNow() }) {
                Text("UPDATE").font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(colour("#e8a07a"))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("update")
            .accessibilityLabel("UPDATE")
            .help("Check for a new version; the app restarts itself into it")
            Text("v\(VERSION)").font(.system(size: 11, design: .monospaced)).foregroundColor(GREY)
        }
    }

    // first row stays; under it one tab at a time, the last one remembered (UserDefaults "tab"). Tabs are AX buttons tab-<name>.
    var content: some View {
        VStack(alignment: .leading, spacing: 18) {
            GlobalSwitchButton(g: gv)
            SwitchRow(sw: sw, parts: false)
            HStack(spacing: 4) {
                ForEach(TABS, id: \.self) { t in
                    Text(t).font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(tab == t ? INK : GREY)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 5).fill(tab == t ? AMBER : Color.clear))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(tab == t ? AMBER : GREY.opacity(0.4), lineWidth: 1))
                        .contentShape(Rectangle()).onTapGesture { tab = t }
                        .axButton("Tab \(t)", id: "tab-\(t.lowercased())", value: tab == t ? "on" : "off") { tab = t }
                }
                Spacer()
            }
            Divider().overlay(GREY.opacity(0.35))
            switch tab {
            case "SPEAKERS": SpeakersRow(o: outputs); DuckRow()
            case "VOICE": EngineRow(e: engine)
            case "SUBTITLES":
                VStack(alignment: .leading, spacing: 18) {
                    // v20: SUBTITLES, the words written on the screens while the voice speaks
                    Row(name: "SUBTITLES", value: m.s.subtitles ? "SHOWN WHILE THE VOICE SPEAKS" : "OFF, VOICE ONLY") {
                        HStack {
                            Word(text: "ON", on: m.s.subtitles) { m.s.subtitles = true }
                            Word(text: "OFF", on: false) { m.s.subtitles = false }
                            Spacer()
                            Word(text: "SHOW A TEST SUBTITLE", on: false) { Model.preview() }
                        }
                    }
                    // the subtitle as it will look, small
                    ZStack {
                        Rectangle().fill(Color(white: m.s.grey / 100).opacity(m.s.band / 100))
                        (Text("Marko, this is how I ").foregroundColor(colour(m.s.colour))
                         + Text("will").foregroundColor(colour(m.s.word))
                         + Text(" be written.").foregroundColor(colour(m.s.colour)))
                            .font(.custom("Helvetica Neue", size: 22).weight(m.s.bold ? .bold : .regular))
                    }
                    .frame(height: 64)
                    .background(LinearGradient(colors: [Color(white: 0.35), Color(white: 0.08)], startPoint: .topLeading, endPoint: .bottomTrailing))

                    Row(name: "LETTER SIZE", value: String(format: "%.1f %% of the screen height", m.s.size)) {
                        HStack {
                            BigKey(text: "−") { m.s.size = max(2, m.s.size - 0.5) }
                            Slider(value: $m.s.size, in: 2...14, step: 0.5)
                            BigKey(text: "+") { m.s.size = min(14, m.s.size + 0.5) }
                        }
                    }
                    Row(name: "LETTER COLOUR", value: SWATCHES.first { $0.1 == m.s.colour }?.0 ?? m.s.colour) {
                        HStack(spacing: 10) {
                            ForEach(SWATCHES, id: \.1) { sw in
                                Circle().fill(colour(sw.1)).frame(width: 26, height: 26)
                                    .overlay(Circle().stroke(m.s.colour == sw.1 ? ORANGE : Color.clear, lineWidth: 3).padding(-4))
                                    .onTapGesture { m.s.colour = sw.1 }
                            }
                            Spacer()
                            Word(text: "BOLD", on: m.s.bold) { m.s.bold.toggle() }
                        }.padding(.vertical, 4)
                    }
                    Row(name: "COLOUR OF THE WORD BEING SPOKEN", value: WORD_SWATCHES.first { $0.1 == m.s.word }?.0 ?? m.s.word) {
                        Swatches(list: WORD_SWATCHES, value: $m.s.word)
                    }
                    Row(name: "MARKER BEHIND THE SPOKEN WORD", value: BG_SWATCHES.first { $0.1 == m.s.wordbg }?.0 ?? m.s.wordbg) {
                        Swatches(list: BG_SWATCHES, value: $m.s.wordbg)
                    }
                    Row(name: "SPOKEN WORD LIT EARLIER / LATER", value: String(format: "%+.0f ms", m.s.offset)) {
                        Slider(value: $m.s.offset, in: -400...400, step: 10)
                    }
                    Row(name: "SUBTITLE STAYS AFTER THE VOICE STOPS", value: lingerName(m.s.linger)) {
                        HStack {
                            ForEach([2.0, 30.0, 120.0, 600.0], id: \.self) { v in      // v68: FOREVER gone (a band that never goes is ALWAYS ON below)
                                Word(text: lingerName(v), on: m.s.linger == v) { m.s.linger = v }
                            }
                        }
                    }
                    Row(name: "ALWAYS ON (THE LAST SENTENCE STAYS ON SCREEN)", value: m.s.alwaysOn ? "ON" : "OFF, IT FADES AFTER THE TIME ABOVE") {
                        HStack {
                            Word(text: "ON", on: m.s.alwaysOn) { m.s.alwaysOn = true }
                            Word(text: "OFF", on: false) { m.s.alwaysOn = false }
                        }
                    }
                    Row(name: "SCREEN: BENQ, WHOLE WIDTH", value: m.s.benq ? "BENQ (BUILT-IN IF UNPLUGGED), WHOLE WIDTH" : "OFF, THE CARD YOU DRAGGED") {
                        HStack {
                            Word(text: "BENQ", on: m.s.benq) { m.s.benq = true }
                            Word(text: "OFF", on: false) { m.s.benq = false }
                        }
                    }
                }
            case "BACKGROUND":
                VStack(alignment: .leading, spacing: 18) {
                    Row(name: "COLUMN WIDTH (TEXT AND KEYS)", value: String(format: "%.1f %% of the screen", m.s.column)) {
                        HStack(spacing: 8) {
                            Text("NARROW").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(GREY)
                            Slider(value: $m.s.column, in: 20...100, step: 0.1)
                            Text("WIDE").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(GREY)
                        }
                    }
                    Row(name: "BACKGROUND BEHIND THE SUBTITLE", value: m.s.band < 1 ? "NONE" : String(format: "%.0f %% solid", m.s.band)) {
                        HStack(spacing: 8) {
                            Text("CLEAR").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(GREY)
                            Slider(value: $m.s.band, in: 0...100, step: 1)
                            Text("SOLID").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(GREY)
                        }
                    }
                    Row(name: "BACKGROUND SHADE", value: String(format: "%.0f %% light", m.s.grey)) {
                        HStack(spacing: 8) {
                            Text("DARK").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(GREY)
                            Slider(value: $m.s.grey, in: 0...60, step: 1)
                            Text("LIGHT").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(GREY)
                        }
                    }
                    Row(name: "BACKGROUND ON THE MAIN SCREEN", value: m.s.bandmain ? "ON" : "OFF, LETTERS ONLY THERE") {
                        HStack {
                            Word(text: "ON", on: m.s.bandmain) { m.s.bandmain = true }
                            Word(text: "OFF", on: false) { m.s.bandmain = false }
                        }
                    }
                    Row(name: "WHERE ON THE SCREEN", value: SubPos.load() != nil ? "WHERE YOU DRAGGED IT" : m.s.position.uppercased()) {
                        HStack {
                            ForEach(["top", "middle", "bottom"], id: \.self) { p in
                                // v20: a click places it there, also after a drag (the drag kept `ypos`, which won over this choice)
                                Word(text: p.uppercased(), on: SubPos.load() == nil && m.s.position == p) { for k in ["subCX", "subCY", "subDisplay"] { UserDefaults.standard.removeObject(forKey: k) }; m.s.ypos = -1; m.s.position = p; SubtitleEngine.shared.rebuild() }
                            }
                            Spacer()
                        }
                    }
                }
            default: SwitchRow(sw: sw, header: false)   // ENGINE: the three parts of the engine
            }
            Spacer(minLength: 0)
            versionRow
        }
        .padding(24)
        .frame(minWidth: 560, maxWidth: .infinity)
        .background(INK)
        .tint(AMBER)
    }
}

// THE ANSWER (v4). Marko, 3.10.2026: "when I click on it instead of closing it ... open the text input window when
// I'm going to answer you, and then when I send the answer you're receiving it right here in this chat ... if I send
// an empty message it means I will just close the thing." `--reply` opens only this box, over everything, with the
// sentence he answers above it. Enter sends: the words go to ~/.voice/replies/<time>.txt, which the Claude Code
// session watches and reads as his message; empty, nothing is sent. Either way the subtitle closes (and its wave
// files go, POST /speak/close) and the box quits.
let REPLIES = NSHomeDirectory() + "/.voice/replies"

func closeSubtitle() {
    var r = URLRequest(url: URL(string: "http://127.0.0.1:8837/speak/close")!)
    r.httpMethod = "POST"; r.httpBody = Data("{}".utf8); r.setValue("application/json", forHTTPHeaderField: "Content-Type")
    let done = DispatchSemaphore(value: 0)
    URLSession.shared.dataTask(with: r) { _, _, _ in done.signal() }.resume()
    _ = done.wait(timeout: .now() + 2)
    DistributedNotificationCenter.default().postNotificationName(Notification.Name(HIDE_NOTE), object: nil, userInfo: nil, deliverImmediately: true)
}

// v5: the box opened UNDER the subtitle (an overlay-level window across the middle of the screen): his clicks
// launched it nine times and nothing was seen. Now its window is raised above every overlay, sits in the upper
// third of the screen with the pointer, and takes the keyboard.
struct OnTop: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        DispatchQueue.main.async {
            guard let w = v.window else { return }
            w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)) + 1)
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
            if let f = screen?.visibleFrame {
                w.setFrameOrigin(NSPoint(x: f.midX - w.frame.width / 2, y: f.maxY - f.height / 3 - w.frame.height / 2))
            }
            w.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
        return v
    }
    func updateNSView(_ v: NSView, context: Context) {}
}

struct Reply: View {
    let said: String
    @State var text = ""
    @FocusState var focus: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !said.isEmpty {
                Text(said).font(.custom("Helvetica Neue", size: 17)).foregroundColor(AMBER).fixedSize(horizontal: false, vertical: true)
            }
            TextField("Your answer to Claude (Enter sends; empty closes)", text: $text, axis: .vertical)
                .font(.custom("Helvetica Neue", size: 20)).textFieldStyle(.plain).lineLimit(1...8)
                .padding(12).background(Color(white: 0.12)).focused($focus)
                .onSubmit { send() }
            HStack {
                Text("ENTER sends · ESC closes").font(.system(size: 11, design: .monospaced)).foregroundColor(GREY)
                Spacer()
                Text("SEND").font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundColor(ORANGE).onTapGesture { send() }
            }
        }
        .padding(20).frame(width: 760).background(INK).preferredColorScheme(.dark)
        .background(OnTop())
        .onAppear { focus = true; NSApp.activate(ignoringOtherApps: true) }
        .onExitCommand { text = ""; send() }
    }

    func send() {
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !words.isEmpty {
            try? FileManager.default.createDirectory(atPath: REPLIES, withIntermediateDirectories: true)
            let f = DateFormatter(); f.dateFormat = "yyyyMMdd-HHmmss-SSS"
            try? (words + "\n").write(toFile: REPLIES + "/" + f.string(from: Date()) + ".txt", atomically: true, encoding: .utf8)
        }
        closeSubtitle()
        NSApp.terminate(nil)
    }
}

// v8: an AppKit life, so the engine runs with no window open. The settings window is made at launch and at every
// reopen (the star's click, the Dock, Finder); closing it leaves the subtitle working; quitting the app ends it.
// --reply keeps the old answer box of v4 (v73: the subtitle no longer opens Answer Claude (Mantra).app).
final class Delegate: NSObject, NSApplicationDelegate {
    let replying = CommandLine.arguments.contains("--reply")
    let said: String = {
        let a = CommandLine.arguments
        if let i = a.firstIndex(of: "--said"), i + 1 < a.count { return a[i + 1] }
        return ""
    }()
    var model: Model?
    var window: NSWindow?
    func applicationDidFinishLaunching(_ n: Notification) {
        if replying { open(NSHostingController(rootView: Reply(said: said)), "Answer Claude (Mantra)"); return }
        SubtitleEngine.shared.start()
        // `--test-subtitle "text"`: the subtitle shows that text for 8 s (a check without a reading)
        let a = CommandLine.arguments
        if let i = a.firstIndex(of: "--test-subtitle") { SubtitleEngine.shared.test(i + 1 < a.count ? a[i + 1] : "Marko, this is a test of the subtitle.", 8); return }
        Updater.checkAtStart()                  // v50: asks to update at start (MANTRA_MANIFEST kits/mac-updater)
        VoiceLetter.shared.start()              // v76: first of our items, so it stands to the right of ▶ ■ SUB
        Owner.shared.begin()                    // v31: this app IS the engine: the voice comes and goes with it
        OtherSound.shared.start()               // v65: the other sound goes down while she speaks (Duck.swift)
        // v9 (18.10.2026): brought back by the star at login (--login), the subtitle runs and the window waits
        if a.contains("--login") { return }
        openSettings()
    }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { if !replying { openSettings() }; return true }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { replying }
    func applicationWillTerminate(_ n: Notification) {
        guard !replying else { return }
        MenuControls.shared.removeAll()
    }
    func openSettings() {
        if model == nil { model = Model() }
        if let w = window { w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true); return }
        open(NSHostingController(rootView: Settings(m: model!)), "Voice Engine (Mantra)")
    }
    func open<V: View>(_ vc: NSHostingController<V>, _ title: String) {
        let w = NSWindow(contentViewController: vc)
        w.title = title; w.styleMask = [.titled, .closable, .miniaturizable, .resizable]; w.isReleasedWhenClosed = false
        // v48: open as tall as the screen allows (v47 opened at 388 px, SwiftUI ignored the ideal height of the scroll area)
        // v49: tabs, so the window is as tall as the tallest tab (SUBTITLES), never taller than the screen
        if let f = NSScreen.main?.visibleFrame { w.setContentSize(NSSize(width: max(560, w.frame.width), height: min(800, f.height - 60))) }
        w.center(); w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
        window = w
    }
}

// v31 ONE APP (Marko, 4.11.2026: "Now you close the engine, and the sub icon is remaining ... the whole engine which
// generates subtitles and reads everything, should be under one app ... background app, same as my API for Star Menu").
// The app owns the voice server (launchd com.mantra.voiced, Python: the voice models live there): it starts it when the
// app starts (v74: it no longer stops it when the app quits), and when the server is stopped from outside (voicectl stop, the ON/OFF
// switch, a crash) the app quits too, so no icon is ever left without a voice behind it. voicectl start opens the app.
final class Owner {
    static let shared = Owner()
    private var seenUp = false, down = 0
    private let q = DispatchQueue(label: "owner")
    func begin() {
        q.async { if !alive(PARTS[0].pattern) { Switch.startNow() } }
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.q.async {
                guard let self = self else { return }
                if alive(PARTS[0].pattern) { self.seenUp = true; self.down = 0; return }
                guard self.seenUp else { return }
                self.down += 1
                if self.down >= 4 { DispatchQueue.main.async { NSApp.terminate(nil) } }   // 8 s gone: the engine closed
            }
        }
    }
}

@main
struct Main {
    static func main() {
        // v20: the engine's switch from a terminal (Voice of Claude's): --on, --off, --status print, then exit
        let a = CommandLine.arguments
        if a.contains("--on") || a.contains("--off") || a.contains("--status") {
            if a.contains("--on") { Switch.startNow() }
            if a.contains("--off") { Switch.stopNow() }
            for p in PARTS { print(p.id + ": " + (alive(p.pattern) ? "running" : "stopped")) }
            let off = sh("launchctl print-disabled gui/\(getuid()) | grep -q '\"\(AGENT)\" => \\(true\\|disabled\\)'").0 == 0
            print("AT LOGIN: " + (off ? "stays off" : "starts"))
            exit(0)
        }
        let app = NSApplication.shared
        let d = Delegate(); app.delegate = d
        app.setActivationPolicy(.accessory)        // an engine: no Dock icon; the window comes and goes
        app.run()
    }
}
