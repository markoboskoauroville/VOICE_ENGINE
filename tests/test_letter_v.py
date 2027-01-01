#!/usr/bin/env python3
"""VV1 (27.12.2026): the letter V in the menu bar (AX `voice-letter`): orange #e9853b = the voice is ON, gray #7A8087 = OFF; v80: a click opens the page.
Runs its OWN copy of the app (VE_APP=/path/to.app, default the installed one) with the switch file in a temp folder
(VE_STATE_FILE) and a stand-in voice server (VE_VOICE_URL), so Marko's switch and his voice are never touched; at the end
it proves his file is the same, byte and time. Plays nothing. About 30 s. exit 0 = green.
`--clicks`: only the real mouse, through the Macro Recorder, on the V of the MacBook's display: V, V again, V, then elsewhere.
It clicks only when its OWN V is under the point.
VV5 (v80): the V is the ONLY menu-bar item; a press opens the mini web page and a second closes it, the switch is never moved
by the V. What the page does: tests/test_door.py.
VE_SHOTS=/folder keeps the pictures of the V (only that item's own small window, never the screen).
guard run --estimate 45 --spotlight "Voice Engine" -- python3 tests/test_letter_v.py"""
import collections, json, os, subprocess, sys, tempfile, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import Quartz
from AppKit import NSBitmapImageRep, NSColor, NSWorkspace
from ApplicationServices import (AXUIElementCopyAttributeValue, AXUIElementCreateApplication, AXUIElementPerformAction,
                                 AXValueGetValue, kAXValueCGPointType)

sys.path.insert(0, os.path.expanduser('~/Developer/MACRO_SKILLS/tools')); import hand

APP = os.environ.get('VE_APP', '/Applications/Voice Engine (Mantra).app')
HIS = os.path.expanduser('~/.mantra/voice_engine_state')
TMP = tempfile.mkdtemp(prefix='voice_v_')
FILE = TMP + '/.mantra/voice_engine_state'        # `voiceengine` with HOME=TMP uses this same file
SHOTS = os.environ.get('VE_SHOTS', TMP)
LAST = TMP + '/last'                                # stands for ~/.voice_engine/last (VE_LAST_DIR)
posts, speaking = [], []
ORANGE, GRAY = (233, 133, 59), (122, 128, 135)


class Stub(BaseHTTPRequestHandler):
    def _ok(self):
        if self.path == '/speak': speaking.append(1)
        if self.path == '/speak/stop': speaking.clear()
        self.send_response(200); self.send_header('Content-Type', 'application/json'); self.end_headers()
        self.wfile.write(json.dumps({'on': bool(speaking), 'state': 'speaking' if speaking else 'idle'}).encode())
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


def bar(pid): return attr(AXUIElementCreateApplication(pid), 'AXExtrasMenuBar')
def letter(pid): return find(bar(pid), 'voice-letter')
def items(pid): return [attr(c, 'AXIdentifier') for c in attr(bar(pid), 'AXChildren') or []]


def talk(n, text):
    os.makedirs(LAST, exist_ok=True)
    json.dump({'text': text, 'clips': []}, open(f'{LAST}/{n}.json', 'w'))


def built_in():
    n = Quartz.CGGetActiveDisplayList(9, None, None)[1]
    d = next(x for x in n if Quartz.CGDisplayIsBuiltin(x))
    return Quartz.CGDisplayBounds(d)


def clicks(pid, val):
    """real clicks: the V opens the page, the V again closes it, a click elsewhere closes it; the switch never moves"""
    import AppKit
    home = built_in(); x0, y0, w0 = home.origin.x, home.origin.y, home.size.width
    def bars():
        return [w for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, 0)
                if w.get('kCGWindowLayer') == 25 and w['kCGWindowBounds']['Height'] < 60]

    def on_v():      # read before EVERY click: the bar shifts when an item comes or goes, and the live V stands beside this one
        vs = [w['kCGWindowBounds'] for w in bars() if w['kCGWindowOwnerPID'] == pid and x0 <= w['kCGWindowBounds']['X'] < x0 + w0]
        assert len(vs) == 1, f'{len(vs)} V on the built-in display'
        return vs[0]['X'] + vs[0]['Width'] / 2, vs[0]['Y'] + vs[0]['Height'] / 2

    def owners(x, y):
        return {w['kCGWindowOwnerPID'] for w in bars() if w['kCGWindowBounds']['X'] <= x < w['kCGWindowBounds']['X'] + w['kCGWindowBounds']['Width']
                and w['kCGWindowBounds']['Y'] <= y < w['kCGWindowBounds']['Y'] + w['kCGWindowBounds']['Height']}

    def click_v():
        at = on_v(); time.sleep(0.7)
        assert on_v() == at and owners(*at) == {pid}, 'the menu bar is moving: no click, it could meet his own V'
        click(*at)
    AppKit.NSApplication.sharedApplication().setActivationPolicy_(AppKit.NSApplicationActivationPolicyAccessory)
    top = AppKit.NSScreen.screens()[0].frame().size.height       # my own window takes the click elsewhere, nothing of his does
    sh = AppKit.NSPanel.alloc().initWithContentRect_styleMask_backing_defer_(((x0 + 600, top - y0 - 600), (200, 120)),
         AppKit.NSWindowStyleMaskNonactivatingPanel, AppKit.NSBackingStoreBuffered, False)
    sh.setLevel_(AppKit.NSStatusWindowLevel); sh.setHidesOnDeactivate_(False); sh.setReleasedWhenClosed_(False)
    sh.setBackgroundColor_(NSColor.darkGrayColor()); sh.orderFrontRegardless()

    def click(x, y):
        r = subprocess.run(['macro', 'do', 'CoordMode "Mouse", "Screen"\nClick %d, %d' % (x, y)], capture_output=True, text=True, timeout=60)
        assert r.returncode == 0, r.stdout + r.stderr
        AppKit.NSRunLoop.currentRunLoop().runUntilDate_(AppKit.NSDate.dateWithTimeIntervalSinceNow_(0.3))
    shown = lambda: page(pid) is not None

    click_v(); assert until(shown, 2) is not None, 'real click 1: no page'
    click_v(); assert until(lambda: not shown(), 2) is not None, 'real click 2 left the page open'
    click_v(); assert until(shown, 2) is not None, 'real click 3: no page'
    click(x0 + 700, y0 + 540)
    assert until(lambda: not shown(), 2) is not None, 'a click elsewhere left the page open'
    assert (val(), state()) == ('off', 'off'), 'a click on the V switched the voice'
    print('real clicks: V open, V closed, V open, elsewhere: closed, the switch untouched')


