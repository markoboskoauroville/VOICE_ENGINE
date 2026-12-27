#!/usr/bin/env python3
"""VV1 (27.12.2026): the letter V in the menu bar (AX `voice-letter`): green = the voice is ON, white = OFF; one click switches.
Runs its OWN copy of the app (VE_APP=/path/to.app, default the installed one) with the switch file in a temp folder
(VE_STATE_FILE) and a stand-in voice server (VE_VOICE_URL), so Marko's switch and his voice are never touched; at the end
it proves his file is the same, byte and time. Plays nothing, opens no window. About 15 s. exit 0 = green.
VE_SHOTS=/folder keeps the pictures of the V (only that item's own small window, never the screen).
guard run --estimate 25 --spotlight "Voice Engine" -- python3 tests/test_letter_v.py"""
import json, os, subprocess, sys, tempfile, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import Quartz
from AppKit import NSBitmapImageRep, NSColorSpace, NSWorkspace
from ApplicationServices import (AXUIElementCopyAttributeValue, AXUIElementCreateApplication, AXUIElementPerformAction,
                                 AXValueGetValue, kAXValueCGPointType)

APP = os.environ.get('VE_APP', '/Applications/Voice Engine (Mantra).app')
HIS = os.path.expanduser('~/.mantra/voice_engine_state')
TMP = tempfile.mkdtemp(prefix='voice_v_')
FILE = TMP + '/.mantra/voice_engine_state'        # `voiceengine` with HOME=TMP uses this same file
SHOTS = os.environ.get('VE_SHOTS', TMP)
posts = []


class Stub(BaseHTTPRequestHandler):
    def _ok(self):
        self.send_response(200); self.send_header('Content-Type', 'application/json'); self.end_headers()
        self.wfile.write(b'{"on": false, "state": "idle"}')
    do_GET = _ok
    def do_POST(self):
        posts.append((self.path, self.rfile.read(int(self.headers.get('Content-Length') or 0)).decode())); self._ok()
    def log_message(self, *a): pass


def his():
    try: return open(HIS, 'rb').read(), os.stat(HIS).st_mtime_ns
    except OSError: return None


def attr(el, name):
    err, v = AXUIElementCopyAttributeValue(el, name, None)
    return v if err == 0 else None


def find(el, ident, depth=0):
    if el is None or depth > 6: return None
    if attr(el, 'AXIdentifier') == ident: return el
    for c in attr(el, 'AXChildren') or []:
        hit = find(c, ident, depth + 1)
        if hit is not None: return hit
    return None


def letter(pid): return find(attr(AXUIElementCreateApplication(pid), 'AXExtrasMenuBar'), 'voice-letter')
def state():
    try: return open(FILE).read().strip()
    except OSError: return None
def front(): return NSWorkspace.sharedWorkspace().frontmostApplication().processIdentifier()


def until(f, limit):
    t = time.time()
    while time.time() - t < limit:
        if f(): return time.time() - t
        time.sleep(0.02)
    return None


def colour(pid, name):
    """the picture of the V's own window: its strongest colour, and whether the glyph touches the edge (cropped)"""
    ok, pt = AXValueGetValue(attr(letter(pid), 'AXPosition'), kAXValueCGPointType, None)
    wins = [w for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, 0)
            if w['kCGWindowOwnerPID'] == pid and w.get('kCGWindowLayer') == 25]
    assert wins, 'the V has no window in the menu bar'
    w = min(wins, key=lambda w: abs(w['kCGWindowBounds']['X'] - pt.x) + abs(w['kCGWindowBounds']['Y'] - pt.y))
    out = f'{SHOTS}/v_{name}.png'
    subprocess.run(['screencapture', '-x', '-o', '-l', str(w['kCGWindowNumber']), out], check=True)
    rep = NSBitmapImageRep.imageRepWithData_(open(out, 'rb').read())
    W, H = rep.pixelsWide(), rep.pixelsHigh()
    px = []
    for y in range(H):
        for x in range(W):
            c = rep.colorAtX_y_(x, y).colorUsingColorSpace_(NSColorSpace.sRGBColorSpace())
            if c.alphaComponent() > 0.95:
                px.append((x, y, round(c.redComponent() * 255), round(c.greenComponent() * 255), round(c.blueComponent() * 255)))
    green = [p for p in px if p[3] > 180 and p[2] < 110 and p[4] < 170]
    white = [p for p in px if min(p[2:]) > 235]
    hit = green if len(green) > len(white) else white
    assert len(hit) > 15, f'no letter in the picture {out} ({W}x{H}, green {len(green)}, white {len(white)})'
    xs, ys = [p[0] for p in hit], [p[1] for p in hit]
    assert min(xs) > 0 and max(xs) < W - 1 and min(ys) > 0 and max(ys) < H - 1, f'the V is cropped in {out}'
    print(f'  picture {out}: {W}x{H}, green {len(green)}, white {len(white)}, middle colour {hit[len(hit) // 2][2:]}')
    if hit is green:
        m = sorted(hit, key=lambda p: -p[3])[0][2:]
        assert all(abs(a - b) <= 12 for a, b in zip(m, (0x33, 0xD1, 0x7A))), f'the green is {m}, not #33D17A'
    return 'green' if hit is green else 'white'


