import SwiftUI

@main
struct NoliftApp: App {
    @State private var game = NoliftApp.start()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(game)
                .preferredColorScheme(.dark)
                .tint(.white)
                .onChange(of: phase) { _, now in if now == .active { game.sound.prepare() } else { game.touchUp() } }
        }
    }

    /// 自動テストでは本物の記録に触らず、毎回まっさらな保存場所を使う。
    @MainActor
    private static func start() -> Game {
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("-uitest"), let clean = UserDefaults(suiteName: "nolift.uitest") else {
            let game = Game(store: ProgressStore(.standard))
            game.ranking.start()
            return game
        }
        clean.removePersistentDomain(forName: "nolift.uitest")
        let game = Game(store: ProgressStore(clean))
        game.autopilot = arguments.contains("-autopilot")
        if arguments.contains("-last") { game.fillForTest() }
        return game
    }
}
