import SwiftUI
import AVFoundation

/// Stroke-order data. Each stroke is a polyline in a 100 x 100 box, in writing order and direction.
enum StrokeStore {
    static let data: [String: [[CGPoint]]] = load()

    static func strokes(for kana: String) -> [[CGPoint]] {
        data[kana] ?? []
    }

    private static func load() -> [String: [[CGPoint]]] {
        let url = Bundle.main.url(forResource: "strokes", withExtension: "json")
            ?? Bundle.main.url(forResource: "strokes", withExtension: "json", subdirectory: "Resources")
        guard let url,
              let raw = try? Data(contentsOf: url),
              let dict = try? JSONDecoder().decode([String: [[Double]]].self, from: raw) else {
            return [:]
        }
        var out: [String: [[CGPoint]]] = [:]
        for (kana, strokes) in dict {
            var converted: [[CGPoint]] = []
            for flat in strokes {
                var points: [CGPoint] = []
                var i = 0
                while i + 1 < flat.count {
                    points.append(CGPoint(x: flat[i], y: flat[i + 1]))
                    i += 2
                }
                converted.append(points)
            }
            out[kana] = converted
        }
        return out
    }
}

/// Draws one polyline given in the 100 x 100 stroke space, scaled to the view.
struct StrokeShape: Shape {
    let points: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        let scale = min(rect.width, rect.height) / 100
        path.move(to: CGPoint(x: rect.minX + first.x * scale, y: rect.minY + first.y * scale))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: rect.minX + point.x * scale, y: rect.minY + point.y * scale))
        }
        return path
    }
}

/// Practice paper: a white square with dashed centre lines, or a finer grid once unlocked.
struct PaperView: View {
    var fineGrid = false
    var radius: CGFloat = 16

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius).fill(Color.white)
            GridLines(divisions: fineGrid ? 4 : 2)
                .stroke(Theme.line, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            RoundedRectangle(cornerRadius: radius).stroke(Theme.line, lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: radius))
    }
}

struct GridLines: Shape {
    let divisions: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard divisions > 1 else { return path }
        for i in 1..<divisions {
            let f = CGFloat(i) / CGFloat(divisions)
            path.move(to: CGPoint(x: rect.minX + rect.width * f, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX + rect.width * f, y: rect.maxY))
            path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * f))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * f))
        }
        return path
    }
}

/// A kana drawn from its strokes, optionally partial, highlighted, or numbered.
struct KanaStrokesView: View {
    let strokes: [[CGPoint]]
    /// How many strokes are drawn; nil draws all of them.
    var shown: Int? = nil
    /// Index of the stroke drawn in red.
    var highlight: Int? = nil
    var numbers = false
    var lineWidth: CGFloat = 6.5

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let unit = side / 100
            let visible = shown ?? strokes.count
            ZStack {
                ForEach(Array(strokes.enumerated()), id: \.offset) { index, points in
                    StrokeShape(points: points)
                        .trim(from: 0, to: index < visible ? 1 : 0)
                        .stroke(
                            index == highlight ? Theme.vermilion : Theme.ink,
                            style: StrokeStyle(lineWidth: lineWidth * unit, lineCap: .round, lineJoin: .round)
                        )
                }
                if numbers {
                    ForEach(Array(strokes.enumerated()), id: \.offset) { index, points in
                        StrokeNumber(index: index, points: points, unit: unit)
                    }
                }
            }
            .frame(width: side, height: side)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// Small numbered dot placed just before the start of a stroke.
struct StrokeNumber: View {
    let index: Int
    let points: [CGPoint]
    let unit: CGFloat

    var body: some View {
        let position = Self.anchor(for: points)
        Text("\(index + 1)")
            .font(.system(size: 7.5 * unit, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 11 * unit, height: 11 * unit)
            .background(Theme.vermilion, in: Circle())
            .position(x: position.x * unit, y: position.y * unit)
    }

    static func anchor(for points: [CGPoint]) -> CGPoint {
        let start = points.first ?? .zero
        let ahead = points.count > 2 ? points[2] : (points.last ?? start)
        let dx = ahead.x - start.x
        let dy = ahead.y - start.y
        let length = max(0.001, (dx * dx + dy * dy).squareRoot())
        let x = min(94, max(6, start.x - dx / length * 9))
        let y = min(94, max(6, start.y - dy / length * 9))
        return CGPoint(x: x, y: y)
    }
}

/// Compares a stroke drawn by the learner with the reference stroke.
enum StrokeMatcher {
    static func length(_ points: [CGPoint]) -> CGFloat {
        guard points.count > 1 else { return 0 }
        var total: CGFloat = 0
        for i in 1..<points.count {
            total += hypot(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y)
        }
        return total
    }

    static func resample(_ points: [CGPoint], count: Int) -> [CGPoint] {
        guard points.count > 1, count > 1 else {
            return Array(repeating: points.first ?? .zero, count: max(count, 1))
        }
        var cumulative: [CGFloat] = [0]
        for i in 1..<points.count {
            cumulative.append(cumulative[i - 1] + hypot(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y))
        }
        let total = cumulative[cumulative.count - 1]
        guard total > 0 else { return Array(repeating: points[0], count: count) }
        var out: [CGPoint] = []
        var j = 0
        for k in 0..<count {
            let target = total * CGFloat(k) / CGFloat(count - 1)
            while j < points.count - 2 && cumulative[j + 1] < target { j += 1 }
            let span = cumulative[j + 1] - cumulative[j]
            let f = span > 0 ? (target - cumulative[j]) / span : 0
            out.append(CGPoint(
                x: points[j].x + f * (points[j + 1].x - points[j].x),
                y: points[j].y + f * (points[j + 1].y - points[j].y)
            ))
        }
        return out
    }

    static func meanDistance(_ a: [CGPoint], _ b: [CGPoint]) -> CGFloat {
        let n = min(a.count, b.count)
        guard n > 0 else { return 100 }
        var total: CGFloat = 0
        for i in 0..<n {
            total += hypot(a[i].x - b[i].x, a[i].y - b[i].y)
        }
        return total / CGFloat(n)
    }

    /// `ok` is false when the stroke is far from the guide, the wrong size, or drawn backwards.
    static func evaluate(user: [CGPoint], reference: [CGPoint]) -> (ok: Bool, score: Int) {
        let samples = 24
        let u = resample(user, count: samples)
        let r = resample(reference, count: samples)
        let forward = meanDistance(u, r)
        let backward = meanDistance(u, Array(r.reversed()))
        let userLength = length(user)
        let referenceLength = max(1, length(reference))
        let sizeOK = userLength > referenceLength * 0.4 && userLength < referenceLength * 2.2
        let ok = forward < 15 && forward <= backward && sizeOK
        let score = max(0, min(100, Int(100 - forward * 5)))
        return (ok, score)
    }
}

/// Reads kana aloud with the system Japanese voice.
enum Speaker {
    private static let synthesizer = AVSpeechSynthesizer()

    static func say(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "ja-JP")
        utterance.rate = 0.4
        synthesizer.speak(utterance)
    }
}
