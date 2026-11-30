import SwiftUI

/// Recognition drill, and the timed speed round when `config.daily` is set.
struct QuizView: View {
    @EnvironmentObject var store: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var session = QuizSession()
    @State private var config: QuizConfig
    @State private var started = false

    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    init(config: QuizConfig) {
        _config = State(initialValue: config)
    }

    var body: some View {
        content
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle(config.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .tabBar)
            .onAppear {
                if !started {
                    started = true
                    session.start(config: config, store: store)
                }
            }
            .onReceive(timer) { _ in
                if config.daily && started {
                    session.tick(0.1)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        if session.failed {
            timeUp
        } else if session.finished {
            SummaryView(
                session: session,
                config: config,
                onRepeat: { kana in
                    config = QuizConfig(title: "Second pass", kana: kana)
                    session.start(config: config, store: store)
                },
                onDone: { dismiss() }
            )
        } else if let question = session.current {
            questionView(question)
        } else {
            Text("Preparing…")
                .foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func questionView(_ question: Question) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            progressBar
            Text(question.label)
                .font(.heading(24))
                .foregroundStyle(Theme.ink)
            Text(question.glyph)
                .font(.kana(glyphSize(question)))
                .foregroundStyle(Theme.ink)
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 150, maxHeight: 240)
                .cardStyle(radius: 20)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(question.options, id: \.self) { option in
                    OptionButton(
                        text: option,
                        isKana: question.kanaOptions,
                        state: optionState(option, question)
                    ) {
                        session.pick(option, config: config, store: store)
                    }
                }
            }
            if let picked = session.picked {
                feedback(question, picked: picked)
            }
            Spacer(minLength: 0)
            if session.picked != nil && !config.daily {
                Button(isLast ? "See results" : "Next") {
                    session.advance(config: config, store: store)
                }
                .buttonStyle(PrimaryButton())
            }
        }
    }

    private var isLast: Bool {
        session.index + 1 >= session.questions.count
    }

    private func glyphSize(_ question: Question) -> CGFloat {
        if question.kanaOptions { return 72 }
        return question.glyph.count > 1 ? 84 : 140
    }

    private var progressBar: some View {
        let count = max(1, session.questions.count)
        let done = session.index + (session.picked != nil ? 1 : 0)
        let fraction = min(1, Double(done) / Double(count))
        return HStack(spacing: 10) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0xC9CDC5))
                    Capsule().fill(Theme.indigo).frame(width: geo.size.width * fraction)
                }
            }
            .frame(height: 8)
            if config.daily {
                Text(String(format: "%.0f s", session.timeLeft.rounded(.up)))
                    .font(.system(size: 15, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(session.timeLeft < 10 ? Theme.vermilion : Theme.ink)
                    .frame(minWidth: 48, alignment: .trailing)
            } else {
                Text("\(min(session.index + 1, count)) / \(count)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                    .frame(minWidth: 48, alignment: .trailing)
            }
        }
    }

    private func optionState(_ option: String, _ question: Question) -> OptionButton.Appearance {
        guard let picked = session.picked else { return .idle }
        if option == question.answer { return .right }
        if option == picked { return .wrong }
        return .dimmed
    }

    private func feedback(_ question: Question, picked: String) -> some View {
        let right = picked == question.answer
        return VStack(alignment: .leading, spacing: 4) {
            Text(right ? "Correct" : "Not quite. The answer is \(question.answer). You will see it again.")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.ink)
            Text(question.note)
                .font(.system(size: 15))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .cardStyle(radius: 14)
    }

    private var timeUp: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()
            Text("Time is up")
                .font(.heading(34))
                .foregroundStyle(Theme.ink)
            Text("You answered \(session.correct) of \(config.speedCount) before the clock ran out. Missed kana come back until you get them right, so accuracy saves time.")
                .font(.system(size: 16))
                .foregroundStyle(Theme.muted)
            Spacer()
            Button("Try again") {
                session.start(config: config, store: store)
            }
            .buttonStyle(PrimaryButton(color: Theme.vermilion))
            Button("Back") { dismiss() }
                .buttonStyle(OutlineButton())
        }
    }
}

private struct OptionButton: View {
    enum Appearance { case idle, right, wrong, dimmed }

    let text: String
    let isKana: Bool
    let state: Appearance
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(text)
                    .font(isKana ? Font.kana(30) : Font.heading(22))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                if state == .right {
                    Image(systemName: "checkmark").font(.system(size: 16, weight: .bold))
                } else if state == .wrong {
                    Image(systemName: "xmark").font(.system(size: 15, weight: .bold))
                }
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(background, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(border, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .disabled(state != .idle)
    }

    private var foreground: Color {
        switch state {
        case .idle: return Theme.ink
        case .right: return .white
        case .wrong: return Theme.orangeText
        case .dimmed: return Theme.muted
        }
    }

    private var background: Color {
        switch state {
        case .right: return Theme.indigo
        case .wrong: return Theme.orangeTint
        default: return .white
        }
    }

    private var border: Color {
        switch state {
        case .right: return Theme.indigo
        case .wrong: return Theme.orange
        default: return Theme.line
        }
    }
}

/// Results after a drill or speed round.
struct SummaryView: View {
    @EnvironmentObject var store: ProgressStore
    @ObservedObject var session: QuizSession
    let config: QuizConfig
    let onRepeat: ([String]) -> Void
    let onDone: () -> Void

