import Foundation
import SwiftUI

struct KanaStat: Codable {
    var seen = false
    var correct = 0
    var wrong = 0
    /// Distinct days on which this kana was answered correctly.
    var days: [String] = []
}

struct ProgressData: Codable {
    var kana: [String: KanaStat] = [:]
    var stamps: [String] = []
    var practiceDays: [String] = []
    var weeklyGoal = 4
    var bestTimes: [String: Double] = [:]
    var handBest: [String: Int] = [:]
    var words: [String] = []
    var wordDays: [String: String] = [:]
    var bestStreak = 0
    var fineGrid = false
}

struct StreakInfo {
    var streak = 0
    var freezeLeft = true
    var frozenDays: Set<String> = []
}

struct DayStamp: Identifiable {
    enum Kind { case stamped, frozen, missed, today }
    let id: String
    let label: String
    let state: Kind
}

/// All learner progress, saved to UserDefaults after every change.
final class ProgressStore: ObservableObject {
    @Published private(set) var data: ProgressData {
        didSet { save() }
    }

    private static let storageKey = "hiragana.progress.v1"

    init() {
        if let raw = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(ProgressData.self, from: raw) {
            data = decoded
        } else {
            data = ProgressData()
        }
    }

    private func save() {
        if let raw = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(raw, forKey: Self.storageKey)
        }
    }

    func reset() {
        data = ProgressData()
    }

    // MARK: Dates

    static func dayKey(_ date: Date = Date()) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func weekKey(_ date: Date = Date()) -> String {
        let parts = Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return String(format: "%04d-W%02d", parts.yearForWeekOfYear ?? 0, parts.weekOfYear ?? 0)
    }

    private static func daysAgo(_ n: Int) -> Date {
        let today = Calendar.current.startOfDay(for: Date())
        return Calendar.current.date(byAdding: .day, value: -n, to: today) ?? today
    }

    // MARK: Mastery

    /// 0 not started, 1 new, 2 learning, 3 mastered.
    func level(of kana: String) -> Int {
        guard let stat = data.kana[kana] else { return 0 }
        if stat.correct >= 6 && stat.days.count >= 3 { return 3 }
        if stat.correct >= 3 { return 2 }
        if stat.seen || stat.correct > 0 || stat.wrong > 0 { return 1 }
        return 0
    }

    static func levelName(_ level: Int) -> String {
        switch level {
        case 1: return "new"
        case 2: return "learning"
        case 3: return "mastered"
        default: return "not started"
        }
    }

    func markSeen(_ kana: String) {
        var stat = data.kana[kana] ?? KanaStat()
        stat.seen = true
        data.kana[kana] = stat
    }

    func record(kana: String, correct: Bool) {
        var stat = data.kana[kana] ?? KanaStat()
        stat.seen = true
        if correct {
            stat.correct += 1
            let today = Self.dayKey()
            if !stat.days.contains(today) { stat.days.append(today) }
        } else {
            stat.wrong += 1
            // A miss pulls a mastered kana back to "learning".
            stat.correct = max(0, min(stat.correct, 5) - 2)
        }
        data.kana[kana] = stat
    }

    /// Kana the learner has started, in chart order.
    var known: [Kana] {
        KanaData.all.filter { level(of: $0.char) >= 1 }
    }

    func count(atLevel level: Int) -> Int {
        KanaData.all.filter { self.level(of: $0.char) == level }.count
    }

    /// Known kana sorted with the weakest first.
    var weakest: [Kana] {
        known.sorted { a, b in
            let la = level(of: a.char)
            let lb = level(of: b.char)
            if la != lb { return la < lb }
            let ca = data.kana[a.char]?.correct ?? 0
            let cb = data.kana[b.char]?.correct ?? 0
            return ca < cb
        }
    }

    func sealed(_ lesson: Lesson) -> Bool {
        lesson.kana.allSatisfy { level(of: $0.char) >= 1 }
    }

    var sealCount: Int {
        KanaData.lessons.filter { sealed($0) }.count
    }

    // MARK: Practice days and weekly goal

    func markPractice() {
        let today = Self.dayKey()
        if !data.practiceDays.contains(today) {
            data.practiceDays.append(today)
        }
    }

    var daysThisWeek: Int {
        let week = Self.weekKey()
        var count = 0
        for n in 0..<7 {
            let date = Self.daysAgo(n)
            if Self.weekKey(date) == week && data.practiceDays.contains(Self.dayKey(date)) {
                count += 1
            }
        }
        return count
    }

    var weeklyGoal: Int { data.weeklyGoal }

    func setWeeklyGoal(_ value: Int) {
        data.weeklyGoal = min(7, max(1, value))
    }

    // MARK: Daily challenge, stamps and streak

    var stampedToday: Bool {
        data.stamps.contains(Self.dayKey())
    }

    func stampToday() {
        let today = Self.dayKey()
        if !data.stamps.contains(today) {
            data.stamps.append(today)
        }
        markPractice()
        let current = streakInfo().streak
        if current > data.bestStreak {
            data.bestStreak = current
        }
    }

    /// Counts consecutive stamped days. One missed day per calendar week is bridged by a streak freeze.
    func streakInfo() -> StreakInfo {
        let stamps = Set(data.stamps)
        var info = StreakInfo()
        var frozenWeeks = Set<String>()
        var offset = stamps.contains(Self.dayKey()) ? 0 : 1
        var steps = 0
        while steps < 400 {
            steps += 1
            let date = Self.daysAgo(offset)
            let key = Self.dayKey(date)
            if stamps.contains(key) {
                info.streak += 1
            } else {
                let week = Self.weekKey(date)
                let before = Self.dayKey(Self.daysAgo(offset + 1))
                if !frozenWeeks.contains(week) && stamps.contains(before) {
                    frozenWeeks.insert(week)
                    info.frozenDays.insert(key)
                } else {
                    break
                }
            }
            offset += 1
        }
        info.freezeLeft = !frozenWeeks.contains(Self.weekKey())
        return info
    }

    /// The last seven days, oldest first, for the stamp card.
    func lastSevenDays() -> [DayStamp] {
        let info = streakInfo()
        let stamps = Set(data.stamps)
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        var out: [DayStamp] = []
        for n in stride(from: 6, through: 0, by: -1) {
            let date = Self.daysAgo(n)
            let key = Self.dayKey(date)
            let state: DayStamp.Kind
            if stamps.contains(key) {
                state = .stamped
            } else if n == 0 {
                state = .today
            } else if info.frozenDays.contains(key) {
                state = .frozen
            } else {
                state = .missed
            }
            out.append(DayStamp(id: key, label: n == 0 ? "Today" : formatter.string(from: date), state: state))
        }
        return out
    }

    /// Speed-round level, from how many kana the learner knows.
    var speedLevel: Int {
        let n = known.count
        if n >= 46 { return 5 }
        if n >= 30 { return 4 }
        if n >= 20 { return 3 }
        if n >= 10 { return 2 }
        return 1
    }

    static let speedThresholds = [5, 10, 20, 30, 46]

    func bestTime(level: Int) -> Double? {
        data.bestTimes[String(level)]
    }

    /// Returns true when this is a new personal best.
    @discardableResult
    func recordTime(level: Int, seconds: Double) -> Bool {
        let key = String(level)
        if let best = data.bestTimes[key], best <= seconds { return false }
        data.bestTimes[key] = seconds
        return true
    }

    // MARK: Handwriting

    func handBest(_ kana: String) -> Int? {
        data.handBest[kana]
    }

    var topHandwriting: (kana: String, score: Int)? {
        guard let best = data.handBest.max(by: { $0.value < $1.value }) else { return nil }
        return (best.key, best.value)
    }

    func recordHand(kana: String, score: Int) {
        if score > (data.handBest[kana] ?? -1) {
            data.handBest[kana] = score
        }
    }

    // MARK: Word album

    /// Returns true when the word is new to the album.
    func collect(word: Word) -> Bool {
        if data.words.contains(word.kana) { return false }
        data.words.append(word.kana)
        data.wordDays[word.kana] = Self.dayKey()
        return true
    }

    var collectedWords: [Word] {
        let all = KanaData.words
        return data.words.reversed().compactMap { kana in all.first { $0.kana == kana } }
    }

    func isNewToday(_ word: Word) -> Bool {
        data.wordDays[word.kana] == Self.dayKey()
    }

    /// Words the learner could already read but has not met in a drill yet.
    var wordsToFind: [Word] {
        let knownSet = Set(known.map { $0.char })
        return KanaData.words.filter { word in
            !data.words.contains(word.kana) && word.letters.allSatisfy { knownSet.contains($0) }
        }
    }

    // MARK: Practice paper reward

    var fineGridUnlocked: Bool { data.bestStreak >= 7 }
    var fineGrid: Bool { data.fineGrid && fineGridUnlocked }

    func setFineGrid(_ on: Bool) {
        data.fineGrid = on
    }
}
