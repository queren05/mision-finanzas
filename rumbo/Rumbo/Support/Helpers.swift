import SwiftUI
import UIKit

// MARK: - Colores

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        if s.count == 3 {
            let r = (v >> 8) & 0xF, g = (v >> 4) & 0xF, b = v & 0xF
            self.init(red: Double(r * 17) / 255, green: Double(g * 17) / 255, blue: Double(b * 17) / 255)
        } else {
            self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
        }
    }
    static let income = Color(red: 0.29, green: 0.84, blue: 0.56)
    static let expense = Color.primary
    static let negative = Color(red: 1.0, green: 0.42, blue: 0.42)
    static var cardBG: Color {
        guard Look.shared.s.amoled else { return Color(.secondarySystemGroupedBackground) }
        return Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.08, alpha: 1) : .secondarySystemGroupedBackground })
    }
}

let palette = ["#b39cff", "#e4b3cb", "#8fb4ff", "#6fd49b", "#f0c46a", "#ff9f7a", "#b39cff", "#62cfd0", "#ff8686", "#c3d36a", "#d9a0f5", "#7ac8ff", "#f59fc4", "#a9b3c2"]

// MARK: - Vibraciones

enum Haptic {
    static func tap() { if Look.shared.s.haptics { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
    static func soft() { if Look.shared.s.haptics { UIImpactFeedbackGenerator(style: .soft).impactOccurred() } }
    static func heavy() { if Look.shared.s.haptics { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() } }
    static func success() { if Look.shared.s.haptics { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
    static func warning() { if Look.shared.s.haptics { UINotificationFeedbackGenerator().notificationOccurred(.warning) } }
    static func select() { if Look.shared.s.haptics { UISelectionFeedbackGenerator().selectionChanged() } }
}

// MARK: - Botones que se hunden al pulsarlos

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.94
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

extension View {
    /// tarjeta redondeada sobre el fondo agrupado
    func card(_ padding: CGFloat = 16) -> some View { modifier(CardBackground(padding: padding)) }
}

/// círculo con el emoji de la categoría o la cuenta
struct IconBubble: View {
    var icon: String
    var color: String
    var size: CGFloat = 44
    var body: some View {
        Text(icon)
            .font(.system(size: size * 0.48))
            .frame(width: size, height: size)
            .background(Color(hex: color).opacity(0.22), in: Circle())
            .overlay(Circle().strokeBorder(Color(hex: color).opacity(0.35), lineWidth: 1))
    }
}

// MARK: - Dinero

enum Money {
    private static let f: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }()
    static func eur(_ v: Double) -> String { (f.string(from: NSNumber(value: v)) ?? "0,00") + " €" }
    static func num(_ v: Double) -> String { f.string(from: NSNumber(value: v)) ?? "0,00" }
    /// «23,40» o «23.40» → 23.4
    static func parse(_ s: String) -> Double? {
        let t = s.replacingOccurrences(of: "€", with: "").replacingOccurrences(of: " ", with: "")
        let n = t.contains(",") ? t.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".") : t
        return Double(n)
    }
}
