import SwiftUI

/// El anillo abierto de Caudal: es la C del icono y también el medidor (lo que queda se pinta sobre la pista).
struct CArc: Shape {
    /// 0…1 de la C que se dibuja, empezando por arriba
    var value: Double = 1
    var line: CGFloat
    /// medio hueco de la derecha, en grados
    static let gap = 47.0
    var animatableData: Double { get { value } set { value = newValue } }

    func path(in r: CGRect) -> Path {
        let v = min(1, max(0, value))
        guard v > 0.001 else { return Path() }
        var p = Path()
        p.addArc(center: CGPoint(x: r.midX, y: r.midY), radius: min(r.width, r.height) / 2 - line / 2,
                 startAngle: .degrees(-CArc.gap), endAngle: .degrees(-CArc.gap - (360 - CArc.gap * 2) * v), clockwise: true)
        return p.strokedPath(StrokeStyle(lineWidth: line, lineCap: .round))
    }
}

/// anillo con la moneda en el hueco y lo que se quiera en el centro
struct CoinRing<Center: View>: View {
    var value: Double
    var size: CGFloat
    var color: Color
    var track: Color
    var coin: Color
    @ViewBuilder var center: () -> Center

    var body: some View {
        let line = size * 0.12
        ZStack {
            CArc(line: line).fill(track)
            CArc(value: value, line: line).fill(color)
            Circle().fill(coin).frame(width: line * 1.15, height: line * 1.15).offset(x: size / 2 - line / 2)
            center().frame(width: size * 0.68)
        }
        .frame(width: size, height: size)
    }
}

/// la marca suelta: C y moneda
struct Marca: View {
    var size: CGFloat = 40
    var ink: Color
    var coin: Color
    var body: some View {
        let line = size * 0.2
        ZStack {
            CArc(line: line).fill(ink)
            Circle().fill(coin).frame(width: line * 1.15, height: line * 1.15).offset(x: size / 2 - line / 2)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
