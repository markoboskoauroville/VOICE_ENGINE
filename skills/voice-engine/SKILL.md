---
name: voice-engine
description: "Voice Engine (Mantra) menu-bar app and MANTRA_VOICE server :8837"
triggers: "Voice Engine (Mantra), the Mac menu-bar voice app (repo VOICE_ENGINE, server MANTRA_VOICE :8837). Use for ANY Voice Engine / letter V / replay last talk / voiceengine say / repeat last message / UPDATE button / subtitle band / voice menu-bar task."
---

# Voice Engine (Mantra)

- Repo `~/Developer/VOICE_ENGINE` (private), app `/Applications/Voice Engine (Mantra).app`, bundle
  `community.auroville.voiceengine`; the voice server is MANTRA_VOICE on :8837 (`voicectl start|stop|status`).
  TAKEOVER.md and LESSONS.md in the repo hold the state and the traps; this skill is the first read.
- **Build on this Mac** (his word 25.12.2026, rule built-on-this-mac): `heavy run --mem 2 -- env NO_INSTALL=1 ./build.sh`
  (signs "Mantra Apps"), `ditto -c -k --keepParent` to build/app.zip, commit, push, `gh release create vN build/app.zip
  --latest` (whole numbers). The GitHub build workflow is switched off (26.12.2026).
- **Install**: register it on the Download Monitor, then `appinstall markoboskoauroville/VOICE_ENGINE
  "Voice Engine (Mantra).app" vN` (ran unhindered for v75). The in-app UPDATE button (AX `update`) also works.
- **The letter V** (AX `voice-letter`, `app/VoiceLetter.swift`) is the ONE standing menu-bar item: copper #e9853b = voice on, gray
  #7A8087 = off. v80: a press opens / closes the MINI WEB PAGE under it (`app/VoicePage.swift`, `web/index.html`) and switches nothing.
  ▶ ■ SUB come only while a reading plays. Not a login item (his word 27.12.2026).
- **The cloned voices for other machines** (28.12.2026): MANTRA_VOICE `lanapi.py`, port 8836 on the Wi-Fi and Tailscale addresses, only
  `GET /v1/voices` and `POST /v1/audio/speech` (Speechify's shape), `Authorization: Bearer` key; MANTRA_VOICE API.md, test `tests/test_lan_api.py`.
- **The API door** 127.0.0.1:8987 (v80, `app/Api.swift`, API.md in the repo): `GET /state`, `POST /on /off /toggle /replay /set /target
  /queue/clear /page /update /quit`. The page uses only this. A new setting = one line in `Api.all`. Test: `tests/test_door.py` (silent).
- **Targets**: `POST /target {"id":"nothing","on":true}`; ids mac, pixel1 (not set up), pixel7, nothing; unreachable = 409 with the reason.
- **Dictation on F1** (v82, `app/Dictation.swift`): `GET /dictation`, `POST /dictation {"engine":"vox|handy|speechify"}`: quits the others, starts this one, keeps the choice.
  `f1` true = it really has the key; Handy waits for Microphone and Accessibility until he allows both. Handy's shortcut is `fn+f1`. Tests: `tests/test_dictation.py`, `tests/live_dictation.py`.
- **Replay the last talk** (`app/ReplayLast.swift`): the newest talk again (saved clips via POST /speak, or the text re-read with
  `"user": true`), also with the switch off, which stays off; a reading that is on stops first; the line turns to Stop the replay.
- **When Marko asks you to talk: `voiceengine say en "text"`** (or `hr`): off -> it switches on, speaks, waits for the END,
  switches off; on -> speaks, stays on; his own press meanwhile wins. Never `voiceengine on` + langsay + `off` by hand.
  Give it a long timeout or run it in the background: it returns when the reading has ended.
- **Marko's "reply to the last talk" = REPLAY the audio**, never an answer box (v69/v70 built Answer Claude and
  were wrong; he: "I'm not at my room, you say something, I didn't hear you, I come and press this arrow").
  Nothing on the subtitle opens Answer Claude any more (v73).
- **A click on the subtitle band outside its buttons closes it at once AND ends the reading and its queue** (v75, his
  words 26.12.2026: "I want that it vanish and it stop talking"; v73's "the voice reads on" is replaced). The app runs on.
- **Menu-bar glyphs**: draw the symbol into a fixed 18x18 NSImage with ~1.5 pt margin; a raw SF Symbol at
  pointSize in a squareLength item cropped in his bar (v70).
- **SwiftUI traps**: a new Button inline in the big settings VStack times out the type-checker — extract the row
  into its own `private var ...: some View`; SwiftUI wants `Color` — the repo's `colour("#hex")`, not AppKit `nscolour`.
- **GitHub macOS queue**: a queued run can be CANCELLED by capacity (zero steps); `gh run rerun <id>` and poll in
  background; a `gh run watch` that exits early is not a conclusion.
- Tests, always under `guard run --estimate N --spotlight "Voice Engine" --`: `tests/test_update_button.py` (button → newest-version alert),
  `tests/test_letter_v.py` (the V, its drop-down, Replay, on its own copy of the switch), `tests/test_say.py` (`voiceengine say`, no guard),
  `tests/test_band.py` (subtitle band; `--clicks` places, `--keys` buttons, each its own guard run). AX ids: `voice-letter`, `replay-last`, `update`, `sub`, `voice-engine-switch`.

## Mistakes already made
- v69/v70: read "reply" as answer and opened Answer Claude; v70's raw symbol cropped; v71 hid the arrow during
  readings. All corrected in v71/v72 by his words, not by guessing.
- Committed a `tests/__pycache__/*.pyc` once; .gitignore now covers it.

## Run log
- 27.12.2026: v79 (the V right of Macro Recorder's item, so a macro can click it; find it with `macro ax-find "Voice Engine" "#voice-letter" --menus`); test_letter_v and --clicks PASS.
- 27.12.2026: v78 (one item V with a drop-down, `voiceengine say`), built here, released, installed; test_letter_v and test_say PASS.
- 27.12.2026: v77 (on = copper, off = gray), built here, released, installed; test_letter_v PASS.
- 27.12.2026: v76 (the letter V), built here, released, installed by appinstall; test_letter_v PASS.
- 26.12.2026: v75 (band click = vanish + stop), first local build, installed by appinstall; test_band --clicks/--keys,
  replay arrow and quit-keeps-server PASS.
- 17.12.2026: v69–v72 (replay arrow always + UPDATE button). Runs 50067506635 (re-run after queue cancel) and
  50075937678 green; releases v71/v72 Latest; installed via updater; both tests PASS under the guard; icon
  capture whole. Memory: MANTRA_MANIFEST memory/notes/voice-engine/replay-arrow-means-repeat.md.

## Never the Mac's robotic voice (Marko, 02.01.2027)

His words: "Please never talk with this robotic voice of computer. If Gabrijela is not working, you work with Speechify Croatian voice woman."
- macOS `say` (Lana or any other system voice) is never used to talk to him or his family, not as a fallback and not in a file.
- Croatian order: Gabrijela (Edge, hr-HR-GabrijelaNeural), then Speechify with a Croatian WOMAN's voice. Both fail: no voice, write it in the chat.
- Lines for a live session (a shoot, a guide) are made as files BEFORE people stand in place, and each file is checked (not empty, has a length).