def page(pid):
    """the page's own window, None while it is closed"""
    ws = [w for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, 0)
          if w['kCGWindowOwnerPID'] == pid and w['kCGWindowBounds']['Width'] > 300 and w['kCGWindowBounds']['Height'] > 300]
    return ws[0] if ws else None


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
            c = rep.colorAtX_y_(x, y)     # raw values, in the capture's own space (the screen's profile)
            if c.alphaComponent() > 0.95:
                px.append((x, y, round(c.redComponent() * 255), round(c.greenComponent() * 255), round(c.blueComponent() * 255)))

    def there(rgb):     # an sRGB colour as that screen holds it (converting back from the screen's profile is 8 off)
        c = NSColor.colorWithSRGBRed_green_blue_alpha_(*[v / 255 for v in rgb], 1).colorUsingColorSpace_(rep.colorSpace())
        return tuple(round(v * 255) for v in (c.redComponent(), c.greenComponent(), c.blueComponent()))
    orange = [p for p in px if p[2] > 180 and 90 < p[3] < 180 and p[4] < 110]
    gray = [p for p in px if 90 < p[2] < 170 and max(p[2:]) - min(p[2:]) < 30]
    hit = orange if len(orange) > len(gray) else gray
    assert len(hit) > 15, f'no orange or gray letter in the picture {out} ({W}x{H}, orange {len(orange)}, gray {len(gray)})'
    xs, ys = [p[0] for p in hit], [p[1] for p in hit]
    assert min(xs) > 0 and max(xs) < W - 1 and min(ys) > 0 and max(ys) < H - 1, f'the V is cropped in {out}'
    m = collections.Counter(p[2:] for p in hit).most_common(1)[0][0]
    name, want = ('orange', there(ORANGE)) if hit is orange else ('gray', there(GRAY))
    print(f'  picture {out}: {W}x{H}, {name} {len(hit)} px, colour {m}')
    assert all(abs(a - b) <= 6 for a, b in zip(m, want)), f'the {name} is {m}, not {want}'
    return name


def press(e):
    with hand.held('Voice Engine test: a press on its own V'): assert AXUIElementPerformAction(e, 'AXPress') == 0


def main():
    hand.check()       # no input guard = exit 3, nothing touched (1.1.2027)
    mine = his()
    talk(1, 'An older talk.')
    os.makedirs(os.path.dirname(FILE)); open(FILE, 'w').write('off\n')
    srv = ThreadingHTTPServer(('127.0.0.1', 0), Stub)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    p = subprocess.Popen([APP + '/Contents/MacOS/VoiceEngine', '--login'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                         env=dict(os.environ, VE_STATE_FILE=FILE, VE_LAST_DIR=LAST, VE_VOICE_URL=f'http://127.0.0.1:{srv.server_port}', VE_DOOR_PORT='18987'))
    try:
        assert until(lambda: letter(p.pid) is not None, 8) is not None, 'no letter V (AX voice-letter) in the menu bar'
        val = lambda: attr(letter(p.pid), 'AXValue')
        tip = lambda: attr(letter(p.pid), 'AXHelp')
        time.sleep(2.5); who = front()        # the first polls are over: every item that comes has come
        assert items(p.pid) == ['voice-letter'], ('not ONE menu-bar item', items(p.pid))
        assert page(p.pid) is None, 'the page is open before any press'
        assert (val(), tip()) == ('off', 'Voice OFF'), (val(), tip())
        assert colour(p.pid, 'off') == 'gray', 'OFF is not gray'
        assert who != p.pid, 'the app took the focus at start'
        if '--clicks' in sys.argv: clicks(p.pid, val); return

        press(letter(p.pid))
        assert until(lambda: page(p.pid), 3) is not None, 'a press did not open the page'
        press(letter(p.pid))
        assert until(lambda: page(p.pid) is None, 3) is not None, 'a second press did not close the page'
        assert (val(), state()) == ('off', 'off') and not posts, 'a press on the V switched the voice'
        assert front() == who, 'the page took the focus'

        r = subprocess.run([os.path.expanduser('~/.local/bin/voiceengine'), 'toggle'], env=dict(os.environ, HOME=TMP),
                           capture_output=True, text=True)
        assert state() == 'on', r
        t = until(lambda: val() == 'on', 1)
        assert t is not None, 'the V did not follow `voiceengine toggle` within a second'
        time.sleep(0.4)
        assert colour(p.pid, 'on_by_command') == 'orange'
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
    print('PASS: the letter V shows the voice and opens the page')


if __name__ == '__main__':
    try: main()
    except AssertionError as e: print('FAIL:', e); sys.exit(1)
