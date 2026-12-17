# Momentary updates

## 13.10.2026: the subtitle closes 2 s after the voice
> "Speechify was working nice voice have to close subtitles on the screen after 2 s and it's done this default action for now can be changed in the Swift app"

Status: done the same day: STAYS AFTER THE VOICE defaults to 2 S (subtitle.json, the Swift app's default and its
choices 2 S / 30 S / 2 MIN / 10 MIN / FOREVER, voice.lua's default).

## 13.10.2026: choose the engine in the app
> "in the AppCloud to Mantra Voice, there must also be options for which engine to use. Now we can add the original Speechify engine to talk with me and another session live session on this computer is doing Swift-Lua to Swift conversion. Ask it to upgrade that app"

Status: built 13.10.2026 as v6 by "mantra: Lua to Swift". THE VOICE ENGINE is the first row of the window: CLONE or
SPEECHIFY (Beatrice), under CLONE every cloned voice from GET /voices, HEAR IT says one sentence through /speak.
A tap is POST /current (API.md); the row reads the live choice every 3 s, and says "VOICE IS OFF" when :8837 does
not answer (it never starts the voice). Checked: the row shows CLONE · GWYNETH and the 7 voices, as /voices says.
Marko to try: SPEECHIFY, HEAR IT, then back.

## 13.10.2026: no band behind the subtitle on the first screen
> "please remove background for subtitle from the first screen"

Asked which: "Big screen (2560 wide)", the main display with the menu bar. Status: built v7 13.10.2026: BAND ON THE
BIG SCREEN ON / OFF in the window (subtitle.json `bandmain`), set OFF; MANTRA_STAR voice.lua draws no band on the
main screen then (Hammerspoon restarted, pid 14192 → 18649). Marko to look: the overlay does not show in screencapture.

## 13.10.2026: the subtitle itself into Swift (v8)
> "We are quitting the Lua, no more Lua, only Swift" (Marko, 13.10.2026)

The speaking subtitle (MANTRA_STAR apps/voice.lua, VOICEBUBBLE) becomes the engine inside this app. **Status:** built v8
13.10.2026 (app/Subtitle.swift; AppKit life, the window on demand, no Dock icon). Checked by screenshot with
--test-subtitle: the MacBook's band with − + and PREVIOUS NEXT REPLAY CLOSE, the big screen letters only (bandmain off);
the settings window reopens. Not checked: a real reading with the word highlight (the voice server was down).
voice.lua steps aside while this app runs (MANTRA_STAR 3310386, at the next Hammerspoon restart). Marko to try.

## 19.10.2026: the voice blob (pause, cancel, start from the top, subtitles on/off), like Speechify's

> we need to improve interaction with the voice. After you finish your prompts and your processes in cloud code, there is battery speaking to me what happened, which is nice. But sometimes I want to stop her. So please open the blob which looks like speechify blob, and I can pause, I can cancel, and I can start from the top. Start from the top is circular arrow, cancel is x. Let's build that. So while she's speaking, I have the same blob as speechify. If you don't know how it looks, look at the desktop. I just took a screenshot of the blob itself, so you can copy the looks. Of course, blob can be moved by mouse, and then you need to remember the last position

> For some reason lately I don't see subtitles. But this blob can enable disable subtitles as well. Put this also as a feature.

**Status:** built 19.10.2026 (v10, app/Blob.swift). The blob, from his Speechify screenshot: a dark pill, grey round ✕ (cancel: /speak/stop, the subtitle goes too), the white dotted wave (moving while she speaks, flat dots while paused), CC (the subtitle on/off, kept in ~/.config/subtitle.json as `subtitles`), ↻ (from the top: /speak/top), the blue round pause/play (/speak/pause). Shown while the voice reads, gone a moment after; dragged by its body, its place kept (UserDefaults blobOrigin). Seen in screenshots: speaking (wave, ⏸), paused (dots, ▶; the voice's clock held), from the top (sentence 1, played on), subtitles off (no letters, CC dimmed), gone after the end. Why he did not see subtitles: the app was running (v9 since 06:00) and they showed, at the TOP, 3 % letters, no band on the big screen (his settings), easy to miss over an app. Marko to try the clicks and the drag.

## 19.10.2026: the blob's wave is the voice's own FFT bands

> Please fix the Visualization on the reader. What's going on is that um It's just animation, it should react to the voice itself. So make uh Like divided by bands. Like visualization of the FFT, FFT analyzation. In these vertical lines.

> please, I have a professional meter. We together we develop it, and you can just take the code from that audio tools. Spectral analyzes mantra same as flux and find a suitable meter from there and just attach it to this blob. Please

**Status:** built 19.10.2026 (v11): the 11 bars are MANTRA_VOICE's GET /speak/bands through SPECTRAL_ANALYZER's
SPECTRUM ballistics (4.5 dB/oct tilt, attack at once, 30 dB/s release), asked 24 times a second; seen moving in screenshots.

## 19.10.2026: a setup gear on the blob

> please also add to the blob setup gear icon

**Status:** built 19.10.2026 (v11): ⚙ between CC and ↻ opens the settings window; the blob is 248 wide.

## 19.10.2026: no held peaks on the blob

> looking good, but don't hold the peaks, please

**Status:** built 19.10.2026 (v11): the peak dots are gone, the bars keep the analyzer's attack and release

## 19.10.2026: only the upper half

> this is good, but I want to bring it a step forward. Only upper half you need to show me

**Status:** built 19.10.2026 (v11): the bars stand on one line 9 points up and rise, as a spectrum does; seen in screenshots.

## 19.10.2026: fall off much faster

> this is almost good, but make it fall off much faster

**Status:** built 19.10.2026 (v11): the release is the analyzer's VERY FAST, 120 dB/s (was MEDIUM, 30)

## 19.10.2026: the blob can be turned off in the settings
> please in the voice reader for Claude in the settings add a setting to turn it off so it doesn't reappear again

Status: built v12 19.10.2026: THE BLOB WHILE SHE READS, ON / OFF, second row of the settings window (subtitle.json `blob`,
ON by default); OFF hides it at once and it does not come back with the next reading. Seen in a screenshot: the row and
v12 (old pid 64349 → new 10240). Marko to tap OFF.

## 19.10.2026: no off switch for the blob; the voice engine ON / OFF instead
> I don't want to off switch to the blob. Blob always needs to be on. I want at the top of settings when the blob appears there is a setting icon, and then in that window at the top voice engine off on off so I can turn it off

Status: built v13 19.10.2026: the v12 blob row is gone (the blob is always on). THE VOICE ENGINE, the first row, has ON / OFF:
OFF stops the reading now (/speak/stop) and writes `voice: false` to subtitle.json; the Stop hook subtitle_answer.py (hub)
reads nothing then. Checked: the row in a screenshot (v13, old pid 10240 → 10865); the hook's switch read False after OFF,
True after ON. Marko to tap OFF and see that the next answer is not read.

## 19.10.2026: ✕ at the far upper-right of every window
> please unify the position of the close button on every application. It's far upper right corner. There is X to close the dialog in every dialog, same

Status: built v14 19.10.2026: ✕ at the right end of THE VOICE ENGINE's ON / OFF line in the settings window (closes the
window, the app stays on), and ✕ at the upper-right of the Answer Claude box (closes it, nothing sent). Checked: the
settings window captured by itself, v14 and the ✕ (the app was not running at the time, started: pid 22039). The
answer box's ✕ is not seen yet (it opens only from a click on the subtitle).

## 28.10.2026

"please, when you read anything from this chat or anything using this local voice engine, you need to give me Blob to control this voice. Blob has a simple user interface: one arrow, a round arrow going backwards. It means repeat, repeat from the top. It has pause, and it has X to stop talking, and that's it. It's similar to this Blob from Speechify, which I'm using, and you can see the screenshot on the desktop from it right now. That's it"

"please read me the workflow aloud and with the blob for controlling the voice on voice engine, please"

"and you need to discretely display it on the bottom of the screen every time the voice is read"

"please include the voice engine just at the top of the user interface. I want to be aware of what kind of engine is used for voice. We have API to Speechify. Then you need to put Speechify API. I have a local voice engine. Then you put Local Voice Engine. If you have something more, let me know"

"it's at the top of this cloud in the marko voice user interface. Put all the engines, and the ones which are not active are grayed out. The ones which are active are in the green color"

"between two voice engines, put one pipe so I know where one ends and the other begins"

"Pipe should not be grey. Should be yellow"

## 31.10.2026: the label over the subtitle, the BenQ without its band

> First, please fix my voice blob. Whatever is written atop of the voice blob, now it's written Speechify API batteries. It's written over subtitles. And on the BenQ screen under subtitles I don't have grey background. What's going on? Why left and right screen are different? I don't understand this. Please make them look the same. And that's it. Fix my... How we call this application? Voice application.

- The engine label is drawn over the subtitle: never overlap. **Status:** done v16: the name under the pill
- The BenQ without its band: both the same. **Status:** done: "BAND ON THE BIG SCREEN" (bandmain, off since 13.10.2026) switched ON in ~/.config/subtitle.json; seen on both screens

> Problem with Speech Blob is that behind this status line there is kind of background. I mean second layer of background. I need black background but I don't need another background. Fix user interface.

- Only the pill's own black background. **Status:** done v17: window shadow off (pid 36369 -> 70542)

## 31.10.2026

> Now this reading what happened has bugs. I clicked on the subtitle itself and it disappeared. Then I clicked on the blob to bring back the subtitle and it didn't bring it back. So my subtitles were completely gone. Please, what you need to do is fix this behavior and add to the voice, please add a feature that I can click on the subtitle and pull it vertically only on the screen, wherever I want to, with my mouse while it's reading, while at the same time.

- A click on the subtitle made it disappear; a click on the blob did not bring it back: fix. **Status:** done v18 (click never hides; double-click = answer box; blob click and CC bring it back)
- The subtitle band dragged with the mouse, vertically only, anywhere on the screen, while it reads; the place kept. **Status:** done v18 (ypos in subtitle.json); Marko tests the drag

> Subtitles working fantastic. It's all working.

- v18 tested by Marko: drag, click, blob bring-back all work. **Status:** done, confirmed 31.10.2026

## 31.10.2026: ON, OFF and TOP in every application

> "Please go to all the interface of my applications. Each needs to have the same user interface elements. On, off and top. Please build it in every application."

The first row as in MANTRA_MANIFEST swift-apps.md, "The first row of every app: ON OFF … TOP ✕": ON, OFF, the name, TOP (always on top, UserDefaults `onTop`), PERMISSIONS while missing, ✕. Only what is missing is added. **Status:** done 31.10.2026, v19. **Claude to Marko voice (Mantra):** its settings window already had THE VOICE ENGINE ON / OFF (left exactly as they were: OFF = answers not read, which is how it stays); TOP added on that row before the ✕ (green = settings window level .floating, UserDefaults `onTop`, applied when the window opens); TOP and ✕ are Accessibility buttons `top`, `close`. The blob and the subtitle are untouched. **Answer Claude (Mantra):** the box had only its ✕; it now has the whole first row ON OFF · ANSWER CLAUDE · TOP ✕ (OFF closes it as the ✕ does: nothing sent; TOP is on by default = the screenSaver+1 level it always had, grey = a normal window; `onTop` kept in its UserDefaults; ids `on`, `off`, `top`, `close`); the box is 30 pt taller and its Info.plist now carries the version. Checked: both windows captured by id, TOP pressed through Accessibility (settings layer 0 → 3 → 0; box 1001 → 0 → 1001), a test box closed with `close`. Claude to Marko voice quit politely (NSRunningApplication.terminate, not speaking) and reopened with `open -g --args --login` (pid 68778 → 94423; it had no window open). The Answer Claude box that was open since 09:48 (pid 48815) was left alone.

## 1.11.2026 (Voice of Claude and Claude to Marko Voice become one app: Voice Engine)

> Please unite both applications into one. Voice of Claude Mantra and Claude to Marko Voice Mantra should be one app and actually I want to unite the voicing engine for the whole computer. So we need to call it voice engine. That's it. So both applications now becoming voice engine. and in the control of how actually subtitles are displayed, I want to have some kind of different words because I don't understand this control panel. So the band on the big screen. this confusing word. We need to call what's appearing on the on the screen subtitles and then you're going to see what can be control for subtitles and please copy exactly this user interface on the desktop.

**Status:** done 1.11.2026 (v20): Voice Engine (Mantra) installed and running, the two old apps in the Trash, the star row and voiced.py point at it; the window seen in a screenshot: ON OFF · VOICE ENGINE · TOP ✕ with the three parts, WHICH VOICE SPEAKS, SUBTITLES with every control renamed (band → background, big screen → main screen); `--status` prints the parts. The repository renamed CLAUDE_TO_MARKO_VOICE → VOICE_ENGINE.

## 1.11.2026 (a held voice says why, and can be released)

> Please update the voice app if it stops. It just inform me what is taking the sound. So I'm informed. Now I was confused. Understand. If it's it needs to give a reason. Pause because of this and that. that. And then I can skip it and the voice will read. It will not be blocked without being able for me to unblock it.

> The app is only not starting, I mean the reading is not starting if I'm reading to my voice to text application and to Speechify. If I'm sending audio to these two applications, you are pausing your answers through my voice engine. So we are just limiting to this. All other open applications which are recording, taking my sound, you need to ignore.

**Status:** done 1.11.2026 (Voice Engine v21–v22 + MANTRA_VOICE): only Voice to Text (Mantra) and Speechify hold the voice, every other recorder ignored; while held, a notice under the blob says why ("WAITING: VOICE TO TEXT (MANTRA) IS RECORDING YOU", seen, the whole sentence) with READ ANYWAY; tested: held → playing at once, the next reading guarded again.

## 2.11.2026, evening
Marko: "Also, when you talk, I need Simple Blob to stop talking if I know what you're talking about. Now nothing is happening. You're just talking, and I have zero control."
Found: the running copy (since login) had stopped polling GET /speaking: no blob, no subtitle. Relaunched: blob back. Fix: v23, a stuck poll is dropped after 3 s.
Marko: "Better idea. Let's forget the blob. Make a triangle when you are playing at the. Menu bar and then I can just stop you. So you have stop, you make two buttons, one is square to stop completely and the triangle to pose."
Marko: "Yes, continue building this one, and also add a third button which looks like a subtitle. Maybe in one square or rectangle you put \"Sub\", and when I click \"Sub\", I can see subtitles. But by default, you are not showing me subtitles."
Marko: "The order is triangle, square, and then sub."
**Status:** done v23–v26: ▶ ■ SUB in the menu bar, blob gone, subtitles off by default; tested by AX (pause, play, sub on/off, stop) and positions (▶ ■ SUB left to right)

## Request (4.11.2026, ~08:25 CT, Mac session in MPA)

> enough of upgrading for today. We stop here. Hammerspoon needs to be still running. Only one fix you need to do in my voice engine. There is a control of subtitle which is coming at the menu bar, but actually it is not coming. And there is a bug. Sometimes it comes. If I press Subtitle, then this icon for controlling Subtitle disappears. So it's very buggy. I want to switch it on/off like a display switch: Subtitles on/off, and the icon is always there to invite Subtitles. Please check if any application is using a different voice engine. If they have multiple voice paths, sometimes I can hear the voice without subtitles and without controls on the menu bar. I'm not sure if that's the case. Please check. If there are any other ways to talk with me, are there any other ways? What do you need to do to delete them? Only one way should be common

**Status:** saved first.

> (during the request above) also, subtitle controls. They have some action buttons on the right side. You need to rename them like this: - Hide hides the subtitle, so I don't need to reach for the menu bar. - Stop stops the talking completely. It exits the engine. These two controls I need on the right side. All other controls can just disappear, because font size is good, color is good, everything is good. I just want these two controls on the right side. They can also be symbolic. You can find the font which has these two symbols. Stop is a square, and to hide the subtitle, you find some icon which is available in some font which symbolizes the hiding or the subtitle itself, something meaningful there can also be Next and Reply. Just find visual symbols, icons in some font

**Status (4.11.2026 ~08:45 CT, v28–v29):** SUB is in the menu bar from the engine's start, never removed, a switch: ON = an orange box (the word cut out), OFF = an outline. The bug: "on" was a black box, invisible on the dark menu bar, so it seemed to vanish; the orange ▶ (paused / held) had the same fault and is now a real orange image. ▶ ■ come only while she reads, left of SUB. The subtitle: the left − + and PREVIOUS / NEXT / REPLAY / CLOSE are gone; on the right two SF Symbols (Apple's symbol font), HIDE = captions bubble (the subtitle goes, the voice reads on) and STOP = square (the reading ends); both are Accessibility buttons. Checked: menu bar capture (SUB orange while idle), a test subtitle with the two symbols. Hammerspoon is back (login item, autoLaunch, hs a plain link again).

