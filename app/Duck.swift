// v65 (30.11.2026), THE DUCK. Marko: "Please also update the voice engine while it talks that it ducks the audio currently
// playing, same as our transcription app has. It should duck audio down so I can hear what you are talking."
//
// Voice to Text (Mantra) ducks by lowering the Mac's output volume (CoreAudio VirtualMainVolume to 6 %, the old level kept
// on disk, a 1 s ramp back). That cannot be used here: the voice plays through the same speakers, so it would go down too.
// So the Voice Engine lowers only the OTHER sound: a CoreAudio process tap (macOS 14.2+, the method of Sound Recorder
// (Mantra) ProcTap.swift) on the default output device takes every process's sound EXCEPT the voice (MANTRA_VOICE voiced.py)
// and this app, mutes it at the speakers while the tap is read (CATapMuteBehavior .mutedWhenTapped) and plays it again
// through a private aggregate device on the same speakers at -20 dB (gain 0.1). The voice itself never passes through it.
//
// Why this way:
//   · the Mac's volume is never touched: whatever Marko sets during a reading is obeyed, nothing has to be "put back", and
//     Voice to Text's own duck (which saves and restores that volume) can never be given a wrong level by this one;
//   · the tap and the aggregate belong to this process: if the app quits or crashes, macOS removes them and the sound is
//     back at once at its own level;
//   · only the default output device is tapped (device UID, stream 0): an app playing to another device (Ableton to the
//     CQ-12T while the Mac speaks on the ADAM) is left as it is.
//
// Who asks: MANTRA_VOICE tools/mediapause.py (class Ducker, the one place every reading starts and ends) writes
// ~/.mantra/voice_duck.json {"pid": <voiced pid>} when a reading starts to sound and removes it 0.7 s after the last one
// (queue-aware, so readings in a row duck once, no pumping; watchdog 90 s). This app looks at it 20 times a second.
// Down in 0.3 s, back up in 1.0 s (Voice to Text's ramp), both in decibels. A request whose voiced pid is dead is ignored
// (a crash of voiced gives the sound back). VOICE ENGINE OFF (~/.mantra/voice_engine_state) or the setting "LOWER OTHER
// SOUND" off: no duck at all. Log: ~/.voice_engine/duck.log.
// Permission: System Audio Recording (NSAudioCaptureUsageDescription), asked by macOS at the first duck.
import Foundation
import CoreAudio
import AudioToolbox

