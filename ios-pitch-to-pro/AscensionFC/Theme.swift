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
    static let canvas = Color(hex: 0x0A1233)
    static let surface = Color(hex: 0x16215A)
    static let surfaceHigh = Color(hex: 0x223080)
    static let text = Color(hex: 0xF4F6FF)
    static let secondary = Color(hex: 0xA3B0E0)
    static let accent = Color(hex: 0xFFC933)
    static let danger = Color(hex: 0xFF5C6C)
    static let turquoise = Color(hex: 0x1ED6C8)
    static let blue = Color(hex: 0x4DA3FF)
    static let purple = Color(hex: 0xA55CFF)
    static let pink = Color(hex: 0xFF5FA2)
    static let orange = Color(hex: 0xFF9F3A)
    static let green = Color(hex: 0x3DDC84)
    static let gold = LinearGradient(colors: [Color(hex: 0xFFE27A), Color(hex: 0xFFB81F)], startPoint: .top, endPoint: .bottom)
    static let blueGlow = LinearGradient(colors: [Color(hex: 0x6EB8FF), Color(hex: 0x2F6FE0)], startPoint: .top, endPoint: .bottom)
    static let radius: CGFloat = 20
}

/// Couleur de jauge d'énergie / forme physique, partagée entre la préparation
/// avant match et les moments clés : vert en forme, orange fatigué, rouge épuisé.
func energyColor(_ energy: Int) -> Color {
    energy >= 55 ? Theme.green : (energy >= 30 ? Theme.orange : Theme.danger)
}

func energyStatus(_ energy: Int) -> String {
    energy >= 75 ? "En pleine forme" : (energy >= 50 ? "Un peu fatigué" : (energy >= 30 ? "Fatigué" : "Épuisé"))
}

struct CardStyle: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: [Theme.surfaceHigh.opacity(0.9), Theme.surface], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .strokeBorder(Theme.blue.opacity(0.28), lineWidth: 1)
            )
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(CardStyle(padding: padding)) }
}

struct PrimaryButtonStyle: ButtonStyle {
    var enabled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(hex: 0x0B1410))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                Capsule().fill(enabled ? AnyShapeStyle(Theme.gold) : AnyShapeStyle(Theme.secondary.opacity(0.4)))
            )
            .overlay(Capsule().strokeBorder(Color.white.opacity(enabled ? 0.45 : 0), lineWidth: 1.5))
            .shadow(color: enabled ? Theme.accent.opacity(0.35) : .clear, radius: 10, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.title3.weight(.bold))
            .foregroundStyle(Theme.text)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension Attr {
    /// Une couleur par attribut, reprise partout (Carrière, Entraînement, Semaine).
    var color: Color {
        switch self {
        case .speed: Theme.green
        case .shot: Theme.pink
        case .pass: Theme.orange
        case .physical: Theme.purple
        }
    }
}

struct AttributeBar: View {
    let label: String
    let value: Int
    var color: Color? = nil
    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(color ?? Theme.text)
                .frame(width: 84, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule().fill(color.map { AnyShapeStyle(LinearGradient(colors: [$0.opacity(0.7), $0], startPoint: .leading, endPoint: .trailing)) } ?? AnyShapeStyle(Theme.blueGlow))
                        .frame(width: geo.size.width * CGFloat(min(max(value, 0), 100)) / 100)
                        .shadow(color: (color ?? Theme.blue).opacity(0.5), radius: 4)
                }
            }
            .frame(height: 8)
            Text("\(value)")
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(Theme.text)
                .frame(width: 32, alignment: .trailing)
        }
    }
}

func euros(_ value: Int) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.groupingSeparator = "\u{202F}"
    f.maximumFractionDigits = 0
    return (f.string(from: NSNumber(value: value)) ?? "\(value)") + " €"
}