## Request (4.11.2026, Mac session claude-code)

> please fix the bugs in my voice engine. In the subtitle, there is a stop button. When I press "Stop Engine Exit," the sub icon is left on the title bar. Everything should exit

**Status (4.11.2026, v30):** the subtitle's STOP stops the reading, waits for the server (1.5 s at most), takes ▶ ■ SUB out of the menu bar and quits the engine; quitting any other way removes them too. Tested: test subtitle, Stop pressed by Accessibility, the process and SUB gone. The voice server (:8837) keeps running; the star's tick starts the engine again.

## Request (4.11.2026, ~09:05 CT)

> please fix my voice engine. Right now it's not running. When I press A, sub is not appearing, and I'm missing the pause button. One more button must be there. Let me check if this is going to post. It doesn't work. Posing doesn't work. Then play/pause must be a toggle. Please fix my voice engine control. Playback on the menu bar now

**Status:** saved first.

> (during the request above) there is another bug. Now you close the engine, and the sub icon is remaining. Put subtitles and the icon, and the whole thing, the whole engine which generates subtitles and reads everything, should be under one app. It doesn't show me the icon background app, same as my API for Star Menu. Please make this in Swift and make it efficient and working flawlessly. That's the rule now

**Status (4.11.2026 ~08:40 CT, v30–v31):** ⏯ is one toggle: ⏸ (white) while she plays, ▶ (orange) while paused; a click wins over the next poll for 1.5 s. One app: Voice Engine (Mantra) owns the voice server (opening it starts the server, quitting it stops the server and every icon; the server stopped from outside → the app quits within 8 s); LSUIElement, no Dock icon, like Star API; `voicectl start` opens the app, `voicectl stop` quits it. Process patterns anchored on the python binary (the old `pkill -f 'MANTRA_VOICE/voiced.py'` also killed any shell that only mentioned it). Tested with real clicks: SUB six times during a reading (on = the subtitle on both screens, off = hidden, the voice reading on), ⏸ → ▶ (position held) → ⏸ (reading on); lifecycle: start, quit, start right after quit, stop, start. The voice models themselves stay Python inside the server (Qwen/Beatrice/Speechify code); the app is their one door and one life.

