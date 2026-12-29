import SwiftUI

@main
struct NoliftApp: App {
    @State private var game = Game(store: Store(defaults: NoliftApp.defaults))

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(game)
                .preferredColorScheme(.dark)
                .tint(.white)
                .onOpenURL { game.open($0.absoluteString) }
                .task {
                    // 自動テスト用：起動時にリンクを開く
                    if let link = ProcessInfo.processInfo.environment["NOLIFT_LINK"] { game.open(link) }
                }
        }
    }

    /// 自動テストでは本物の記録に触らず、毎回まっさらな保存場所を使う。
    private static var defaults: UserDefaults {
        guard ProcessInfo.processInfo.arguments.contains("-uitest"),
              let clean = UserDefaults(suiteName: "nolift.uitest") else { return .standard }
        clean.removePersistentDomain(forName: "nolift.uitest")
        return clean
    }
}

struct RootView: View {
    @Environment(Game.self) private var game
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Group {
                switch game.screen {
                case .home: HomeView()
                case .pick(let previous): PickView(previous: previous)
                case .draw(let word, let previous): DrawView(word: word, previous: previous)
                case .send(let drawing, let previous, let saved): SendView(drawing: drawing, previous: previous, saved: saved)
                case .guess(let drawing, let code): GuessView(drawing: drawing, code: code)
                case .result(let drawing, let solved, let time): ResultView(drawing: drawing, solved: solved, time: time)
                }
            }
            .id(game.screen)
            .transition(.opacity)
        }
        // スクロールした中身が、時計や電池の表示に重ならないようにする
        .overlay(alignment: .top) {
            GeometryReader { geometry in
                Color.black.frame(height: geometry.safeAreaInsets.top).ignoresSafeArea(edges: .top)
            }
            .allowsHitTesting(false)
        }
        .foregroundStyle(.white)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: game.screen)
    }
}
