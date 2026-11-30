import AVFoundation
import MediaToolbox
import StormRadioCore

/// Loudness of one feed. The audio tap writes it on the audio thread; the mixer timer reads it on the main thread.
/// (A single aligned Float, so no lock is needed for a meter.)
final class LevelMeter {
    let level = UnsafeMutablePointer<Float>.allocate(capacity: 1)
    let callbacks = UnsafeMutablePointer<Int>.allocate(capacity: 1)

    init() {
        level.initialize(to: 0)
        callbacks.initialize(to: 0)
    }

    deinit {
        level.deallocate()
        callbacks.deallocate()
    }
}

// Audio tap callbacks (plain C functions: they only use their parameters).
private let meterTapInit: MTAudioProcessingTapInitCallback = { _, clientInfo, tapStorageOut in
    tapStorageOut.pointee = clientInfo
}

private let meterTapFinalize: MTAudioProcessingTapFinalizeCallback = { tap in
    Unmanaged<LevelMeter>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).release()
}

private let meterTapProcess: MTAudioProcessingTapProcessCallback = { tap, numberFrames, _, bufferList, numberFramesOut, flagsOut in
    guard MTAudioProcessingTapGetSourceAudio(tap, numberFrames, bufferList, flagsOut, nil, numberFramesOut) == noErr else { return }
    let meter = Unmanaged<LevelMeter>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).takeUnretainedValue()
    var loudest: Float = 0
    for buffer in UnsafeMutableAudioBufferListPointer(bufferList) {
        guard let data = buffer.mData else { continue }
        let count = Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
        guard count > 0 else { continue }
        let samples = data.assumingMemoryBound(to: Float.self)
        var sum: Float = 0
        for i in 0..<count { sum += samples[i] * samples[i] }
        loudest = max(loudest, (sum / Float(count)).squareRoot())
    }
    meter.level.pointee = loudest
    meter.callbacks.pointee &+= 1
}

enum MeterTap {
    /// An audio mix that measures a feed's loudness into `meter`, or nil if this stream can't be measured.
    static func audioMix(for track: AVAssetTrack, meter: LevelMeter) -> AVAudioMix? {
        var callbacks = MTAudioProcessingTapCallbacks(
            version: kMTAudioProcessingTapCallbacksVersion_0,
            clientInfo: Unmanaged.passRetained(meter).toOpaque(),
            init: meterTapInit,
            finalize: meterTapFinalize,
            prepare: nil,
            unprepare: nil,
            process: meterTapProcess)
        // The SDK hands the new tap back as an Unmanaged reference (create rule: we own it).
        var created: Unmanaged<MTAudioProcessingTap>?
        let status = MTAudioProcessingTapCreate(kCFAllocatorDefault, &callbacks, kMTAudioProcessingTapCreationFlag_PreEffects, &created)
        guard status == noErr, let tap = created?.takeRetainedValue() else {
            Unmanaged.passUnretained(meter).release()
            return nil
        }
        let params = AVMutableAudioMixInputParameters(track: track)
        params.audioTapProcessor = tap
        let mix = AVMutableAudioMix()
        mix.inputParameters = [params]
        return mix
    }
}

/// One feed playing in the scanner mixer.
@MainActor
final class MixerChannel: Identifiable {
    /// The feed's link (also its identity).
    let id: String
    let name: String
    let categories: Set<FeedCategory>
    let player: AVPlayer
    let meter = LevelMeter()
    /// Stop listening at this time (nil = until you remove it).
    var until: Date?
    var muted = false
    /// Last time it had traffic.
    var lastTalk: Date = .distantPast
    /// Smoothed level for the meter bar (0–1).
    var level: Float = 0
    var failed: String?
    var observation: NSKeyValueObservation?

    init(id: String, name: String, player: AVPlayer, until: Date?) {
        self.id = id
        self.name = name
        self.categories = FeedCategory.of(name)
        self.player = player
        self.until = until
    }

    /// The tap is delivering audio, so talk-over can work for this feed.
    var metered: Bool { meter.callbacks.pointee > 0 }
    var talking: Bool { Date().timeIntervalSince(lastTalk) < 1.5 }
}
