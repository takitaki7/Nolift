import SwiftUI

/// 開いたらすぐ描けるタブ。
struct DrawTab: View {
    @Environment(Game.self) private var game
    @State private var choices = Words.choices(excluding: [])
    @State private var level = 0
    @State private var settings = false
    @State private var drawing = false

    var body: some View {
        let t = game.language
        NavigationStack {
            DrawBoard(word: choices[level], previous: nil, drawing: $drawing) {
                Picker(t.tabDraw, selection: $level) {
                    Text(t.today).tag(0)
                    ForEach(0..<3, id: \.self) { Text(t.levels[$0]).tag($0 + 1) }
                }
                .pickerStyle(.segmented)
                .disabled(drawing)
                .accessibilityIdentifier("level")
            }
            .navigationTitle("Nolift")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(t.settings, systemImage: "gearshape") { settings = true }.accessibilityIdentifier("settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t.shuffle, systemImage: "shuffle") {
                        choices = Words.choices(excluding: choices)
                        if level == 0 { level = 1 }
                        Haptics.tap()
                    }
                    .disabled(drawing)
                    .accessibilityIdentifier("shuffle")
                }
            }
            .sheet(isPresented: $settings) { SettingsView() }
        }
    }
}

/// 届いた線を開く・練習するタブ。
struct GuessTab: View {
    @Environment(Game.self) private var game

    var body: some View {
        let t = game.language
        NavigationStack {
            List {
                Section {
                    HStack {
                        Label(t.received, systemImage: "link").font(.headline)
                        Spacer()
                        PasteButton(payloadType: String.self) { strings in
                            let text = strings.joined(separator: " ")
                            Task { @MainActor in game.open(text) }
                        }
                        .buttonBorderShape(.capsule)
                        .tint(Color(white: 0.3))
                    }
                    .padding(.vertical, 6)
                } footer: {
                    Text(t.receivedHelp)
                }
                Section(t.practice) {
                    ForEach(Array(Samples.all.enumerated()), id: \.offset) { index, sample in
                        Button { game.play(sample: sample) } label: {
                            HStack(spacing: 14) {
                                Paper(points: sample.points, fraction: 0.4, weight: 22, showsPen: false, corner: 12)
                                    .frame(width: 54, height: 54)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t.sampleNumber(index + 1)).font(.headline)
                                    Text(t.letters(game.text(sample.word).count)).font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("sample\(index)")
                    }
                }
            }
            .navigationTitle(t.tabGuess)
        }
    }
}

/// これまでの線。写真アプリのように並べる。
struct AlbumTab: View {
    @Environment(Game.self) private var game

    var body: some View {
        let t = game.language
        NavigationStack {
            Group {
                if game.store.records.isEmpty {
                    ContentUnavailableView {
                        Label(t.emptyTitle, systemImage: "scribble.variable")
                    } description: {
                        Text(t.emptyText)
                    } actions: {
                        Button(t.drawFirst) { game.tab = .draw }.buttonStyle(GlassButton(compact: true))
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 18) {
                            ForEach(game.store.records) { AlbumCell(record: $0) }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                }
            }
            .navigationTitle(t.tabAlbum)
        }
    }
}

private struct AlbumCell: View {
    @Environment(Game.self) private var game
    let record: Record

    var body: some View {
        let t = game.language
        if let (_, drawing) = LinkCodec.unpack(record.code) {
            Button { game.show(record) } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Paper(points: drawing.points, weight: 16, showsPen: false, corner: 16).aspectRatio(1, contentMode: .fit)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(game.text(drawing.word)).font(.subheadline.weight(.semibold))
                        Text(record.isMine ? t.me : (drawing.name.isEmpty ? t.friend : drawing.name))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                }
            }
            .buttonStyle(PressStyle())
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("record")
            .contextMenu {
                Button(t.delete, systemImage: "trash", role: .destructive) { game.store.remove(record) }
            }
        }
    }
}

struct SettingsView: View {
    @Environment(Game.self) private var game
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        let t = game.language
        NavigationStack {
            Form {
                Section {
                    TextField(t.nickname, text: $name, prompt: Text(t.nicknameExample))
                        .textContentType(.nickname)
                        .submitLabel(.done)
                        .accessibilityIdentifier("nickname")
                } header: {
                    Text(t.nickname)
                } footer: {
                    Text(t.nicknameHelp)
                }
                Section {
                    Picker(t.languageLabel, selection: Binding(get: { game.language }, set: { game.language = $0 })) {
                        Text("日本語").tag(Language.ja)
                        Text("English").tag(Language.en)
                    }
                    .accessibilityIdentifier("language")
                    Link(destination: URL(string: "https://nolift.pages.dev/privacy")!) {
                        Label(t.privacy, systemImage: "hand.raised")
                    }
                    .accessibilityIdentifier("privacy")
                }
            }
            .navigationTitle(t.settings)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(t.done) { dismiss() }.accessibilityIdentifier("done")
                }
            }
        }
        .onAppear { name = game.store.name }
        .onChange(of: name) { _, value in
            game.store.name = LinkCodec.fit(value.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
        .tint(.white)
    }
}

/// 全画面で開いた画面の、左上のとじるボタン。
struct CloseItem: ToolbarContent {
    let game: Game
    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(game.language.close, systemImage: "xmark") { game.goHome() }.accessibilityIdentifier("close")
        }
    }
}
