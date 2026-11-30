import SwiftUI

/// Writing drill: trace the kana stroke by stroke, five times. The guide disappears for the last two.
struct TraceView: View {
    let kana: String
    @EnvironmentObject var store: ProgressStore
    @Environment(\.dismiss) private var dismiss

    @State private var repetition = 0
    @State private var accepted: [[CGPoint]] = []
    @State private var drawing: [CGPoint] = []
    @State private var strokeScores: [Int] = []
    @State private var lastScore: Int? = nil
    @State private var hint = false
    @State private var missed = false
    @State private var allDone = false

    private let repetitions = 5
    private var strokes: [[CGPoint]] { StrokeStore.strokes(for: kana) }
    private var repetitionDone: Bool { !strokes.isEmpty && accepted.count >= strokes.count }
    private var guideVisible: Bool { repetition < 3 || hint }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            progressHeader
            instructions
            canvas
            tools
            scoreRow
            Spacer(minLength: 0)
            bottomButton
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle("Write \(kana)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(allDone ? "All \(repetitions) repetitions done" : "Repetition \(repetition + 1) of \(repetitions)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.muted)
            HStack(spacing: 5) {
                ForEach(0..<repetitions, id: \.self) { index in
                    Capsule()
                        .fill(pipColor(index))
                        .frame(height: 6)
                }
            }
        }
    }

    private func pipColor(_ index: Int) -> Color {
        if allDone || index < repetition { return Theme.indigo }
        if index == repetition { return Theme.indigoSoft }
        return Color(hex: 0xC9CDC5)
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.heading(26))
                .foregroundStyle(Theme.ink)
            Text(subtitle)
                .font(.system(size: 15))
                .foregroundStyle(missed ? Theme.orangeText : Theme.muted)
        }
    }

    private var title: String {
        if allDone { return "Well written" }
        if repetitionDone { return "Repetition complete" }
        return "Trace stroke \(accepted.count + 1) of \(strokes.count)"
    }

    private var subtitle: String {
        if allDone { return "\(kana) is now in your known kana." }
        if repetitionDone { return "Check your score, then go again." }
        if missed { return "Not quite. Start at the dot and follow the direction." }
        if guideVisible { return "Start at the red dot and follow the grey guide." }
        return "No guide this time. Write it from memory."
    }

    private var canvas: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let unit = side / 100
            ZStack {
                PaperView(fineGrid: store.fineGrid, radius: 20)
                if guideVisible {
                    ForEach(Array(strokes.enumerated()), id: \.offset) { index, points in
                        if index >= accepted.count {
                            StrokeShape(points: points)
                                .stroke(Theme.guide, style: StrokeStyle(lineWidth: 7 * unit, lineCap: .round, lineJoin: .round))
                        }
                    }
                    if !repetitionDone && accepted.count < strokes.count {
                        StrokeNumber(index: accepted.count, points: strokes[accepted.count], unit: unit)
                    }
                }
                ForEach(Array(accepted.enumerated()), id: \.offset) { _, points in
                    StrokeShape(points: points)
                        .stroke(Theme.ink, style: StrokeStyle(lineWidth: 6 * unit, lineCap: .round, lineJoin: .round))
                }
                StrokeShape(points: drawing)
                    .stroke(Theme.ink, style: StrokeStyle(lineWidth: 6 * unit, lineCap: .round, lineJoin: .round))
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard !repetitionDone, !allDone else { return }
                        drawing.append(CGPoint(x: value.location.x / unit, y: value.location.y / unit))
                    }
                    .onEnded { _ in
                        finishStroke()
                    }
            )
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityLabel("Tracing area for \(kana)")
    }

    private var tools: some View {
        HStack(spacing: 10) {
            ToolButton(title: "Undo", icon: "arrow.uturn.backward") {
                if !accepted.isEmpty && !allDone {
                    accepted.removeLast()
                    if !strokeScores.isEmpty { strokeScores.removeLast() }
                    lastScore = nil
                }
            }
            ToolButton(title: "Hint", icon: "eye") {
                hint.toggle()
            }
            ToolButton(title: "Clear", icon: "trash") {
                if !allDone { resetRepetition() }
            }
        }
    }

    private var scoreRow: some View {
        HStack(spacing: 10) {
            ScoreTile(title: "Last try score", value: lastScore.map { String($0) } ?? "–", tinted: false)
            ScoreTile(title: "Your best for \(kana)", value: store.handBest(kana).map { String($0) } ?? "–", tinted: true)
        }
    }

    @ViewBuilder
    private var bottomButton: some View {
        if allDone {
            Button("Done") { dismiss() }
                .buttonStyle(PrimaryButton())
        } else if repetitionDone {
            Button(repetition + 1 < repetitions ? "Next repetition" : "Finish") { nextRepetition() }
                .buttonStyle(PrimaryButton())
        } else {
            Text(repetition >= 3 ? "Tap Hint if you get stuck." : "The guide disappears on repetitions 4 and 5.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.indigoDark)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Theme.indigoTint, in: RoundedRectangle(cornerRadius: 14))
        }
    }

    private func finishStroke() {
        let user = drawing
        drawing = []
        guard !repetitionDone, !allDone, accepted.count < strokes.count else { return }
        let result = StrokeMatcher.evaluate(user: user, reference: strokes[accepted.count])
        if result.ok {
            missed = false
            accepted.append(user)
            strokeScores.append(result.score)
            if accepted.count == strokes.count {
                let score = strokeScores.reduce(0, +) / max(1, strokeScores.count)
                lastScore = score
                store.recordHand(kana: kana, score: score)
            }
        } else {
            missed = true
        }
    }

    private func resetRepetition() {
        accepted = []
        drawing = []
        strokeScores = []
        missed = false
    }

    private func nextRepetition() {
        if repetition + 1 < repetitions {
            repetition += 1
            hint = false
            resetRepetition()
        } else {
            allDone = true
            store.markSeen(kana)
            store.markPractice()
        }
    }
}

private struct ToolButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 48)
                .cardStyle(radius: 14)
        }
        .buttonStyle(.plain)
    }
}

private struct ScoreTile: View {
    let title: String
    let value: String
    let tinted: Bool

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            Text(value)
                .font(.heading(22))
        }
        .foregroundStyle(tinted ? Theme.orangeText : Theme.ink)
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 46)
        .background(tinted ? Theme.orangeTint : Color.white, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(tinted ? Color.clear : Theme.line, lineWidth: 1))
    }
}