    private var newlyMastered: [String] {
        session.order.filter { store.level(of: $0) == 3 && (session.startLevels[$0] ?? 0) < 3 }
    }

    private var tip: (pair: String, text: String)? {
        let missed = session.missed
        for entry in KanaData.confusable {
            if missed.contains(entry.0) || missed.contains(entry.1) {
                return (entry.0 + entry.1, entry.2)
            }
        }
        return nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headline
                kanaGrid
                rewards
                if let tip {
                    tipCard(tip.pair, tip.text)
                }
                buttons
            }
        }
        .scrollIndicators(.hidden)
    }

    private var headline: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(config.daily ? "DAILY CHALLENGE COMPLETE" : "DRILL COMPLETE")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(hex: 0xD5DAF3))
            Text(config.daily ? String(format: "%.1f s", session.elapsed) : "\(session.correct) of \(session.total)")
                .font(.heading(52))
            Text(headlineDetail)
                .font(.system(size: 16))
                .foregroundStyle(Theme.indigoTint)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Theme.indigo, in: RoundedRectangle(cornerRadius: 20))
    }

    private var headlineDetail: String {
        if config.daily {
            let best = session.newBest ? "A new personal best for level \(config.level)." : "Level \(config.level) speed round."
            return "Stamp earned. " + best
        }
        let missed = session.missed.count
        if missed == 0 { return "Every kana right on the first try." }
        return missed == 1
            ? "One kana slipped. It comes back first in your next drill."
            : "\(missed) kana slipped. They come back first in your next drill."
    }

    private var kanaGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Kana in this drill")
                .font(.heading(18))
                .foregroundStyle(Theme.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                ForEach(session.order, id: \.self) { kana in
                    let slipped = session.firstTry[kana] == false
                    Text(kana)
                        .font(.kana(26))
                        .foregroundStyle(slipped ? Theme.orangeText : Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(slipped ? Theme.orangeTint : Color.white, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(slipped ? Theme.orange : Theme.line, style: StrokeStyle(lineWidth: slipped ? 2 : 1, dash: slipped ? [5, 4] : []))
                        )
                        .accessibilityLabel(slipped ? "\(kana), needs another pass" : "\(kana), right first time")
                }
            }
            HStack(spacing: 16) {
                legend("Right first time", fill: .white, border: Theme.line)
                legend("Needs another pass", fill: Theme.orangeTint, border: Theme.orange)
            }
        }
    }

    private func legend(_ text: String, fill: Color, border: Color) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4)
                .fill(fill)
                .frame(width: 14, height: 14)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(border, lineWidth: 1.5))
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
        }
    }

    @ViewBuilder
    private var rewards: some View {
        let mastered = newlyMastered
        if !mastered.isEmpty || !session.newWords.isEmpty {
            HStack(spacing: 10) {
                if !mastered.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Now mastered")
                            .font(.system(size: 13, weight: .semibold))
                        Text(mastered.joined(separator: " "))
                            .font(.kana(22))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    }
                    .foregroundStyle(Theme.indigoDark)
                    .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                    .padding(.horizontal, 14)
                    .background(Theme.indigoTint, in: RoundedRectangle(cornerRadius: 14))
                }
                if !session.newWords.isEmpty {
                    NavigationLink(value: Route.words) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Word album")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.muted)
                            Text(session.newWords.count == 1 ? "1 new word" : "\(session.newWords.count) new words")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.ink)
                        }
                        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                        .padding(.horizontal, 14)
                        .cardStyle(radius: 14)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func tipCard(_ pair: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Easy to mix up")
                .font(.heading(16))
                .foregroundStyle(Theme.ink)
            HStack(spacing: 14) {
                Text(pair)
                    .font(.kana(32))
                    .foregroundStyle(Theme.orangeText)
                Text(text)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .cardStyle()
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            if !session.missed.isEmpty {
                Button("Repeat \(session.missed.prefix(4).joined(separator: " "))") {
                    onRepeat(session.missed)
                }
                .buttonStyle(PrimaryButton())
                Button("Done", action: onDone)
                    .buttonStyle(OutlineButton())
            } else {
                Button("Done", action: onDone)
                    .buttonStyle(PrimaryButton())
            }
        }
        .padding(.top, 4)
    }
}
