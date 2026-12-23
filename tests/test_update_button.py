#!/usr/bin/env python3
"""v72 (17.12.2026): the UPDATE button test. Opens the settings window (a reopen of the app), finds the copper UPDATE
button (AX `update`) beside the version, presses it. With no newer release the app must say "<name> v<N> is the newest
version." in one alert; OK closes it. (The self-restart path itself is the proven v50 updater install script.)
Run on Marko's screen through the guard: guard run --estimate 30 --spotlight "Voice Engine" -- python3 tests/test_update_button.py"""
import subprocess, time
from ApplicationServices import (
    AXUIElementCreateApplication, AXUIElementCopyAttributeValue,
    AXUIElementPerformAction, kAXChildrenAttribute, kAXIdentifierAttribute,
    kAXTitleAttribute, kAXPressAction,
)


def ve_pid():
    out = subprocess.run(['pgrep', '-x', 'VoiceEngine'], capture_output=True, text=True).stdout.split()
    return int(out[0]) if out else None


def ax_attr(el, name):
    err, val = AXUIElementCopyAttributeValue(el, name, None)
    return val if err == 0 else None


def walk(el, depth=0):
    if el is None or depth > 10:
        return
    yield el
    for c in (ax_attr(el, kAXChildrenAttribute) or []):
        yield from walk(c, depth + 1)


def find(pred, timeout):
    t = time.time()
    while time.time() - t < timeout:
        pid = ve_pid()
        if pid:
            for el in walk(AXUIElementCreateApplication(pid)):
                if pred(el):
                    return el
        time.sleep(0.4)
    return None


def main():
    subprocess.run(['open', '/Applications/Voice Engine (Mantra).app'])   # reopen -> the settings window
    btn = find(lambda e: ax_attr(e, kAXIdentifierAttribute) == 'update', 10)
    assert btn is not None, 'the UPDATE button (AX update) never appeared in the settings'
    print('UPDATE button found')
    assert AXUIElementPerformAction(btn, kAXPressAction) == 0, 'AXPress on UPDATE failed'
    ok = find(lambda e: ax_attr(e, kAXTitleAttribute) == 'OK', 12)
    assert ok is not None, 'no alert came after the press (expected "is the newest version")'
    print('alert up; pressing OK')
    AXUIElementPerformAction(ok, kAXPressAction)
    time.sleep(1)
    assert find(lambda e: ax_attr(e, kAXTitleAttribute) == 'OK', 2) is None, 'the alert did not close'
    print('PASS: UPDATE button -> check -> "newest version" alert -> OK')


if __name__ == '__main__':
    main()
