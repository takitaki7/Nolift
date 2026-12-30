import SwiftUI

/// 描いた1本の線。x は0〜390、y は0〜1000（下から上）
struct LineShape: Shape {
    let line: [[Int]]
    var amount = 1.0
    var animatableData: Double {
        get { amount }
        set { amount = newValue }
    }
    func path(in rect: CGRect) -> Path {
        let z = min(rect.width / 390, rect.height / 560)
        let x = rect.midX - 195 * z, y = rect.midY + 280 * z
        var path = Path()
        for (i, p) in line.enumerated() where p.count == 2 {
            let point = CGPoint(x: x + Double(p[0]) * z, y: y - Double(p[1]) * 0.56 * z)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return amount < 1 ? path.trimmedPath(from: 0, to: amount) : path
    }
}

struct RootView: View {
    @Environment(Game.self) private var game
    @State private var sheet: Sheet?
    private enum Sheet: String, Identifiable { case stages, settings; var id: String { rawValue } }

    var body: some View {
        @Bindable var game = game
        let t = game.t, bright = game.mode == .clear
        ZStack {
            GameSurface(game: game).ignoresSafeArea()
            Group {
                switch game.mode {
                case .title: TitleView()
                case .over: OverView()
                case .clear: ClearView()
                case .playing, .ending: EmptyView()
                }
            }
            .allowsHitTesting(false)
            if game.mode != .playing && game.mode != .ending {
                HStack {
                    round("square.grid.2x2.fill", t("list"), bright) { sheet = .stages }.accessibilityIdentifier("stages")
                    Spacer()
                    round("slider.horizontal.3", t("set"), bright) { sheet = .settings }.accessibilityIdentifier("settings")
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: .all)
        .sheet(item: $sheet, onDismiss: { if game.mode != .clear { game.goTitle() } }) { which in
            Group { if which == .stages { StagesView() } else { SettingsView() } }
                .environment(game).preferredColorScheme(.dark).tint(.white)
        }
        .fullScreenCover(isPresented: $game.showsFinale, onDismiss: { game.goTitle() }) { FinaleView().environment(game) }
    }

    private func round(_ symbol: String, _ label: String, _ bright: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 18, weight: .semibold))
                .foregroundStyle(bright ? Color.black : .white)
                .frame(width: 48, height: 48)
                .contentShape(Circle())
                .background(Circle().fill(bright ? Color.black.opacity(0.1) : .clear))
                .modifier(GlassIf(on: !bright))
        }
        .accessibilityLabel(label)
    }
}

private struct GlassIf: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View { if on { content.glass(Circle()) } else { content } }
}

private struct Pulse: ViewModifier {
    @Environment(Game.self) private var game
    @State private var dim = false
    func body(content: Content) -> some View {
        content.opacity(dim ? 0.45 : 1).onAppear {
            guard !game.isCalm else { return }
            withAnimation(.easeInOut(duration: 0.75).repeatForever(autoreverses: true)) { dim = true }
        }
    }
}

private struct Bar: View {
    let value: Double
    var body: some View {
        Capsule().fill(.white.opacity(0.28)).frame(width: 200, height: 6)
            .overlay(alignment: .leading) { Capsule().fill(.white).frame(width: 200 * value) }
            .accessibilityHidden(true)
    }
}

private struct TitleView: View {
    @Environment(Game.self) private var game
    var body: some View {
        let t = game.t, p = game.progress
        VStack(spacing: 10) {
            Text("Nolift").font(.system(size: 76, weight: .bold)).tracking(-3.5).padding(.top, 96)
            Text(t("rule")).font(.title2.bold()).accessibilityIdentifier("rule")
            Text(t("sub")).font(.subheadline).foregroundStyle(.white.opacity(0.78))
            Text(t("stage", ["n": p.stage])).font(.system(size: 30, weight: .bold)).padding(.top, 44).accessibilityIdentifier("stage")
            Bar(value: Double(p.cleared.count) / Double(Run.last))
            Text(p.cleared.isEmpty ? t("total") : t("of", ["n": p.cleared.count])).font(.subheadline).foregroundStyle(.white.opacity(0.78))
            Spacer()
            VStack(spacing: 12) {
                Circle().stroke(.white, lineWidth: 4).frame(width: 64, height: 64)
                Text(t("hold")).font(.headline)
            }
            .modifier(Pulse())
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.62).ignoresSafeArea())
    }
}

