import AVFoundation
import Combine
import Foundation
import MediaPlayer
import UIKit

/// Detects hardware volume button presses and maps them to page navigation.
///
/// IMPORTANT — this is NOT a public Apple API for hardware buttons. iOS exposes no such API.
/// The technique: keep an active `AVAudioSession`, observe `outputVolume` via KVO, and infer
/// which button was pressed from the direction of the change. Known consequences, all of which
/// Phase 1 exists to measure on a real iPhone:
///
///  * The app parks the system media volume at `baseline` (0.5) while reading, and resets to it
///    after every press. Without this, a press at 0% or 100% produces no change and no event.
///  * The original volume is saved on start and restored on stop / background.
///  * Volume changes from Control Center, AirPods or a headset look identical to a button press.
///  * iOS 18+ has a reported bug where `outputVolume` returns a stale value after the session is
///    deactivated and reactivated. We therefore re-read and re-arm on every foreground entry.
final class VolumeButtonHandler: NSObject, ObservableObject {

    enum Direction: String {
        case up = "Volume Up"
        case down = "Volume Down"
    }

    /// The value we park the system volume at. Must be away from both 0.0 and 1.0.
    static let baseline: Float = 0.5

    /// Ignore events closer together than this (the reset itself can echo back).
    private static let debounceInterval: TimeInterval = 0.05

    @Published private(set) var isRunning = false
    @Published private(set) var currentVolume: Float = 0

    /// Called on the main thread when a press is recognised.
    var onPress: ((Direction) -> Void)?
    /// Called on the main thread for every notable internal step, for the on-screen log.
    var onLog: ((String) -> Void)?

    private let session = AVAudioSession.sharedInstance()
    private weak var volumeView: MPVolumeView?
    private var observation: NSKeyValueObservation?
    private var silencePlayer: AVAudioPlayer?

    /// True while we are writing the volume ourselves, so the resulting KVO callback is ignored.
    private var isSelfAdjusting = false
    private var lastEventAt = Date.distantPast
    private var originalVolume: Float?

    /// When true, a looping silent track keeps the buttons bound to *media* volume rather than
    /// the ringer. Toggleable so Phase 1 can measure whether it is actually needed.
    var usesSilentAudioKeepAlive = false

    // MARK: - Wiring

    /// Called by `VolumeViewBridge` once the hidden `MPVolumeView` is in the window hierarchy.
    /// The view has two jobs: suppress the system volume HUD, and give us a slider to write with.
    func attach(volumeView: MPVolumeView) {
        self.volumeView = volumeView
        log("MPVolumeView attached")
    }

    // MARK: - Lifecycle

