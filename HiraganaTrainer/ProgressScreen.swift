import SwiftUI

/// Progress tab: weekly goal, mastery, row seals, personal bests.
struct ProgressScreen: View {
    @EnvironmentObject var store: ProgressStore
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Progress")
                    .font(.heading(34))
                    .foregroundStyle(Theme.ink)
                goalCard
                mastery
                seals
                bests
                if store.fineGridUnlocked {
                    paperToggle
                }
                Button("Reset all progress", role: .destructive) {
                    confirmReset = true
                }
                .font(.system(size: 15))
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .background(Theme.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog("Erase all progress, stamps and collected words?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Erase everything", role: .destructive) { store.reset() }
            Button("Cancel", role: .cancel) { }
        }
    }

    private var goalCard: some View {
        let info = store.streakInfo()
        let goal = store.weeklyGoal
        let done = store.daysThisWeek
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("WEEKLY GOAL")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xD5DAF3))
                Spacer()
                Text("\(done) of \(goal) days")
                    .font(.heading(20))
            }
            HStack(spacing: 6) {
                ForEach(0..<goal, id: \.self) { index in
                    Capsule()
                        .fill(index < done ? Color.white : Color(hex: 0x5665BA))
                        .frame(height: 8)
                }
            }
            .accessibilityLabel("\(done) of \(goal) practice days done")
            Text("\(info.streak)-day streak · " + (info.freezeLeft ? "1 streak freeze left this week" : "streak freeze used this week"))
                .font(.system(size: 14))
                .foregroundStyle(Theme.indigoTint)
            Stepper(
                "Goal: \(goal) days a week",
                value: Binding(get: { store.weeklyGoal }, set: { store.setWeeklyGoal($0) }),
                in: 1...7
            )
            .font(.system(size: 14))
            .environment(\.colorScheme, .dark)
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(Theme.indigo, in: RoundedRectangle(cornerRadius: 18))
    }

    private var mastery: some View {
        let mastered = store.count(atLevel: 3)
        let learning = store.count(atLevel: 2) + store.count(atLevel: 1)
        let rest = 46 - mastered - learning
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Mastery")
                    .font(.heading(17))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text("\(mastered + learning) of 46 kana started")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            }
            GeometryReader { geo in
                HStack(spacing: 2) {
                    if mastered > 0 {
                        Theme.indigo.frame(width: geo.size.width * CGFloat(mastered) / 46)
                    }
                    if learning > 0 {
                        Theme.indigoSoft.frame(width: geo.size.width * CGFloat(learning) / 46)
                    }
                    Color(hex: 0xD2D5CE)
                }
            }
            .frame(height: 14)
            .clipShape(Capsule())
            .accessibilityLabel("\(mastered) mastered, \(learning) learning, \(rest) not started")
            HStack(spacing: 14) {
                legend("\(mastered) mastered", Theme.indigo)
                legend("\(learning) learning", Theme.indigoSoft)
                legend("\(rest) to go", Color(hex: 0xD2D5CE))
            }
        }
    }

    private func legend(_ text: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 10, height: 10)
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
        }
    }

    private var seals: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Row seals")
                    .font(.heading(17))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text("\(store.sealCount) of \(KanaData.lessons.count) earned")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 10) {
                ForEach(KanaData.lessons) { lesson in
                    let earned = store.sealed(lesson)
                    SealView(text: lesson.kana[0].char, earned: earned, size: 54, tilt: lesson.id % 2 == 0 ? -8 : 6)
                        .accessibilityLabel("\(lesson.name) seal, \(earned ? "earned" : "not earned")")
                }
            }
        }
    }

    private var bests: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Personal bests")
                .font(.heading(17))
                .foregroundStyle(Theme.ink)
            VStack(spacing: 0) {
                bestRow("Speed round, level \(store.speedLevel)", store.bestTime(level: store.speedLevel).map { String(format: "%.1f s", $0) } ?? "–")
                Divider()
                bestRow(handTitle, store.topHandwriting.map { String($0.score) } ?? "–")
                Divider()
                bestRow("Longest streak", store.data.bestStreak == 1 ? "1 day" : "\(store.data.bestStreak) days")
                Divider()
                NavigationLink(value: Route.words) {
                    HStack {
                        Text("Word album")
                            .foregroundStyle(Theme.ink)
                        Spacer()
                        Text(store.data.words.count == 1 ? "1 word" : "\(store.data.words.count) words")
                            .fontWeight(.bold)
                            .foregroundStyle(Theme.ink)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.muted)
                    }
                    .font(.system(size: 15))
                    .padding(.horizontal, 16)
                    .frame(minHeight: 46)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .cardStyle(radius: 14)
        }
    }

    private var handTitle: String {
        if let top = store.topHandwriting {
            return "Handwriting, \(top.kana)"
        }
        return "Handwriting"
    }

    private func bestRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).fontWeight(.bold)
        }
        .font(.system(size: 15))
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 16)
        .frame(minHeight: 46)
    }

    private var paperToggle: some View {
        Toggle(
            "Fine-grid practice paper",
            isOn: Binding(get: { store.fineGrid }, set: { store.setFineGrid($0) })
        )
        .font(.system(size: 15))
        .tint(Theme.indigo)
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .cardStyle(radius: 14)
    }
}

/// Word album: every word read correctly in a drill, plus hints for words still to find.
struct WordsView: View {
    @EnvironmentObject var store: ProgressStore

    var body: some View {
        let collected = store.collectedWords
        let toFind = Array(store.wordsToFind.prefix(6))
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Every word you read correctly in a drill is kept here. \(collected.count) collected so far.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if !collected.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Array(collected.enumerated()), id: \.element.id) { index, word in
                            wordRow(word)
                            if index < collected.count - 1 {
                                Divider()
                            }
                        }
                    }
                    .cardStyle(radius: 14)
                }
                if !toFind.isEmpty {
                    Text("Still to find")
                        .font(.heading(17))
                        .foregroundStyle(Theme.ink)
                        .padding(.top, 6)
                    Text("Words you can already read with the kana you know. They turn up in drills.")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                        ForEach(toFind) { word in
                            VStack(spacing: 3) {
                                Text(word.letters.joined(separator: "＋"))
                                    .font(.kana(18))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.5)
                                Text(word.letters.count == 1 ? "1 kana" : "\(word.letters.count) kana")
                                    .font(.system(size: 12))
                            }
                            .foregroundStyle(Theme.muted)
                            .padding(.horizontal, 6)
                            .frame(maxWidth: .infinity, minHeight: 72)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color(hex: 0x9EA39A), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle("Word album")
        .navigationBarTitleDisplayMode(.large)
        .toolbar(.hidden, for: .tabBar)
    }

    private func wordRow(_ word: Word) -> some View {
        Button {
            Speaker.say(word.kana)
        } label: {
            HStack(spacing: 12) {
                Text(word.kana)
                    .font(.kana(22))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 84, alignment: .leading)
                Text(word.romaji)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.muted)
                Spacer()
                Text(word.meaning)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.ink)
                if store.isNewToday(word) {
                    Pill(text: "New", background: Theme.orangeTint, foreground: Theme.orangeText)
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