private struct OverView: View {
    @Environment(Game.self) private var game
    var body: some View {
        let t = game.t, r = game.result
        VStack(spacing: 12) {
            Text(t(r.lifted ? "lift" : "hit")).font(.headline).foregroundStyle(.white.opacity(0.8)).padding(.top, 130).accessibilityIdentifier("why")
            Text(t("left", ["n": r.left])).font(.system(size: 68, weight: .bold)).tracking(-2).minimumScaleFactor(0.5).lineLimit(1)
            Bar(value: 1 - Double(r.left) / 100)
            Text(t("miss", ["n": r.stage, "m": r.misses])).font(.subheadline).foregroundStyle(.white.opacity(0.78))
            if r.slowed { Text(t("helping")).font(.subheadline.bold()).padding(.top, 6).accessibilityIdentifier("helping") }
            Spacer()
            Text(t("retry")).font(.headline).modifier(Pulse())
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        .padding(.bottom, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.74).ignoresSafeArea())
    }
}

private struct ClearView: View {
    @Environment(Game.self) private var game
    @State private var drawn = 0.0
    var body: some View {
        let t = game.t, r = game.result
        VStack(spacing: 8) {
            Text(t("stage", ["n": r.stage])).font(.headline).padding(.top, 66)
            Text(t("clear")).font(.system(size: 44, weight: .bold)).tracking(-1.5).accessibilityIdentifier("clear")
            LineShape(line: r.line, amount: drawn)
                .stroke(.black, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                .padding(.vertical, 12)
                .accessibilityHidden(true)
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    Circle().fill(i < r.dots ? .black : .clear).overlay(Circle().stroke(.black, lineWidth: 3)).frame(width: 18, height: 18)
                }
                Text(t("dots", ["n": r.dots])).font(.subheadline.bold())
            }
            .accessibilityElement(children: .combine)
            .padding(.bottom, 20)
            Text(t("next", ["n": game.progress.stage])).font(.headline).modifier(Pulse())
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.black)
        .padding(.horizontal, 24)
        .padding(.bottom, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.ignoresSafeArea())
        .onAppear { withAnimation(game.isCalm ? nil : .easeOut(duration: 0.7)) { drawn = 1 } }
    }
}

struct StagesView: View {
    @Environment(Game.self) private var game
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let t = game.t, p = game.progress
        NavigationStack {
            ScrollViewReader { reader in
                ScrollView {
                    Text(t("sum", ["a": p.cleared.count, "b": p.dots, "m": p.misses, "t": t.duration(p.seconds)]))
                        .font(.subheadline).foregroundStyle(.secondary).padding(.bottom, 6)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 5), spacing: 9) {
                        ForEach(1...Run.last, id: \.self) { cell($0, p, t).id($0) }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
                .onAppear { reader.scrollTo(p.stage, anchor: .center) }
            }
            .navigationTitle(t("list"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(t("x"), systemImage: "xmark") { dismiss() }.accessibilityIdentifier("close") } }
        }
    }

    private func cell(_ n: Int, _ p: Progress, _ t: Texts) -> some View {
        let done = p.cleared[n], open = done != nil || n == p.frontier
        return Button {
            game.choose(n)
            dismiss()
        } label: {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(done != nil ? Color.white : Color(white: 0.12))
                .aspectRatio(0.75, contentMode: .fit)
                .overlay {
                    if let done {
                        LineShape(line: done.line).stroke(.black, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)).padding(9)
                    }
                }
                .overlay(alignment: done != nil ? .topLeading : .center) {
                    Text("\(n)").font(done != nil ? .caption2.bold() : .title3.bold())
                        .foregroundStyle(done != nil ? Color.black : .white.opacity(open ? 1 : 0.4))
                        .padding(done != nil ? 7 : 0)
                }
                .overlay { if n == p.stage { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(done != nil ? .gray : .white, lineWidth: 3) } }
        }
        .buttonStyle(.plain)
        .disabled(!open)
        .accessibilityLabel(t("stage", ["n": n]) + (done != nil ? " " + t("clear") : ""))
        .accessibilityIdentifier("stage\(n)")
    }
}

struct SettingsView: View {
    @Environment(Game.self) private var game
    @Environment(\.dismiss) private var dismiss
    @State private var asking = false
    @State private var needsSignIn = false

