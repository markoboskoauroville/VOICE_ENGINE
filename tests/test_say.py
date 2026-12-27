#!/usr/bin/env python3
"""VV3 (27.12.2026): `voiceengine say <en|hr> "text"`: off -> on, speaks, waits for the END, off again; on stays on; his hand
wins. Everything stands in a temp HOME (switch file, a fake langsay that only waits) and a stand-in voice server
(VE_VOICE_URL): silent, and Marko's switch is proven untouched. Also the real langsay with LANGSAY_WAIT=1: it returns only
when the server answers that the reading has ended (its synthesis replaced by an empty file). About 10 s."""
import json, os, signal, subprocess, sys, tempfile, threading, time, unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = HERE + '/../tools/voiceengine'
HIS = os.path.expanduser('~/.mantra/voice_engine_state')
LANGSAY = os.path.expanduser('~/Developer/claude-code/tools/langsay')
posts = []


class Stub(BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers.get('Content-Length') or 0)) or b'{}')
        posts.append((self.path, body))
        if body.get('wait'): time.sleep(1.5)
        self.send_response(200); self.end_headers(); self.wfile.write(b'{"ok": true}')
    def log_message(self, *a): pass


SRV = ThreadingHTTPServer(('127.0.0.1', 0), Stub)
threading.Thread(target=SRV.serve_forever, daemon=True).start()
URL = f'http://127.0.0.1:{SRV.server_port}'


class Say(unittest.TestCase):
    def setUp(self):
        posts.clear()
        self.home = tempfile.mkdtemp(prefix='voice_say_')
        os.makedirs(self.home + '/.mantra'); os.makedirs(self.home + '/.local/bin')
        self.file, self.log = self.home + '/.mantra/voice_engine_state', self.home + '/log'
        fake = self.home + '/.local/bin/langsay'
        open(fake, 'w').write(f'''#!/bin/sh
echo "start $(cat {self.file}) wait=$LANGSAY_WAIT $*" >> {self.log}
sleep ${{FAKE_SECONDS:-1}}
echo "end $(cat {self.file})" >> {self.log}
exit ${{FAKE_RC:-0}}
''')
        os.chmod(fake, 0o755)

    def put(self, v):      # as the app writes it: a new file in place of the old
        open(self.file + '.t', 'w').write(v + '\n'); os.replace(self.file + '.t', self.file)
    def state(self): return open(self.file).read().strip()
    def lines(self): return open(self.log).read().splitlines() if os.path.exists(self.log) else []
    def start(self, *a, **env):
        return subprocess.Popen([sys.executable, TOOL, 'say', *a], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                                env=dict(os.environ, HOME=self.home, VE_VOICE_URL=URL, **env))
    def speaking(self):
        t = time.time()
        while not self.lines() and time.time() - t < 5: time.sleep(0.02)
        self.assertTrue(self.lines(), 'nothing was spoken')

    def test_off_ends_off(self):
        self.put('off'); p = self.start('en', 'Good evening.')
        self.speaking(); self.assertEqual(self.state(), 'on')
        self.assertEqual(p.wait(10), 0)
        self.assertEqual(self.lines(), ['start on wait=1 en Good evening.', 'end on'])
        self.assertEqual(self.state(), 'off')

    def test_on_stays_on(self):
        self.put('on'); p = self.start('hr', 'Dobra večer.')
        self.assertEqual(p.wait(10), 0)
        self.assertEqual(self.lines(), ['start on wait=1 hr Dobra večer.', 'end on'])
        self.assertEqual(self.state(), 'on'); self.assertEqual(posts, [])

    def test_his_off_stays_off(self):
        self.put('off'); p = self.start('en', 'x'); self.speaking(); self.put('off'); p.wait(10)
        self.assertEqual(self.state(), 'off'); self.assertEqual(posts, [])

    def test_his_on_stays_on(self):
        self.put('off'); p = self.start('en', 'x'); self.speaking(); self.put('off'); self.put('on'); p.wait(10)
        self.assertEqual(self.state(), 'on')

    def test_two_at_once(self):      # the first to end must not silence the second
        self.put('off'); a = self.start('en', 'a'); self.speaking(); b = self.start('en', 'b'); a.wait(10); b.wait(10)
        self.assertEqual([l.split()[1] for l in self.lines()], ['on'] * 4); self.assertEqual(self.state(), 'off')

    def test_failed_or_ended_goes_off(self):
        self.put('off'); p = self.start('en', 'x', FAKE_RC='3')
        self.assertEqual(p.wait(10), 3); self.assertEqual(self.state(), 'off')
        os.remove(self.log); p = self.start('en', 'x', FAKE_SECONDS='5'); self.speaking(); p.send_signal(signal.SIGTERM); p.wait(4)
        self.assertEqual(self.state(), 'off')

    def test_wrong_words_change_nothing(self):
        self.put('off')
        for a in ([], ['en'], ['de', 'x'], ['Good evening.']):
            self.assertNotEqual(self.start(*a).wait(10), 0)
        self.assertEqual((self.state(), self.lines()), ('off', []))

    def test_langsay_waits_for_the_end(self):
        for wait in (False, True):
            code = f'''
import importlib.machinery, importlib.util, sys, builtins, io
real = builtins.open
builtins.open = lambda f, *a, **k: io.StringIO("on") if str(f).endswith("voice_engine_state") else real(f, *a, **k)
l = importlib.machinery.SourceFileLoader("ls", {LANGSAY!r}); s = importlib.util.spec_from_loader("ls", l)
m = importlib.util.module_from_spec(s); l.exec_module(m)
m.ENGINE = {URL + '/speak'!r}; m.CLIPS = {self.home!r}; m.source_name = lambda: "test"; m.ensure_engine = lambda: None
m.en_clip = lambda t, p: real(p, "w").close()
sys.argv = ["langsay", "en", "Hello."]; m.main()
'''
            posts.clear(); t = time.time()
            env = dict(os.environ, LANGSAY_LOCAL='1', **({'LANGSAY_WAIT': '1'} if wait else {}))
            r = subprocess.run([sys.executable, '-c', code], env=env, capture_output=True, text=True, timeout=30)
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual(len(posts), 1, r.stdout + r.stderr)
            self.assertEqual(bool(posts[0][1].get('wait')), wait)
            if wait: self.assertGreaterEqual(time.time() - t, 1.5)


if __name__ == '__main__':
    def his():
        try: return open(HIS, 'rb').read(), os.stat(HIS).st_mtime_ns
        except OSError: return None
    import warnings; before = his()
    ok = unittest.main(exit=False, warnings='ignore').result.wasSuccessful()
    if his() != before: print("NOTE: Marko's switch file changed while the test ran (the test never writes it)")
    sys.exit(0 if ok else 1)
