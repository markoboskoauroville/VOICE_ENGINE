#!/usr/bin/env python3
"""VV5 (27.12.2026): the API DOOR of the Voice Engine and the mini web page under the V, tested through the door.
Runs its OWN copy (VE_APP=/path/to.app, default the installed one) with everything of its own: door port, switch file, subtitle
file, preferences, targets tool, stand-in voice server. Marko's settings, phones and voice are never touched; plays nothing.
VE_SHOT=/file.png keeps a picture of the page's own window (it opens on the MacBook's display). exit 0 = green, about 20 s.
NOT driven here: `position` (it forgets where he dragged the subtitle: one shared place), /server (his real server), /hear aloud."""
import json, os, socket, subprocess, sys, tempfile, threading, time, urllib.error, urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import Quartz
from ApplicationServices import AXUIElementPerformAction
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_letter_v import letter, until, his, built_in, items, attr

APP = os.environ.get('VE_APP', '/Applications/Voice Engine (Mantra).app')
TMP = tempfile.mkdtemp(prefix='voice_door_')
FILE, SUBS, LAST = TMP + '/switch', TMP + '/subtitle.json', TMP + '/last'
posts = []
srv_state = {'engine': 'beatrice', 'voice': 'gwyneth', 'model': 'qwen06', 'db': -12.0, 'speed': 1.2}


class Stub(BaseHTTPRequestHandler):
    def send(self, o):
        b = json.dumps(o).encode()
        self.send_response(200); self.send_header('Content-Type', 'application/json'); self.send_header('Content-Length', str(len(b)))
        self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        s = srv_state
        if self.path == '/voices':
            self.send({'current': {k: s[k] for k in ('engine', 'voice', 'model')}, 'voices': [{'name': 'gwyneth'}, {'name': 'dilo', 'label': 'DILO'}],
                       'models': [{'key': 'qwen06', 'downloaded': True}, {'key': 'pocket', 'downloaded': True}, {'key': 'turbo', 'downloaded': False}]})
        elif self.path == '/volume': self.send({'ok': True, 'db': s['db']})
        else: self.send({'on': False, 'state': 'idle', 'queue': 2, 'speed': s['speed']})
    def do_POST(self):
        j = json.loads(self.rfile.read(int(self.headers.get('Content-Length') or 0)) or b'{}')
        posts.append((self.path, j)); s = srv_state
        if self.path == '/current': s.update({k: v for k, v in j.items() if k in s})
        if self.path == '/volume': s['db'] = j['db']
        if self.path == '/speak/rate': s['speed'] = j['rate']
        self.send({'ok': True, 'cleared': 2})
    def log_message(self, *a): pass


VOICEOUT = '''import json, sys
F = %r
try: on = json.load(open(F))
except OSError: on = {"mac": True, "nothing": False, "pixel7": False}
a = [x for x in sys.argv[1:] if x != "--json"]
if a[0] in ("on", "off"): on[a[1]] = a[0] == "on"; json.dump(on, open(F, "w"))
up = {"mac": True, "nothing": True, "pixel7": False}
print(json.dumps([{"id": i, "name": n, "on": on[i], "up": up[i], "route": None, "addrs": []}
                  for i, n in (("mac", "THIS MAC"), ("pixel7", "PIXEL 7"), ("nothing", "NOTHING PHONE"))]))
''' % (TMP + '/targets.json')


def free():
    s = socket.socket(); s.bind(('127.0.0.1', 0)); p = s.getsockname()[1]; s.close(); return p


PORT = free()


def call(path, body=None, headers=None, raw=False):
    r = urllib.request.Request(f'http://127.0.0.1:{PORT}{path}', data=None if body is None else json.dumps(body).encode(),
                               headers={'Content-Type': 'application/json', **(headers or {})})
    try:
        with urllib.request.urlopen(r, timeout=15) as a: code, b = a.status, a.read()
    except urllib.error.HTTPError as e: code, b = e.code, e.read()
    return code, (b.decode() if raw else json.loads(b))


def up():
    try: return call('/health')[1].get('ok')
    except OSError: return False


def value(k): return next(s['value'] for s in call('/state')[1]['settings'] if s['key'] == k)
def target(i): return next(t for t in call('/state')[1]['targets'] if t['id'] == i)
def page(): return call('/state')[1]['page']['open']


