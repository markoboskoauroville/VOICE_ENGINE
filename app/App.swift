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
// v80 (27.12.2026, VV5, Marko: "it open web page, mini web page with settings when I can on/off and have all other settings
// including targeting the voice engine to multiple devices"; "API door built to the V"): the V opens a mini web page (VoicePage.swift,
// web/index.html); everything on it is a call on the app's API door (Door.swift, Api.swift, API.md). The settings window of v1-v79
// and the drop-down of v78 are gone. Test: tests/test_door.py.
// v81: opened right after the start, the page waits until the V has its place in the bar (it opened beside it or outside the screen).
let VERSION = 83
/// the app's own preferences; a test names its own set
let PREFS = ProcessInfo.processInfo.environment["VE_PREFS"].flatMap { UserDefaults(suiteName: $0) } ?? UserDefaults.standard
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

    static let file = URL(fileURLWithPath: ProcessInfo.processInfo.environment["VE_SUBTITLE_FILE"] ?? NSHomeDirectory() + "/.config/subtitle.json")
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

let ORANGE = Color(red: 0xE9/255, green: 0x85/255, blue: 0x3B/255)   // v77: on = the kit's copper #e9853b, off = GREY
let GREY = Color(red: 0x7A/255, green: 0x80/255, blue: 0x87/255)
let AMBER = Color(red: 0xE8/255, green: 0xA3/255, blue: 0x3D/255)
let INK = Color(red: 0x0B/255, green: 0x0D/255, blue: 0x10/255)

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

struct Part { let id: String; let what: String; let pattern: String }
let PARTS = [
    Part(id: "SPEAKING SERVER", what: "the door every app talks to, 127.0.0.1:8837", pattern: "^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/voiced[.]py"),
    Part(id: "LISTENING", what: "Whisper, speech to text; wakes when asked", pattern: "^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/ears[.]py serve"),
    Part(id: "CLONED VOICE", what: "the voice model on the Mac; wakes when asked", pattern: "^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/clone[.]py serve"),
]

enum Switch {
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
    func toggle() { set(!on) }
    func set(_ v: Bool) {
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
    var window: NSWindow?
    func applicationDidFinishLaunching(_ n: Notification) {
        if replying { open(NSHostingController(rootView: Reply(said: said)), "Answer Claude (Mantra)"); return }
        SubtitleEngine.shared.start()
        // `--test-subtitle "text"`: the subtitle shows that text for 8 s (a check without a reading)
        let a = CommandLine.arguments
        if let i = a.firstIndex(of: "--test-subtitle") { SubtitleEngine.shared.test(i + 1 < a.count ? a[i + 1] : "Marko, this is a test of the subtitle.", 8); return }
        Updater.checkAtStart()                  // v50: asks to update at start (MANTRA_MANIFEST kits/mac-updater)
        Api.shared.start()                      // v80: the API door, 127.0.0.1:8987
        Dictation.shared.start()                // v82: the dictation engine on F1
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
    /// v80: the settings are the mini web page under the V (the star's click, the Dock, Finder, the band's gear come here)
    func openSettings() { VoicePage.shared.open() }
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
