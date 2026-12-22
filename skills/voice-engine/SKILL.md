---
name: voice-engine
description: "Voice Engine (Mantra) menu-bar app and MANTRA_VOICE server :8837"
triggers: "Voice Engine (Mantra), the Mac menu-bar voice app (repo VOICE_ENGINE, server MANTRA_VOICE :8837). Use for ANY Voice Engine / copper replay arrow / repeat last message / UPDATE button / subtitle band / voice menu-bar task."
---

# Voice Engine (Mantra)

- Repo `~/Developer/VOICE_ENGINE` (private), app `/Applications/Voice Engine (Mantra).app`, bundle
  `community.auroville.voiceengine`; the voice server is MANTRA_VOICE on :8837 (`voicectl start|stop|status`).
  TAKEOVER.md and LESSONS.md in the repo hold the state and the traps; this skill is the first read.
- **Build only by GitHub**: push main → `.github/workflows/build.yml` → release vN marked Latest (whole numbers).
  Never swiftc/build.sh on the Mac. **Install through the app's own updater**: restart the app → it asks
  "vN is ready — Update?" → the detached script signs, swaps, reopens. From v72 the **UPDATE button** in the
  settings (AX `update`, `Updater.updateNow()`) does check+download+self-restart in one press; his press is the
  consent. A terminal `mv`/`ditto` over /Applications is blocked on this Mac (auto mode + App Management);
  when Marko pre-approves, the Update alert can be pressed by AX under the spotlight guard.
- **The copper (#e8a07a) circular arrow** (AX `replay-last`, `app/ReplayArrow.swift`) stands ALL the time the app
  runs (v72). One click REPEATS the last reading: saved clips via POST /speak, or the text re-read with
  `"user": true` when the audio is gone; a reading that is on stops first (synchronous /speak/stop); a second
  click stops the repeat; a copper stop square while it plays; dimmed before anything was read. While a reading
  is on, ▶ ■ SUB stand to its left (MenuControls). It never takes focus.
- **Marko's "reply to the last talk" = REPLAY the audio**, never an answer box (v69/v70 built Answer Claude and
  were wrong; he: "I'm not at my room, you say something, I didn't hear you, I come and press this arrow").
  Nothing on the subtitle opens Answer Claude any more (v73).
- **A click on the subtitle band outside its buttons closes it at once** (v73, his words 22.12.2026); the voice reads on.
- **Menu-bar glyphs**: draw the symbol into a fixed 18x18 NSImage with ~1.5 pt margin; a raw SF Symbol at
  pointSize in a squareLength item cropped in his bar (v70).
- **SwiftUI traps**: a new Button inline in the big settings VStack times out the type-checker — extract the row
  into its own `private var ...: some View`; SwiftUI wants `Color` — the repo's `colour("#hex")`, not AppKit `nscolour`.
- **GitHub macOS queue**: a queued run can be CANCELLED by capacity (zero steps); `gh run rerun <id>` and poll in
  background; a `gh run watch` that exits early is not a conclusion.
- Tests, always under `guard run --estimate N --spotlight "Voice Engine" --`: `tests/test_replay_arrow.py`
  (arrow during reading too, repeat, stop, stays), `tests/test_update_button.py` (button → newest-version alert),
  `tests/test_band.py` (subtitle band; `--clicks` places, `--keys` buttons, each its own guard run). AX ids: `replay-last`, `update`, `sub`, `voice-engine-switch`.

## Mistakes already made
- v69/v70: read "reply" as answer and opened Answer Claude; v70's raw symbol cropped; v71 hid the arrow during
  readings. All corrected in v71/v72 by his words, not by guessing.
- Committed a `tests/__pycache__/*.pyc` once; .gitignore now covers it.

## Run log
- 17.12.2026: v69–v72 (replay arrow always + UPDATE button). Runs 50067506635 (re-run after queue cancel) and
  50075937678 green; releases v71/v72 Latest; installed via updater; both tests PASS under the guard; icon
  capture whole. Memory: MANTRA_MANIFEST memory/notes/voice-engine/replay-arrow-means-repeat.md.
