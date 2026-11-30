import SwiftUI

/// Kana chart tab: pick any letters or whole rows to drill. Bars under each letter show mastery.
struct ChartView: View {
    @EnvironmentObject var store: ProgressStore
    @State private var selected: Set<String> = []
    @State private var seeded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            VStack(spacing: 4) {
                ForEach(KanaData.rows) { row in
                    chartRow(row)
                }
            }
            Spacer(minLength: 0)
            NavigationLink(value: Route.quiz(QuizConfig(title: "Custom drill", kana: orderedSelection))) {
                Label("Practice \(selected.count) kana", systemImage: "arrow.right")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(PrimaryButton())
            .disabled(selected.isEmpty)
            .opacity(selected.isEmpty ? 0.45 : 1)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(Theme.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            if !seeded {
                seeded = true
                let known = store.known.map { $0.char }
                selected = Set(known.isEmpty ? KanaData.rows[0].kana.map { $0.char } : known)
            }
        }
    }

    private var orderedSelection: [String] {
        KanaData.all.map { $0.char }.filter { selected.contains($0) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Choose kana")
                    .font(.heading(26))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Button("Clear") { selected = [] }
                    .font(.system(size: 15, weight: .semibold))
                    .frame(minHeight: 44)
            }
            Text("Tap a letter, or a row label to take the whole row. Bars show mastery: new, learning, mastered.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func chartRow(_ row: KanaRow) -> some View {
        let chars = row.kana.map { $0.char }
        let allOn = chars.allSatisfy { selected.contains($0) }
        return HStack(spacing: 4) {
            Button {
                if allOn {
                    selected.subtract(chars)
                } else {
                    selected.formUnion(chars)
                }
            } label: {
                Text(row.label)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(allOn ? Theme.indigo : Theme.muted)
                    .frame(width: 40)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Toggle \(row.name)")

            ForEach(0..<5, id: \.self) { col in
                if col < row.cells.count, let kana = row.cells[col] {
                    ChartCell(
                        kana: kana,
                        level: store.level(of: kana.char),
                        isOn: selected.contains(kana.char)
                    ) {
                        if selected.contains(kana.char) {
                            selected.remove(kana.char)
                        } else {
                            selected.insert(kana.char)
                        }
                    }
                } else {
                    Color.clear
                }
            }
        }
        .frame(minHeight: 44, maxHeight: 52)
    }
}

private struct ChartCell: View {
    let kana: Kana
    let level: Int
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text(kana.char)
                    .font(.kana(21))
                    .foregroundStyle(isOn ? Color.white : Theme.ink)
                Text(kana.romaji)
                    .font(.system(size: 11))
                    .foregroundStyle(isOn ? Color(hex: 0xD5DAF3) : Theme.muted)
                HStack(spacing: 2) {
                    ForEach(1...3, id: \.self) { step in
                        Capsule()
                            .fill(barColor(step))
                            .frame(width: 6, height: 3)
                    }
                }
                .padding(.top, 1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(isOn ? Theme.indigo : Color.white, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(isOn ? Theme.indigo : Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(kana.char), \(kana.romaji), \(ProgressStore.levelName(level))")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func barColor(_ step: Int) -> Color {
        if level >= step {
            return isOn ? Color.white : Theme.indigo
        }
        return isOn ? Color(hex: 0x6F7CC4) : Theme.line
    }
}

/// Drill tab: quick ways into a recognition drill.
struct DrillHomeView: View {
    @EnvironmentObject var store: ProgressStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Drill")
                    .font(.heading(34))
                    .foregroundStyle(Theme.ink)
                if store.known.isEmpty {
                    Text("Learn your first kana on the Path tab, or pick any letters on the Kana chart tab, and drills will appear here.")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.muted)
                    NavigationLink(value: Route.quiz(QuizConfig(title: "Vowels", kana: KanaData.rows[0].kana.map { $0.char }))) {
                        Text("Try the five vowels")
                    }
                    .buttonStyle(PrimaryButton())
                } else {
                    Text("Repetition is what makes kana stick. Short drills, often.")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.muted)
                    drillCard(
                        title: "Weakest first",
                        detail: "The \(weakest.count) kana you know least well",
                        config: QuizConfig(title: "Weakest first", kana: weakest)
                    )
                    drillCard(
                        title: "Everything I know",
                        detail: "All \(store.known.count) kana you have started",
                        config: QuizConfig(title: "Everything I know", kana: store.known.map { $0.char })
                    )
                    NavigationLink(value: Route.daily) {
                        Text("Daily challenge")
                    }
                    .buttonStyle(OutlineButton())
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .background(Theme.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var weakest: [String] {
        Array(store.weakest.prefix(10)).map { $0.char }
    }

    private func drillCard(title: String, detail: String, config: QuizConfig) -> some View {
        NavigationLink(value: Route.quiz(config)) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                    Text(detail)
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(16)
            .frame(minHeight: 68)
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}
