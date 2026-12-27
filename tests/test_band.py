#!/usr/bin/env python3
"""v68 (14.12.2026): the stuck-band test. One short reading through the engine; the subtitle panel of Voice Engine (Mantra)
must be on screen while it plays and GONE within linger + 3 s after /speaking says the voice ended. Optional: --shots DIR
captures ONLY the band's window (screencapture -l) while it plays and after the end. Plays a few words on the speakers.
Run: python3 tests/test_band.py [--shots DIR]
v73 (22.12.2026, Marko: "If I click anywhere outside the buttons, it should be closed immediately"): --clicks makes real
clicks through Macro Recorder. v75 (26.12.2026): empty places on the band: the band is gone within 100 ms AND the reading and its
queue end within 2 s, the app and the letter V live; no Answer Claude opens. Every button: it does its work and the band stays (HIDE and STOP
take it away: that is their work; STOP quits the app, so it is last and the app is opened again) with --keys, a second run:
the guard holds 90 s at most. A window of the test
lies under the band, so a click that falls through never touches anything of Marko's.
Run (each): guard run --estimate 70 --spotlight "Voice Engine" -- python3 tests/test_band.py --clicks|--keys [--shots DIR]"""
import functools, json, os, subprocess, sys, threading, time, urllib.request
import Quartz
from test_letter_v import letter

print = functools.partial(print, flush=True)      # a stopped run still shows how far it came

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


# ---- v73: the clicks -------------------------------------------------------------------------------------------------
LONG = ' '.join('This is sentence number %s of the test of the subtitle band, and it is long enough to click.' % w
                for w in 'one two three four five six seven eight nine ten eleven twelve'.split())
SHORT = '. '.join(LONG.split('. ')[:4]) + '.'
KEYS = {'PREVIOUS': 24, 'PAUSE': 72, 'NEXT': 120, 'SKIP': 168, 'SLOWER': 216, 'SPEED': 270, 'FASTER': 324,
        'HIDE': 372, 'STOP': 420, 'COUNT': 464}        # the middle of each key in the 484 pt row (Subtitle.swift, `right`)
ROW_W, ROW_MID = 484, 49      # the row's width; a height inside the keys (8 to 56 pt up) but above the guard's own 42 pt bar
SHIELD = []


def post(p, body=None):
    r = urllib.request.Request(API + p, data=json.dumps(body or {}).encode(), headers={'Content-Type': 'application/json'})
    return urllib.request.urlopen(r, timeout=10).read()


def pump(s):
    from Foundation import NSDate, NSRunLoop
    NSRunLoop.currentRunLoop().runUntilDate_(NSDate.dateWithTimeIntervalSinceNow_(s))


def wait(pred, timeout, what):
    t = time.time()
    while time.time() - t < timeout:
        v = pred()
        if v:
            return v
        pump(0.05)
    sys.exit('FAIL: ' + what)


def bounds():
    ids = band_windows()
    for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, 0):
        if w['kCGWindowNumber'] in ids:
            b = w['kCGWindowBounds']
            return b['X'], b['Y'], b['Width'], b['Height']
    return None


def shield(b):
    import AppKit
    if not SHIELD:
        AppKit.NSApplication.sharedApplication().setActivationPolicy_(AppKit.NSApplicationActivationPolicyAccessory)
    top = AppKit.NSScreen.screens()[0].frame().size.height
    w = AppKit.NSPanel.alloc().initWithContentRect_styleMask_backing_defer_(
        ((b[0], top - b[1] - b[3]), (b[2], b[3])), AppKit.NSWindowStyleMaskNonactivatingPanel, AppKit.NSBackingStoreBuffered, False)
    w.setLevel_(AppKit.NSStatusWindowLevel); w.setHidesOnDeactivate_(False); w.setIgnoresMouseEvents_(False)
    w.setReleasedWhenClosed_(False)
    w.setBackgroundColor_(AppKit.NSColor.darkGrayColor()); w.orderFrontRegardless()
    SHIELD.append(w); pump(0.2)


