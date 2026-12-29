import SwiftUI

struct PickView: View {
    @Environment(Game.self) private var game
    let previous: Drawing?
    @State private var choices: [Int] = []

    var body: some View {
        let t = game.language
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                BackButton(title: t.back) { game.goHome() }
                Text(t.which).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                Text(previous == nil ? t.noteNew : t.noteContinue)
                ForEach(Array(choices.enumerated()), id: \.element) { index, word in
                    Button { game.screen = .draw(word: word, previous: previous) } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(index == 0 ? t.daily : t.levels[Words.all[word].level])
                                .font(.subheadline).foregroundStyle(.white.opacity(0.82))
                            Text(game.text(word)).font(.title.bold())
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 14)
                        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .glass(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityIdentifier("word\(index)")
                }
                Button(t.shuffle) { choices = Words.choices(excluding: choices) }.buttonStyle(GlassButton())
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .scrollIndicators(.hidden)
        .onAppear { if choices.isEmpty { choices = Words.choices(excluding: []) } }
    }
}

struct DrawView: View {
    static let limit = 12.0

    @Environment(Game.self) private var game
    @Environment(\.scenePhase) private var scenePhase
    let word: Int
    let previous: Drawing?
    @State private var stroke: [Point] = []
    @State private var began: Date?
    @State private var left = DrawView.limit
    @State private var message = ""

    private var startPoint: Point? { previous?.points.last }

    var body: some View {
        let t = game.language
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                BackButton(title: t.back) { game.screen = .pick(previous: previous) }
                Spacer()
                Text(t.seconds(left)).font(.title3.weight(.semibold)).monospacedDigit()
            }
            Text(t.drawTitle(game.text(word))).font(.title.bold()).minimumScaleFactor(0.6).lineLimit(2)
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
            .accessibilityLabel(t.paper)
            Capsule().fill(.white.opacity(0.16)).frame(height: 12)
                .overlay {
                    Capsule().fill(.white).scaleEffect(x: max(left / DrawView.limit, 0), anchor: .leading)
                }
                .clipShape(Capsule())
                .accessibilityHidden(true)
            Text(message.isEmpty ? (previous == nil ? t.touchToStart : t.startAtCircle) : message)
                .font(.body.weight(.semibold)).frame(maxWidth: .infinity).opacity(began == nil ? 1 : 0)
                .accessibilityIdentifier("drawMessage")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .defersSystemGestures(on: .all)
        .task(id: began) {
            guard let began else { return }
            while !Task.isCancelled {
                left = max(0, DrawView.limit - Date().timeIntervalSince(began))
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
        Haptics.start()
    }

    private func move(_ points: [Point]) {
        guard began != nil else { return }
        for p in points where p.distance(to: stroke[stroke.count - 1]) > 1.5 { stroke.append(p) }
    }

    private func finish() {
        guard let start = began else { return }
        let seconds = min(max(Date().timeIntervalSince(start), 0.8), DrawView.limit)
        let points = stroke
        began = nil
        Haptics.lift()
        guard Line.length(points) >= 120 else {
            stroke = []
            left = DrawView.limit
            message = game.language.tooShort
            return
        }
        game.finishDrawing(points, word: word, milliseconds: seconds * 1000, previous: previous)
    }
}

struct SendView: View {
    @Environment(Game.self) private var game
    let drawing: Drawing
    let previous: Drawing?
    let saved: Bool
    @State private var name = ""
    @State private var warnedName: String?
    @State private var message = ""
    @State private var shared: Shared?
    @State private var film: URL?
    @State private var filmFailed = false
    @FocusState private var typing: Bool

    private struct Shared: Identifiable {
        let id = UUID()
        let items: [Any]
    }

    var body: some View {
        let t = game.language
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                BackButton(title: t.home) { game.goHome() }
                Text(t.quoted(game.text(drawing.word))).font(.title.bold()).accessibilityIdentifier("sendTitle")
                Replay(points: drawing.points, duration: drawing.milliseconds / 1000)
                    .aspectRatio(1, contentMode: .fit)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(t.drawingLabel)
                if !filmFailed {
                    VStack(alignment: .leading, spacing: 8) {
                        Button(film == nil ? t.makingFilm : t.sendFilm, action: sendFilm)
                            .buttonStyle(GlassButton(prominent: true))
                            .disabled(film == nil)
                            .opacity(film == nil ? 0.5 : 1)
                            .accessibilityIdentifier("sendFilm")
                        Text(t.filmHelp).font(.subheadline).foregroundStyle(.white.opacity(0.78))
                    }
                    .padding(.bottom, 8)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(t.nickname)
                    TextField(t.nickname, text: $name, prompt: Text(t.nicknameExample).foregroundStyle(.white.opacity(0.6)))
                        .textContentType(.nickname)
                        .submitLabel(.done)
                        .focused($typing)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 52)
                        .glass(Capsule(), interactive: false)
                        .accessibilityIdentifier("nickname")
                    Text(t.nicknameHelp).font(.subheadline).foregroundStyle(.white.opacity(0.78))
                }
                Button(t.send, action: send).buttonStyle(GlassButton(prominent: filmFailed)).accessibilityIdentifier("send")
                if !message.isEmpty {
                    Text(message).font(.callout.weight(.semibold)).frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center).accessibilityIdentifier("sendMessage")
                }
                if !saved {
                    Button(t.redo) { game.screen = .draw(word: drawing.word, previous: previous) }.buttonStyle(GlassButton())
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .onAppear { name = drawing.name }
        .task { await makeFilm() }
        .onDisappear { Film.remove(film) }
        .sheet(item: $shared) { item in
            ShareSheet(items: item.items).presentationDetents([.medium, .large])
        }
    }

    private func send() {
        typing = false
        let nickname = LinkCodec.fit(name.trimmingCharacters(in: .whitespacesAndNewlines))
        if warnedName != nickname, game.nameLeaksAnswer(nickname, word: drawing.word) {
            warnedName = nickname
            message = game.language.leak
            Haptics.failure()
            return
        }
        message = ""
        let url = game.link(for: drawing, name: nickname)
        shared = Shared(items: [game.language.shareText(game.text(drawing.word).count), url])
    }

    private func makeFilm() async {
        guard film == nil else { return }
        let drawing = drawing, letters = game.text(drawing.word).count, language = game.language
        let work = Task.detached(priority: .userInitiated) {
            try await Film.make(points: drawing.points, milliseconds: drawing.milliseconds, letters: letters, language: language)
        }
        do {
            let url = try await withTaskCancellationHandler { try await work.value } onCancel: { work.cancel() }
            if Task.isCancelled { Film.remove(url) } else { film = url }
        } catch {
            if !Task.isCancelled { filmFailed = true }
        }
    }

    private func sendFilm() {
        guard let film else { return }
        typing = false
        message = ""
        game.remember(drawing)
        shared = Shared(items: [film])
    }
}
