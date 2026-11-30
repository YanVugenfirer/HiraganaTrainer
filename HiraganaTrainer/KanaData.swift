import Foundation

struct Kana: Identifiable, Hashable {
    let char: String
    let romaji: String
    let row: Int
    let col: Int
    var id: String { char }
}

struct KanaRow: Identifiable {
    let id: Int
    let label: String
    let name: String
    /// Five chart slots; nil where the gojūon table has a gap.
    let cells: [Kana?]
    var kana: [Kana] { cells.compactMap { $0 } }
}

struct Lesson: Identifiable {
    let id: Int
    let name: String
    let kana: [Kana]
    var number: String { String(format: "%02d", id + 1) }
    var preview: String { kana.map { $0.char }.joined() }
}

struct Word: Identifiable, Hashable {
    let kana: String
    let romaji: String
    let meaning: String
    var id: String { kana }
    var letters: [String] { kana.map { String($0) } }
}

enum KanaData {
    private static let spec: [(String, String, String)] = [
        ("A", "Vowels", "あ:a い:i う:u え:e お:o"),
        ("K", "K-row", "か:ka き:ki く:ku け:ke こ:ko"),
        ("S", "S-row", "さ:sa し:shi す:su せ:se そ:so"),
        ("T", "T-row", "た:ta ち:chi つ:tsu て:te と:to"),
        ("N", "N-row", "な:na に:ni ぬ:nu ね:ne の:no"),
        ("H", "H-row", "は:ha ひ:hi ふ:fu へ:he ほ:ho"),
        ("M", "M-row", "ま:ma み:mi む:mu め:me も:mo"),
        ("Y", "Y-row", "や:ya - ゆ:yu - よ:yo"),
        ("R", "R-row", "ら:ra り:ri る:ru れ:re ろ:ro"),
        ("W", "W-row", "わ:wa - - - を:wo"),
        ("ん", "ん", "ん:n - - - -")
    ]

    /// The 11 rows of the gojūon chart, in teaching order.
    static let rows: [KanaRow] = spec.enumerated().map { (index, item) -> KanaRow in
        let tokens = item.2.split(separator: " ")
        let cells: [Kana?] = tokens.enumerated().map { (col, token) -> Kana? in
            if token == "-" { return nil }
            let parts = token.split(separator: ":")
            return Kana(char: String(parts[0]), romaji: String(parts[1]), row: index, col: col)
        }
        return KanaRow(id: index, label: item.0, name: item.1, cells: cells)
    }

    static let all: [Kana] = rows.flatMap { $0.kana }

    static let byChar: [String: Kana] = {
        var dict: [String: Kana] = [:]
        for k in all { dict[k.char] = k }
        return dict
    }()

    /// Ten lessons: one per row, with わ を ん taught together at the end.
    static let lessons: [Lesson] = {
        var out: [Lesson] = []
        for i in 0..<9 {
            out.append(Lesson(id: i, name: rows[i].name, kana: rows[i].kana))
        }
        out.append(Lesson(id: 9, name: "W-row and ん", kana: rows[9].kana + rows[10].kana))
        return out
    }()

    static func lesson(for kana: String) -> Lesson? {
        lessons.first { lesson in lesson.kana.contains { $0.char == kana } }
    }

