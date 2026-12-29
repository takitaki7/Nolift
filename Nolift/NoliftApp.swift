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
    /// とじる動きの間も中身が消えないように、最後に見せた画面を覚えておく
    @State private var shown: Screen = .home

    var body: some View {
        @Bindable var game = game
        let t = game.language
        TabView(selection: $game.tab) {
            DrawTab().tabItem { Label(t.tabDraw, systemImage: "scribble.variable") }.tag(Game.Tab.draw)
            GuessTab().tabItem { Label(t.tabGuess, systemImage: "questionmark.bubble") }.tag(Game.Tab.guess)
            AlbumTab().tabItem { Label(t.tabAlbum, systemImage: "square.grid.2x2") }.tag(Game.Tab.album)
        }
        .overlay {
            if !game.store.welcomed { WelcomeView().transition(.opacity) }
        }
        .animation(.easeOut(duration: 0.25), value: game.store.welcomed)
        .fullScreenCover(isPresented: Binding(get: { game.screen != .home }, set: { if !$0 { game.goHome() } })) {
            Group {
                switch shown {
                case .home: Color.black
                case .draw(let word, let previous): ReplyView(word: word, previous: previous)
                case .send(let drawing, let previous, let saved): SendView(drawing: drawing, previous: previous, saved: saved)
                case .guess(let drawing, let code): GuessView(drawing: drawing, code: code)
                case .result(let drawing, let solved, let time): ResultView(drawing: drawing, solved: solved, time: time)
                }
            }
            .id(shown)
            .environment(game)
            .preferredColorScheme(.dark)
            .tint(.white)
        }
        .onChange(of: game.screen, initial: true) { _, screen in if screen != .home { shown = screen } }
        .alert(game.notice, isPresented: Binding(get: { !game.notice.isEmpty }, set: { if !$0 { game.notice = "" } })) {
            Button(t.ok, role: .cancel) {}
        }
    }
}

/// はじめて開いたときだけの説明。
private struct WelcomeView: View {
    @Environment(Game.self) private var game

    var body: some View {
        let t = game.language
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: "scribble.variable").font(.system(size: 60, weight: .semibold)).padding(.bottom, 18)
            Text(t.welcomeTitle).font(.largeTitle.bold()).multilineTextAlignment(.center).padding(.bottom, 40)
            VStack(alignment: .leading, spacing: 26) {
                ForEach(t.welcomeRows, id: \.title) { row in
                    HStack(spacing: 18) {
                        Image(systemName: row.icon).font(.title).frame(width: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.title).font(.headline)
                            Text(row.text).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Spacer()
            Spacer()
            Button(t.begin) { game.store.welcomed = true }
                .buttonStyle(GlassButton(prominent: true)).accessibilityIdentifier("begin")
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
    }
}
