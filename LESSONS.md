- v82 (27.12.2026): a real F1 press carries the fn flag on a Mac; Handy compares it exactly, so its shortcut is "fn+f1", never "f1".
- v82: Handy started for a FILE (`handy -f x.wav`) counts as a running app: Coordinator's OneOfThree quit Vox for it. After any Handy command: see that Vox is alive.
- v82: Handy running is not Handy listening: without his two permissions it registers no key. The proof is "Shortcuts initialized successfully" in ~/Library/Logs/com.pais.handy/handy.log.
- v82: `pgrep -f` reads "(Mantra)" as a pattern: re.escape the path.
# LESSONS

**27.12.2026, v77.** A window capture is tagged with the screen's profile (BenQ LCD); converting it back to sRGB came out 8 off
(122,128,135 read as 130,136,143). Convert the EXPECTED colour into the capture's space and compare raw values.

**26.12.2026, v75.** His word on the band click changed while the work ran (stop and stay, then vanish and stop): read the
mailbox before editing. A click test that must prove the reading ended needs a reading that is surely still on at the
click (4 sentences) and a second one queued, and listens to /speaking in a thread from the click on. Wait for silence
(`/speaking` on false) before each guarded test, or the test cuts off a message meant for him.

0. **Ducking (30.11.2026).** Lowering the Mac's volume (Voice to Text's way) would lower the voice too; the per-app way is a
   process tap without the voice, replayed quieter. But: duck only while the voice really sounds (a reading held by MicGuard
   kept everything down 18 s with nothing spoken, Marko: "Everything is ducked"); apps under SoundSource (ARK) are not seen
   by a device tap; measure a replayed tone for a clean -20 dB before any test he can hear. A test that switches the output
   to BlackHole silences his own listening too (Chrome was playing): ask first.

1. **The highlight is MA Reader web's** (`~/.maread-web/static/index.html`, `clockSample`, `highlightWordAt`):
   a predicted clock on wall time, eased halfway to each real position, snapped when 0.35 s off; the lit word
   is the last started at clock + 50 ms; the last word lets go 0.12 s after its end. Copied, not reinvented.
2. **Character offsets vs bytes**: the server's word offsets count characters; `hs.styledtext` counts bytes like
   `string.sub`. `utf8.offset` converts; without it a "−" or an accented letter shifts every later highlight.

- (13.10.2026, v8) A SwiftUI App scene cannot run with no window: the engine needs an AppKit life (NSApplication + delegate, accessory policy) and the settings window made in NSHostingController at launch and at reopen.

## The wave was a drawing, not a meter (19.10.2026)

v10's bars were two sines, moving whatever she said, and Marko saw it at once. A meter must read the sound at the
moment it is heard: the engine measures each buffer as it is handed to the speaker and keeps it with its DAC time,
and the blob asks for the one sounding now. The ballistics were taken from SPECTRAL_ANALYZER rather than invented,
and the held peaks taken out again because he did not want them on so small a thing.

## 1.11.2026

- A dragged subtitle (`ypos` ≥ 0) silently beat the WHERE choice: the window said BOTTOM while the subtitle sat near the
  top. A setting that another gesture can override must show that ("WHERE YOU DRAGGED IT") and a click must win back.
- Two apps for one engine confused Marko ("I have two voice engines"): one switch and its settings belong in one window.

## 4.11.2026
- A status-bar image that is not a template is NOT tinted by the system: a black "on" box vanished on the dark menu bar,
  and contentTintColor did not colour the ▶ either. Draw real colours (orange fill, palette-coloured symbol) or use templates.
- Check menu-bar items by CGWindowList (layer 25, IsOnscreen) and a screenshot crop; System Events sees no menu bar 2.
- `pkill -f 'MANTRA_VOICE/voiced.py'` killed my own test shell (its command line contained the text): anchor process
  patterns on the interpreter path. The same loose pattern made `alive()` report a server that was not running.
- A quitting app that stops its server first takes ~10 s; a start during that time must wait for the old app to go.

- (4.11.2026) A key named STOP that only stops the reading leaves the engine's menu-bar items behind; Marko meant "exits
the engine". Read the request's own words (momentaryupdates) for what a key must end. The subtitle keys' AX labels are
capitalised ("Stop"): match case-insensitively in tests. Two sessions both numbered their change v30 the same morning;
pull and read the latest VERSION before choosing a number.

## 5.11.2026
- Accessibility granted while the app runs: AXIsProcessTrusted can stay false until the app restarts. Check TCC
  (/Library/Application Support/com.apple.TCC/TCC.db, auth_value 2) and restart the app before calling it broken.
