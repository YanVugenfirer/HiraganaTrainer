import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

enum Theme {
    static let paper = Color(hex: 0xF3F4F0)
    static let card = Color.white
    static let ink = Color(hex: 0x16181D)
    static let muted = Color(hex: 0x5B606B)
    static let line = Color(hex: 0xD9DCD6)
    static let guide = Color(hex: 0xDADDD7)
    static let indigo = Color(hex: 0x2B3A8C)
    static let indigoDark = Color(hex: 0x1E2A6B)
    static let indigoTint = Color(hex: 0xE4E7F5)
    static let indigoSoft = Color(hex: 0x8F9BDB)
    static let vermilion = Color(hex: 0xC4361F)
    static let orange = Color(hex: 0xB4530A)
    static let orangeText = Color(hex: 0x7A3606)
    static let orangeTint = Color(hex: 0xFBE9DD)
}

extension Font {
    static func kana(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold) }
    static func heading(_ size: CGFloat) -> Font { .system(size: size, weight: .bold) }
}

struct PrimaryButton: ButtonStyle {
    var color: Color = Theme.indigo
    var textColor: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(textColor)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(color.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct OutlineButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Theme.indigo)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Theme.indigoTint.opacity(configuration.isPressed ? 1 : 0), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.indigo, lineWidth: 1.5))
    }
}

struct Pill: View {
    let text: String
    var background: Color = Theme.indigoTint
    var foreground: Color = Theme.indigoDark

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(background, in: Capsule())
    }
}

extension View {
    /// White rounded card with a hairline border.
    func cardStyle(radius: CGFloat = 16) -> some View {
        self
            .background(Theme.card, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.line, lineWidth: 1))
    }
}

/// The red seal used for daily stamps and row seals.
struct SealView: View {
    var text: String? = nil
    var earned = true
    var size: CGFloat = 44
    var tilt: Double = -8

    var body: some View {
        ZStack {
            if earned {
                Circle().fill(Color.white)
                Circle().stroke(Theme.vermilion, lineWidth: size * 0.06)
            } else {
                Circle().stroke(Color(hex: 0x9EA39A), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
            }
            if let text {
                Text(text)
                    .font(.kana(size * 0.45))
                    .foregroundStyle(earned ? Theme.vermilion : Theme.muted)
            } else if earned {
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.4, weight: .bold))
                    .foregroundStyle(Theme.vermilion)
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(earned ? tilt : 0))
    }
}
