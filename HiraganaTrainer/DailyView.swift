import SwiftUI

/// Daily challenge: a speed round sized to the learner's level, with a stamp card and streak.
struct DailyView: View {
    @EnvironmentObject var store: ProgressStore

    private var level: Int { store.speedLevel }

    /// Kana used in the round: everything known, or the vowels for a brand-new learner.
    private var pool: [String] {
        let known = store.known.map { $0.char }
        return known.count >= 3 ? known : KanaData.rows[0].kana.map { $0.char }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(Date().formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                Text("Daily challenge")
                    .font(.heading(34))
                    .foregroundStyle(Theme.ink)
                hero
                stampCard
                levels
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TODAY · SPEED ROUND · LEVEL \(level)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(hex: 0xFCE6E0))
            Text("\(level * 10) kana in 60 seconds")
                .font(.heading(30))
            Text(heroDetail)
                .font(.system(size: 15))
                .foregroundStyle(Color(hex: 0xFCE6E0))
                .fixedSize(horizontal: false, vertical: true)
            NavigationLink(value: Route.quiz(QuizConfig(title: "Speed round", kana: pool, daily: true, level: level))) {
                Text(store.stampedToday ? "Play again for a better time" : "Start the challenge")
            }
            .buttonStyle(PrimaryButton(color: .white, textColor: Color(hex: 0xA32A16)))
            .padding(.top, 6)
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(Theme.vermilion, in: RoundedRectangle(cornerRadius: 20))
    }

    private var heroDetail: String {
        var text = "Sized to your level and drawn only from the \(pool.count) kana you know."
        if let best = store.bestTime(level: level) {
            text += String(format: " Your best time: %.1f s.", best)
        }
        if store.stampedToday {
            text += " Today's stamp is already earned."
        }
        return text
    }

    private var stampCard: some View {
        let info = store.streakInfo()
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Stamp card")
                    .font(.heading(18))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Pill(text: "\(info.streak)-day streak", background: Theme.orangeTint, foreground: Theme.orangeText)
            }
            HStack(spacing: 4) {
                ForEach(store.lastSevenDays()) { day in
                    VStack(spacing: 6) {
                        Text(day.label)
                            .font(.system(size: 12, weight: day.state == .today ? .bold : .semibold))
                            .foregroundStyle(day.state == .today ? Theme.indigo : Theme.muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        stamp(day)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            Text(stampNote(info))
                .font(.system(size: 14))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .cardStyle(radius: 20)
    }

    @ViewBuilder
    private func stamp(_ day: DayStamp) -> some View {
        switch day.state {
        case .stamped:
            SealView(size: 38, tilt: Double((day.id.unicodeScalars.last?.value ?? 0) % 5) * 4 - 8)
                .accessibilityLabel("stamped")
        case .frozen:
            ZStack {
                Circle().fill(Theme.indigoTint)
                Image(systemName: "snowflake")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.indigo)
            }
            .frame(width: 38, height: 38)
            .accessibilityLabel("streak freeze used")
        case .today:
            Circle()
                .fill(Theme.indigoTint)
                .overlay(Circle().stroke(Theme.indigo, lineWidth: 2.5))
                .frame(width: 38, height: 38)
                .accessibilityLabel("waiting for today's stamp")
        case .missed:
            SealView(earned: false, size: 38)
                .accessibilityLabel("missed")
        }
    }

    private func stampNote(_ info: StreakInfo) -> String {
        let freeze = info.freezeLeft
            ? "You have 1 streak freeze left this week if you miss a day."
            : "This week's streak freeze has been used."
        if store.fineGridUnlocked {
            return "Fine-grid practice paper unlocked. Switch it on in Progress. " + freeze
        }
        return "Seven stamps in a row unlock a new practice paper. " + freeze
    }

    private var levels: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Speed round levels")
                .font(.heading(16))
                .foregroundStyle(Theme.ink)
            VStack(spacing: 0) {
                ForEach(1...5, id: \.self) { n in
                    HStack(spacing: 14) {
                        Text("Lv \(n)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(n == level ? Theme.indigo : Theme.muted)
                            .frame(width: 34, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(n * 10) kana in 60 seconds")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Theme.ink)
                            Text(levelDetail(n))
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 56)
                    if n < 5 {
                        Divider()
                    }
                }
            }
            .cardStyle(radius: 14)
        }
    }

    private func levelDetail(_ n: Int) -> String {
        let needed = n == 1 ? 0 : ProgressStore.speedThresholds[n - 1]
        var text: String
        if n == level {
            text = "You are here"
        } else if n < level {
            text = "Passed"
        } else {
            text = "Unlocks at \(needed) kana known"
        }
        if n >= 3 { text += " · includes word reading" }
        if let best = store.bestTime(level: n) {
            text += String(format: " · best %.1f s", best)
        }
        return text
    }
}
