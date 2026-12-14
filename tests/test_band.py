#!/usr/bin/env python3
"""v68 (14.12.2026): the stuck-band test. One short reading through the engine; the subtitle panel of Voice Engine (Mantra)
must be on screen while it plays and GONE within linger + 3 s after /speaking says the voice ended. Optional: --shots DIR
captures ONLY the band's window (screencapture -l) while it plays and after the end. Plays a few words on the speakers.
Run: python3 tests/test_band.py [--shots DIR]"""
import json, os, subprocess, sys, time, urllib.request
import Quartz

API = 'http://127.0.0.1:8837'


def get(p):
    return json.load(urllib.request.urlopen(API + p, timeout=3))


def band_windows():
    pid = subprocess.run(['pgrep', '-x', 'VoiceEngine'], capture_output=True, text=True).stdout.split()
    pids = {int(x) for x in pid}
    out = []
    for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, 0):
        b = w.get('kCGWindowBounds') or {}
        if w.get('kCGWindowOwnerPID') in pids and b.get('Height', 0) > 100 and w.get('kCGWindowLayer', 0) > 0:
            out.append(w['kCGWindowNumber'])
    return out


def main():
    shots = sys.argv[sys.argv.index('--shots') + 1] if '--shots' in sys.argv else None
    linger = json.load(open(os.path.expanduser('~/.config/subtitle.json'))).get('linger', 2)
    r = urllib.request.Request(API + '/speak', data=json.dumps({'text': 'Test. The subtitle goes away by itself.',
                               'from': 'test_band', 'user': True}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(r, timeout=10)
    t0, seen = time.time(), []
    while time.time() - t0 < 40:
        st = get('/speaking')
        if st['on'] and st['pos'] >= 0:
            seen = band_windows() or seen
            if seen and shots:
                subprocess.run(['screencapture', '-x', '-o', '-l', str(seen[0]), os.path.join(shots, 'band_during.png')])
                shots_done = True
        if not st['on'] and time.time() - t0 > 2:
            break
        time.sleep(0.2)
    assert seen, 'the band never appeared while the voice spoke'
    print('band on screen while speaking: window', seen)
    end = time.time()
    while time.time() - end < linger + 3.5:
        if not band_windows():
            print('PASS: band gone %.1f s after the end (linger %s s)' % (time.time() - end, linger))
            if shots:
                subprocess.run(['screencapture', '-x', '-o', '-l', str(seen[0]), os.path.join(shots, 'band_after.png')])
            return
        time.sleep(0.2)
    sys.exit('FAIL: the band is STILL on screen %.1f s after the end: %s' % (time.time() - end, band_windows()))


if __name__ == '__main__':
    main()