    var body: some View {
        @Bindable var game = game
        let t = game.t
        NavigationStack {
            Form {
                Section {
                    Picker(t("lang"), selection: $game.settings.language) {
                        Text(t("auto")).tag("auto")
                        ForEach(Texts.codes, id: \.self) { Text(Texts.name($0)).tag($0) }
                    }
                    .accessibilityIdentifier("language")
                    Toggle(t("snd"), isOn: $game.settings.sound).tint(.green).accessibilityIdentifier("sound")
                    choice(t("vib"), nil, $game.settings.haptics, [(t("v0"), 0), (t("v1"), 1), (t("v2"), 2)])
                        .onChange(of: game.settings.haptics) { game.haptics.dot() }
                }
                Section {
                    choice(t("off"), t("offS"), $game.settings.distance, [(t("o1"), 45), (t("o2"), 78), (t("o3"), 115)])
                    choice(t("sens"), t("sensS"), $game.settings.sensitivity, [("1×", 1), ("1.25×", 1.25), ("1.5×", 1.5)])
                    Toggle(isOn: $game.settings.assist) { label(t("help"), t("helpS")) }.tint(.green).accessibilityIdentifier("assist")
                    Toggle(isOn: Binding(get: { game.isCalm }, set: { game.settings.calm = $0 })) { label(t("calm"), t("calmS")) }
                        .tint(.green).accessibilityIdentifier("calm")
                }
                Section {
                    Button(t("rank"), systemImage: "trophy") { if !game.ranking.show(game.progress) { needsSignIn = true } }
                        .accessibilityIdentifier("ranking")
                    Link(destination: URL(string: "https://nolift.pages.dev/privacy")!) { Label(t("priv"), systemImage: "hand.raised") }
                        .accessibilityIdentifier("privacy")
                    LabeledContent(t("ver"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                Section {
                    Button(t("reset"), role: .destructive) { asking = true }.accessibilityIdentifier("reset")
                } footer: {
                    Text(t("resetS"))
                }
            }
            .navigationTitle(t("set"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(t("x"), systemImage: "xmark") { dismiss() }.accessibilityIdentifier("close") } }
            .alert(t("reset"), isPresented: $asking) {
                Button(t("no"), role: .cancel) {}
                Button(t("del"), role: .destructive) {
                    game.reset()
                    dismiss()
                }
            } message: {
                Text(t("resetS"))
            }
            .alert(t("gcS"), isPresented: $needsSignIn) { Button("OK", role: .cancel) {} }
        }
    }

    private func label(_ title: String, _ note: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            if let note { Text(note).font(.footnote).foregroundStyle(.secondary) }
        }
    }

    private func choice<V: Hashable>(_ title: String, _ note: String?, _ value: Binding<V>, _ items: [(String, V)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            label(title, note)
            Picker(title, selection: value) { ForEach(items, id: \.1) { Text($0.0).tag($0.1) } }.pickerStyle(.segmented).labelsHidden()
        }
        .padding(.vertical, 4)
    }
}

/// 50ステージ分の線が、1枚の作品になる。
struct FinaleView: View {
    @Environment(Game.self) private var game
    var body: some View {
        let t = game.t, p = game.progress
        VStack(spacing: 10) {
            Text(t("end")).font(.system(size: 44, weight: .bold)).tracking(-1.5).minimumScaleFactor(0.6).lineLimit(1).accessibilityIdentifier("finale")
            Text(t("endS", ["m": p.misses, "t": t.duration(p.finished ?? p.seconds), "b": p.dots])).font(.subheadline.bold())
            VStack(spacing: 4) {
                ForEach(0..<8, id: \.self) { row in
                    HStack(spacing: 4) {
                        ForEach(row < 7 ? Array(row * 7 + 1...row * 7 + 7) : [50], id: \.self) { n in
                            LineShape(line: p.cleared[n]?.line ?? []).stroke(.black, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                        }
                    }
                }
            }
            .padding(.vertical, 8)
            .accessibilityHidden(true)
            Button { game.showsFinale = false } label: {
                Text(t("toList")).font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 56).background(Capsule().fill(.black))
            }
            .accessibilityIdentifier("finaleClose")
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.black)
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.ignoresSafeArea())
    }
}
