import AVFoundation
import UIKit

/// 効果音。その場で作った短い音を鳴らす。消音スイッチに従い、ほかの音楽は止めない。
/// 準備に時間がかかることがあるので、画面の動きを止めないよう、すべて専用の列で動かす。
final class Sound: @unchecked Sendable {
    private let queue = DispatchQueue(label: "nolift.sound", qos: .userInteractive)
    private var on = true
    private var triedAt = -100.0
    private let engine = AVAudioEngine()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var players: [AVAudioPlayerNode] = []
    private var turn = 0
    private var cache: [String: AVAudioPCMBuffer] = [:]
    private var ready = false

    func set(on value: Bool) { queue.async { self.on = value } }
    func prepare() { queue.async { self.start() } }

    private func start() {
        // うまく始まらない時に、鳴らすたびに待たないようにする
        let now = ProcessInfo.processInfo.systemUptime
        guard on, !engine.isRunning, now - triedAt > 2 else { return }
        triedAt = now
        if !ready {
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
            for _ in 0..<8 {
                let player = AVAudioPlayerNode()
                engine.attach(player)
                engine.connect(player, to: engine.mainMixerNode, format: format)
                players.append(player)
            }
            ready = true
        }
        try? AVAudioSession.sharedInstance().setActive(true)
        try? engine.start()
        if engine.isRunning { players.forEach { $0.play() } }
    }

    func begin() { tone(220, 440, 0.2, 0.1) }
    func pass(_ n: Int) {
        let scale = [0, 2, 4, 7, 9]
        tone(330 * pow(2, Double(scale[n % 5] + 12 * min(n / 5, 2)) / 12), nil, 0.16, 0.12)
    }
    func dot() { tone(990, 1480, 0.14, 0.14) }
    func near() { tone(660, nil, 0.1, 0.07) }
    func hit() { tone(170, 40, 0.4, 0.4) }
    func clear() { for (i, s) in [0, 4, 7, 12].enumerated() { tone(392 * pow(2, Double(s) / 12), nil, 0.35, 0.14, delay: Double(i) * 0.08) } }

    private func tone(_ from: Double, _ to: Double?, _ duration: Double, _ volume: Double, delay: Double = 0) {
        let asked = ProcessInfo.processInfo.systemUptime
        queue.async { self.play(from, to, duration, volume, delay, asked) }
    }

    private func play(_ from: Double, _ to: Double?, _ duration: Double, _ volume: Double, _ delay: Double, _ asked: Double) {
        guard on else { return }
        start()
        // 遅れてしまった音は、まとめて鳴らさずに捨てる
        guard engine.isRunning, ProcessInfo.processInfo.systemUptime - asked < 0.25, let buffer = buffer(from, to ?? from, duration, volume, delay) else { return }
        turn = (turn + 1) % players.count
        let player = players[turn]
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !player.isPlaying { player.play() }
    }

    private func buffer(_ from: Double, _ to: Double, _ duration: Double, _ volume: Double, _ delay: Double) -> AVAudioPCMBuffer? {
        let key = "\(from) \(to) \(duration) \(delay)"
        if let made = cache[key] { return made }
        let rate = format.sampleRate, silent = Int(delay * rate), count = silent + Int(duration * rate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)), let out = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(count)
        var phase = 0.0
        for i in 0..<count {
            if i < silent {
                out[i] = 0
                continue
            }
            let t = Double(i - silent) / rate / duration
            phase += 2 * .pi * from * pow(to / from, t) / rate
            // 立ち上がりと終わりを丸めて、プツッという音を防ぐ
            out[i] = Float(sin(phase) * volume * pow(0.008, t) * min(1, t * duration / 0.004) * min(1, (1 - t) * duration / 0.01))
        }
        cache[key] = buffer
        return buffer
    }
}

/// 振動。強さは設定で変えられる。
@MainActor
final class Haptics {
    var level = 2
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notice = UINotificationFeedbackGenerator()

    private func hit(_ generator: UIImpactFeedbackGenerator, _ strength: CGFloat) {
        guard level > 0 else { return }
        generator.impactOccurred(intensity: level == 1 ? strength * 0.5 : strength)
        generator.prepare()
    }
    func begin() {
        guard level > 0 else { return }
        hit(light, 0.8)
        [soft, rigid, heavy].forEach { $0.prepare() }
    }
    func pass() { hit(soft, 0.6) }
    func dot() { hit(light, 1) }
    func near() { hit(rigid, 0.9) }
    func miss() { hit(heavy, 1) }
    func clear() {
        guard level > 0 else { return }
        if level == 1 { hit(light, 1) } else { notice.notificationOccurred(.success) }
    }
}
