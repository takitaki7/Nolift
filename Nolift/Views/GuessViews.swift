import SwiftUI

struct GuessView: View {
    @Environment(Game.self) private var game
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let drawing: Drawing
    let code: String?
    @State private var language: Language?
    @State private var tiles: [String] = []
    @State private var picked: [Int] = []
    @State private var began = Date()
    @State private var message = ""
    @State private var shake = 0
    @State private var round = 0
    @State private var givingUp = false

    private var answer: String { Words.text(drawing.word, language ?? game.language) }

    var body: some View {
        let t = game.language
        let letters = answer.count
        NavigationStack {
        VStack(spacing: 12) {
            if let previous = drawing.previousWord {
                Text(drawing.previousTime == Drawing.gaveUp
                    ? t.newsGaveUp(game.text(previous))
                    : t.newsSolved(game.text(previous), t.seconds(Double(drawing.previousTime) / 10)))
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .frame(maxWidth: .infinity)
                    .glass(RoundedRectangle(cornerRadius: 22, style: .continuous), interactive: false)
                    .accessibilityIdentifier("news")
            }
            Replay(points: drawing.points, duration: drawing.milliseconds / 1000, trigger: round)
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .layoutPriority(-1)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(t.drawingLabel)
            HStack(spacing: 6) {
                ForEach(0..<letters, id: \.self) { index in
                    let letter = index < picked.count ? tiles[picked[index]] : nil
                    Button { remove(from: index) } label: {
                        Text(letter ?? " ").font(.title2.bold())
                            .frame(maxWidth: 46, minHeight: 50)
                            .glass(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel(t.slot(index + 1, letter))
                }
            }
            .modifier(Shake(count: CGFloat(shake)))
            Text(message.isEmpty ? " " : message).font(.body.weight(.semibold)).accessibilityIdentifier("guessMessage")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                ForEach(Array(tiles.enumerated()), id: \.offset) { index, letter in
                    let used = picked.contains(index)
                    Button { choose(index) } label: {
                        Text(letter).font(.title2.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 50)
                            .glass(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(PressStyle())
                    .disabled(used)
                    .opacity(used ? 0.3 : 1)
                    .accessibilityIdentifier("tile\(index)")
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            CloseItem(game: game)
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(drawing.isSample ? t.sampleLine : t.from(drawing.name.isEmpty ? t.friend : drawing.name))
                        .font(.headline).lineLimit(1).accessibilityIdentifier("from")
                    TimelineView(.periodic(from: began, by: 0.1)) { timeline in
                        Text(t.seconds(max(timeline.date.timeIntervalSince(began), 0)))
                            .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                    }
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(t.again, systemImage: "arrow.counterclockwise") { round += 1 }.accessibilityIdentifier("again")
                Button(t.giveUp, systemImage: "flag") { givingUp = true }.accessibilityIdentifier("giveUp")
            }
        }
        .alert(t.giveUp, isPresented: $givingUp) {
            Button(t.cancel, role: .cancel) {}
            Button(t.giveUp, role: .destructive) { finish(solved: false) }
        }
        }
        .onAppear {
            guard tiles.isEmpty else { return }
            language = game.language
            tiles = Words.tiles(for: answer)
            began = Date()
        }
    }

    private func remove(from index: Int) {
        guard index < picked.count else { return }
        picked.removeSubrange(index...)
        Haptics.tap()
    }

    private func choose(_ index: Int) {
        guard picked.count < answer.count, !picked.contains(index) else { return }
        message = ""
        picked.append(index)
        Haptics.tap()
        guard picked.count == answer.count else { return }
        if picked.map({ tiles[$0] }).joined() == answer {
            finish(solved: true)
        } else {
            message = game.language.wrong
            Haptics.failure()
            withAnimation(reduceMotion ? nil : .linear(duration: 0.35)) { shake += 1 }
            let wrong = picked
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                if picked == wrong { picked = [] }
            }
        }
    }

    private func finish(solved: Bool) {
        if solved { Haptics.success() }
        game.finishGuess(drawing, code: code, solved: solved, seconds: Date().timeIntervalSince(began))
    }
}

private struct Shake: GeometryEffect {
    var count: CGFloat
    var animatableData: CGFloat {
        get { count }
        set { count = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 9 * sin(count * .pi * 4), y: 0))
    }
}

struct ResultView: View {
    @Environment(Game.self) private var game
    let drawing: Drawing
    let solved: Bool
    let time: Int

    var body: some View {
        let t = game.language
        NavigationStack {
            VStack(spacing: 14) {
                Spacer(minLength: 0)
                Text(solved ? t.correct(t.seconds(Double(time) / 10)) : t.answerWas)
                    .font(.headline).foregroundStyle(solved ? .primary : .secondary).accessibilityIdentifier("resultHead")
                Text(game.text(drawing.word)).font(.system(size: 48, weight: .bold)).minimumScaleFactor(0.5).lineLimit(1)
                    .accessibilityIdentifier("resultWord")
                Replay(points: drawing.points, duration: 0.9, inverted: solved)
                    .aspectRatio(1, contentMode: .fit)
                    .layoutPriority(-1)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(t.drawingLabel)
                Text(drawing.isSample ? t.yourTurn : t.continueNote)
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Spacer(minLength: 0)
                Button { game.reply(to: drawing, time: time) } label: {
                    Label(drawing.isSample ? t.drawOwn : t.reply(to: drawing.name.isEmpty ? t.friend : drawing.name),
                          systemImage: "scribble.variable")
                }
                .buttonStyle(GlassButton(prominent: true)).accessibilityIdentifier("reply")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseItem(game: game) }
        }
    }
}
