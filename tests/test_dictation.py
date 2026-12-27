#!/usr/bin/env python3
"""VD1 (27.12.2026): the DICTATION chooser under the V: three engines on F1, one alive at a time, through the door.
Runs its OWN copy of the Voice Engine (VE_APP) with three stand-in apps (VE_DICTATION_TEST): Vox to Txt, Handy and Speechify are
never touched, no key is pressed, nothing sounds. exit 0 = green, about 60 s. The real engines: tests/live_dictation.py."""
import json, os, plistlib, sqlite3, subprocess, sys, threading, time
from http.server import ThreadingHTTPServer
import test_door as D
from test_door import call, until, TMP, PORT, APP

T = TMP + '/dictation'
IDS = ('vox', 'handy', 'speechify')
SWIFT = '''import AppKit
let a = NSApplication.shared; a.setActivationPolicy(.accessory); a.run()
'''


def stand_ins():
    os.makedirs(T); open(T + '/s.swift', 'w').write(SWIFT)
    subprocess.run(['swiftc', T + '/s.swift', '-o', T + '/s'], check=True, capture_output=True)
    for i in IDS:
        c = f'{T}/{i}.app/Contents'; os.makedirs(c + '/MacOS'); subprocess.run(['cp', T + '/s', f'{c}/MacOS/{i}'], check=True)
        plistlib.dump({'CFBundleIdentifier': f'test.mantra.dictation{PORT}.{i}', 'CFBundleExecutable': i, 'CFBundlePackageType': 'APPL', 'LSUIElement': True},
                      open(c + '/Info.plist', 'wb'))
    # Handy as it comes: its own shortcut; the chooser must put it on F1. A setting of his must stay.
    json.dump({'settings': {'theme': 'dark', 'bindings': {'transcribe': {'id': 'transcribe', 'name': 'Transcribe', 'description': '',
              'default_binding': 'option+space', 'current_binding': 'option+space'}}}}, open(T + '/settings_store.json', 'w'))
    db = sqlite3.connect(T + '/app.db'); db.execute('create table user_profile_settings_snapshot (id text, settings_json text)')
    db.execute('insert into user_profile_settings_snapshot values (?,?)', ('x', json.dumps({'dictation.handsFreeShortcut': {'keyCombo': {'keyCode': 122, 'modifiers': 0}}})))
    db.commit(); db.close()


def alive(): return [i for i in IDS if subprocess.run(['pgrep', '-f', f'{T}/{i}.app/'], capture_output=True).returncode == 0]
def state(): return call('/dictation')[1]
def on_f1(): return [e['id'] for e in state()['engines'] if e['f1']]
def by_hand(i): subprocess.run(['open', '-g', f'{T}/{i}.app'], check=True)


def start(env):
    p = subprocess.Popen([APP + '/Contents/MacOS/VoiceEngine', '--login'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=env)
    assert until(D.up, 10) is not None, 'no API door'
    return p


def main():
    stand_ins()
    mine = D.his(); open(D.FILE, 'w').write('off\n'); open(TMP + '/voiceout.py', 'w').write(D.VOICEOUT); os.makedirs(D.LAST)
    srv = ThreadingHTTPServer(('127.0.0.1', 0), D.Stub); threading.Thread(target=srv.serve_forever, daemon=True).start()
    env = dict(os.environ, VE_STATE_FILE=D.FILE, VE_LAST_DIR=D.LAST, VE_VOICE_URL=f'http://127.0.0.1:{srv.server_port}', VE_DOOR_PORT=str(PORT),
               VE_SUBTITLE_FILE=D.SUBS, VE_VOICEOUT=TMP + '/voiceout.py', VE_PREFS='community.auroville.voiceengine.test%d' % PORT, VE_DICTATION_TEST=T)
    p = start(env)
    try:
        assert call('/dictation')[0] == 200, 'no GET /dictation'
        s = state(); assert [e['id'] for e in s['engines']] == list(IDS) and s['engine'] == '' and alive() == [], s
        # Handy without his Microphone and Accessibility permission runs but does not hear F1: said, not hidden
        assert call('/dictation', {'engine': 'handy'})[0] == 200 and alive() == ['handy'], alive()
        h = state()['engines'][1]; assert on_f1() == [] and 'Accessibility' in h.get('why', ''), h
        open(T + '/handy.log', 'w').write('[2099-01-01][00:00:00][handy_app_lib::commands][INFO] Shortcuts initialized successfully\n')
        assert on_f1() == ['handy'] and 'why' not in state()['engines'][1], state()
        for i in ('vox', 'handy', 'speechify', 'handy', 'vox'):
            c, r = call('/dictation', {'engine': i}); assert c == 200, (i, c, r)
            assert alive() == [i], (i, 'chosen, alive:', alive())
            assert on_f1() == [i] and state()['engine'] == i, (i, state())
        h = json.load(open(T + '/settings_store.json'))['settings']
        assert h['bindings']['transcribe']['current_binding'] == 'fn+f1' and h['theme'] == 'dark', h
        assert call('/state')[1]['dictation']['engine'] == 'vox', 'the page does not get it'
        for bad in ({'engine': 'nobody'}, {}, {'engine': 3}): assert call('/dictation', bad)[0] == 400, bad
        assert alive() == ['vox'], 'a bad call changed something'
        # one that is not there is refused and the one in use stays
        os.rename(T + '/handy.app', T + '/away.app'); c, r = call('/dictation', {'engine': 'handy'})
        assert c == 409 and r['error'] and alive() == ['vox'] and on_f1() == ['vox'], (c, r, alive())
        os.rename(T + '/away.app', T + '/handy.app')
        # opened by hand: the newest stays, the choice follows (Marko 23.12.2026)
        by_hand('handy'); assert until(lambda: alive() == ['handy'] and state()['engine'] == 'handy', 12) is not None, (alive(), state())
        # the choice survives a restart of the Voice Engine, and that restart starts or stops no engine
        p.terminate(); p.wait(5); p = start(env); time.sleep(4)
        assert state()['engine'] == 'handy' and alive() == ['handy'], (state(), alive())
        # the Mac starts: nothing alive, then Speechify comes up by itself from the Login Items: the choice wins
        p.terminate(); p.wait(5); subprocess.run(['pkill', '-f', T + '/handy.app/']); assert until(lambda: alive() == [], 5) is not None
        p = start(dict(env, VE_DICTATION_BOOT='1'))
        assert until(lambda: alive() == ['handy'], 12) is not None, ('at the start of the Mac', alive())
        by_hand('speechify'); time.sleep(1); assert until(lambda: alive() == ['handy'] and on_f1() == ['handy'], 20) is not None, ('login item', alive())
        assert 'data-panel="dictation"' in call('/', raw=True)[1], 'no Dictation group in the page'
    finally:
        if p.poll() is None: p.terminate()
        try: p.wait(5)
        except subprocess.TimeoutExpired: p.kill()
        subprocess.run(['pkill', '-f', T + '/']); srv.shutdown()
        subprocess.run(['defaults', 'delete', env['VE_PREFS']], capture_output=True)
        try: os.remove(os.path.expanduser(f"~/Library/Preferences/{env['VE_PREFS']}.plist"))
        except OSError: pass
    assert D.his() == mine, "MARKO'S SWITCH CHANGED DURING THE TEST"
    print('PASS: three engines, one alive, one on F1, the choice kept')


if __name__ == '__main__':
    try: main()
    except AssertionError as e: print('FAIL:', e); sys.exit(1)
