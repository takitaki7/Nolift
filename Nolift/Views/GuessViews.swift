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

    private var answer: String { Words.text(drawing.word, language ?? game.language) }

    var body: some View {
        let t = game.language
        let letters = answer.count
        VStack(spacing: 12) {
            HStack {
                BackButton(title: t.home) { game.goHome() }
                Spacer()
                TimelineView(.periodic(from: began, by: 0.1)) { timeline in
                    Text(t.seconds(max(timeline.date.timeIntervalSince(began), 0)))
                        .font(.title3.weight(.semibold)).monospacedDigit()
                }
            }
            Text(drawing.isSample ? t.sampleLine : t.from(drawing.name.isEmpty ? t.friend : drawing.name))
                .font(.headline).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("from")
            if let previous = drawing.previousWord {
                Text(drawing.previousTime == Drawing.gaveUp
                    ? t.newsGaveUp(game.text(previous))
                    : t.newsSolved(game.text(previous), t.seconds(Double(drawing.previousTime) / 10)))
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
            HStack(spacing: 10) {
                Button(t.again) { round += 1 }.buttonStyle(GlassButton())
                Button(t.giveUp) { finish(solved: false) }.buttonStyle(GlassButton()).accessibilityIdentifier("giveUp")
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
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
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(solved ? t.correct(t.seconds(Double(time) / 10)) : t.answerWas)
                    .font(.title3.weight(.semibold)).accessibilityIdentifier("resultHead")
                Text(game.text(drawing.word)).font(.system(size: 46, weight: .bold)).minimumScaleFactor(0.6)
                    .accessibilityIdentifier("resultWord")
                Replay(points: drawing.points, duration: 0.9, inverted: solved)
                    .aspectRatio(1, contentMode: .fit)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(t.drawingLabel)
                Text(drawing.isSample ? t.yourTurn : t.continueNote)
                Button(drawing.isSample ? t.drawOwn : t.reply(to: drawing.name.isEmpty ? t.friend : drawing.name)) {
                    game.reply(to: drawing, time: time)
                }
                .buttonStyle(GlassButton(prominent: true)).accessibilityIdentifier("reply")
                Button(t.home) { game.goHome() }.buttonStyle(GlassButton()).accessibilityIdentifier("home")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .scrollIndicators(.hidden)
    }
}