def click(x, y):
    """one real click; returns (time of the mouse-down, time the band left the screen or None after 1.5 s)"""
    down, gone, stop = [None], [None], [False]
    HID, DOWN = Quartz.kCGEventSourceStateCombinedSessionState, Quartz.kCGEventLeftMouseDown
    n0 = Quartz.CGEventSourceCounterForEventType(HID, DOWN)      # the click is shorter than any sampling of the button: count

    def watch():
        while not stop[0]:
            now = time.time()
            if down[0] is None:
                if Quartz.CGEventSourceCounterForEventType(HID, DOWN) != n0:
                    down[0] = now - Quartz.CGEventSourceSecondsSinceLastEventType(HID, DOWN)
            elif not band_windows_fast():
                gone[0] = time.time(); return
            elif now - down[0] > 1.5:
                return
            time.sleep(0.002)
    pid = {int(p) for p in subprocess.run(['pgrep', '-x', 'VoiceEngine'], capture_output=True, text=True).stdout.split()}

    def band_windows_fast():
        return any(w.get('kCGWindowOwnerPID') in pid and w['kCGWindowBounds'].get('Height', 0) > 100 and w.get('kCGWindowLayer', 0) > 0
                   for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, 0))
    th = threading.Thread(target=watch); th.start()
    r = subprocess.run(['macro', 'do', 'CoordMode "Mouse", "Screen"\nClick %d, %d' % (x, y)], capture_output=True, text=True, timeout=60)
    th.join(3); stop[0] = True; th.join()
    pump(0.05)
    if r.returncode or down[0] is None:
        sys.exit('FAIL: the click itself did not happen: %s %s' % (r.stdout[-300:], r.stderr[-300:]))
    m = Quartz.CGEventGetLocation(Quartz.CGEventCreate(None))
    if abs(m.x - x) > 3 or abs(m.y - y) > 3:
        sys.exit('FAIL: the click landed at %d,%d, not at %d,%d' % (m.x, m.y, x, y))
    return down[0], gone[0]


def reading(text=LONG):
    post('/speak/stop', {'clear': True})
    wait(lambda: not get('/speaking')['on'], 5, 'the voice did not stop'); pump(1.4)      # the app must hear the silence (it asks once a second)
    post('/speak', {'text': text, 'from': 'test_band', 'user': True})
    wait(lambda: get('/speaking')['pos'] >= 0 and bounds(), 90, 'the band never appeared')      # a cold engine makes all sentences first
    pump(0.3)
    b = bounds(); shield(b)
    return b


def above(x, y):
    """the windows that lie over the band at this point (the guard's bar covers the lowest 42 pt of the screen)"""
    ids, out = band_windows(), []
    for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, 0):       # front to back
        if w['kCGWindowNumber'] in ids:
            break
        b = w['kCGWindowBounds']
        if b['X'] <= x < b['X'] + b['Width'] and b['Y'] <= y < b['Y'] + b['Height']:
            out.append('%s layer %s %dx%d' % (w.get('kCGWindowOwnerName'), w.get('kCGWindowLayer'), b['Width'], b['Height']))
    return out


def app_runs():
    return subprocess.run(['pgrep', '-x', 'VoiceEngine'], capture_output=True).returncode == 0


def answer_open():
    return subprocess.run(['pgrep', '-f', 'Answer Claude'], capture_output=True).returncode == 0


def key(b, name):
    return b[0] + (b[2] - ROW_W) // 2 + KEYS[name], b[1] + b[3] - ROW_MID


def shot(d, name):
    if d and band_windows():
        subprocess.run(['screencapture', '-x', '-o', '-l', str(band_windows()[0]), os.path.join(d, name)])