def main():
    mine = his()
    os.makedirs(os.path.dirname(FILE)); open(FILE, 'w').write('off\n')
    srv = ThreadingHTTPServer(('127.0.0.1', 0), Stub)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    p = subprocess.Popen([APP + '/Contents/MacOS/VoiceEngine', '--login'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                         env=dict(os.environ, VE_STATE_FILE=FILE, VE_VOICE_URL=f'http://127.0.0.1:{srv.server_port}'))
    try:
        assert until(lambda: letter(p.pid) is not None, 8) is not None, 'no letter V (AX voice-letter) in the menu bar'
        val = lambda: attr(letter(p.pid), 'AXValue')
        tip = lambda: attr(letter(p.pid), 'AXHelp')
        time.sleep(1); who = front()
        assert (val(), tip()) == ('off', 'Voice OFF'), (val(), tip())
        assert colour(p.pid, 'off') == 'white', 'OFF is not white'
        assert who != p.pid, 'the app took the focus at start'

        assert AXUIElementPerformAction(letter(p.pid), 'AXPress') == 0
        assert until(lambda: state() == 'on' and val() == 'on', 1) is not None, ('click 1', state(), val())
        time.sleep(0.4)
        assert tip() == 'Voice ON', tip()
        assert colour(p.pid, 'on') == 'green', 'ON is not green'
        assert not posts, posts

        assert AXUIElementPerformAction(letter(p.pid), 'AXPress') == 0
        assert until(lambda: state() == 'off' and val() == 'off', 1) is not None, ('click 2', state(), val())
        assert until(lambda: posts, 2) is not None, 'OFF did not stop the reading'
        assert posts[0][0] == '/speak/stop' and json.loads(posts[0][1]) == {'clear': True}, posts
        print('click: off -> on -> off, file and colour; OFF sent', posts[0])

        r = subprocess.run([os.path.expanduser('~/.local/bin/voiceengine'), 'toggle'], env=dict(os.environ, HOME=TMP),
                           capture_output=True, text=True)
        assert state() == 'on', r
        t = until(lambda: val() == 'on', 1)
        assert t is not None, 'the V did not follow `voiceengine toggle` within a second'
        time.sleep(0.4)
        assert colour(p.pid, 'on_by_command') == 'green'
        open(FILE, 'w').write('off\n')
        t2 = until(lambda: val() == 'off', 1)
        assert t2 is not None, 'the V did not follow the file to off within a second'
        print('followed the command in %.2f s, the file in %.2f s' % (t, t2))
        assert front() == who, 'the focus moved'
    finally:
        p.terminate()
        try: p.wait(5)
        except subprocess.TimeoutExpired: p.kill()
        srv.shutdown()
    assert his() == mine, "MARKO'S SWITCH CHANGED DURING THE TEST"
    print('his switch untouched:', mine)
    print('PASS: the letter V shows and switches the voice')


if __name__ == '__main__':
    try: main()
    except AssertionError as e: print('FAIL:', e); sys.exit(1)
