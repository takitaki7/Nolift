import SwiftUI

/// お題と紙。描くタブと、返事を描く画面で使う。
struct DrawBoard<Top: View>: View {
    static var limit: Double { 12 }

    @Environment(Game.self) private var game
    @Environment(\.scenePhase) private var scenePhase
    let word: Int
    let previous: Drawing?
    @Binding var drawing: Bool
    @ViewBuilder var top: Top
    @State private var stroke: [Point] = []
    @State private var began: Date?
    @State private var left = 12.0
    @State private var message = ""

    private var startPoint: Point? { previous?.points.last }

    var body: some View {
        let t = game.language
        VStack(spacing: 14) {
            top
            Spacer(minLength: 0)
            Text(game.text(word)).font(.system(size: 44, weight: .bold)).minimumScaleFactor(0.5).lineLimit(1)
                .contentTransition(.opacity)
                .animation(.easeOut(duration: 0.2), value: word)
                .accessibilityIdentifier("drawTitle")
            GeometryReader { geometry in
                Paper(points: stroke.isEmpty ? (startPoint.map { [$0] } ?? []) : stroke,
                      penRadius: stroke.isEmpty ? 20 : 11)
                    .overlay {
                        TouchPad(onBegin: { begin(at: place($0, geometry.size)) },
                                 onMove: { points in move(points.map { place($0, geometry.size) }) },
                                 onEnd: finish)
                    }
            }
            .aspectRatio(1, contentMode: .fit)
            .layoutPriority(-1)
            .accessibilityLabel(t.paper)
            ZStack {
                Text(message.isEmpty ? (previous == nil ? t.noteNew : t.noteContinue) : message)
                    .font(.subheadline.weight(message.isEmpty ? .regular : .semibold))
                    .foregroundStyle(message.isEmpty ? .secondary : .primary)
                    .multilineTextAlignment(.center)
                    .opacity(began == nil ? 1 : 0)
                    .accessibilityIdentifier("drawMessage")
                HStack(spacing: 12) {
                    ProgressView(value: max(left, 0), total: Self.limit).tint(.white)
                    Text(t.seconds(left)).font(.subheadline.weight(.semibold)).monospacedDigit()
                }
                .opacity(began == nil ? 0 : 1)
                .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .defersSystemGestures(on: .all)
        .onChange(of: word) { message = "" }
        .task(id: began) {
            guard let began else { return }
            while !Task.isCancelled {
                left = max(0, Self.limit - Date().timeIntervalSince(began))
                if left == 0 {
                    finish()
                    return
                }
                try? await Task.sleep(for: .milliseconds(33))
            }
        }
        .onChange(of: scenePhase) { _, phase in if phase != .active { finish() } }
    }

    private func place(_ p: CGPoint, _ size: CGSize) -> Point {
        let side = max(min(size.width, size.height), 1)
        return Point(x: Line.clamp(Double(p.x / side) * Double(Line.grid)),
                     y: Line.clamp(Double(p.y / side) * Double(Line.grid)))
    }

    private func begin(at point: Point) {
        guard began == nil else { return }
        if let startPoint {
            guard startPoint.distance(to: point) <= 75 else {
                message = game.language.tooFar
                Haptics.failure()
                return
            }
            stroke = [startPoint, point]
        } else {
            stroke = [point]
        }
        message = ""
        began = Date()
        drawing = true
        Haptics.start()
    }

    private func move(_ points: [Point]) {
        guard began != nil else { return }
        for p in points where p.distance(to: stroke[stroke.count - 1]) > 1.5 { stroke.append(p) }
    }

    private func finish() {
        guard let start = began else { return }
        let seconds = min(max(Date().timeIntervalSince(start), 0.8), Self.limit)
        let points = stroke
        began = nil
        drawing = false
        Haptics.lift()
        guard Line.length(points) >= 120 else {
            stroke = []
            left = Self.limit
            message = game.language.tooShort
            return
        }
        game.finishDrawing(points, word: word, milliseconds: seconds * 1000, previous: previous)
        // 次の画面が出きってから、紙を新しくしておく
        Task {
            try? await Task.sleep(for: .seconds(0.6))
            guard began == nil else { return }
            stroke = []
            left = Self.limit
        }
    }
}

/// 友だちの線のつづきを描く。
struct ReplyView: View {
    @Environment(Game.self) private var game
    let word: Int
    let previous: Drawing?
    @State private var other: Int?
    @State private var drawing = false

    var body: some View {
        let t = game.language
        let current = other ?? word
        NavigationStack {
            DrawBoard(word: current, previous: previous, drawing: $drawing) { EmptyView() }
                .navigationTitle(t.reply(to: previous?.name.isEmpty == false ? previous!.name : t.friend))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    CloseItem(game: game)
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(t.shuffle, systemImage: "shuffle") {
                            other = Words.choices(excluding: [current])[Int.random(in: 1...3)]
                            Haptics.tap()
                        }
                        .disabled(drawing)
                        .accessibilityIdentifier("shuffle")
                    }
                }
        }
    }
}

