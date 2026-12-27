**State 27.12.2026: v82, installed** (VD1; Marko: "I am switching there which I'm using, and they all react to the same keyboard shortcut, which is F1"). Group DICTATION in the V's page: Vox to Txt, Handy, Speechify; `app/Dictation.swift`, door GET / POST /dictation. One engine alive = one engine on F1: each takes F1 only while it runs, so a switch quits the others, then starts the chosen one (0.5 to 0.9 s); it did not start = the one before comes back. Opened by hand: the choice follows. This app started within ten minutes of the Mac: the kept choice wins over Speechify's Login Item; started later, the choice follows what runs. Handy 0.10.3 (/Applications/Handy.app, 33 MB, model Parakeet TDT 0.6B v3 Q8_0, 705 MiB, in ~/Library/Application Support/com.pais.handy/models, English and Croatian). Tests: test_dictation.py (stand-in apps, 20 s), live_dictation.py (the real three). NOT TESTED: F1 in Handy (it waits for Microphone and Accessibility, his clicks) and in Speechify by a real press, his voice, a real restart of the Mac.

**State 27.12.2026: v81**: opened right after the start, the page waits for the V to have its place in the bar.

**v80** (VV5; Marko: "it open web page, mini web page with settings when I can on/off and have all other settings including targeting the voice engine to multiple devices"; "API door built to the V"). A press on the V opens a mini web page under it (app/VoicePage.swift, web/index.html; a second press, Esc or a click elsewhere closes it) and switches NOTHING; the switch is on the page. Everything goes through the app's API door 127.0.0.1:8987 (app/Door.swift, app/Api.swift, API.md). The settings window and the drop-down are gone; speed, volume and the cloning model (until now only in the server) are on the page. Targets = MANTRA_VOICE tools/voiceout.py (This Mac, Pixel 7, Nothing Phone) plus Pixel 1, shown gray: no address, no voice program. Tests: test_door.py, test_letter_v.py (silent). NOT TESTED: a real mouse click on the V (test_letter_v.py --clicks), a phone speaking, HEAR IT, `position`, the server switch, test_band.py (it sounds), test_quit_keeps_server.py (it stops the server). Picture: tests/pictures/v80_page.png.

**State 27.12.2026: v79** (VV4): the V stands right of Macro Recorder's item (175 pt from the right end, set once; his own drag wins), because that item widens while a macro runs and pushed the V away from every macro click. `tests/test_letter_v.py --clicks` is green on the MacBook's bar.

**State 27.12.2026: v78** (VV3; Marko: "These 2 icons should be part of one system. So V, when I press it, it's turned on or off ... but it also opens up a drop-down menu where I can have reply the last message"). ONE standing menu-bar item, the V; the arrow item is gone (▶ ■ SUB still come while a reading plays). A press switches AND opens the drop-down (app/VoiceMenu.swift, a panel that takes no focus: `voice-menu-state`, `replay-last`, `voice-menu-last`); a second press switches back and leaves it open, so Replay can be reached with the switch off; it goes on a click elsewhere or 8 s after the mouse left it. Replay = app/ReplayLast.swift, "user": true, the switch stays as it is; it now takes the NEWEST talk (until v77 it kept the first one found since the app started). `voiceengine say en|hr "text"`: off -> on, langsay with LANGSAY_WAIT=1 (POST /speak wait: true), off at the end; a press of his meanwhile wins (the file is no longer the one it wrote); two at once take turns (lock file). Tests: test_letter_v.py, test_say.py, both silent. test_replay_arrow.py is gone with the arrow. NOT PROVEN: `voiceengine say` was never heard aloud. Pictures: tests/pictures/v78_drop_down_*.png.

**State 27.12.2026: v77, installed** (VV2; Marko: "when some things are off, they are gray. When they are on, they are orange"). ON = copper #e9853b, OFF = gray #7A8087: the menu-bar V, the settings window (App.swift `ORANGE`/`GREY`; a selected OFF word stays gray), the live dot under the subtitle, the SPEAKING/PAUSED hover card, Answer Claude. The colour swatches keep GREEN as a choice. test_letter_v compares in the captured screen's own colour space. Picture: tests/pictures/v77_letter_v.png. The light menu bar was computed, not seen.

