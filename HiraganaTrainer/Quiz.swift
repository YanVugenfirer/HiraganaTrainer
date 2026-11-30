import Foundation
import SwiftUI

struct QuizConfig: Hashable {
    var title: String
    var kana: [String]
    /// The timed daily speed round.
    var daily = false
    var level = 1

    static let speedSeconds: Double = 60
    var speedCount: Int { level * 10 }
}

struct Question: Identifiable {
    var id = UUID()
    let label: String
    let glyph: String
    let options: [String]
    let answer: String
    /// The kana this question tests, for mastery tracking.
    let kana: String?
    let word: Word?
    let note: String
    /// True when the answer buttons show kana rather than romaji.
    let kanaOptions: Bool
    var isRetry = false

    func retry() -> Question {
        var copy = self
        copy.id = UUID()
        copy.isRetry = true
        return copy
    }
}

enum QuestionFactory {
    static func note(for kana: Kana) -> String {
        if let word = KanaData.words(containing: kana.char).first {
            return "\(word.kana) · \(word.romaji) · \(word.meaning)"
        }
        return "\(kana.char) · \(kana.romaji)"
    }

    /// Three wrong choices: first from the practice pool, then look-alike neighbours on the chart.
    static func choices(for kana: Kana, pool: [Kana]) -> [Kana] {
        var candidates = pool.filter { $0.char != kana.char }.shuffled()
        let near = KanaData.all.filter { $0.char != kana.char && ($0.row == kana.row || $0.col == kana.col) }.shuffled()
        for other in near where !candidates.contains(other) {
            candidates.append(other)
        }
        var picks = Array(candidates.prefix(3))
        picks.append(kana)
        return picks.shuffled()
    }

    static func sound(_ kana: Kana, pool: [Kana]) -> Question {
        Question(
            label: "Which sound is this?",
            glyph: kana.char,
            options: choices(for: kana, pool: pool).map { $0.romaji },
            answer: kana.romaji,
            kana: kana.char,
            word: nil,
            note: note(for: kana),
            kanaOptions: false
        )
    }

    static func reverse(_ kana: Kana, pool: [Kana]) -> Question {
        Question(
            label: "Which kana says “\(kana.romaji)”?",
            glyph: kana.romaji,
            options: choices(for: kana, pool: pool).map { $0.char },
            answer: kana.char,
            kana: kana.char,
            word: nil,
            note: note(for: kana),
            kanaOptions: true
        )
    }

    static func word(_ word: Word) -> Question {
        let others = KanaData.words.filter { $0.romaji != word.romaji }
        let sameLength = others.filter { $0.letters.count == word.letters.count }.shuffled()
        let rest = others.filter { $0.letters.count != word.letters.count }.shuffled()
        var options: [String] = [word.romaji]
        for other in sameLength + rest {
            if options.count >= 4 { break }
            if !options.contains(other.romaji) { options.append(other.romaji) }
        }
        return Question(
            label: "How do you read this word?",
            glyph: word.kana,
            options: options.shuffled(),
            answer: word.romaji,
            kana: nil,
            word: word,
            note: "\(word.kana) · \(word.romaji) · \(word.meaning)",
            kanaOptions: false
        )
    }
}

/// State and rules for one drill or speed round.
final class QuizSession: ObservableObject {
    @Published var questions: [Question] = []
    @Published var index = 0
    @Published var picked: String? = nil
    @Published var finished = false
    @Published var failed = false
    @Published var timeLeft: Double = QuizConfig.speedSeconds

    private(set) var correct = 0
    private(set) var total = 0
    private(set) var firstTry: [String: Bool] = [:]
    private(set) var newWords: [Word] = []
    private(set) var startLevels: [String: Int] = [:]
    private(set) var elapsed: Double = 0
    private(set) var newBest = false
    private(set) var order: [String] = []

    var current: Question? {
        index < questions.count ? questions[index] : nil
    }

