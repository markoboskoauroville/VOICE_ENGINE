#!/usr/bin/env python3
"""VE1 (23.12.2026): the app ending never switches the voice server off; only the OFF switch does.
Polls 8837 /health each second for 30 s while (3 s) the Star is quit and started again and (12 s) Voice Engine gets
the plain quit event, as the old Star sent it. Then OFF (`--off`, the same Switch.stopNow as the OFF word) must stop it.
VE_APP=/path/to/new.app tries a build that is not installed yet: it stands in for the installed copy during the test.
Leaves the voice as it should be: app and server running. About one minute. exit 0 = green."""
import os, subprocess, sys, time, urllib.request

INSTALLED = "/Applications/Voice Engine (Mantra).app"
APP = os.environ.get("VE_APP", INSTALLED)
BIN = APP + "/Contents/MacOS/VoiceEngine"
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
def app_pids(b=None): return pid("^" + (b or BIN).replace("(", "\\(").replace(")", "\\)"))
def quit_ve():
    """the plain quit event to this very copy, by pid (a name could reach the other copy)"""
    from AppKit import NSRunningApplication
    for p in app_pids(): NSRunningApplication.runningApplicationWithProcessIdentifier_(int(p)).terminate()

bad = []
sh(VOICECTL, "start", t=90)
if APP != INSTALLED:      # the installed copy steps aside, the new build takes its place
    quit_app("Voice Engine (Mantra)").wait(); time.sleep(8)
    subprocess.Popen([BIN, "--login"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(40):
        time.sleep(1)
        if health(): break
if not health() or not app_pids():
    print("SETUP: the app or its server did not start"); sys.exit(2)
before, star, missed = pid(SERVER), pid("Star \\(Mantra\\).app/Contents/MacOS/Star"), []
t0 = time.time()
for s in range(30):
    if s == 3: quit_app("Star (Mantra)")
    if s == 6: sh("launchctl", "kickstart", "-k", AGENT + "star")
    if s == 12: quit_ve()
    if not health(): missed.append(s)
    time.sleep(max(0, t0 + s + 1 - time.time()))
if missed: bad.append(f"/health missed at seconds {missed}")
if pid(SERVER) != before: bad.append(f"server pid {before} -> {pid(SERVER)}")
if app_pids(): bad.append("Voice Engine did not quit, so nothing was proven")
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
