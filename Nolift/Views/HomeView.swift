import SwiftUI

struct HomeView: View {
    @Environment(Game.self) private var game
    @State private var sample = 0
    @State private var round = 0

    var body: some View {
        let t = game.language
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("Nolift").font(.system(size: 54, weight: .bold)).tracking(-2.4)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button(t.switchLabel) { game.language = t.other }
                        .buttonStyle(GlassButton(compact: true))
                        .accessibilityIdentifier("language")
                }
                Text(t.lead).font(.system(size: 19, weight: .semibold)).lineSpacing(3)

                Replay(points: Samples.all[sample].points, duration: 4.2, weight: 12, trigger: round) {
                    Task {
                        try? await Task.sleep(for: .seconds(1.6))
                        sample = (sample + 1) % Samples.all.count
                        round += 1
                    }
                }
                .aspectRatio(1.05, contentMode: .fit)
                .overlay(alignment: .bottomLeading) {
                    Text(t.sampleQuestion).font(.footnote.weight(.semibold)).foregroundStyle(.black).padding(18)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(t.sampleQuestion)

                VStack(spacing: 12) {
                    Button(t.start) { game.screen = .pick(previous: nil) }
                        .buttonStyle(GlassButton(prominent: true)).accessibilityIdentifier("start")
                    Button(t.trySample) { game.playSample() }
                        .buttonStyle(GlassButton()).accessibilityIdentifier("sample")
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(t.paste)
                    PasteButton(payloadType: String.self) { strings in
                        let text = strings.joined(separator: " ")
                        Task { @MainActor in game.open(text) }
                    }
                    .buttonBorderShape(.capsule)
                    .tint(Color(white: 0.22))
                    if !game.notice.isEmpty {
                        Text(game.notice).font(.callout.weight(.semibold)).accessibilityIdentifier("notice")
                    }
                }
                if !game.store.records.isEmpty { Album() }
                Link(t.privacy, destination: URL(string: "https://nolift.pages.dev/privacy")!)
                    .font(.footnote).foregroundStyle(Color(white: 0.79))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityIdentifier("privacy")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .scrollIndicators(.hidden)
    }
}

private struct Album: View {
    @Environment(Game.self) private var game

    var body: some View {
        let t = game.language
        VStack(alignment: .leading, spacing: 12) {
            Text(t.album).font(.title2.bold()).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 12)], spacing: 12) {
                ForEach(game.store.records) { record in
                    if let (_, drawing) = LinkCodec.unpack(record.code) {
                        let owner = record.isMine ? t.me : (drawing.name.isEmpty ? t.friend : drawing.name)
                        Button { game.show(record) } label: {
                            VStack(spacing: 7) {
                                Paper(points: drawing.points, weight: 16, showsPen: false, corner: 18)
                                    .aspectRatio(1, contentMode: .fit)
                                Text(owner + " " + game.text(drawing.word)).font(.caption.weight(.semibold)).lineLimit(2)
                            }
                            .padding(7)
                            .padding(.bottom, 3)
                            .glass(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }
                        .buttonStyle(PressStyle())
                        .contextMenu {
                            Button(t.delete, systemImage: "trash", role: .destructive) { game.store.remove(record) }
                        }
                    }
                }
            }
        }
    }
}

struct BackButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) { Label(title, systemImage: "chevron.left") }
            .buttonStyle(GlassButton(compact: true))
            .accessibilityIdentifier("back")
    }
}
