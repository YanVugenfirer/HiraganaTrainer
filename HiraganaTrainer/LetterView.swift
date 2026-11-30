import SwiftUI

/// Teaches one kana: shape, stroke order, sound, and example words.
struct LetterView: View {
    let kana: String
    @EnvironmentObject var store: ProgressStore
    @State private var shown = 99
    @State private var demo: Task<Void, Never>? = nil

    private var info: Kana? { KanaData.byChar[kana] }
    private var strokes: [[CGPoint]] { StrokeStore.strokes(for: kana) }
    private var lesson: Lesson? { KanaData.lesson(for: kana) }

    private var nextKana: Kana? {
        guard let lesson, let index = lesson.kana.firstIndex(where: { $0.char == kana }) else { return nil }
        return index + 1 < lesson.kana.count ? lesson.kana[index + 1] : nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                topSection
                strokeSteps
                wordList
                actions
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle(lessonTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .onDisappear { demo?.cancel() }
    }

    private var lessonTitle: String {
        guard let lesson else { return kana }
        return "Lesson \(lesson.id + 1) · \(lesson.name)"
    }

    private var topSection: some View {
        HStack(alignment: .top, spacing: 20) {
            ZStack {
                PaperView(fineGrid: store.fineGrid)
                KanaStrokesView(strokes: strokes, shown: min(shown, strokes.count), numbers: true)
                    .padding(8)
            }
            .frame(width: 190, height: 190)
            .accessibilityLabel("\(kana) with numbered stroke order")

            VStack(alignment: .leading, spacing: 8) {
                Text(info?.romaji ?? "")
                    .font(.heading(56))
                    .foregroundStyle(Theme.ink)
                Text(hintText)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    Speaker.say(kana)
                } label: {
                    Label("Listen", systemImage: "speaker.wave.2.fill")
                }
                .buttonStyle(OutlineButton())
                Button {
                    playDemo()
                } label: {
                    Label("Watch", systemImage: "play.fill")
                }
                .buttonStyle(OutlineButton())
            }
        }
    }

    private var hintText: String {
        guard let info else { return "" }
        let count = strokes.count
        return KanaData.hint(for: info) + " " + (count == 1 ? "One stroke." : "\(count) strokes.")
    }

    private var strokeSteps: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Stroke order")
                .font(.heading(16))
                .foregroundStyle(Theme.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(Array(strokes.indices), id: \.self) { index in
                    VStack(alignment: .leading, spacing: 6) {
                        ZStack {
                            PaperView(radius: 12)
                            KanaStrokesView(strokes: strokes, shown: index + 1, highlight: index, lineWidth: 7)
                                .padding(5)
                        }
                        .aspectRatio(1, contentMode: .fit)
                        Text("\(index + 1)  \(Self.direction(of: strokes[index]))")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
        }
    }

    private var wordList: some View {
        let words = Array(KanaData.words(containing: kana).prefix(3))
        return VStack(alignment: .leading, spacing: 8) {
            Text("Words with \(kana)")
                .font(.heading(16))
                .foregroundStyle(Theme.ink)
            VStack(spacing: 0) {
                ForEach(Array(words.enumerated()), id: \.element.id) { index, word in
                    Button {
                        Speaker.say(word.kana)
                    } label: {
                        HStack(spacing: 12) {
                            Text(highlighted(word.kana))
                                .font(.kana(24))
                                .frame(minWidth: 84, alignment: .leading)
                            Text(word.romaji)
                                .font(.system(size: 15))
                                .foregroundStyle(Theme.muted)
                            Spacer()
                            Text(word.meaning)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Theme.ink)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 50)
                    }
                    .buttonStyle(.plain)
                    if index < words.count - 1 {
                        Divider()
                    }
                }
            }
            .cardStyle(radius: 14)
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            NavigationLink(value: Route.trace(kana)) {
                Text("Practice writing \(kana)")
            }
            .buttonStyle(PrimaryButton())

            if let next = nextKana {
                NavigationLink(value: Route.letter(next.char)) {
                    Text("Next letter: \(next.char)")
                }
                .buttonStyle(OutlineButton())
            } else if let lesson {
                NavigationLink(value: Route.quiz(QuizConfig(title: lesson.name, kana: lesson.kana.map { $0.char }))) {
                    Text("Drill this row")
                }
                .buttonStyle(OutlineButton())
            }
        }
    }

    /// The practised kana in red, the rest of the word in ink.
    private func highlighted(_ word: String) -> AttributedString {
        var out = AttributedString()
        for character in word {
            var piece = AttributedString(String(character))
            piece.foregroundColor = String(character) == kana ? Theme.vermilion : Theme.ink
            out.append(piece)
        }
        return out
    }

    private static func direction(of stroke: [CGPoint]) -> String {
        guard let first = stroke.first, let last = stroke.last else { return "" }
        let dx = last.x - first.x
        let dy = last.y - first.y
        if abs(dx) > abs(dy) {
            return dx > 0 ? "Left to right" : "Sweep left"
        }
        return dy > 0 ? "Top down" : "Upward"
    }

    private func playDemo() {
        demo?.cancel()
        let count = strokes.count
        shown = 0
        demo = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 250_000_000)
            for i in 0..<count {
                if Task.isCancelled { return }
                withAnimation(.linear(duration: 0.6)) {
                    shown = i + 1
                }
                try? await Task.sleep(nanoseconds: 850_000_000)
            }
        }
    }
}