    static let words: [Word] = [
        Word(kana: "あめ", romaji: "ame", meaning: "rain"),
        Word(kana: "あさ", romaji: "asa", meaning: "morning"),
        Word(kana: "あおい", romaji: "aoi", meaning: "blue"),
        Word(kana: "あか", romaji: "aka", meaning: "red"),
        Word(kana: "いえ", romaji: "ie", meaning: "house"),
        Word(kana: "うえ", romaji: "ue", meaning: "above"),
        Word(kana: "かお", romaji: "kao", meaning: "face"),
        Word(kana: "えき", romaji: "eki", meaning: "station"),
        Word(kana: "こえ", romaji: "koe", meaning: "voice"),
        Word(kana: "いけ", romaji: "ike", meaning: "pond"),
        Word(kana: "あき", romaji: "aki", meaning: "autumn"),
        Word(kana: "かき", romaji: "kaki", meaning: "persimmon"),
        Word(kana: "いす", romaji: "isu", meaning: "chair"),
        Word(kana: "すし", romaji: "sushi", meaning: "sushi"),
        Word(kana: "しお", romaji: "shio", meaning: "salt"),
        Word(kana: "せかい", romaji: "sekai", meaning: "world"),
        Word(kana: "そこ", romaji: "soko", meaning: "there"),
        Word(kana: "かさ", romaji: "kasa", meaning: "umbrella"),
        Word(kana: "あし", romaji: "ashi", meaning: "foot"),
        Word(kana: "うた", romaji: "uta", meaning: "song"),
        Word(kana: "て", romaji: "te", meaning: "hand"),
        Word(kana: "つくえ", romaji: "tsukue", meaning: "desk"),
        Word(kana: "ちかい", romaji: "chikai", meaning: "near"),
        Word(kana: "とけい", romaji: "tokei", meaning: "clock"),
        Word(kana: "たこ", romaji: "tako", meaning: "octopus"),
        Word(kana: "そと", romaji: "soto", meaning: "outside"),
        Word(kana: "いぬ", romaji: "inu", meaning: "dog"),
        Word(kana: "ねこ", romaji: "neko", meaning: "cat"),
        Word(kana: "なつ", romaji: "natsu", meaning: "summer"),
        Word(kana: "にく", romaji: "niku", meaning: "meat"),
        Word(kana: "おかね", romaji: "okane", meaning: "money"),
        Word(kana: "のり", romaji: "nori", meaning: "seaweed"),
        Word(kana: "はな", romaji: "hana", meaning: "flower"),
        Word(kana: "ひと", romaji: "hito", meaning: "person"),
        Word(kana: "ふね", romaji: "fune", meaning: "boat"),
        Word(kana: "へや", romaji: "heya", meaning: "room"),
        Word(kana: "ほし", romaji: "hoshi", meaning: "star"),
        Word(kana: "はし", romaji: "hashi", meaning: "chopsticks"),
        Word(kana: "まち", romaji: "machi", meaning: "town"),
        Word(kana: "みみ", romaji: "mimi", meaning: "ear"),
        Word(kana: "むし", romaji: "mushi", meaning: "insect"),
        Word(kana: "め", romaji: "me", meaning: "eye"),
        Word(kana: "もり", romaji: "mori", meaning: "forest"),
        Word(kana: "うみ", romaji: "umi", meaning: "sea"),
        Word(kana: "やま", romaji: "yama", meaning: "mountain"),
        Word(kana: "ゆき", romaji: "yuki", meaning: "snow"),
        Word(kana: "よる", romaji: "yoru", meaning: "night"),
        Word(kana: "さくら", romaji: "sakura", meaning: "cherry blossom"),
        Word(kana: "そら", romaji: "sora", meaning: "sky"),
        Word(kana: "とり", romaji: "tori", meaning: "bird"),
        Word(kana: "くるま", romaji: "kuruma", meaning: "car"),
        Word(kana: "はる", romaji: "haru", meaning: "spring"),
        Word(kana: "これ", romaji: "kore", meaning: "this"),
        Word(kana: "しろ", romaji: "shiro", meaning: "white"),
        Word(kana: "かわ", romaji: "kawa", meaning: "river"),
        Word(kana: "わたし", romaji: "watashi", meaning: "I, me"),
        Word(kana: "ほん", romaji: "hon", meaning: "book"),
        Word(kana: "みかん", romaji: "mikan", meaning: "mandarin orange"),
        Word(kana: "にほん", romaji: "nihon", meaning: "Japan"),
        Word(kana: "せんせい", romaji: "sensei", meaning: "teacher"),
        Word(kana: "ほんをよむ", romaji: "hon o yomu", meaning: "to read a book")
    ]

    static func words(containing kana: String) -> [Word] {
        words.filter { $0.letters.contains(kana) }
    }

    /// One-line pronunciation tip shown on the letter screen.
    static func hint(for k: Kana) -> String {
        switch k.char {
        case "あ": return "Like the “a” in father."
        case "い": return "Like the “ee” in see."
        case "う": return "Like the “oo” in food, lips relaxed."
        case "え": return "Like the “e” in bed."
        case "お": return "Like the “o” in more."
        case "し": return "Said “shi”, not “si”."
        case "ち": return "Said “chi”, not “ti”."
        case "つ": return "Said “tsu”, like the end of “cats”."
        case "ふ": return "A soft “fu”, blown between the lips."
        case "を": return "Pronounced “o”. Used only as a grammar particle."
        case "ん": return "A hummed “n”. The only kana without a vowel."
        default:
            if k.row == 8 { return "A light tap of the tongue, between r and l." }
            let vowels = ["あ", "い", "う", "え", "お"]
            let vowel = k.col < vowels.count ? vowels[k.col] : "あ"
            return "Say “\(k.romaji)”: a short consonant plus the vowel \(vowel)."
        }
    }

    /// Pairs learners often confuse, with a tip for telling them apart.
    static let confusable: [(String, String, String)] = [
        ("あ", "お", "お has a separate dot on the right; あ has a crossing loop."),
        ("い", "り", "い is two short strokes side by side; り has a long right stroke."),
        ("き", "さ", "き has two horizontal bars; さ has one."),
        ("ぬ", "め", "ぬ ends in a small loop; め ends in a plain curve."),
        ("ね", "れ", "ね ends in a small loop; れ flicks outward."),
        ("れ", "わ", "れ flicks outward; わ closes into a round curve."),
        ("ね", "わ", "ね ends in a small loop; わ ends in an open curve."),
        ("は", "ほ", "ほ has two horizontal bars; は has one."),
        ("る", "ろ", "る ends in a small loop; ろ stays open."),
        ("こ", "に", "に is こ with a vertical stroke on the left."),
        ("た", "な", "な ends in a loop; た ends in a small こ shape."),
        ("ち", "ら", "ち starts with a horizontal bar; ら starts with a dot."),
        ("し", "つ", "し hooks upward from a vertical line; つ sweeps across the top."),
        ("く", "け", "く is one bent stroke; け has three strokes and stands upright."),
        ("ま", "も", "ま ends in a loop; も curves up like a fish hook.")
    ]
}