def window(pid):
    ws = [w for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, 0)
          if w['kCGWindowOwnerPID'] == pid and w['kCGWindowBounds']['Width'] > 300 and w['kCGWindowBounds']['Height'] > 300]
    return ws[0] if ws else None


def under_v(pid):
    """the page's bounds when it hangs under this copy's V on the MacBook's display, else None"""
    w, h = window(pid), built_in()
    vs = [v['kCGWindowBounds'] for v in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionAll, 0)
          if v['kCGWindowOwnerPID'] == pid and v.get('kCGWindowLayer') == 25 and v['kCGWindowBounds']['X'] >= h.origin.x]
    if not w or not vs: return None
    b, v = w['kCGWindowBounds'], vs[0]
    right = h.origin.x + h.size.width
    return b if (h.origin.x <= b['X'] and b['X'] + b['Width'] <= right and 0 < b['Y'] - h.origin.y < 60 and b['Y'] + b['Height'] <= h.origin.y + h.size.height
                 and b['X'] - 6 <= v['X'] <= b['X'] + b['Width']) else None


def main():
    mine = his()
    open(FILE, 'w').write('off\n'); open(TMP + '/voiceout.py', 'w').write(VOICEOUT)
    os.makedirs(LAST); json.dump({'text': 'The newest talk.', 'clips': []}, open(LAST + '/1.json', 'w'))
    srv = ThreadingHTTPServer(('127.0.0.1', 0), Stub); threading.Thread(target=srv.serve_forever, daemon=True).start()
    env = dict(os.environ, VE_STATE_FILE=FILE, VE_LAST_DIR=LAST, VE_VOICE_URL=f'http://127.0.0.1:{srv.server_port}', VE_DOOR_PORT=str(PORT),
               VE_SUBTITLE_FILE=SUBS, VE_VOICEOUT=TMP + '/voiceout.py', VE_PREFS='community.auroville.voiceengine.test%d' % PORT)
    p = subprocess.Popen([APP + '/Contents/MacOS/VoiceEngine', '--login'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=env)
    try:
        assert until(up, 10) is not None, f'no API door on 127.0.0.1:{PORT}'
        # opened the moment the app lives (every start by hand does this): the V has no place in the bar yet
        call('/page', {'open': True})
        assert until(lambda: under_v(p.pid), 6) is not None, f'opened at the start: not under the V: {window(p.pid) and dict(window(p.pid)["kCGWindowBounds"])}'
        call('/page', {'open': False}); assert until(lambda: not page(), 2) is not None
        assert until(lambda: letter(p.pid) is not None, 8) is not None, 'no V'
        s = call('/state')[1]
        assert s['on'] is False and s['page']['open'] is False and s['last'] == 'The newest talk.' and s['queue'] == 2, s

        # the V opens and closes the page and never touches the switch
        assert AXUIElementPerformAction(letter(p.pid), 'AXPress') == 0
        assert until(page, 3) is not None, 'a press on the V did not open the page'
        assert open(FILE).read() == 'off\n', 'the V still switches'
        assert until(lambda: call('/state')[1]['page'].get('ready'), 8) is not None, 'the page never drew itself'
        w = window(p.pid); assert w, 'no page window'
        assert under_v(p.pid), f'not under the V on the MacBook: {dict(w["kCGWindowBounds"])}'
        if os.environ.get('VE_SHOT'):
            time.sleep(1.5); subprocess.run(['screencapture', '-x', '-o', '-l', str(w['kCGWindowNumber']), os.environ['VE_SHOT']], check=True)
        assert AXUIElementPerformAction(letter(p.pid), 'AXPress') == 0
        assert until(lambda: not page(), 3) is not None, 'a second press did not close the page'
        assert call('/page', {'open': True})[0] == 200 and until(page, 3) is not None and call('/page', {'open': False})[0] == 200 and not page()

        if os.environ.get('VE_SHOT'):                       # the panels that start folded, each filling the page
            for name in ('subtitles', 'place', 'engine'):
                call('/page', {'open': True, 'panel': name}); assert until(lambda: call('/state')[1]['page']['ready'], 8) is not None, name
                time.sleep(0.6); w = window(p.pid)
                subprocess.run(['screencapture', '-x', '-o', '-l', str(w['kCGWindowNumber']), os.environ['VE_SHOT'].replace('.png', f'_{name}.png')], check=True)
                call('/page', {'open': False}); assert until(lambda: not call('/state')[1]['page']['ready'], 3) is not None

        # the switch
        call('/on', {}); assert open(FILE).read().strip() == 'on' and call('/state')[1]['on'] is True
        assert until(lambda: attr(letter(p.pid), 'AXValue') == 'on', 1) is not None, 'the V did not follow'
        call('/toggle', {}); assert open(FILE).read().strip() == 'off'
        assert until(lambda: ('/speak/stop', {'clear': True}) in posts, 2) is not None, 'OFF did not stop the reading'

        # every setting: written, read back, and it reached the place it lives in
        for k, v in {'speed': 1.4, 'volume': -20, 'voice': 'dilo', 'model': 'pocket', 'engine': 'clone', 'size': 4.5, 'colour': '#FFFFFF', 'bold': True,
                     'word': '#33D17A', 'wordbg': '#000000', 'offset': -50, 'linger': 30, 'alwaysOn': True, 'benq': False, 'subtitles': False,
                     'column': 50, 'band': 40, 'grey': 10, 'bandmain': False, 'duck': False, 'pin': True}.items():
            c, r = call('/set', {k: v}); assert c == 200, (k, v, c, r)
            assert value(k) == v, (k, 'wanted', v, 'is', value(k))
        f = json.load(open(SUBS)); assert f['size'] == 4.5 and f['subtitles'] is False and f['wordbg'] == '#000000', f
        assert srv_state == {'engine': 'clone', 'voice': 'dilo', 'model': 'pocket', 'db': -20, 'speed': 1.4}, srv_state
        call('/set', {'size': 99}); assert value('size') == 14, 'a value past the end is not held at the end'
        for bad in ({'model': 'turbo'}, {'nothing_like_it': 1}, {'bold': 'yes'}, {'colour': 'red'}):
            assert call('/set', bad)[0] == 400, bad

        # targets
        assert until(lambda: len(call('/state')[1]['targets']) == 4, 8) is not None, call('/state')[1]['targets']
        assert call('/target', {'id': 'nothing', 'on': True})[0] == 200 and target('nothing')['on'] and target('mac')['on'], 'not several at once'
        c, r = call('/target', {'id': 'pixel7', 'on': True}); assert c == 409 and r['error'], (c, r)
        for i in ('pixel7', 'pixel1'): assert not target(i)['up'] and target(i)['why'], target(i)
        assert call('/target', {'id': 'pixel1', 'on': True})[0] == 409

        # replay, queue
        posts.clear(); call('/replay', {})
        said = until(lambda: any(a == '/speak' for a, _ in posts), 3); assert said is not None
        assert next(b for a, b in posts if a == '/speak') == {'user': True, 'from': 'replay', 'text': 'The newest talk.'}, posts
        assert call('/queue/clear', {})[1]['cleared'] == 2

        # the page uses the door; another site may not
        html = call('/', raw=True)[1]; assert 'Close app' in html and 'type="search"' in html and '8837' not in html
        for a in ('/mantra.css', '/panels.js', '/panels.css'): assert len(call(a, raw=True)[1]) > 1000, a
        assert call('/on', {}, {'Origin': 'https://example.com'})[0] == 403 and call('/state', None, {'Host': 'evil.example'})[0] == 403
        assert call('/on', {}, {'Origin': f'http://127.0.0.1:{PORT}'})[0] == 200; call('/off', {})
        assert call('/no-such', {})[0] == 404 and items(p.pid)[0] == 'voice-letter'
        assert call('/quit', {})[1]['closing'] is True
        assert until(lambda: p.poll() is not None, 5) is not None, 'Close app left the app running'
    finally:
        if p.poll() is None:
            p.terminate()
            try: p.wait(5)
            except subprocess.TimeoutExpired: p.kill()
        srv.shutdown(); subprocess.run(['defaults', 'delete', env['VE_PREFS']], capture_output=True)
        try: os.remove(os.path.expanduser(f"~/Library/Preferences/{env['VE_PREFS']}.plist"))      # `delete` leaves an empty file
        except OSError: pass
    assert his() == mine, "MARKO'S SWITCH CHANGED DURING THE TEST"
    print('PASS: the door, the page under the V, every setting, the targets')


if __name__ == '__main__':
    try: main()
    except AssertionError as e: print('FAIL:', e); sys.exit(1)
