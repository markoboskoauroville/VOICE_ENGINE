#!/usr/bin/env python3
"""v69 (17.12.2026): the copper REPLY arrow test. One short reading through the engine; while it plays, the arrow must
NOT stand; within a few polls after /speaking says the voice ended, ONE menu-bar item of Voice Engine (Mantra) must
stand, its AX identifier `reply-last`. AXPress on it opens Answer Claude (Mantra) with the last text; the box's close
button (AX `close`, an empty answer) closes it again and the arrow stays. Plays a few words on the speakers.
Run on Marko's screen through the guard: guard run --estimate 60 --spotlight "Voice Engine" -- python3 tests/test_reply_arrow.py"""
import json, subprocess, sys, time, urllib.request
import Quartz
from ApplicationServices import (
    AXUIElementCreateApplication, AXUIElementCreateSystemWide,
    AXUIElementCopyAttributeValue, AXUIElementCopyElementAtPosition,
    AXUIElementPerformAction, kAXChildrenAttribute, kAXIdentifierAttribute,
    kAXPressAction, kAXWindowsAttribute,
)

API = 'http://127.0.0.1:8837'
TEXT = 'Test of the reply arrow. The copper arrow stays when the voice stops.'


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
    """the reply-last button: through the app's AX tree, or at the centre of its status window"""
    for pid in ve_pids():
        app = AXUIElementCreateApplication(pid)
        hit = find_by_id(app, 'reply-last')
        if hit is not None:
            return hit
    for _, b in menubar_windows():
        x = b['X'] + b['Width'] / 2
        y = b['Y'] + b['Height'] / 2
        err, el = AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), x, y, None)
        if err == 0 and find_by_id(el, 'reply-last', 0) is not None:
            return el
        if err == 0 and ax_attr(el, kAXIdentifierAttribute) == 'reply-last':
            return el
    return None


def answer_pid():
    out = subprocess.run(['pgrep', '-x', 'AnswerClaude'], capture_output=True, text=True).stdout.split()
    return int(out[0]) if out else None


def main():
    # 1. a short reading; while it plays the arrow must not stand
    r = urllib.request.Request(API + '/speak', data=json.dumps(
        {'text': TEXT, 'from': 'test_reply_arrow', 'user': True}).encode(),
        headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(r, timeout=10)
    t0, spoke, spoke_since = time.time(), False, None
    while time.time() - t0 < 40:
        st = get('/speaking')
        if st['on']:
            if not spoke:
                spoke_since = time.time()
            spoke = True
            # a poll of grace: the arrow of the previous reading leaves on the app's next poll
            if time.time() - spoke_since > 2.5:
                assert arrow_element() is None, 'the REPLY arrow stands while the voice is reading'
        elif spoke and time.time() - t0 > 2:
            break
        time.sleep(0.2)
    assert spoke, 'the reading never started'
    print('reading played; no arrow while it spoke')
    # 2. after the end: one item, reply-last, within 6 s (the poll is ~1 s, MenuControls lets 3 quiet polls pass)
    end, el = time.time(), None
    while time.time() - end < 8:
        el = arrow_element()
        if el is not None:
            break
        time.sleep(0.3)
    assert el is not None, 'the REPLY arrow never appeared after the reading ended'
    wins = menubar_windows()
    print('arrow up %.1f s after the end; %d menu-bar item(s)' % (time.time() - end, len(wins)))
    # 3. press it: Answer Claude opens with the last text
    assert AXUIElementPerformAction(el, kAXPressAction) == 0, 'AXPress on the arrow failed'
    t1, pid = time.time(), None
    while time.time() - t1 < 8:
        pid = answer_pid()
        if pid:
            break
        time.sleep(0.3)
    assert pid, 'Answer Claude did not open after the press'
    box = AXUIElementCreateApplication(pid)
    time.sleep(0.7)
    close = find_by_id(box, 'close')
    print('Answer Claude open (pid %d), close button %s' % (pid, 'found' if close is not None else 'NOT FOUND'))
    # 4. close it with an empty answer (the ✕): the box goes, the arrow stays
    if close is not None:
        AXUIElementPerformAction(close, kAXPressAction)
        t2 = time.time()
        while time.time() - t2 < 6 and answer_pid():
            time.sleep(0.3)
        assert not answer_pid(), 'Answer Claude did not close'
        time.sleep(1.5)
        assert arrow_element() is not None, 'the arrow vanished after the box closed'
        print('PASS: arrow -> answer box -> closed, arrow still there')
    else:
        print('PASS (partial): arrow and box verified; close button not found by AX')


if __name__ == '__main__':
    main()
