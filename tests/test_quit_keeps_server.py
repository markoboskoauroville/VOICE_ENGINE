#!/usr/bin/env python3
"""VE1 (23.12.2026): the app ending never switches the voice server off; only the OFF switch does.
Polls 8837 /health each second for 30 s while (3 s) the Star is quit and started again and (12 s) Voice Engine gets
the plain quit event, as the old Star sent it. Then OFF (`--off`, the same Switch.stopNow as the OFF word) must stop it.
Leaves the voice as it should be: app and server running. About one minute. exit 0 = green."""
import os, subprocess, sys, time, urllib.request

BIN = "/Applications/Voice Engine (Mantra).app/Contents/MacOS/VoiceEngine"
VOICECTL = os.path.expanduser("~/.local/bin/voicectl")
AGENT = f"gui/{os.getuid()}/com.mantra."
SERVER = "^/[^ ]*python3[.0-9]* /[^ ]*/MANTRA_VOICE/voiced[.]py"

def sh(*a, t=60): return subprocess.run(a, capture_output=True, text=True, timeout=t)
def pid(pattern): return sh("pgrep", "-f", pattern).stdout.split()
def health():
    try: return urllib.request.urlopen("http://127.0.0.1:8837/health", timeout=2).status == 200
    except Exception: return False
def disabled():
    return any('"com.mantra.voiced"' in l and ("disabled" in l or "true" in l)
               for l in sh("launchctl", "print-disabled", f"gui/{os.getuid()}").stdout.splitlines())
def quit_app(name): return subprocess.Popen(["osascript", "-e", f'quit app "{name}"'])

bad = []
sh(VOICECTL, "start", t=90)
if not health() or not pid(BIN.replace("(", "\\(").replace(")", "\\)")):
    print("SETUP: the app or its server did not start"); sys.exit(2)
before, star, missed = pid(SERVER), pid("Star \\(Mantra\\).app/Contents/MacOS/Star"), []
t0 = time.time()
for s in range(30):
    if s == 3: quit_app("Star (Mantra)")
    if s == 6: sh("launchctl", "kickstart", "-k", AGENT + "star")
    if s == 12: quit_app("Voice Engine (Mantra)")
    if not health(): missed.append(s)
    time.sleep(max(0, t0 + s + 1 - time.time()))
if missed: bad.append(f"/health missed at seconds {missed}")
if pid(SERVER) != before: bad.append(f"server pid {before} -> {pid(SERVER)}")
if disabled(): bad.append("com.mantra.voiced is disabled in launchd")
now = pid("Star \\(Mantra\\).app/Contents/MacOS/Star")
if not now or now == star: bad.append(f"the Star was not restarted ({star} -> {now})")
if not bad:
    sh(BIN, "--off")
    if health() or not disabled(): bad.append("OFF did not stop the server")
    else: print("OFF: server stopped and disabled")
sh(VOICECTL, "start", t=90)
if not health(): bad.append("the voice did not come back after the test")
print("RED: " + "; ".join(bad) if bad else "GREEN: 30/30 health answers over a Star restart and an app quit; OFF still stops it")
sys.exit(1 if bad else 0)
