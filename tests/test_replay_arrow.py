#!/usr/bin/env python3
"""v72 (17.12.2026): the copper REPLAY arrow test. The arrow (AX `replay-last`) stands ALL the time the app runs —
also while a reading plays (v72, Marko: "all the time there while the engine is running"). One short reading through
the engine; the arrow stands during it and after it. AXPress on it REPEATS the last reading (/speaking on again); a
second press stops it; the arrow stays afterwards. No Answer Claude box may open. Plays a few words on the speakers.
Run on Marko's screen through the guard: guard run --estimate 60 --spotlight "Voice Engine" -- python3 tests/test_replay_arrow.py"""
import json, subprocess, time, urllib.request
import Quartz
from ApplicationServices import (
    AXUIElementCreateApplication, AXUIElementCreateSystemWide,
    AXUIElementCopyAttributeValue, AXUIElementCopyElementAtPosition,
    AXUIElementPerformAction, kAXChildrenAttribute, kAXIdentifierAttribute,
    kAXPressAction,
)

API = 'http://127.0.0.1:8837'
TEXT = 'Test of the replay arrow. Press the copper arrow and hear this again.'


def get(p):
    return json.load(urllib.request.urlopen(API + p, timeout=3))


def ve_pids():
    out = subprocess.run(['pgrep', '-x', 'VoiceEngine'], capture_output=True, text=True).stdout.split()
    return {int(x) for x in out}


def menubar_windows():
    """the small status-item windows Voice Engine owns in the menu bar (layer 25, a square or so)"""
    pids, out = ve_pids(), []
    for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, 0):
        b = w.get('kCGWindowBounds') or {}
        if (w.get('kCGWindowOwnerPID') in pids and w.get('kCGWindowLayer', 0) == 25
                and 10 < b.get('Height', 0) < 60 and 10 < b.get('Width', 0) < 200):
            out.append((w['kCGWindowNumber'], b))
    return out


def ax_attr(el, name):
    err, val = AXUIElementCopyAttributeValue(el, name, None)
    return val if err == 0 else None


def find_by_id(el, ident, depth=0):
    if el is None or depth > 8:
        return None
    if ax_attr(el, kAXIdentifierAttribute) == ident:
        return el
    for c in (ax_attr(el, kAXChildrenAttribute) or []):
        hit = find_by_id(c, ident, depth + 1)
        if hit is not None:
            return hit
    return None


def arrow_element():
    """the replay-last button: through the app's AX tree, or at the centre of its status window"""
    for pid in ve_pids():
        hit = find_by_id(AXUIElementCreateApplication(pid), 'replay-last')
        if hit is not None:
            return hit
    for _, b in menubar_windows():
        err, el = AXUIElementCopyElementAtPosition(
            AXUIElementCreateSystemWide(), b['X'] + b['Width'] / 2, b['Y'] + b['Height'] / 2, None)
        if err == 0 and (ax_attr(el, kAXIdentifierAttribute) == 'replay-last'
                         or find_by_id(el, 'replay-last') is not None):
            return el
    return None


def wait_speech(on, timeout):
    t = time.time()
    while time.time() - t < timeout:
        try:
            if get('/speaking')['on'] == on:
                return True
        except Exception:
            pass
        time.sleep(0.25)
    return False


def main():
    # 1. a short reading; the arrow stands DURING it too (v72), and after it
    r = urllib.request.Request(API + '/speak', data=json.dumps(
        {'text': TEXT, 'from': 'test_replay_arrow', 'user': True}).encode(),
        headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(r, timeout=10)
    assert wait_speech(True, 15), 'the reading never started'
    time.sleep(2.5)
    assert arrow_element() is not None, 'the REPLAY arrow left while the voice is reading (v72: it stays always)'
    assert wait_speech(False, 40), 'the reading never ended'
    print('reading played; the arrow stood during it')
    # 2. after the end: the arrow stands within 8 s
    end, el = time.time(), None
    while time.time() - end < 8:
        el = arrow_element()
        if el is not None:
            break
        time.sleep(0.3)
    assert el is not None, 'the REPLAY arrow never appeared after the reading ended'
    print('arrow up %.1f s after the end; %d menu-bar item(s)' % (time.time() - end, len(menubar_windows())))
    # 3. press: the SAME words are read again
    assert AXUIElementPerformAction(el, kAXPressAction) == 0, 'AXPress on the arrow failed'
    assert wait_speech(True, 8), 'the press did not start the repeat'
    st = get('/speaking')
    print('repeat playing: sentence %r' % (st.get('sentence') or '')[:60])
    assert not subprocess.run(['pgrep', '-x', 'AnswerClaude'], capture_output=True).stdout.strip(), \
        'an Answer Claude box opened — the arrow must REPLAY, not answer'
    # 4. press again: stop; the arrow stays
    el2 = arrow_element()
    assert el2 is not None, 'the arrow vanished while the repeat played'
    assert AXUIElementPerformAction(el2, kAXPressAction) == 0, 'second AXPress failed'
    assert wait_speech(False, 6), 'the second press did not stop the repeat'
    time.sleep(2.5)
    assert arrow_element() is not None, 'the arrow vanished after the stop'
    print('PASS: arrow -> repeat of the last words -> stop -> arrow still there')


if __name__ == '__main__':
    main()
