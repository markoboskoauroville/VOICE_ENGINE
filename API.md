# The API door of Voice Engine (Mantra)

**http://127.0.0.1:8987** (the Mac only; a call from another web page is refused, 403). JSON in, JSON out. It lives in the app
(`app/Door.swift`, `app/Api.swift`) while the app runs. The mini web page under the V (`web/index.html`) uses only this door.
Speaking itself stays with MANTRA_VOICE, 127.0.0.1:8837 (its own API.md).

| Call | What it does |
|---|---|
| `GET /health` | app and version |
| `GET /state` | everything: `on`, `last` (words of the last talk), `replaying`, `queue`, `speaking`, `server`, `page`, `targets`, `settings` (each with key, group, label, kind, value, limits or options, `why` when it cannot be changed now) |
| `POST /on` `/off` `/toggle` | the voice switch, the same file as `voiceengine on\|off`; off also stops the reading and empties the queue |
| `POST /replay` | the last talk again; again while it plays: stop |
| `POST /queue/clear` | empties the queue, the reading now playing goes on |
| `POST /set {"speed": 1.2, "size": 4}` | one or more settings; one bad value and nothing changes (400); a number past the end is held at the end |
| `POST /target {"id": "nothing", "on": true}` | where it speaks: `mac`, `pixel1`, `pixel7`, `nothing`, several at once; a phone that does not answer: 409 and the reason |
| `GET /dictation` | which dictation engine has F1: `engine`, `switching`, `engines` (each `id`, `name`, `installed`, `running`, `key`, `f1`, `why`) |
| `POST /dictation {"engine": "vox"}` | `vox`, `handy`, `speechify`: quits the others, starts this one, keeps the choice; not installed, or Vox is taking a dictation: 409 and the reason |
| `POST /targets/scan` | looks for the phones again |
| `POST /hear` | a spoken sample. ALOUD |
| `POST /subtitle/test` | a test subtitle on the screen, 4 s |
| `POST /server {"on": false}` | stops / starts MANTRA_VOICE; stopped, this app ends too |
| `POST /page {"open": true, "panel": "voice"}` | opens / closes the page; `panel` (targets, voice, subtitles, place, engine) lets that one fill it |
| `POST /update` | newest version: download and restart into it, else says so |
| `POST /quit` | Close app; the voice server stays |

Settings: engine speed volume voice model · duck · subtitles size bold colour word wordbg offset linger alwaysOn · benq position
column band grey bandmain · pin. A new setting is one line in `Api.all`; the page draws it by itself.

A test copy has everything of its own: `VE_DOOR_PORT VE_VOICE_URL VE_STATE_FILE VE_SUBTITLE_FILE VE_LAST_DIR VE_VOICEOUT VE_PREFS
VE_DICTATION_TEST VE_DICTATION_BOOT`
(see `tests/test_door.py`, `tests/test_dictation.py`).