def clicks(shots, spots_on, keys_on):
    had_answer, speed0 = answer_open(), get('/speaking')['speed']
    spots = {'the sentence': lambda b: (b[0] + b[2] // 2, b[1] + b[3] // 2), 'the left edge': lambda b: (b[0] + 4, b[1] + b[3] // 2),
             'the name at the top': lambda b: (b[0] + b[2] // 2, b[1] + 30), 'left of the keys': lambda b: (b[0] + (b[2] - ROW_W) // 2 - 40, b[1] + b[3] - ROW_MID),
             'right of the keys': lambda b: (b[0] + (b[2] + ROW_W) // 2 + 40, b[1] + b[3] - ROW_MID),
             'the lower right corner': lambda b: (b[0] + b[2] - 200, b[1] + b[3] - ROW_MID),
             'the (N) count': lambda b: key(b, 'COUNT')}
    try:
        # v75 (Marko, 26.12.2026: "When I click on a subtitle, I want that it vanish and it stop talking"): the band goes at
        # once AND the reading and its queue end. SHORT readings: he hears every one.
        for name in (('the sentence', 'left of the keys', 'the (N) count') if spots_on else ()):
            at = spots[name]
            b = reading(SHORT)
            post('/speak', {'text': 'This waiting reading must never be heard.', 'from': 'test_band_2', 'user': True})
            wait(lambda: get('/speaking')['queue'] >= 1, 5, 'the second reading is not queued')
            shot(shots, 'before.png')
            over = above(*at(b))
            assert get('/speaking')['on'], 'the reading ended before the click'
            off, stop = [None], [False]

            def listen():
                while not stop[0] and off[0] is None:
                    st = get('/speaking')
                    if not st['on'] and not st['queue']:
                        off[0] = time.time()
                    time.sleep(0.05)
            th = threading.Thread(target=listen); th.start()
            down, gone = click(*at(b))
            pump(max(0, down + 2 - time.time())); stop[0] = True; th.join()
            assert gone, 'click on %s: the band is STILL there after 1.5 s; over it: %s' % (name, over)
            assert (gone - down) * 1000 <= 100, 'click on %s: the band went only after %.0f ms' % (name, (gone - down) * 1000)
            assert off[0] and off[0] - down <= 2, 'click on %s: the reading is still on 2 s after the click; over it: %s' % (name, over)
            assert app_runs(), 'click on %s: the app is gone' % name
            assert any(letter(int(q)) is not None for q in subprocess.run(['pgrep', '-x', 'VoiceEngine'], capture_output=True, text=True).stdout.split()), 'click on %s: the letter V is gone' % name
            assert had_answer or not answer_open(), 'click on %s opened Answer Claude' % name
            shot(shots, 'after_click.png')
            assert not band_windows(), 'click on %s: the band came back' % name
            print('PASS: click on %s: band gone in %.0f ms and stays gone, reading and queue off in %.0f ms, app and arrow live'
                  % (name, (gone - down) * 1000, (off[0] - down) * 1000))

        if not keys_on:
            print('PASS: all places'); return

        def press(name, works, what):
            down, gone = click(*key(b, name))
            assert not gone and band_windows(), '%s: the band went away' % name
            wait(works, 4, '%s: %s' % (name, what))
            print('PASS: %s works, the band stays' % name)
        b = reading()
        press('PAUSE', lambda: get('/speaking')['paused'], 'the voice is not paused')
        press('PAUSE', lambda: not get('/speaking')['paused'], 'the voice did not go on')
        i = get('/speaking')['i']
        press('NEXT', lambda: get('/speaking')['i'] > i, 'no next sentence')
        pump(1); press('NEXT', lambda: get('/speaking')['i'] > i + 1, 'no next sentence')
        pump(1); i2 = get('/speaking')['i']
        press('PREVIOUS', lambda: get('/speaking')['i'] < i2 or get('/speaking')['i'] == i2 and get('/speaking')['pos'] < 1.5, 'no previous sentence')
        v = get('/speaking')['speed']
        press('SLOWER', lambda: get('/speaking')['speed'] < v - 0.05, 'not slower')
        press('FASTER', lambda: abs(get('/speaking')['speed'] - v) < 0.05, 'not faster')
        press('SPEED', lambda: True, '')
        post('/speak', {'text': 'The second reading. It came after the skip. ' + LONG, 'from': 'test_band_2', 'user': True})
        wait(lambda: get('/speaking')['queue'] >= 1, 5, 'the second reading is not queued')
        down, gone = click(*key(b, 'SKIP'))
        wait(lambda: get('/speaking')['from'] == 'test_band_2' and get('/speaking')['pos'] >= 0 and band_windows(), 25, 'SKIP: no next reading on the band')
        print('PASS: SKIP works, the band shows the next reading')
        down, gone = click(*key(b, 'HIDE'))
        assert gone and get('/speaking')['on'], 'HIDE did not hide, or ended the reading'
        print('PASS: HIDE hides, the voice reads on')
        b = reading()
        click(*key(b, 'STOP'))
        wait(lambda: not app_runs() and not band_windows(), 6, 'STOP did not end the app')
        print('PASS: STOP ends the reading and the app')
        print('PASS: all buttons')
    finally:
        for w in SHIELD:
            w.orderOut_(None)
        try:
            post('/speak/stop', {'clear': True})
        except OSError:
            pass                                     # STOP ended the app, and the app takes the voice server with it
        t = time.time()
        while not app_runs() or not healthy():       # leave his voice as it was: running, at his speed
            if time.time() - t > 30:
                sys.exit('FAIL: the voice did not come back; run voicectl start')
            if not app_runs():
                subprocess.run(['voicectl', 'start'], capture_output=True, timeout=30)
            time.sleep(0.5)
        post('/speak/rate', {'rate': speed0})


def healthy():
    try:
        return get('/health')['ok']
    except OSError:
        return False


def main():
    shots = sys.argv[sys.argv.index('--shots') + 1] if '--shots' in sys.argv else None
    if '--clicks' in sys.argv or '--keys' in sys.argv:
        return clicks(shots, '--clicks' in sys.argv, '--keys' in sys.argv)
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