    var missed: [String] { order.filter { firstTry[$0] == false } }

    func start(config: QuizConfig, store: ProgressStore) {
        index = 0
        picked = nil
        finished = false
        failed = false
        timeLeft = QuizConfig.speedSeconds
        correct = 0
        total = 0
        firstTry = [:]
        newWords = []
        startLevels = [:]
        elapsed = 0
        newBest = false

        let pool = config.kana.compactMap { KanaData.byChar[$0] }
        order = KanaData.all.map { $0.char }.filter { config.kana.contains($0) }
        guard !pool.isEmpty else {
            questions = []
            finished = true
            return
        }
        for kana in pool {
            startLevels[kana.char] = store.level(of: kana.char)
        }

        let allowed = Set(config.kana).union(store.known.map { $0.char })
        var eligible = KanaData.words.filter { word in
            word.letters.allSatisfy { allowed.contains($0) } && word.letters.contains { config.kana.contains($0) }
        }.shuffled()

        var built: [Question] = []
        if config.daily {
            let count = config.speedCount
            var bag: [Kana] = []
            while bag.count < count { bag += pool.shuffled() }
            for i in 0..<count {
                if config.level >= 3 && i % 5 == 4, let word = eligible.popLast() {
                    built.append(QuestionFactory.word(word))
                } else if i % 3 == 2 {
                    built.append(QuestionFactory.reverse(bag[i], pool: pool))
                } else {
                    built.append(QuestionFactory.sound(bag[i], pool: pool))
                }
            }
        } else {
            let shuffled = pool.shuffled()
            for (i, kana) in shuffled.enumerated() {
                if pool.count >= 6 && i % 3 == 2 {
                    built.append(QuestionFactory.reverse(kana, pool: pool))
                } else {
                    built.append(QuestionFactory.sound(kana, pool: pool))
                }
            }
            if pool.count < 6 {
                for kana in pool.shuffled() {
                    built.append(QuestionFactory.reverse(kana, pool: pool))
                }
            }
            let wordCount = min(eligible.count, max(1, built.count / 4))
            for word in eligible.prefix(wordCount) {
                let position = Int.random(in: min(2, built.count)...built.count)
                built.insert(QuestionFactory.word(word), at: position)
            }
        }
        questions = built
    }

    func pick(_ option: String, config: QuizConfig, store: ProgressStore) {
        guard picked == nil, !finished, !failed, let question = current else { return }
        picked = option
        let right = option == question.answer

        if let kana = question.kana {
            if firstTry[kana] == nil {
                firstTry[kana] = right
            } else if !right {
                firstTry[kana] = false
            }
            store.record(kana: kana, correct: right)
        }
        if !question.isRetry {
            total += 1
            if right { correct += 1 }
        }
        if right, let word = question.word, store.collect(word: word) {
            newWords.append(word)
        }
        // A missed question comes back: once in a drill, until correct in the speed round.
        if !right && (config.daily || !question.isRetry) {
            questions.append(question.retry())
        }
        if config.daily {
            DispatchQueue.main.asyncAfter(deadline: .now() + (right ? 0.25 : 0.8)) { [weak self] in
                self?.advance(config: config, store: store)
            }
        }
    }

    func advance(config: QuizConfig, store: ProgressStore) {
        guard !finished, !failed else { return }
        if index + 1 < questions.count {
            index += 1
            picked = nil
        } else {
            finish(config: config, store: store)
        }
    }

    private func finish(config: QuizConfig, store: ProgressStore) {
        store.markPractice()
        if config.daily {
            elapsed = QuizConfig.speedSeconds - timeLeft
            store.stampToday()
            newBest = store.recordTime(level: config.level, seconds: elapsed)
        }
        finished = true
    }

    func tick(_ seconds: Double) {
        guard !finished, !failed, !questions.isEmpty else { return }
        timeLeft = max(0, timeLeft - seconds)
        if timeLeft <= 0 {
            failed = true
        }
    }
}