- Macro Recorder `Send "s"` types the character with key code 0, so it cannot test a key-code hotkey. Post the real code
  with Quartz (CGEventCreateKeyboardEvent, HID tap) from the pyenv python.
- GitHub's macOS runners can queue 15 min and fail without building ("capacity constraints"): `gh run rerun`.

## 6.11.2026 (v35)
- A CGEvent tap callback that returns nil swallows the key; returning `Unmanaged.passUnretained(ev)` after acting lets the
  app in front receive it too. Space is pass-through since v35 (Marko: "It's not swallowed by the voice engine. It is
  pass-through"); Esc and S are still taken. Re-signing with "Mantra Apps" + the same bundle id kept Accessibility.

## v38, 8.11.2026: PAUSE / CONTINUE on the subtitle
- Marko: "There is a stop, there is a hide, but there is no pause to continue later." The blob and the menu bar already paused; the subtitle (the thing he looks at) had only HIDE and STOP. PAUSE now stands first of three (AX ids subtitle-pause / -hide / -stop), becomes CONTINUE with a play symbol.
- Resume is word-exact: the voice server (MANTRA_VOICE POST /speak/pause {paused:true|false}) feeds silence to the speaker and keeps the reading's position, so the sound goes on from the very word. The reading is rendered file-first, so nothing is re-synthesised.
- The subtitle's own clock must stop too: predicted position ran on during a pause and the lit word crept ahead; now `playing=false` while paused and the state is synced from /speaking `paused` (a click wins for 1.5 s so the poll does not flip it back).
- No hot key: v36, Marko wants the mouse only. API already documented in MANTRA_VOICE API.md (/speak/pause).

## v39, 8.11.2026: the rule moved to VOICE_ENGINE_UNIVERSAL
PauseSync (press, 1.5 s guard, sync from the voice, label, symbol, request) now comes from the public repo VOICE_ENGINE_UNIVERSAL, git submodule `universal/`, compiled in by build.sh and the workflow (checkout with submodules). The Android app uses the Kotlin twin. Change the rule there, then `git submodule update --remote` here.

## 9.11.2026 (v40)
- The voice cache is pruned (last dozen clips), so a replay needs its own copy of the audio: the hook copies it to ~/.voice_engine/last/<id>/ and keeps three. A replay is a new reading and would register itself again: the record id is a hash of the sentences, so it overwrites the same record instead of piling up.
- A STOP that means two things (stop the replay / close the player) is decided by whether the server says `on`, never by a flag the app kept alone.

## 13.11.2026 (v41): subtitles pressed ten, fifty times and never on screen
- Measured on the v40 process that had run since login: subtitles:true, /speaking answered "playing", the two NSPanels existed with the right frames and level, but CGWindowList had kCGWindowIsOnscreen nil for both; the main thread was idle; quit and reopen showed the same panels fine. So the panels were ordered front but the window server kept them off screen in a long-lived process.
- Cause in the code: `open()` began with `guard subs.isEmpty`. Once panels existed (a reading left them, e.g. linger 0 = until clicked, or a test), every later SUB press / new reading found `subs` non-empty, did nothing, and never ordered them front again. `didChangeScreenParameters` rebuilt only when `subs` was non-empty, and nothing listened to wake or Space changes, so panels that the window server dropped after display sleep/wake, a BenQ reconnect or a Space change stayed dead for ever. The exact trigger (sleep/wake vs display change) was not proven from the live process; the missing re-order and the missing rebuild are the proven code gaps.
- Fix: `open()` now re-orders kept panels and always verifies; `verifyShown` checks 0.5 s later via CGWindowListCopyWindowInfo (on screen) that every panel's window number is listed, otherwise drops and recreates the panels once and logs to ~/.voice_engine/subtitle.log; panels are also rebuilt on NSWorkspace didWake, screensDidWake and activeSpaceDidChange while a reading is on or panels exist.
- Rule: never guard a "show" on "I already have the window"; a window you hold is not a window the user sees. Check the window server.

## 14.11.2026
- Adding a row made the window taller than the BenQ: the top (switch, speakers) was off screen. Every settings window scrolls
  and is no taller than the screen; check with a full-window screencapture after every new row.
- SwiftUI ignored `idealHeight` on a ScrollView in an NSHostingController (opened at 388 px); set the window's content size
  in `open()` instead.

## 14.11.2026: drops when sped up
The sound is played by MANTRA_VOICE's reader, not by this app; the rate arrow only POSTs /speak/rate. Fixed there (see its LESSONS.md): speed-scaled head start, 6 s buffer, stretch done ahead.

## 14.11.2026: the "blob" Marko means is the subtitle band
Since v24 the blob does not show; pause, previous, next, stop live on the subtitle band (Subtitle.swift, ScreenSub). Look at which window the controls are in before adding UI. Window ids change when the band is rebuilt: look the id up again before every `screencapture -l`. A `langsay` started as `( ... &)` loses its parent chain (reparented to launchd), so it cannot find its session name: start it plainly with `&`.

## 14.11.2026 (v51-v53): the subtitle as a card
- Marko's reference for "professional" was TTT's subtitle row (Android, TTT_MINI dictate/ui/MaSubtitleRow.kt), then Voice to Text's window: read the real layout code of the model app before drawing.
- A comment appended to a replaced Swift line swallowed `card.fill()` (v52): the build was green and the card invisible. Always look at the screenshot, green is not proof.
- The panel is the card's size, so panel.hasShadow follows the rounded shape; call invalidateShadow() after a relayout.

## 15.11.2026 (v54): Play was overridden by MicGuard
MicGuard (voiced.py) re-paused the reading 0.12 s after every Play while Speechify kept the microphone open, so Play looked dead. A hand-pressed Play must win for that reading (skip_gen), like READ ANYWAY. Check ~/.voice/voiced.log for `micguard:` lines first. AX tree (not a screenshot, the windows are not capturable) proves the layout: all `subtitle-*` buttons share one y.

## 16.11.2026 (v58): the subtitle vanished all morning, then resize
- The long-lived app (started 06:53) had its card panel with kCGWindowIsOnscreen nil; subtitle.log showed `panels not on screen ... recreating / giving up` every ~2 min from 06:20. Same family as v41. Quit + reopen (voicectl start) fixed it. v58 does that by itself on the second failure.
- The card's height used to be computed from the font; now the font is computed from the card (areaH/2.94, width/7), so the user can resize. Only the font moves; fixed: strip 59, key row 60.
- Capturing the BenQ is not allowed: prove with the window-server flag + AX frames of the buttons.

## 16.11.2026 (v59): .resizable on a borderless NSPanel does nothing by hand
- AX AXSize worked, the mouse did not: there are no edge handles. Draw your own zones in the content view and move the frame from the mouse-down delta. The font is fitted to the text rectangle by measuring, never by a formula on the card's height.

## Lesson: hover card and pipes (16.11.2026)
Poll the mouse (macOS draws a status item once per display, only one copy owns the button, so a tracking area misses the other display). The panel needs `titleVisibility = .hidden` for the one-title guard. A non-activating NSPanel at statusBar+1 never takes focus. Pipes for text items: attributed title; for icon items: pipedIcon + rightPipe; for view items: drawPipes or PipesView.

## 21.11.2026: the switch lives in a file, not in the app
Sessions must be silent whether the app runs or not, so the state is `~/.mantra/voice_engine_state` and every speaker reads it itself (langsay before its imports, phonesay, voiced /speak). The app is only a mirror with a button. A gate in one caller would be forgotten by the others: put it at the lowest point each path shares. voiced.py runs under launchd and reads the file per request, so no restart is needed for later changes, only once for the new code (`voicectl restart`).

## 14.12.2026 (v68): a band that never goes is a bug, whatever the setting
- v67's ALWAYS ON (and linger FOREVER before it) meant: nothing ever took the band down. Marko read it as "stuck". Every window needs an end that does not depend on one timer: a state machine with a watchdog that compares the window with the server's truth (/speaking idle) and clears within a fixed time.
- The guard used to PAUSE the voice while Marko dictated and RESUME 0.8 s after; with F1-to-paste that resumes right after his dictation. Dictation now INTERRUPTS (MANTRA_VOICE interrupt_reading): stop, queue dropped, nothing resumes.
- A comment appended to a Swift line can swallow its `{` (again, in a python replace). Read the diff before pushing.

## 17.12.2026 (v69–v72): "reply" meant replay; the bar crops raw symbols; two SwiftUI traps
- Marko's "reply to the last talk" for the voice arrow = REPLAY the audio (he comes back, presses it, hears what he missed), NOT an answer box. v69/v70 built Answer Claude and were wrong; memory note voice-engine/replay-arrow-means-repeat.
- The arrow stands ALL the time the app runs (v72); the extra controls (▶ ■ SUB) only while speaking. Hiding it during readings (v71) was again not his wish.
- A raw SF Symbol at pointSize in a squareLength status item cropped in his menu bar (v70). Draw the glyph into a fixed-size NSImage with a margin (18x18, 1.5 pt inset) — the bar can never clip it.
- SwiftUI: a new Button inline in the big settings VStack timed out the type-checker (run 50073851095): extract the row into its own `private var versionRow: some View`. And SwiftUI wants Color: the repo's colour("#hex") helper, not AppKit nscolour (run 50075537201).
- GitHub's macOS queue can CANCEL a queued run (capacity): v71's first attempt died with zero steps run. `gh run rerun <id>`, poll in background; a `gh run watch` that exits early is not a conclusion.
- Installing over /Applications from a terminal is blocked on this Mac (auto mode classifier + App Management): the app's own updater is the proven path; when Marko pre-approves the update, the Update alert can be pressed by AX under the spotlight guard.

## 22.12.2026 (v73): a click on the band closes it
- Marko's "it does not close when I click" was v67's click-through: the panel ignored the mouse everywhere but over the keys, so no code in mouseUp could ever run. Look at `ignoresMouseEvents` before looking at the click handler.
- A real-click test under the guard: the guard's own bar (layer 1000) covers the lowest 42 pt of the screen, so click the keys above it; one hold is 90 s at most, so split the test; Macro's click is shorter than any sampling of the button state, use CGEventSourceCounterForEventType.
- STOP on the band quits the app AND the voice server (App.swift): a test that presses it must bring both back with `voicectl start`. A cold server makes all the sentences before it speaks (about 40 s for twelve).

## 23.12.2026 (v74): "it dies when the Star restarts" was mostly the STOP button
- Seven server deaths, three triggers: the old Star's Quit everything (1), STOP on the band (5: POST /speak/stop in voiced.log in the same second), the stale-panel relaunch (1). All met in applicationWillTerminate -> Switch.stopNow. Time beside another event is not its cause: read `log show --info` for process VoiceEngine (aevt,quit received, or a bare terminate:) and voiced.log.
- From v74 STOP on the band quits the app but leaves the server up (before: both).

## 27.12.2026 (v76): test the switch without touching his switch
- VE_STATE_FILE and VE_VOICE_URL (environment) point a second copy of the app at a temp switch file and a stand-in server; `voiceengine` with HOME=<temp> uses the same temp file. No saving and restoring of Marko's live state.
- nscolour("#hex") is calibrated RGB: #33D17A measured (51,213,148) on screen. For an exact colour use NSColor(srgbRed:...), measured (46,209,130) on the BenQ.
- A status item is found in AX under the app's AXExtrasMenuBar; its picture: `screencapture -l <window id>` of its own layer-25 window (wincap only takes layer 0).

## 27.12.2026 (v78): a drop-down whose opening press is also a switch
- An NSMenu swallows the next click on its own status item, and AXPress on it blocks until it closes. When that next press must act, use a non-activating panel with a global and a local mouse-down monitor, and let the local one leave the item's own window alone.
- `record ?? newest()` cached the first record for the app's whole life, so Replay repeated an old talk. A "last" thing is read at the press. The old test read one text only and never saw it: a test of "the last" needs two.
- "His hand wins" over a state file: compare inode and mtime of the file you wrote, not its word; off and on again is a press too.
- Never send `Click "Down"` and `Click "Up"` as separate Macro steps: the Recorder can stop between them and leave the button down.

## 27.12.2026 (v79): the click that missed was the menu bar moving
- While any macro runs, Macro Recorder's item grows from 19 to 135 pt (its status words). Everything LEFT of it moves 116 pt, and on the MacBook's bar the V vanished (no room beside the notch). The Recorder's click met another app's item. Sample CGWindowList DURING a macro, not before it. The V now stands right of it (`NSStatusItem Preferred Position`, points from the right end, written before autosaveName).
- `macro ax-find "Voice Engine" "#voice-letter" --menus`: without `--menus` ax-find reads windows only, so the V looked gone.
- A click test beside a live copy of the app must check, right before each click, that its OWN item is under the point: a probe once switched Marko's voice off. A script that waits for a lease must stop when the wait times out.

## 27.12.2026, v80 (the page and the door)
- The V stands in the bar of every display, each a window of its own: a "click elsewhere" monitor that compares with one button's window closes the page on mouse down and the press opens it again. Ask whether the window is a status-bar window.
- A panel that takes no focus needs `canBecomeKey` (typing in the search) and a WKWebView with `acceptsFirstMouse` (the first click works).
- panels.js: a folded panel that fills the page stayed empty (`.pn-folded>.pn-bd` wins); web/index.html shows it. Only the picture of every panel found it.
- A test copy of the app shares his preferences (same bundle id): VE_PREFS names its own set.
- v81: for the first moments after the start a status item has no place (x about 0, no real bar): anything that hangs under it waits, and is held whole on ONE chosen display. v80 went out with this fault; the test passed when it was slow and failed when it was quick.