struct SendView: View {
    @Environment(Game.self) private var game
    let drawing: Drawing
    let previous: Drawing?
    let saved: Bool
    @State private var naming = false
    @State private var name = ""
    @State private var leaking = false
    @State private var round = 0
    @State private var filming: Task<Void, Never>?
    @State private var films: [URL] = []
    @State private var filmFailed = false

    var body: some View {
        let t = game.language
        NavigationStack {
            VStack(spacing: 18) {
                Spacer(minLength: 0)
                Text(game.text(drawing.word)).font(.system(size: 44, weight: .bold)).minimumScaleFactor(0.5).lineLimit(1)
                    .accessibilityIdentifier("sendTitle")
                Replay(points: drawing.points, duration: drawing.milliseconds / 1000, trigger: round)
                    .aspectRatio(1, contentMode: .fit)
                    .layoutPriority(-1)
                    .onTapGesture { round += 1 }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(t.drawingLabel)
                Button {
                    name = game.store.name
                    naming = true
                } label: {
                    HStack(spacing: 6) {
                        Text(game.store.name.isEmpty ? t.addName : t.sendAs(game.store.name)).lineLimit(1)
                        Image(systemName: "pencil")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 44)
                }
                .accessibilityIdentifier("name")
                Spacer(minLength: 0)
                HStack(spacing: 12) {
                    if !saved {
                        Button(action: redo) {
                            Image(systemName: "arrow.uturn.backward").font(.title3.weight(.semibold))
                                .frame(width: 60, height: 60)
                                .contentShape(Circle())
                                .glass(Circle())
                        }
                        .buttonStyle(PressStyle())
                        .accessibilityLabel(t.redo)
                        .accessibilityIdentifier("redo")
                    }
                    Button(action: send) { Label(t.send, systemImage: "paperplane.fill") }
                        .buttonStyle(GlassButton(prominent: true)).accessibilityIdentifier("send")
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .overlay { if filming != nil { making } }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                CloseItem(game: game)
                ToolbarItem(placement: .topBarTrailing) {
                    Menu(t.more, systemImage: "ellipsis") {
                        Button(t.sendFilm, systemImage: "film", action: sendFilm).accessibilityIdentifier("sendFilm")
                    }
                    .accessibilityIdentifier("more")
                }
            }
            .alert(t.nickname, isPresented: $naming) {
                TextField(t.nicknameExample, text: $name).textContentType(.nickname)
                Button(t.cancel, role: .cancel) {}
                Button(t.done) { game.store.name = LinkCodec.fit(name.trimmingCharacters(in: .whitespacesAndNewlines)) }
            } message: {
                Text(t.nicknameHelp)
            }
            .alert(t.leakTitle, isPresented: $leaking) {
                Button(t.cancel, role: .cancel) {}
                Button(t.sendAnyway, action: share)
            }
            .alert(t.filmFailed, isPresented: $filmFailed) { Button(t.ok, role: .cancel) {} }
        }
        .onDisappear {
            filming?.cancel()
            films.forEach { Film.remove($0) }
        }
    }

    private var making: some View {
        VStack(spacing: 14) {
            ProgressView().controlSize(.large)
            Text(game.language.makingFilm).font(.subheadline.weight(.semibold))
        }
        .padding(28)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityIdentifier("making")
    }

    private func redo() {
        if let previous { game.screen = .draw(word: drawing.word, previous: previous) } else { game.goHome() }
    }

    private func send() {
        if game.nameLeaksAnswer(game.store.name, word: drawing.word) {
            Haptics.failure()
            leaking = true
        } else {
            share()
        }
    }

    private func share() {
        let url = game.link(for: drawing, name: game.store.name)
        ShareMenu.show([game.language.shareText(game.text(drawing.word).count), url])
    }

    /// 動画は、選んだときにだけ作る。
    private func sendFilm() {
        guard filming == nil else { return }
        let drawing = drawing, letters = game.text(drawing.word).count, language = game.language
        filming = Task {
            defer { filming = nil }
            let work = Task.detached(priority: .userInitiated) {
                try await Film.make(points: drawing.points, milliseconds: drawing.milliseconds, letters: letters, language: language)
            }
            do {
                let url = try await withTaskCancellationHandler { try await work.value } onCancel: { work.cancel() }
                if Task.isCancelled { return Film.remove(url) }
                films.append(url)
                game.remember(drawing)
                ShareMenu.show([url])
            } catch {
                if !Task.isCancelled { filmFailed = true }
            }
        }
    }
}
