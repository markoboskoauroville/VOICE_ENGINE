#!/usr/bin/env python3
"""VD1: the REAL three engines through the installed app's door (127.0.0.1:8987): each chosen once, one alive, one on F1; ends on the
engine that was alive before, whatever happens. No key is pressed, nothing sounds. Refuses while Vox is not idle. About 40 s."""
import json, re, subprocess, sys, time, urllib.error, urllib.request
APPS = {'vox': '/Applications/Vox to Txt (Mantra).app/', 'handy': '/Applications/Handy.app/', 'speechify': '/Applications/Speechify Voice AI.app/Contents/MacOS/'}


def call(path, body=None, port=8987):
    r = urllib.request.Request(f'http://127.0.0.1:{port}{path}', data=None if body is None else json.dumps(body).encode(), headers={'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(r, timeout=40) as a: return a.status, json.loads(a.read())
    except urllib.error.HTTPError as e: return e.code, json.loads(e.read())


def alive(): return [i for i, p in APPS.items() if subprocess.run(['pgrep', '-f', re.escape(p)], capture_output=True).returncode == 0]


was = alive(); print('before:', was); ok = len(was) == 1
if was == ['vox']: assert call('/debug/state', port=8865)[1]['state'] == 'idle', 'Vox is busy'
try:
    for i in [x for x in APPS if [x] != was] if ok else []:
        t = time.time(); c, r = call('/dictation', {'engine': i}); time.sleep(3); s = call('/dictation')[1]
        f1 = [e['id'] for e in s['engines'] if e['f1']]; waits = 'Accessibility' in s['engines'][1].get('why', ''); good = c == 200 and alive() == [i] and (f1 == [i] or i == 'handy' and waits) and s['engine'] == i; ok &= good
        print('ok ' if good else 'BAD', i, 'answer', c, r.get('error', ''), 'alive', alive(), 'f1', f1, f'{time.time() - t - 3:.1f} s', '(waits for his two permissions)' if i == 'handy' and waits else '')
finally:
    if was: call('/dictation', {'engine': was[0]}); time.sleep(3)
s = call('/dictation')[1]; print('after:', alive(), [(e['id'], e['f1']) for e in s['engines']]); ok &= alive() == was
print('PASS' if ok else 'FAIL'); sys.exit(not ok)
