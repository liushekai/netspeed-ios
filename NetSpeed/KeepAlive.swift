import AVFAudio
import Foundation
import UIKit

@MainActor
final class KeepAlive: ObservableObject {
    @Published private(set) var statusText = "保活 idle"
    private var player: AVAudioPlayer?
    private var enabled = false
    private var observers: [NSObjectProtocol] = []
    private var watchdog: Timer?

    init() {
        let c = NotificationCenter.default
        observers.append(c.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] n in
            guard let raw = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            Task { @MainActor in
                if type == .ended { self?.restart() }
                self?.refresh()
            }
        })
        observers.append(c.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: .main
        ) { [weak self] _ in Task { @MainActor in self?.restart() } })
    }

    deinit { observers.forEach { NotificationCenter.default.removeObserver($0) } }

    func start() {
        enabled = true
        restart()
        watchdog?.invalidate()
        watchdog = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.enabled else { return }
                if self.player?.isPlaying != true { self.restart() }
                self.refresh()
            }
        }
    }

    func stop() {
        enabled = false
        watchdog?.invalidate(); watchdog = nil
        player?.stop(); player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        refresh()
    }

    private func restart() {
        guard enabled else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            if player?.isPlaying == true { refresh(); return }
            let p = try AVAudioPlayer(data: Self.nearSilentWAV())
            p.numberOfLoops = -1
            p.volume = 0.05
            p.prepareToPlay()
            p.play()
            player = p
        } catch {
            statusText = "保活 error \(error.localizedDescription)"
            return
        }
        refresh()
    }

    private func refresh() {
        statusText = "保活 audio=\(player?.isPlaying == true ? "active" : (enabled ? "standby" : "idle"))"
    }

    private static func nearSilentWAV() -> Data {
        let sampleRate = 44_100
        let frames = sampleRate * 2
        let channels = 2
        let dataBytes = frames * channels * 2
        var data = Data()
        func append<T: FixedWidthInteger>(_ v: T) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8); append(UInt32(36 + dataBytes))
        data.append(contentsOf: "WAVEfmt ".utf8); append(UInt32(16))
        append(UInt16(1)); append(UInt16(channels)); append(UInt32(sampleRate))
        append(UInt32(sampleRate * channels * 2)); append(UInt16(channels * 2)); append(UInt16(16))
        data.append(contentsOf: "data".utf8); append(UInt32(dataBytes))
        let amplitude = 32767.0 * pow(10.0, -90.0 / 20.0)
        for i in 0..<frames {
            let s = Int16(max(-32768, min(32767,
                amplitude * sin(2 * Double.pi * 440 * Double(i) / Double(sampleRate)))))
            append(s); append(s)
        }
        return data
    }
}
