import AppKit
import Combine

// v76 (27.12.2026), Marko: "a simple icon which represents the voice engine in my menu bar. It will be only letter V, and I
// can switch on/off quickly voice engine. So you know, are you talking to me or are you not talking to me? Simple."
// Only the letter V: v77: ORANGE #e9853b = the voice is on, GRAY #7A8087 = off. One click = the VOICE ENGINE button of the window: the same
// GlobalVoice.shared, so the same file and, for off, the same stop and emptied queue. It stands as long as the app runs.
// v78 (VV3): the ONLY standing item; the press switches and opens the drop-down (VoiceMenu.swift).
final class VoiceLetter: NSObject {
    static let shared = VoiceLetter()
    private var item: NSStatusItem?
    private var follow: AnyCancellable?

    func start() {
        guard item == nil else { return }
        let s = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        s.autosaveName = "VoiceEngineV"
        s.button?.target = self; s.button?.action = #selector(pressed)
        s.button?.setAccessibilityIdentifier("voice-letter")
        item = s
        follow = GlobalVoice.shared.$on.sink { [weak self] on in self?.paint(on) }   // every change, whoever made it
    }

    // v77 (27.12.2026): on = the kit's copper, off = the app's gray (dark bar 4.1:1, light bar 3.4:1); sRGB (nscolour() is calibrated)
    static func colour(_ on: Bool) -> NSColor {
        on ? NSColor(srgbRed: 0xE9 / 255, green: 0x85 / 255, blue: 0x3B / 255, alpha: 1)
           : NSColor(srgbRed: 0x7A / 255, green: 0x80 / 255, blue: 0x87 / 255, alpha: 1)
    }

    // the glyph in a fixed 18x18 box, so the bar can never crop it (the lesson of v70)
    private func face(_ on: Bool) -> NSImage {
        let colour = VoiceLetter.colour(on)
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { r in
            let v = NSAttributedString(string: "V", attributes: [.font: NSFont.systemFont(ofSize: 14, weight: .bold), .foregroundColor: colour])
            let z = v.size()
            v.draw(at: NSPoint(x: (r.width - z.width) / 2, y: (r.height - z.height) / 2))
            return true
        }
        img.isTemplate = false
        return img
    }

    private func paint(_ on: Bool) {
        guard let b = item?.button else { return }
        b.image = face(on)
        b.toolTip = on ? "Voice ON" : "Voice OFF"
        b.setAccessibilityLabel("V")
        b.setAccessibilityValue(on ? "on" : "off")
        b.setAccessibilityHelp(b.toolTip)
    }

    @objc private func pressed() {
        GlobalVoice.shared.read()      // the file rules: a change made a moment ago elsewhere is what gets toggled
        GlobalVoice.shared.toggle()
        if let b = item?.button { VoiceMenu.shared.open(under: b) }
    }

    func remove() {
        VoiceMenu.shared.close(); follow = nil
        if let s = item { NSStatusBar.system.removeStatusItem(s) }
        item = nil
    }
}