    func start() {
        guard !isRunning else { return }

        do {
            if usesSilentAudioKeepAlive {
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            } else {
                try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            }
            try session.setActive(true)
        } catch {
            log("ERROR activating audio session: \(error.localizedDescription)")
            return
        }

        if usesSilentAudioKeepAlive {
            startSilentAudio()
        }

        originalVolume = session.outputVolume
        currentVolume = session.outputVolume
        log(String(format: "Session active. Saved user volume %.3f", session.outputVolume))

        observation = session.observe(\.outputVolume, options: [.new]) { [weak self] _, change in
            guard let self, let newValue = change.newValue else { return }
            DispatchQueue.main.async { self.handleVolumeChange(newValue) }
        }

        isRunning = true
        armBaseline()

        NotificationCenter.default.addObserver(
            self, selector: #selector(didEnterBackground),
            name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(willEnterForeground),
            name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false

        observation?.invalidate()
        observation = nil
        NotificationCenter.default.removeObserver(self)

        stopSilentAudio()
        restoreOriginalVolume()

        // Deliberately NOT calling setActive(false) immediately: on iOS 18 a deactivate/activate
        // cycle can make outputVolume report a stale value. We let the system tear it down.
        log("Stopped. User volume restored.")
    }

    @objc private func didEnterBackground() {
        guard isRunning else { return }
        stopSilentAudio()
        restoreOriginalVolume()
        log("Background: volume restored to user value")
    }

    @objc private func willEnterForeground() {
        guard isRunning else { return }
        do {
            try session.setActive(true)
        } catch {
            log("ERROR reactivating session: \(error.localizedDescription)")
        }
        if usesSilentAudioKeepAlive { startSilentAudio() }
        originalVolume = session.outputVolume
        log(String(format: "Foreground: re-armed, user volume %.3f", session.outputVolume))
        armBaseline()
    }

    // MARK: - Core detection

    private func handleVolumeChange(_ newValue: Float) {
        currentVolume = newValue

        guard isRunning else { return }

        if isSelfAdjusting {
            log(String(format: "ignored (our own reset) %.3f", newValue))
            return
        }

        let delta = newValue - Self.baseline
        guard abs(delta) > 0.001 else { return }

        let now = Date()
        guard now.timeIntervalSince(lastEventAt) > Self.debounceInterval else {
            log(String(format: "ignored (debounce) %.3f", newValue))
            armBaseline()
            return
        }
        lastEventAt = now

        let direction: Direction = delta > 0 ? .up : .down
        log(String(format: "%@  (%.3f -> %.3f)", direction.rawValue, Self.baseline, newValue))
        onPress?(direction)

        // Re-centre so the next press always produces a change, even at the extremes.
        armBaseline()
    }

    /// Parks the system volume at `baseline` without emitting an event.
    private func armBaseline() {
        setSystemVolume(Self.baseline)
    }

    private func restoreOriginalVolume() {
        guard let originalVolume else { return }
        setSystemVolume(originalVolume)
    }

    /// Writes the system volume through the hidden `MPVolumeView`'s slider.
    /// `MPVolumeView.setVolume` does not exist publicly; driving the slider is the supported-ish
    /// route and does not use a private API.
    private func setSystemVolume(_ value: Float) {
        guard let slider = volumeView?.subviews.compactMap({ $0 as? UISlider }).first else {
            log("WARN: no slider inside MPVolumeView — cannot re-centre volume")
            return
        }
        guard abs(slider.value - value) > 0.0005 else { return }

        isSelfAdjusting = true
        slider.value = value
        slider.sendActions(for: .valueChanged)

        // The hardware takes a moment to report back; keep the guard up until it settles.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            self?.isSelfAdjusting = false
        }
    }

    // MARK: - Silent keep-alive track

    /// Generates a 1-second silent WAV in memory so the repo carries no binary audio asset.
    private func startSilentAudio() {
        guard silencePlayer == nil else { return }
        do {
            let player = try AVAudioPlayer(data: Self.makeSilentWAV())
            player.numberOfLoops = -1
            player.volume = 0
            player.play()
            silencePlayer = player
            log("Silent keep-alive track started")
        } catch {
            log("ERROR starting silent audio: \(error.localizedDescription)")
        }
    }

    private func stopSilentAudio() {
        silencePlayer?.stop()
        silencePlayer = nil
    }

    private static func makeSilentWAV(seconds: Int = 1, sampleRate: Int = 44100) -> Data {
        let channels = 1, bitsPerSample = 16
        let byteRate = sampleRate * channels * bitsPerSample / 8
        let dataSize = byteRate * seconds

        var data = Data()
        func append(_ string: String) { data.append(contentsOf: Array(string.utf8)) }
        func append32(_ value: Int) { withUnsafeBytes(of: UInt32(value).littleEndian) { data.append(contentsOf: $0) } }
        func append16(_ value: Int) { withUnsafeBytes(of: UInt16(value).littleEndian) { data.append(contentsOf: $0) } }

        append("RIFF"); append32(36 + dataSize); append("WAVE")
        append("fmt "); append32(16); append16(1); append16(channels)
        append32(sampleRate); append32(byteRate)
        append16(channels * bitsPerSample / 8); append16(bitsPerSample)
        append("data"); append32(dataSize)
        data.append(Data(count: dataSize))
        return data
    }

    // MARK: -

    private func log(_ message: String) {
        onLog?(message)
    }
}