**State 27.12.2026: v76, installed** (Marko: "only letter V, and I can switch on/off quickly voice engine"). A menu-bar item that is only the letter V (app/VoiceLetter.swift, AX `voice-letter`, value on / off, tooltip Voice ON / Voice OFF): green #33D17A = the voice is on, white = off; one click = the window's VOICE ENGINE button (both use `GlobalVoice.shared`: the file ~/.mantra/voice_engine_state, and for off /speak/stop with clear). It follows the file within 0.5 s, stands to the right of the replay arrow as long as the app runs, and goes with the app (STOP on the band quits the app, so the V goes too). NOT a login item, by his word 27.12.2026: helpers start and close with Claude (queue item HL1). Test: tests/test_letter_v.py runs its own copy of the app with VE_STATE_FILE and VE_VOICE_URL, so his switch and voice are not touched. Not looked at: whether ▶ still clears the notch of the built-in display during a reading, now that the V takes 24 pt.

**State 26.12.2026: v75, installed** (Marko: "When I click on a subtitle, I want that it vanish and it stop talking"). A click on the band outside its buttons closes it at once AND sends POST /speak/stop {clear: true} (`stopReading()`, shared with the band's STOP); the app runs on, the replay arrow stays. First build on this Mac (GitHub workflow switched off), release v75 Latest, installed with `appinstall`. Green under the guard: test_band.py --clicks (3 places: the sentence, left of the keys, the (N) count; gone in 14 to 23 ms, reading off in 17 to 101 ms) and --keys, test_replay_arrow.py, test_quit_keeps_server.py. Open (seen in the code, older than v75): a reading that is stopped is never saved to ~/.voice_engine/last (MANTRA_VOICE saves finished ones only), and ReplayArrow keeps the first record it loaded (`if record == nil`), so the arrow may repeat an older message.

**State 23.12.2026: v74, released, NOT YET INSTALLED** (v73 runs until Marko answers Update). The app ending (quit event, STOP on the band, update, own relaunch) no longer stops the voice server; only the SERVER OFF word, `--off` and `voicectl stop` do. Test: tests/test_quit_keeps_server.py (about 1 min, restarts the Star; `VE_APP=<new.app>` tries a build before it is installed): red on v73, green on the v74 build of run 51305762742.

**State 22.12.2026: v73** (Marko: "If I click anywhere outside the buttons, it should be closed immediately. I mean this. subtitles"). A click anywhere on the subtitle band that is not on a button closes it at once (`BandView.onClick` -> `hideByClick("a click on the band")`): the voice reads on, the band stays away until the next reading. Whole-width band: on the mouse-down (`closeOnDown` = conf.benq); the draggable card: on a mouse-up that did not move (drag and resize kept, not tested by hand in v73). The click-through of v67 (`updateClicks`) is gone: while the band is up, clicks on it do not reach the app under it. The (N) count is not a button; SPEED is a display between - and +, a click on it does nothing. The band no longer opens Answer Claude (`answer()` removed). Built by run 51112205695 (first attempt got no macOS runner, re-run green), release v73 Latest, installed by the UPDATE button, signed Mantra Apps. Tests green under the guard: tests/test_band.py --clicks (7 places, gone in 13 to 19 ms), --keys (every button), and the plain end-of-reading test.

**State 17.12.2026: v72** (Marko: "an update button so it restarts itself and then gets updated. We don't need to do this work"; "The copper arrow should be all the time there while the engine is running ... I can reply anytime, even after I have toilet"; correcting v69/v70: "this icon ... is actually literally repeating ... repeating the last text ... I come and press this arrow"). The copper (#e8a07a) circular arrow (app/ReplayArrow.swift, AX `replay-last`) stands ALL the time the app runs: one click REPEATS the last reading (saved clips via POST /speak; audio gone -> the text re-read with "user": true), a reading that is on stops first (synchronous /speak/stop), a second click stops the repeat; while it plays the face is a copper stop square; dimmed, not pressable, before anything was read. During a reading ▶ ■ SUB stand to its left. The glyph is drawn into a fixed 18x18 box with 1.5 pt margin (v70's raw symbol was cropped). UPDATE button beside the version in the settings (AX `update`, own subview `versionRow`, SwiftUI colour("#e8a07a")): Updater.updateNow() — one press checks, downloads, installs (his press is the consent), the app quits and the detached script signs/swaps/reopens; nothing newer: "vN is the newest version." History: v69/v70 opened Answer Claude (wrong reading of "reply"), v71 replayed but hid during readings. Built by run 50075937678 (green; earlier failures 50073851095 SwiftUI type-check timeout -> versionRow, 50075537201 NSColor vs Color -> colour()), release v72 Latest, installed via the app's updater (Update pressed by AX under the spotlight guard, Marko away), selftest v72 ok. Tests green under the guard: tests/test_replay_arrow.py (arrow during reading too, repeat, stop, stays), tests/test_update_button.py (button -> newest-version alert -> OK). v71 verified before it: run 50067506635 (re-run after a queue cancel) green, repeat test PASS, icon capture whole.

**State 14.12.2026: v68** (Marko: "When you read to the end, subtitles go by themselves. They are stuck on the screen ... enterprise grade"). `alwaysOn` default FALSE (and false in his ~/.config/subtitle.json); BenQ whole width and click-through kept. The band has ONE state owned by SubtitleEngine (`BandState` hidden/live/lingering/notice/test, every transition `band: A -> B (why)` in ~/.voice_engine/subtitle.log). Ends: linger (2 s) then hide; `interrupted` from /speaking (Marko dictates, F1) hides at once; WATCHDOG: voice idle and band up longer than linger + 3 s -> hidden; server not answering 3 s -> one line "Voice server stopped answering" then hidden; a reading error -> "Voice error: ..." 4 s then hidden. Linger FOREVER removed (0 = at once). Self-test at launch logged (`selftest #n: v68 health=ok ...`), a server still silent after 3 tries is said in the band. Tests: tests/test_band.py (band on while speaking, gone within linger + 3 s; `--shots DIR`), MANTRA_VOICE tests/test_interrupt.py. Built by run 49240012506 (green), release v68 Latest, installed, signed Mantra Apps. Updater kept.

**State 16.11.2026: v59** v58's system resize never worked by hand (a borderless panel gets no handles). BandView now has its own zones: 8 pt on every edge (left/right = width only, top/bottom = height only), 14 pt corners (both axes), cursors resizeLeftRight / resizeUpDown / crosshair, the edge follows the pointer from the mouse-down (`BandView.resized`), min 700x183, max the screen. The sentence lives in `ScreenSub.textArea` (24 pt sides, 8 pt above and below, between the 59 pt top strip and the 60 pt control row); the font is the largest size at which the chunk fits it (`ScreenSub.fit`, binary search on boundingRect, no word broken), drawn centred and clipped to that rectangle. Every resize logs `geometry ...` (text rect, ctrlTop) to ~/.voice_engine/subtitle.log.
**State 16.11.2026: v58** the subtitle card is resizable (borderless NSPanel with .resizable: any edge or corner, or AX AXSize). Only the sentence's font follows the card (`ScreenSub.applyGeometry`: size = min(text-area height / 2.94, width / 7)); the top strip (59), the key row (60), paddings, the keys and the highlight style are fixed. Size kept in UserDefaults `subW`/`subH` (and the centre `subCX`/`subCY`, `subDisplay`), saved on every didResize. verifyShown: on the SECOND failure the app logs `relaunching the app (voicectl start)` to ~/.voice_engine/subtitle.log, runs `voicectl start` 3 s later and quits (at most once in 10 min, `subRelaunchAt`).
**State 15.11.2026: v57** the subtitle is ONE window on ONE screen (default the MacBook's built-in screen), dragged in every direction from anywhere on the card (buttons still press), onto any screen. Place = centre + display id in UserDefaults (`subCX`, `subCY`, `subDisplay`, enum SubPos); restored at start, screen gone -> built-in screen, clamped fully on screen. TOP/MIDDLE/BOTTOM in the settings window clears the saved place. `ypos` is no longer used.
**State 15.11.2026: v56** green app icon (icon/subtitle.png and .icns recoloured: dark green card, green band, bright green words) so it differs from Voice to Text (red). Menu-bar items stay template play/stop symbols.
**State 15.11.2026: v55 (v54 had it 20 % opaque)** all nine controls in ONE row (ROWW=[444], 48 pt buttons, SPEED 60), panel 195 / 244 pt high (was 326 / 355, no empty space), card background 80 % opaque, i.e. 20 % see-through (v55, Marko corrected the direction; text, icons opaque), no panel shadow. Cause of the stuck Play fixed in MANTRA_VOICE voiced.py: /speak/pause with paused false now sets MIC.skip_gen (a Play by hand wins for that reading). Built by run 43687787531 (green), release v54 Latest, installed, signed Mantra Apps, running with --login.
**State 14.11.2026: v53** the subtitle in the look of TTT's subtitle row (MaSubtitleRow.kt: box 0xFF1E1E20, radius 20, discs 0xFF3A3A3C) and Voice to Text's window: a dark rounded card (BandView.draw), a small status display on top with a green dot and (SESSION NAME) from /speaking `from`, a hairline, then black round icons (KeyLabel.draw; PAUSE blue, SPEED a dark display). No text or key shadows; the settings `band`, `grey`, `bandmain` no longer paint anything; the letter and word colours stay settings. Built by run 43604956339 (green), installed, signed.
**State 9.11.2026: v40** replay player in the menu bar (app/Replay.swift; hook `Reader._register_last` in MANTRA_VOICE voiced.py writes ~/.voice_engine/last/). Marko: "After the voice is played, you keep the player in my menu bar and then I can replay the message. If I press stop on a message which is not playing, then this menu bar player disappears." Items: play circle (AX `replay-play`, a stop circle while playing) and a square (`replay-stop`); the newest 3 messages are kept, the newest is replayed. Test: AXPress `replay-play` / `replay-stop` on the status items; the player appears 1 s after a reading ends.
# TAKEOVER

**State 14.12.2026: v67** subtitle on the BenQ (the non-built-in display, built-in if unplugged), the whole width, at the bottom; ALWAYS ON: the last sentence stays until the next one (no linger hide). Settings `alwaysOn`, `benq` in ~/.config/subtitle.json (both default true; both switchable in the SUBTITLE and BACKGROUND tabs). In this mode the panel ignores mouse events except while the pointer is over the row of keys (ScreenSub.updateClicks, 10 Hz). Nothing shows until the first reading after a start.
**State 30.11.2026: v65, THE DUCK, INSTALLED BUT SWITCHED OFF ON THIS MAC** (Marko: "while it talks that it ducks the audio currently playing"; then, after the first test: "You duck yourself and the sound. Everything is ducked ... look at SoundSource ... It can control the output of each individual app. You need to do the same."). app/Duck.swift: a CoreAudio process tap on the default output device (stream 0) that EXCLUDES the voice (voiced pid) and this app, muted-when-tapped, played again through a private aggregate at -20 dB (0.3 s down, 1.0 s up, ramp in dB). The Mac's volume is never touched (measured 91 before and after). Request file `~/.mantra/voice_duck.json {"pid"}` written by MANTRA_VOICE tools/mediapause.py Ducker (begin / after grace), stale one removed at voiced start. Setting LOWER OTHER SOUND ON/OFF in the SPEAKERS tab (UserDefaults `duckOthers`, code default on); **set OFF on this Mac with `defaults write community.auroville.voiceengine duckOthers -bool false` until the open points are fixed.** Log ~/.voice_engine/duck.log. System Audio Recording permission: granted 30.11.2026 11:34 (TCC kTCCServiceAudioCapture, auth 2). Built by run 46410220921 (green), release v65 Latest, installed, signed Mantra Apps.
Open points (measured 30.11.2026, BlackHole as output, 15 kHz tone by afplay): (1) the duck stayed down 18 s while the reading was HELD by MicGuard (Speechify listening) and nothing spoke: the request must follow "the voice really sounds" (READER.paused / held), not begin/end; (2) the replayed tone came out about -41 dB and fluttering (±8 dB per 250 ms) instead of a clean -20 dB: partial or zero buffers in the IOProc, needs logging of tap format, frame counts and peaks; (3) Chrome's sound was not ducked at all: SoundSource (Rogue Amoeba, Models.plist has Chrome, Ableton, iTerm, Resolve, IINA ... with effects) routes those apps through its ARK driver, which a device process tap does not see. SoundSource 6.0.6 has App Intents (Set Source Volume / Get Active Applications, usable from Shortcuts) but no AppleScript dictionary.


**State 21.11.2026: v64** THE GLOBAL SWITCH (Marko, 21.11.2026: "all session speaks or all sessions are quiet. Very simple"). One state file, `~/.mantra/voice_engine_state` (`on` or `off`; missing = on). Gates at the lowest common points: `langsay` (claude-code/tools, first lines, before any import, render or network call; `--out` and `--model`/`eq-*` pass), `phonesay` (both copies, ~/.local/bin and VOICE_ENGINE_ANDROID/mac), MANTRA_VOICE voiced.py `POST /speak` (answers `{ok, spoken: false, reason: "voice engine off"}`; a caller that is an app reading aloud on Marko's own click sends `"user": true` and passes; `/say` only renders a clip, `/hear` is speech to text, neither is gated). That covers handover.py, idle_voice.sh, ask_marko.sh, confirm_voice.sh, voicectl speak, voicedoor `/langsay`. Command `voiceengine on|off|toggle|status [--json]` (tools/voiceengine, symlink ~/.local/bin/voiceengine); off also posts /speak/stop {clear:true}. The window has the button at the very top (`GlobalSwitchButton`, AX `voice-engine-switch`, title VOICE ENGINE ON / VOICE ENGINE OFF), mirrors the file once a second (`GlobalVoice`); quitting the app changes nothing. The old ON / OFF row (the server process) is now labelled SERVER. Updater at start: in since v50.

**State 8.11.2026 (night): v39** built by GitHub run 42530449181 green, installed (pid 79041); PauseSync now from the public repo VOICE_ENGINE_UNIVERSAL (submodule universal/).
**State 8.11.2026 (night): v38**: PAUSE / CONTINUE on the subtitle (AX id subtitle-pause), GitHub run 42528731599 green, installed, signed, running.
**State 8.11.2026: v37**: hard black shadow under every subtitle word (no blur, 7 % of the letter size, down-right; NSShadow offsets are in screen space, so the height is negative). Built by GitHub (run 42492245143, green), installed, signed Mantra Apps, running; seen in a screenshot on the MacBook screen.
**State 6.11.2026: v36**: no shortcut keys (HotKeys, PERMISSIONS removed), mouse only; STOP square on the subtitle. Installed and running. (v35: Space passes through): Space passes through (the voice pauses / plays on and the app in front gets the key; Esc, S still taken). Installed and running.

**State 5.11.2026: v32** (first GitHub Actions build): SUB comes and goes with ▶ ■ (Marko: "The play and stop buttons
should be gone at the same time"); measured: 3 menu-bar items while reading, 0 after. Install = download release
app.zip, replace /Applications/Voice Engine (Mantra).app, sign "Mantra Apps", `voicectl stop` / `voicectl start`.


**State (3.10.2026):** v3 (linger 0 = forever, the default: the subtitle stays until a click on its text). The window writes `~/.config/subtitle.json`
(`size colour bold word wordbg offset band grey position linger`); the subtitle in MANTRA_STAR `apps/voice.lua`
reads it at each reading and at each preview. The word timings come from MANTRA_VOICE `GET /speaking`
(`pos`, seconds into the sentence; `words`, `[{s, e, t, d}]`).

**To continue:** edit `app/App.swift`, raise `VERSION` (whole numbers), `./build.sh`, quit and reopen the app.
A key added here must be read in `readConf()` in `apps/voice.lua` (it has the defaults too).

**State (19.10.2026):** v11. The blob (`app/Blob.swift`) asks `GET /speak/bands` 24 times a second while shown and draws
`db` through `WaveView.take`: tilt 4.5 dB/oct about 1 kHz, attack at once, release 120 dB/s, height from -60 to -6 dB.
These constants are at the top of `WaveView`; Marko may still want the height changed after a long reading.

## v16, 31.10.2026

The engine name moved under the pill (it lay on the subtitle words); the band on the big screen (bandmain) switched back on, so the BenQ and the MacBook show the same grey band. Installed and relaunched (pid 97645 -> 36369, the first `open` after the copy failed with -600 and the second worked). Checked with a reading on both screens.

## v19, 31.10.2026

TOP on the settings window ON / OFF row (`TopWord` in app/App.swift, `onTop`), AX ids `top`, `close`. Answer Claude (reply/main.swift) has the first row ON OFF · ANSWER CLAUDE · TOP ✕ (rowWord, offPressed, topPressed/paintTop; `onTop` registered true so the box stays above everything by default). Relaunched with --login (pid 68778 -> 94423).

## 1.11.2026, v20: Voice Engine (Mantra)

- The app is `/Applications/Voice Engine (Mantra).app`, bundle `community.auroville.voiceengine`, executable `VoiceEngine`
  (was Claude to Marko Voice, `community.auroville.claudetomarkovoice`); Answer Claude (Mantra) unchanged.
- App.swift: `Switch` + `SwitchRow` (Voice of Claude v6's launchd start/stop and the three parts), `EngineRow` only picks
  the voice, `Settings` renamed throughout; `--on/--off/--status` in `Main.main`. The `voice` key of subtitle.json is no
  longer shown (it fed only subtitle_answer.py, out since 31.10.2026). A click on TOP / MIDDLE / BOTTOM sets `ypos` -1.
- The old two apps are in the Trash; the star row `claudevoice` opens Voice Engine (STAR_SWIFT c138a55), the row
  `voiceofclaude` is gone; MANTRA_VOICE voiced.py BLOB_APP points at Voice Engine (takes effect at voiced's next start).

## 1.11.2026, v21–v22: the held reading says why

- Blob.swift `showHeld(why)` / `hideHeld()`: a second panel under the blob (NoteView, NoteButton "READ ANYWAY", AX id
  `read-anyway`), as wide as its words (v22); fed by `/speaking`'s new `held` (Subtitle.swift `Speaking.held`).
- MANTRA_VOICE: MicGuard.LISTENERS = voice to text, speechify (substring of the app name from micbusy's third column);
  `why()`, `skip()` (READER.gen), POST /micguard/skip.
- Test without his voice: write a live pid into ~/Library/Application Support/Voice to Text (Mantra)/take-open, POST a
  short /speak, look, POST /micguard/skip, remove the file.
- Found on the way: a second voiced.py (nohup, not launchd) held :8837, so a kickstart -k left the new code unused.
  Check `pgrep -fl MANTRA_VOICE/voiced.py` shows ONE after any restart.

## 1.11.2026, evening: the old app was still running

The old Claude to Marko Voice (pid 54605, in the Trash) ran from 13:04 beside Voice Engine (13:13): two subtitles and
two blobs. It ignored `quit app id` (its bundle was gone) and was ended with kill. Voice Engine is now the only drawer:
MANTRA_STAR's Lua subtitle is removed and voiced.py no longer calls Hammerspoon. After a rebuild or a rename check
`pgrep -fl "ClaudeToMarkoVoice|VoiceEngine"` shows one.

## 4.11.2026 (v27–v29)
- v27: no Hammerspoon call in Answer Claude. v28: SUB is made at launch (`MenuControls.startSub`) and never removed;
  ▶ ■ only while she reads. v29: the subtitle's keys are two SF Symbols on the right, HIDE (captions.bubble.fill,
  /speak/close) and STOP (stop.fill, /speak/stop), Accessibility buttons; LW 24, KW 150; − + and PREVIOUS/NEXT/REPLAY gone.
- Voice paths outside :8837 (no subtitle, no ▶ ■ SUB): Elevate Media Monitor pop-up reader, Ableton Teacher (afplay),
  DaVinci Grading Tutorial, CQ MixPad Tutorial, Speechify Voice AI, the Nothing session. Marko's wish: one common way;
  his decision pending (SESSIONS/2026-11-04.md in the hub).
- v30 (session claude-code, built 4.11.2026 just before the toggle and numbered v30 too): the subtitle's STOP is
  `stopAndExit()` (Subtitle.swift): POST /speak/stop with a 1.5 s ceiling, `MenuControls.removeAll()` (▶ ■ SUB), then
  NSApp.terminate; applicationWillTerminate removes the items as well. Tested by AXPress on the subtitle's Stop (label
  "Stop", capitalised): process and SUB gone. Since v31 the quit also stops the voice server.
- v30: the play button is a toggle (pause.fill white while playing, play.fill orange while paused/held).
- v31 ONE APP: class Owner (App.swift) starts com.mantra.voiced at launch, stops it in applicationWillTerminate (Switch.stopNow),
  quits the app 8 s after the server is gone. LSUIElement. voicectl start/stop open/quit the app. PARTS patterns and
  pkill are anchored `^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/...` (never a shell that mentions the file).
  Test clicks: a CGEvent click tool (Macro Recorder's `macro do Click` hung on the menu bar); window checks by CGWindowList.

## 5.11.2026: v33–v34, keys while she reads
app/HotKeys.swift: a session CGEventTap, live only while ▶ ■ SUB stand (MenuControls make/remove; re-tried every poll).
Esc 53 → stop, Space 49 → pause/play, S 1 → SUB; taken only bare (no ⌘⌥⌃⇧, no repeats). Needs Accessibility:
PERMISSIONS (amber, first row) calls AXIsProcessTrustedWithOptions(prompt) and opens the Settings page (v34). Granted by
Marko 5.11.2026 17:02; the app needed one restart before AXIsProcessTrusted turned true. Tested with real key codes.


## From the former README (9.11.2026)

# Voice Engine (Mantra)

**The voice of the whole Mac in one app** (since v20, 1.11.2026). Marko: *"Please unite both applications into one.
Voice of Claude Mantra and Claude to Marko Voice Mantra should be one app ... we need to call it voice engine ... We need
to call what's appearing on the screen subtitles."* Until v19 this repository was CLAUDE_TO_MARKO_VOICE (the subtitles);
Voice of Claude (the engine's switch, repo VOICE_OF_CLAUDE, v6) is now its first row.

The window, top to bottom:

- **ON OFF · VOICE ENGINE · TOP ✕**: ON and OFF start and stop the engine (MANTRA_VOICE: its LaunchAgent
  `com.mantra.voiced`), remembered for the next login; under it SPEAKING SERVER (the API at 127.0.0.1:8837),
  LISTENING (Whisper) and CLONED VOICE, each RUNNING or STOPPED. The same from a terminal:
  `"/Applications/Voice Engine (Mantra).app/Contents/MacOS/VoiceEngine" --on | --off | --status`.
- **WHICH VOICE SPEAKS**: SPEECHIFY | CLONED VOICE ON THE MAC, HEAR IT, and the cloned voices.
- **SUBTITLES** (the words written on the screens while the voice speaks): ON / OFF, SHOW A TEST SUBTITLE, a preview,
  LETTER SIZE, LETTER COLOUR, COLOUR OF THE WORD BEING SPOKEN, MARKER BEHIND THE SPOKEN WORD, SPOKEN WORD LIT EARLIER /
  LATER, SUBTITLE STAYS AFTER THE VOICE STOPS, BACKGROUND BEHIND THE SUBTITLE (clear ↔ solid), BACKGROUND SHADE
  (dark ↔ light), BACKGROUND ON THE MAIN SCREEN, WHERE ON THE SCREEN (TOP / MIDDLE / BOTTOM, or WHERE YOU DRAGGED IT).
  The old words: "band" is the background, "big screen" the main screen.

**No keys (v36, 6.11.2026):** Marko: *"remove any shortcut keys ... It doesn't use Keyboard to be controlled, only the mouse."* Esc / Space / S (v33–v35) and the PERMISSIONS word are gone; the voice is controlled only by the mouse: ▶ ■ SUB in the menu bar, and HIDE and STOP (square) on the right of the subtitle.

**When the voice waits** (v21–v22): only while Voice to Text (Mantra) records a take or Speechify listens to Marko; a notice
under the blob says why ("WAITING: VOICE TO TEXT (MANTRA) IS RECORDING YOU") with READ ANYWAY, which plays this reading at once.

The app also draws the subtitles and the blob while the voice reads (below); the star brings it back at login with
`--login`, and MANTRA_VOICE's voiced.py opens it if a reading starts without it. Build: `./build.sh`.

---

# Claude to Marko voice

The settings of the **speaking subtitle**: while the computer speaks to Marko (MANTRA_VOICE, `POST /speak`),
every sentence is written across every screen as a film subtitle, the word being said lit in another colour.
**Since v8 (13.10.2026) this app draws the subtitle itself** (`app/Subtitle.swift`, ported from MANTRA_STAR `apps/voice.lua` VOICEBUBBLE): one band per screen while the voice reads, the word being said lit, − + and PREVIOUS NEXT REPLAY CLOSE, the linger, a click on the text opens Answer Claude. It runs as the subtitle engine for as long as the app runs (no Dock icon); its window, opened at launch and at every reopen, sets how it looks. It learns that a reading began by asking `GET :8837/speaking` once a second (five times while it shows); it never starts the voice. `--test-subtitle "text"` shows a subtitle for 8 s.

- **Letters**: size as a share of the screen's height (big − and +, and a slider), colour, bold
- **The word being said**: its colour (red by default, orange letters turning red) and an optional block behind it;
  earlier / later in milliseconds
- **Band**: how much of the grey band is seen and how grey; **where**: top, middle, bottom
- **Stays after the voice**: how long the last sentence remains, so PREVIOUS still works when he comes back

Every change is written to `~/.config/subtitle.json` and shown on the screens for four seconds
(the engine's own preview). The − and + on the subtitle write the same file; this window follows it.

Build: `./build.sh` (swiftc, no Xcode, signed "Mantra Apps"). Opened from the star: Claude › Claude to Marko voice.

Marko, 3.10.2026: *"In the star menu you can call it Claude to Marko voice, and then I can adjust parameters of
this subtitle display"*; *"any settings are now Swift applications, and this is the rule."*

## The blob (v10, v11, 19.10.2026)

While the voice reads, a small pill like Speechify's dictation blob floats above everything: ✕ cancels the reading, the
eleven bars are her voice itself (v11: MANTRA_VOICE's GET /speak/bands through Spectral Analyzer's spectrum meter, low at
the left, high at the right, rising from one line and falling fast), the speech-bubble button turns the subtitle on and
off, ⚙ opens the settings, ↻ says the reading again from the top, the blue button pauses and plays. Drag it anywhere; it comes back where you left it.
v13: THE VOICE ENGINE, the window's first row, has ON / OFF: OFF stops the reading and no answer of Claude Code is read
(`voice` in subtitle.json, obeyed by the hub's Stop hook subtitle_answer.py) until ON. The blob itself is always on.
v14: ✕ at the far upper-right of the settings window and the Answer Claude box, as in every Mantra app (closes the window only).

**v18 (31.10.2026): the subtitle is dragged, never lost.** Marko: *"I clicked on the subtitle itself and it disappeared. Then I clicked on the blob to bring back the subtitle and it didn't bring it back ... add a feature that I can click on the subtitle and pull it vertically only on the screen, wherever I want to, with my mouse while it's reading."* A drag on the band moves it up or down only (every screen follows, the cursor shows ↕), kept in `~/.config/subtitle.json` as `ypos` (fraction of the screen height, −1 = `position`). A click never hides it; a **double-click** opens the answer box (was a single click, which also hid the band). A click on the blob's body brings the subtitle back while she reads; CC brings it back when it was on but hidden.

## The menu bar instead of the blob (v24–v26, 2.11.2026)
Marko: *"Let's forget the blob. Make a triangle when you are playing at the menu bar ... one is square to stop completely
and the triangle to pause"*, *"a third button ... 'Sub' ... by default, you are not showing me subtitles"*, *"The order is
triangle, square, and then sub."* While the voice reads, the menu bar shows **▶ ■ SUB** (MenuControls.swift): ▶ pauses
and plays on (orange while paused; while a reading is held by the microphone guard it is orange and reads anyway), ■ stops
completely, SUB turns the subtitles on and off (filled orange while on; `subtitles` in ~/.config/subtitle.json, off by
default since 2.11.2026). They go a moment after the reading ends. The blob no longer shows. v23: a GET /speaking poll that
never answered is dropped after 3 s (the copy running since login had stopped showing anything).

## State at close, 13.11.2026

v41-v45 (13.11.2026): subtitle self-heals (verify on screen, rebuild once, rebuild on wake/space); player keys on the subtitle (previous, next, skip, speed - / +); one centred column (38.2 % of the screen, setting) with keys in the subtitle's colour, font and hard shadow; at most 4 words at a time, chunks break at phrase boundaries; HIDE only hides (voice goes on), STOP also clears the queue; a drag starting on a key moves the band vertically and never presses the key; the dragged position is saved. Waiting for Marko: ears-test of the free voice was stopped unfinished.

## 14.11.2026: v46–v49
- v46 SPEAKS ON: `Outputs` + `SpeakersRow` (App.swift) run `voiceout list/scan/on/off --json` (VOICE_ENGINE_ANDROID/mac/voiceout.py)
  with the pyenv python; AX ids `speaker-<id>`. HEAR IT posts `here: true` so it always plays on the Mac.
- v47/v48: the settings rows scroll, the window opens at min(800, screen) and is resizable.
- v49 TABS: the first row (ON OFF · VOICE ENGINE · TOP ✕) stays; tabs ENGINE · SPEAKERS · VOICE · SUBTITLES · BACKGROUND
  (`TABS`, UserDefaults "tab", AX ids `tab-<name>`); `SwitchRow(header:parts:)`.
- **Next version:** add the updater (MANTRA_MANIFEST kits/mac-updater, rule update-at-start.md); v46–v49 do not have it yet.

**v50 (14.11.2026): who is talking.** The player is the SUBTITLE BAND (keys PREVIOUS, PAUSE, NEXT, SKIP, speed, HIDE, STOP), not the blob (Blob.swift has not shown since v24). A strip at the band top writes `(SOURCE)` from GET /speaking `from` (MANTRA_VOICE; POST /speak `from`, langsay sends the Claude Code session name): two lines, wraps, smaller and dimmer than the subtitle, hard shadow, never spoken; kept while the last sentence lingers. Also Updater.swift (checkAtStart, repo VOICE_ENGINE) and `APP_NAME`.

## Menu-bar hover card and pipes (v60, 16.11.2026)
Marko: "with all my apps on the menu bar, make a comprehensive pop-up menu. When I hover over, I want to see what is it and what is it doing." and "for my apps always make a pipes before and after so I know where one app ends and other begins." `app/HoverCard.swift` is the shared kit file (MANTRA_MANIFEST kits/menubar-hover, rule modules/menubar-hover.md): hovering the item about 0.4 s shows a card with name, what it is, state and live lines; a thin grey pipe stands before and after the visible title. The app supplies its lines in the `HoverCard.attach(...)` closure. Test without a mouse: launch with `--hovercard-shot`. Change the lines in the app; change the module only in the kit.
