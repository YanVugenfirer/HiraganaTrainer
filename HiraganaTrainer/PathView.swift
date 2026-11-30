import SwiftUI

/// Home tab: the lessons in gojūon order, with today's challenge on top.
struct PathView: View {
    @EnvironmentObject var store: ProgressStore

    private var nextLesson: Lesson? {
        KanaData.lessons.first { !store.sealed($0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                dailyCard
                heroCard
                lessonList
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .background(Theme.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        let info = store.streakInfo()
        return VStack(alignment: .leading, spacing: 6) {
            Text("HIRAGANA · ひらがな")
                .font(.system(size: 13, weight: .semibold))
                .tracking(1)
                .foregroundStyle(Theme.vermilion)
            Text("Your path")
                .font(.heading(34))
                .foregroundStyle(Theme.ink)
            HStack(spacing: 6) {
                Pill(text: "\(info.streak)-day streak", background: Theme.orangeTint, foreground: Theme.orangeText)
                Pill(text: "Goal \(store.daysThisWeek) of \(store.weeklyGoal) days")
                Pill(text: "Level \(store.speedLevel)", background: .white, foreground: Theme.ink)
            }
            .padding(.top, 2)
        }
    }

    private var dailyCard: some View {
        NavigationLink(value: Route.daily) {
            HStack(spacing: 12) {
                SealView(earned: store.stampedToday, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Daily challenge")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                    Text(store.stampedToday
                         ? "Done for today. Stamp earned."
                         : "Level \(store.speedLevel) speed round · \(store.speedLevel * 10) kana in 60 s")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 60)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.vermilion, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var heroCard: some View {
        if let lesson = nextLesson {
            let learned = lesson.kana.filter { store.level(of: $0.char) >= 1 }.count
            let next = lesson.kana.first { store.level(of: $0.char) == 0 } ?? lesson.kana[0]
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("LESSON \(lesson.id + 1) · \(lesson.name.uppercased())")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("\(learned) of \(lesson.kana.count)")
                        .font(.system(size: 13))
                }
                .foregroundStyle(Color(hex: 0xD5DAF3))
                HStack(spacing: 8) {
                    ForEach(lesson.kana) { kana in
                        HeroTile(kana: kana.char, isNext: kana.char == next.char, learned: store.level(of: kana.char) >= 1)
                    }
                }
                NavigationLink(value: Route.letter(next.char)) {
                    Text(learned == 0 ? "Start with \(next.char)" : "Continue with \(next.char)")
                }
                .buttonStyle(PrimaryButton(color: .white, textColor: Theme.indigo))
            }
            .padding(20)
            .background(Theme.indigo, in: RoundedRectangle(cornerRadius: 20))
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("All 46 kana learned")
                    .font(.heading(22))
                Text("Keep them sharp with drills and the daily challenge.")
                    .font(.system(size: 15))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(Theme.indigo, in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private var lessonList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("All lessons")
                .font(.heading(18))
                .foregroundStyle(Theme.ink)
                .padding(.top, 6)
            ForEach(KanaData.lessons) { lesson in
                NavigationLink(value: Route.letter(startKana(in: lesson))) {
                    LessonRow(lesson: lesson, sealed: store.sealed(lesson), isNext: lesson.id == nextLesson?.id)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func startKana(in lesson: Lesson) -> String {
        let fresh = lesson.kana.first { store.level(of: $0.char) == 0 }
        return (fresh ?? lesson.kana[0]).char
    }
}

private struct HeroTile: View {
    let kana: String
    let isNext: Bool
    let learned: Bool

    var body: some View {
        Text(kana)
            .font(.kana(28))
            .foregroundStyle(isNext ? Theme.indigo : Color.white)
            .frame(maxWidth: 54, minHeight: 54)
            .background(isNext ? Color.white : Color.white.opacity(learned ? 0.22 : 0), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.indigoSoft, lineWidth: isNext ? 0 : 1.5))
    }
}

private struct LessonRow: View {
    let lesson: Lesson
    let sealed: Bool
    let isNext: Bool

    var body: some View {
        HStack(spacing: 14) {
            Text(lesson.number)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.muted)
                .frame(width: 28, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(lesson.preview)
                    .font(.system(size: 17))
                    .tracking(3)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            if sealed {
                Pill(text: "Row seal", background: Theme.orangeTint, foreground: Theme.orangeText)
            } else if isNext {
                Pill(text: "Next up")
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.muted)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 60)
        .cardStyle(radius: 14)
    }
}
