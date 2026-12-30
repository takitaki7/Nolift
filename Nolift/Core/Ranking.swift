import GameKit
import UIKit

/// Game Center。サインインの画面は勝手に出さず、ランキングを押した時だけ見せる。
@MainActor
final class Ranking {
    /// App Store Connectで作るランキングのID
    static let stages = "app.nolift.stages"
    static let time = "app.nolift.time"
    private var signIn: UIViewController?

    func start() {
        GKLocalPlayer.local.authenticateHandler = { [weak self] controller, _ in
            Task { @MainActor in self?.signIn = controller }
        }
    }

    func submit(_ progress: Progress) {
        guard GKLocalPlayer.local.isAuthenticated else { return }
        send(progress.cleared.count, to: Ranking.stages)
        if let seconds = progress.finished { send(Int(seconds.rounded()), to: Ranking.time) }
    }

    private func send(_ value: Int, to id: String) {
        GKLeaderboard.submitScore(value, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [id]) { _ in }
    }

    /// 開けなかったら false（サインインの案内を出す）
    func show(_ progress: Progress) -> Bool {
        if GKLocalPlayer.local.isAuthenticated {
            submit(progress)
            GKAccessPoint.shared.trigger(state: .leaderboards) {}
            return true
        }
        guard let signIn, let top = Ranking.top else { return false }
        top.present(signIn, animated: true)
        return true
    }

    private static var top: UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = (scenes.first { $0.activationState == .foregroundActive } ?? scenes.first)?.keyWindow?.rootViewController
        while let next = top?.presentedViewController, !next.isBeingDismissed { top = next }
        return top
    }
}