## 5.11.2026

"please debug my voice engine on this. The part on the menu bar after playing is finished: the sub icon is staying. The sub icon is part of the play and stop buttons. The play and stop buttons should be gone at the same time"
**Status:** saved first. (Replaces v28's "SUB always there": SUB now comes and goes with ▶ ■.)
**Status (5.11.2026, ~12:20):** v32 built by GitHub (first workflow run), installed, running. Measured: while reading ▶ ■ SUB stand in the menu bar (both screens); after the reading 0 items.

## 5.11.2026 (~16:40)

> activate the shortcut while the voice engine is running. I can simply press Escape at that moment to stop it, and I can press the spacebar to pause it, and I can press the S key on the keyboard to show or hide subtitles. Simple as that

**Status:** saved first.
**Status (5.11.2026, ~17:10, v33–v34):** while a reading plays, Esc stops it, Space pauses / plays on, S switches the subtitles on / off, in any app (app/HotKeys.swift, a session event tap that takes the three keys only while ▶ ■ SUB stand; with ⌘ ⌥ ⌃ ⇧ they pass). Needs Accessibility: PERMISSIONS amber in the first row puts the app in the list (v34); Marko switched it on, the app needed one restart to see it. Tested with real key codes (CGEvent posted at the HID tap) during a reading: S → subtitles true, S → false, Space → paused, Space → playing, Esc → reading off. Note: Macro Recorder's `Send "s"` types the character with key code 0, so it cannot test S; real key codes were used.

## 6.11.2026: Space passes through

"update Voice Engine shortcuts. I want it so that when I press the spacebar, it actually passes through this application. It means it stops the playback. It pauses the playback, but at the same time, for example, if I'm in DaVinci Resolve, it starts to play my video, and when I press space again, it continues my voice. It's not swallowed by the voice engine. It is pass-through"

**Status:** saved first (6.11.2026).
**Status (6.11.2026, ~03:05):** v35 built by GitHub (run 42147833342, green, release v35 Latest), installed, signed Mantra Apps, restarted with voicectl (running, no PERMISSIONS word = Accessibility still on). Space now pauses / plays on the voice AND goes to the app in front; Esc and S still taken. Marko to try it in Resolve.

## 6.11.2026 (~20:05): no shortcut keys, mouse only, STOP on the subtitle

> Please fix my voice engine and it's Subtitles and shortcut keys. So please remove any shortcut keys from it. It doesn't use Keyboard to be controlled, only the mouse. And in the subtitle itself. If it's not already present add the stop button.

**Status:** saved first (6.11.2026). Plan v36: HotKeys.swift (Esc / Space / S) and the PERMISSIONS word (it only existed for those keys) removed; STOP (square) already stands on the subtitle's right side since v29, kept.
**Status (6.11.2026, ~20:15):** v36 built by GitHub (run 42277711119, green; the first run was cancelled waiting for a runner), installed, signed Mantra Apps, running (pid 68574). Seen on screen: the subtitle shows HIDE and STOP (square) on the right. No key handling left in the app.

> Please improve subtitles in my voice engine. Um they don't have shadow. So if something is in the background I don't see make a hard shadow.

**Status:** saved first (8.11.2026). Plan v37: a hard black shadow (no blur, offset down-right) under every subtitle word, sized with the text.
**Status (8.11.2026, ~16:05):** v37 built by GitHub (run 42492245143, green), installed, signed Mantra Apps, running; the shadow seen in a screenshot of a reading.

> fixing my subtitles, my voice algorithm in the subtitles. I'm missing the pause there. There is a stop, there is a hide, but there is no pause to continue later.

**Status:** saved first (8.11.2026). Plan v38: PAUSE / CONTINUE button on the subtitle beside HIDE and STOP (AX id `subtitle-pause`); the server's POST /speak/pause already holds the word exactly. No hot key (v36: mouse only).

## 9.11.2026: the replay player stays in the menu bar

> Please repeat the last voice: I was not here and now you need to update my voice engine. After the voice is played, you keep the player in my menu bar and then I can replay the message. If I press stop on a message which is not playing, then this menu bar player disappears.

**Status:** saved first (9.11.2026). Plan v40: voiced.py (MANTRA_VOICE) writes every finished reading to ~/.voice_engine/last/ (record JSON + copied audio, newest 3 kept); the Engine (app/Replay.swift) shows a replay item (play, becomes stop while playing) and a stop item in the menu bar; stop while idle removes both until the next message. Replay goes through POST /speak with the saved clips, so the subtitles run again.

## 13.11.2026: subtitles never appear (bug)

> Fix the bug with voice engine. I am pressing subtitles ten fifty times. And nothing's happening. Subtitles are not displaying. Why this bug happened?

**Status:** saved first (13.11.2026). Plan v41: self-heal after show (verify panels on screen within 0.5 s, else recreate once and log), rebuild panels on wake / screens wake / active space change; cause in LESSONS.md.

## 13.11.2026
"I have now wished to have more action buttons in my voice when the subtitle is there. I need arrows to speed up or slow down reading, and I also need simple skip buttons, like in any player, so that I can go to the next sentence quickly that's the last sentence, then. The next thing in queue is playing".

## 13.11.2026 (v43)
"when I have a lot of these controls, my subtitles are not anymore in the center. Please center them and make controls in multiple lines, in three lines." Also: "The plus and minus is not working. I just press it, it comes to 0.8".
"I need more margin from the left and right side for my subtitles. Make bigger margins. Let me just maybe make a golden cut from the left side and the right side, so when I'm in front of my screen, I don't need to move my head too much. Make everything basically narrower, so the text is fitting with a big margin from the left side of the BenQ and the right side ... or any other monitor for that matter". And: "subtitles are mess ... Fix subtitle by testing, clicking on every icon, and seeing if it behaves."
"exactly the same for the controls as for the subtitles. They need to have hard shadow, so they follow the same design rules."
"for subtitles, follow the rule from TikTok, Instagram, etc. We want maximum 4 words at one time on the screen. That is it. 4 words maximum"
"I want to be able to drag them on the screen up and down only, not to the side, and they remember its last position and they keep it there."

## 14.11.2026 (v46): speak on every Voice Engine, a speaker per engine
"we need to update the voice engine Open Voice Engine. I want to see all the Voice Engine available to tell skill. And next to each engine, there will be a speaker icon. If I enable that speaker icon, you are speaking to that engine from this computer. Also in the list is local computer. I can easily disable the local computer and talk only. Connection Keeper version 61 is installed, and I tested. I can talk only. Actually, you can talk only. To enable devices, so I can also disable the local computer not to be used in the speaking of anything."

**Status:** DONE v46–v48 (14.11.2026): installed, SPEAKS ON seen in screenshots, langsay and /speak reached the Pixel only. Plan was v46: a SPEAKS ON list in the window (This Mac + every phone with Voice Engine Android), a speaker per row; ~/.voice/outputs.json read by langsay, phonesay and voiced, replacing ~/.voice/route.

## 14.11.2026 (v47)
v46 window was taller than the screen: the top (switch, SPEAKS ON) was cut off. v47: the rows scroll, the window fits the screen and can be resized.

## 14.11.2026 (v49): tabs
"please change this user interface into tabs because there are too many things on the screen at the moment. So give me the tabs for each section of the user interface"

**Status:** DONE v49 (14.11.2026): built green, installed, every tab pressed by AX and seen in a screenshot. Plan was v49: the first row (ON OFF VOICE ENGINE TOP ✕) stays; under it the tabs ENGINE · SPEAKERS · VOICE · SUBTITLES · BACKGROUND, the last tab remembered.

## 14.11.2026 (v50): no drops when the voice is sped up
"star new agent to fix voice engine whe i speed up voice it drops plaase buld huge buffer so no drops i accouring"

**Status:** DONE 14.11.2026 in MANTRA_VOICE voiced.py (the player lives there, no app change, still v49): 6 s buffer, stretch done ahead, head start scaled by speed. Measured maker-wait silence before about 10 / 3.6 / 13 s at 1.0 / 1.6 / 2.0x, after 0 / 0 / 0.

## 14.11.2026: who is talking (v50)
"That engine needs, when it is talking, the message at the top to be written, not read ... at the top it should be the session name, so I know who is talking." (saved first in MANTRA_VOICE/momentaryupdates.md)
**Status:** DONE v50: the subtitle band shows (SOURCE) at its top from GET /speaking `from`; the updater asks at start.

## 14.11.2026 (v51): the subtitle gets the Voice to Text look
"correct my voice engine with subtitle. At the top there is a name of the session writing it. So, look at this actually voice to text engine. I have a small display at the top. I want the same user interface for subtitle, like a window to the subtitle and small display at the top telling me where it's coming from. So we are changing the look, it's not anymore the look which is primitive like cheap subtitle, now it's professional look. with the style of my black icons"

**Status:** in progress (plan v51: a dark rounded window, a small status display on top with the source, the controls as black round icons).

## 14.11.2026 (v51, more exact reference)
"the same design we need for these subtitles. Look at subtitles of TTT which are coming above the keyboard. We want the same design here. We are improving the design."

**Status:** DONE 14.11.2026, v53 (v51 and v52 were built first; v52 changed the colours to TTT's, v52's card fill was lost to a comment, fixed in v53): GitHub run 43604956339 green, release v53 Latest, installed, signed Mantra Apps, seen in a screenshot on the MacBook screen.

## 15.11.2026 (v54): stuck Play, one row, transparent
"Please fix, by the way, the voice thing. Now it wants to say something, and it's stuck. I merely just need to press Play, but this button in this kind of pyramid shape is ineffective. Make all buttons in one line, please. Make the vertical size less, and make this background transparent, maybe 20%."

**Status:** DONE 15.11.2026, v54 (run 43687787531 green, release Latest, installed).

## 15.11.2026 (v55): transparency the other way round
"The transparency of the engine should be opposite, not 20% transparent and 80% opaque. I don't know what I mean. Not fully transparent, a little bit transparent."

**Status:** DONE 15.11.2026, v55 (run 43687948293 green, Latest, installed).

## 15.11.2026 (v56): green icon
"Also I have two application, one is voice to text and another is voice engine. And they both have same icon so I am confused. Let the voice to text be red icon and let the engine be green icon."

**Status:** DONE 15.11.2026, v56 green icon.

## 15.11.2026 (v57): free window, one screen
"And by the way, now I want that this voice engine which types on the screen, I can move the blob with the text only up and down. Please free it completely. And please write it only on one screen and then I can move it where I want and then you remember the last position."

**Status:** DONE 15.11.2026, v57 (run 43707865230 green, Latest, installed).

## 16.11.2026 (v58): resizable subtitle, only the text scales
"Please fix the voice engine subtitles so I can actually resize the window itself. And as I am resizing, only thing which is changing size is the text size of the subtitles, rest stay the same."

**Status:** built 16.11.2026, v58 (see TAKEOVER).

## 16.11.2026 (v59): own resize edges, text inside its own area
"Please fix my voice engine subtitle part. It needs to have resizing so if I drag from left or right edge it resizes the subtitles horizontally. if I drag for the corners it resize both axis horizontal and vertical and make sure text never leave its border doesn't go under the buttons or anything it must be in his own area all the time"

**Status:** built 16.11.2026, v59 (see TAKEOVER).

## 16.11.2026: hover card and pipes (Marko, 16.11.2026)
"Please with all my apps on the menu bar, make a comprehensive pop-up menu. When I hover over, I want to see what is it and what is it doing." and "for my apps always make a pipes before and after so I know where one app ends and other begins."
**Status:** saved first; building in v60 (HoverCard kit; pipes before the leftmost and after the rightmost item of the group).

## 17.11.2026, v61: Clear queue
> 62 readings piled up and silenced his replies; he needs one click to empty it.

Status: built by GitHub (see the run). CLEAR QUEUE (N) is a key in the subtitle band's row (Subtitle.swift `clearQueue`, `paintClear`), N from GET /speaking `queue`; a click posts /speak/queue/clear (never /speak/stop), the reading playing is left alone, the key shows "Cleared N" for 2.5 s. ROWW 444 -> 610. The updater (Updater.checkAtStart) has been in since v50. Not yet clicked in the running app.

## 17.11.2026, v62: Clear queue moved to the main window
> Not on the subtitle band (it only shows while a reading plays); in the main window next to the on/off switch, always visible.

Status: v61's band key removed (Subtitle.swift back to v60). `Switch.queueLabel` / `clearQueue()` / `look()` (App.swift) poll GET /speaking `queue` each second and post /speak/queue/clear; the pill sits in SwitchRow after VOICE ENGINE, AX id `clear-queue`. Shows "Cleared N" 2.5 s, "Not cleared" without an answer. Not yet clicked in the running app.

## 17.11.2026, v63: the queue count "(N)"
> Show the number of messages in the queue in parentheses at the end of the row of buttons, in both places.

Status: `QUEUE_N` / `queueText()` (Subtitle.swift) is the one source, written by `Switch.look` (main window, a Text after the ✕) and `SubtitleEngine.heard` (band key COUNT after STOP, drawn as plain text, 40 pt, ROWW 444 -> 484). Always shown, "(0)" when empty. Clear queue stays only in the main window. Not yet seen in the running app.

## 21.11.2026: one global VOICE ENGINE ON / OFF switch (Marko, 21.11.2026)
> "We need to create this simple rule for voice engine. There is voice engine app Swift app here. And put the voice engine switch on off. And then all session speaks or all sessions are quiet. Very simple. I am missing the button at the top which is very easy to understand. Voice engine on off."

**Status:** saved first; building in v64 (state file ~/.mantra/voice_engine_state, gate in langsay and MANTRA_VOICE, command `voiceengine`, button at the top of the window).

## 14.12.2026: subtitles on the BenQ, whole width, all the time (Marko, 14.12.2026)
> "Yes, now you are here. Give subtitles on the BenQ, please." ... a minute later: "Actually, subtitles on the whole screen all the time, please."

**Status:** saved first; built in v67 (settings ALWAYS ON and SCREEN: BENQ, WHOLE WIDTH; clicks pass through except over the keys).

## 14.12.2026 (v68): subtitles go by themselves; F1 stops the voice; enterprise grade (Marko, 14.12.2026)
> "Again, the voice engine died. It doesn't talk to me, and this subtitle is nonstop on screen. Listen, if I press F1 to talk with you with Speechify or Vox engine, and then I press F1 again to paste the text, then Vox voice engine continues to read and showing the subtitles. When you read to the end, subtitles go by themselves. They are stuck on the screen, motherfucker. All these days, please make the application enterprise grade and the quality of hacker."

**Status:** saved first. Quick fix at once (alwaysOn false in ~/.config/subtitle.json, the stuck band hidden); v68: alwaysOn default false, band state machine + watchdog, F1/dictation interrupts the voice for good (MANTRA_VOICE MicGuard), self-test at launch, error line in the band.

## 17.12.2026 (v69–v72): the copper arrow repeats the last talk, all the time; UPDATE button (Marko, 17.12.2026)
> "When voice stops running, I want to have a circular arrow which reminds me of reply in my color of copper, and then I can reply to the last talk." ... "this icon ... is actually literally repeating ... repeating the last text ... I come and press this arrow." ... "The copper arrow should be all the time there while the engine is running ... I can reply anytime, even after I have toilet." ... "an update button so it restarts itself and then gets updated. We don't need to do this work."

**Status:** v69/v70 first opened Answer Claude (wrong reading of "reply") and v70's glyph was cropped; v71 made the arrow repeat the last reading (clips, else text with user:true) and drew the glyph in a fixed 18x18 padded box; v72 keeps the arrow standing ALL the time (▶ ■ SUB join only while speaking; a press stops the reading that is on and repeats at once; dimmed before the first reading) and adds UPDATE beside the version (AX `update`, Updater.updateNow: one press checks, downloads, the app restarts itself into the new version). Built by GitHub (v71 run 50067506635 re-run after a queue cancel; v72 run 50075937678 after two compile fixes: SwiftUI type-check timeout -> versionRow subview, NSColor vs Color -> colour()), releases v71/v72 Latest, installed through the app's updater, selftest ok, tests/test_replay_arrow.py and tests/test_update_button.py PASS under the spotlight guard, icon capture whole. Skill skills/voice-engine/SKILL.md created.