final class OtherSound {
    static let shared = OtherSound()
    static let requestPath = HOME + "/.mantra/voice_duck.json"
    static let logPath = HOME + "/.voice_engine/duck.log"
    static let downDb: Float = -20          // the other sound while she speaks (gain 0.1)
    static let downSecs: Float = 0.3
    static let upSecs: Float = 1.0          // Voice to Text's ramp back

    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "duckOthers") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "duckOthers"); log("setting: \(newValue ? "on" : "off")") }
    }

    /// shared with the IOProc (plain floats: one writer each side, a torn read is impossible on arm64/x86_64)
    final class Gain {
        var db: Float = 0           // where the sound is now (IOProc writes)
        var target: Float = 0       // where it goes (tick writes)
        var downStep: Float = 0     // dB per frame
        var upStep: Float = 0
    }

    private let q = DispatchQueue(label: "duck")
    private let io = DispatchQueue(label: "duck.io", qos: .userInteractive)
    private var startDb: Float = 0          // a rebuild (output changed) goes on from where the sound was
    private var timer: DispatchSourceTimer?
    private let gain = Gain()
    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    private var tapUID = "", outUID = "", forPid: pid_t = 0
    private var failedFor: pid_t = 0        // a refused tap is not tried again for the same request
    private var waitingSince: Date?

    func start() {
        let t = DispatchSource.makeTimerSource(queue: q)
        t.schedule(deadline: .now() + 0.5, repeating: 0.05)
        t.setEventHandler { [weak self] in self?.tick() }
        t.resume()
        timer = t
        // a tap is never left from an earlier run (macOS removes it with the process), but a stale request file is harmless
    }

    static func log(_ s: String) {
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(s)\n"
        try? FileManager.default.createDirectory(atPath: HOME + "/.voice_engine", withIntermediateDirectories: true)
        if let h = FileHandle(forWritingAtPath: logPath) { h.seekToEndOfFile(); h.write(Data(line.utf8)); h.closeFile() }
        else { try? line.write(toFile: logPath, atomically: true, encoding: .utf8) }
    }

    /// the voiced pid asking for the duck, when it is alive
    private func request() -> pid_t? {
        guard let d = FileManager.default.contents(atPath: Self.requestPath),
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let p = (j["pid"] as? NSNumber)?.int32Value, p > 0, kill(p, 0) == 0 else { return nil }
        return p
    }

    private var active: Bool { tapID != kAudioObjectUnknown }

    private func tick() {
        let pid = request()
        let want = pid != nil && Self.enabled && GlobalVoice.fileOn()
        if want, let pid = pid {
            if active && (pid != forPid || Self.defaultOutputUID() != outUID) {
                Self.log("rebuild: \(pid != forPid ? "the voice restarted" : "the output changed")")
                let was = gain.db
                teardown()
                startDb = was
            }
            if !active && failedFor != pid {
                if waitingSince == nil { waitingSince = Date() }
                if !make(pid) {
                    // the voice's process object appears when its player opens: wait for it (at most 10 s)
                    if Date().timeIntervalSince(waitingSince!) > 10 { failedFor = pid; Self.log("gave up: no audio process for the voice pid \(pid)") }
                    return
                }
                waitingSince = nil
            }
            gain.target = Self.downDb
        } else {
            waitingSince = nil
            if pid == nil { failedFor = 0 }
            guard active else { return }
            gain.target = 0
            if gain.db >= -0.01 { teardown(); Self.log("up: the other sound is back at its own level") }
        }
    }

    // MARK: CoreAudio

    private static func sysProp<T>(_ sel: AudioObjectPropertySelector, _ zero: T, qualifier: pid_t? = nil) -> T? {
        var a = AudioObjectPropertyAddress(mSelector: sel, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var v = zero, size = UInt32(MemoryLayout<T>.size)
        let st: OSStatus
        if var qp = qualifier {
            st = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, UInt32(MemoryLayout<pid_t>.size), &qp, &size, &v)
        } else {
            st = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size, &v)
        }
        return st == noErr ? v : nil
    }

    static func processObject(_ pid: pid_t) -> AudioObjectID {
        sysProp(kAudioHardwarePropertyTranslatePIDToProcessObject, AudioObjectID(0), qualifier: pid) ?? 0
    }

    static func defaultOutputUID() -> String {
        guard let dev = sysProp(kAudioHardwarePropertyDefaultOutputDevice, AudioObjectID(0)), dev != 0 else { return "" }
        var a = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyDeviceUID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var uid: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(dev, &a, 0, nil, &size, &uid) == noErr, let u = uid else { return "" }
        return u.takeRetainedValue() as String
    }

    /// false = not yet possible (the voice has no audio process object yet); a refusal sets failedFor
    private func make(_ pid: pid_t) -> Bool {
        let voice = Self.processObject(pid), me = Self.processObject(getpid())
        // both must be known: without the voice in the list it would be ducked too, without this app its own sound would
        // come back into the tap (an echo)
        guard voice != 0, me != 0 else { return false }
        let uid = Self.defaultOutputUID()
        guard !uid.isEmpty else { return false }
        let desc = CATapDescription(__excludingProcesses: [NSNumber(value: voice), NSNumber(value: me)], andDeviceUID: uid, withStream: 0)
        desc.uuid = UUID(); desc.name = "Voice Engine duck"; desc.isPrivate = true; desc.muteBehavior = .mutedWhenTapped
        var t = AudioObjectID(kAudioObjectUnknown)
        var st = AudioHardwareCreateProcessTap(desc, &t)
        guard st == noErr, t != kAudioObjectUnknown else { refuse(pid, "the tap was refused (\(st))"); return true }
        tapID = t
        let agg: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Voice Engine duck", kAudioAggregateDeviceUIDKey: "mantra.voiceengine.duck." + UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: uid, kAudioAggregateDeviceClockDeviceKey: uid,
            kAudioAggregateDeviceIsPrivateKey: true, kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: uid]],
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapDriftCompensationKey: false, kAudioSubTapUIDKey: desc.uuid.uuidString]]]
        var a = AudioObjectID(kAudioObjectUnknown)
        st = AudioHardwareCreateAggregateDevice(agg as CFDictionary, &a)
        guard st == noErr, a != kAudioObjectUnknown else { refuse(pid, "the aggregate device was refused (\(st))"); return true }
        aggID = a
        // the rate of the device decides the ramp's step per frame
        var rate = Float64(48000), rsz = UInt32(MemoryLayout<Float64>.size)
        var ra = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyNominalSampleRate, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        if AudioObjectGetPropertyData(a, &ra, 0, nil, &rsz, &rate) != noErr || rate <= 0 { rate = 48000 }
        gain.db = startDb; startDb = 0; gain.target = Self.downDb
        gain.downStep = -Self.downDb / (Self.downSecs * Float(rate))
        gain.upStep = -Self.downDb / (Self.upSecs * Float(rate))
        let g = gain
        var p: AudioDeviceIOProcID?
        st = AudioDeviceCreateIOProcIDWithBlock(&p, a, io) { _, inData, _, outData, _ in
            OtherSound.render(g, inData, outData)
        }
        guard st == noErr, let pp = p else { refuse(pid, "no IOProc (\(st))"); return true }
        procID = pp
        st = AudioDeviceStart(a, pp)
        guard st == noErr else { refuse(pid, "the tap would not start (\(st)): System Audio Recording not allowed?"); return true }
        tapUID = desc.uuid.uuidString; outUID = uid; forPid = pid; failedFor = 0
        Self.log("down: other sound to \(Int(Self.downDb)) dB on \(uid) (the voice pid \(pid) and this app left out)")
        return true
    }

    private func refuse(_ pid: pid_t, _ why: String) {
        Self.log("refused: \(why)")
        teardown()
        failedFor = pid
    }

    private func teardown() {
        if let p = procID, aggID != kAudioObjectUnknown { AudioDeviceStop(aggID, p); AudioDeviceDestroyIOProcID(aggID, p) }
        procID = nil
        if aggID != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(aggID); aggID = AudioObjectID(kAudioObjectUnknown) }
        if tapID != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tapID); tapID = AudioObjectID(kAudioObjectUnknown) }
        gain.db = 0; tapUID = ""; outUID = ""; forPid = 0
    }

    /// the other sound in, the same sound out at the ramped gain; channels paired in order (input channel k to output
    /// channel k across the buffers), extra outputs silent. No allocation here: this runs on the audio thread.
    static func render(_ g: Gain, _ inData: UnsafePointer<AudioBufferList>, _ outData: UnsafeMutablePointer<AudioBufferList>) {
        let ins = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inData))
        let outs = UnsafeMutableAudioBufferListPointer(outData)
        var frames = 0
        for b in outs { let n = max(1, Int(b.mNumberChannels)); frames = max(frames, Int(b.mDataByteSize) / (4 * n)) }
        guard frames > 0 else { return }
        // the gain at each frame: a ramp in decibels toward the target
        let start = g.db, target = g.target
        var end = start
        if target < start { end = max(target, start - g.downStep * Float(frames)) }
        else if target > start { end = min(target, start + g.upStep * Float(frames)) }
        g.db = end
        let g0 = powf(10, start / 20), g1 = powf(10, end / 20)
        var ib = 0, ic = 0                      // the input buffer and the channel in it that feeds the next output channel
        for b in outs {
            guard let d = b.mData?.assumingMemoryBound(to: Float.self) else { continue }
            let n = max(1, Int(b.mNumberChannels)); let fr = Int(b.mDataByteSize) / (4 * n)
            for c in 0..<n {
                while ib < ins.count && ic >= max(1, Int(ins[ib].mNumberChannels)) { ib += 1; ic = 0 }
                if ib < ins.count, let src = ins[ib].mData?.assumingMemoryBound(to: Float.self) {
                    let st = max(1, Int(ins[ib].mNumberChannels)), sf = Int(ins[ib].mDataByteSize) / (4 * st)
                    let m = min(fr, sf)
                    for i in 0..<m { d[i * n + c] = src[i * st + ic] * (g0 + (g1 - g0) * Float(i) / Float(fr)) }
                    if m < fr { for i in m..<fr { d[i * n + c] = 0 } }
                    ic += 1
                } else {
                    for i in 0..<fr { d[i * n + c] = 0 }
                }
            }
        }
    }
}
