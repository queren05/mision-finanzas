import SwiftUI

let gymColor = Color(hex: "#8cc2ff")

/// el cuerpo por músculos (dibujo de react-native-body-highlighter, MIT)
struct CuerpoDibujo {
    struct Zona: Identifiable { var id: String; var musculo: Musculo?; var path: Path; var boxes: [CGRect] }
    var frente: [Zona] = [], espalda: [Zona] = [], contorno: [Path] = []
    /// la parte del dibujo que ocupa el cuerpo
    static let box = CGRect(x: 44, y: 90, width: 636, height: 1266)

    static let shared: CuerpoDibujo = {
        struct J: Decodable { var frente: [String: [String]]; var espalda: [String: [String]]; var contorno: [String] }
        guard let u = Bundle.main.url(forResource: "cuerpo", withExtension: "json"), let d = try? Data(contentsOf: u), let j = try? JSONDecoder().decode(J.self, from: d) else { return CuerpoDibujo() }
        func zonas(_ l: [String: [String]]) -> [Zona] {
            l.sorted { $0.key < $1.key }.map { k, v in
                let ps = v.map(leer); var p = Path(); ps.forEach { p.addPath($0) }
                return Zona(id: k, musculo: Musculo.dibujo[k], path: p, boxes: ps.map(\.boundingRect))
            }
        }
        return CuerpoDibujo(frente: zonas(j.frente), espalda: zonas(j.espalda), contorno: j.contorno.map(leer))
    }()

    /// solo M, L, C y Z, con coordenadas absolutas
    private static func leer(_ s: String) -> Path {
        let t = s.split(separator: " "); var p = Path(), i = 0
        func pt(_ k: Int) -> CGPoint { CGPoint(x: Double(t[k]) ?? 0, y: Double(t[k + 1]) ?? 0) }
        while i < t.count {
            switch t[i] {
            case "M" where i + 2 < t.count: p.move(to: pt(i + 1)); i += 3
            case "L" where i + 2 < t.count: p.addLine(to: pt(i + 1)); i += 3
            case "C" where i + 6 < t.count: p.addCurve(to: pt(i + 5), control1: pt(i + 1), control2: pt(i + 3)); i += 7
            case "Z": p.closeSubpath(); i += 1
            default: i += 1
            }
        }
        return p
    }
}

private struct Trozo: Shape {
    var p: Path
    func path(in r: CGRect) -> Path {
        let b = CuerpoDibujo.box, k = min(r.width / b.width, r.height / b.height)
        return p.applying(CGAffineTransform(translationX: -b.midX, y: -b.midY).concatenating(CGAffineTransform(scaleX: k, y: k)).concatenating(CGAffineTransform(translationX: r.midX, y: r.midY)))
    }
}

struct CuerpoMapa: View {
    var back = false
    var color: (Musculo) -> Color
    var tap: ((Musculo) -> Void)? = nil

    var body: some View {
        let d = CuerpoDibujo.shared, l = back ? d.espalda : d.frente
        GeometryReader { g in
            ZStack {
                if d.contorno.count == 2 { Trozo(p: d.contorno[back ? 1 : 0]).fill(Color.primary.opacity(0.07)) }
                ForEach(l) { z in Trozo(p: z.path).fill(z.musculo.map(color) ?? Color.primary.opacity(0.1)) }
            }
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { t in if let tap, let m = cual(t.location, g.size, l) { tap(m) } }, including: tap == nil ? .none : .all)
        }
        .aspectRatio(CuerpoDibujo.box.width / CuerpoDibujo.box.height, contentMode: .fit)
        .accessibilityElement().accessibilityLabel(back ? "Cuerpo por detrás" : "Cuerpo por delante")
    }
    /// el músculo tocado o el más cercano (los brazos son estrechos)
    private func cual(_ t: CGPoint, _ s: CGSize, _ l: [CuerpoDibujo.Zona]) -> Musculo? {
        let b = CuerpoDibujo.box, k = min(s.width / b.width, s.height / b.height)
        let p = CGPoint(x: (t.x - s.width / 2) / k + b.midX, y: (t.y - s.height / 2) / k + b.midY)
        if let z = l.first(where: { $0.musculo != nil && $0.path.contains(p) }) { return z.musculo }
        func far(_ r: CGRect) -> CGFloat { hypot(max(r.minX - p.x, 0, p.x - r.maxX), max(r.minY - p.y, 0, p.y - r.maxY)) }
        let near = l.filter { $0.musculo != nil }.map { ($0.musculo, $0.boxes.map(far).min() ?? 999) }.min { $0.1 < $1.1 }
        return near.flatMap { $0.1 < 22 / k ? $0.0 : nil }
    }
}

/// por delante y por detrás
struct CuerpoDoble: View {
    var color: (Musculo) -> Color
    var height: CGFloat = 270
    var tap: ((Musculo) -> Void)? = nil
    var body: some View {
        HStack(spacing: 24) { CuerpoMapa(color: color, tap: tap); CuerpoMapa(back: true, color: color, tap: tap) }
            .frame(height: height).frame(maxWidth: .infinity)
    }
}

enum Calor {
    /// más vivo cuantas más series
    static func color(_ series: Double, full: Double = 12) -> Color { series <= 0 ? Color.primary.opacity(0.16) : gymColor.opacity(0.28 + 0.72 * min(1, series / full)) }
    /// lo principal, vivo; lo que ayuda, más suave
    static func color(_ m: Musculo, _ e: Ejercicio) -> Color { e.main.contains(m) ? gymColor : e.also.contains(m) ? gymColor.opacity(0.38) : Color.primary.opacity(0.14) }
}

/// dibujo del ejercicio: pasa del principio al final del movimiento
struct EjercicioDibujo: View {
    var e: Ejercicio
    var moves = false
    var body: some View {
        if e.pic.isEmpty { CuerpoMapa(back: [.gluteo, .femoral, .espalda, .lumbar].contains(e.main[0]), color: { Calor.color($0, e) }) }
        else if moves && Look.shared.motion {
            TimelineView(.periodic(from: .now, by: 1.1)) { t in
                let up = Int(t.date.timeIntervalSinceReferenceDate / 1.1) % 2 == 1
                ZStack { pic(0).opacity(up ? 0 : 1); pic(1).opacity(up ? 1 : 0) }.animation(.easeInOut(duration: 0.35), value: up)
            }
        } else { pic(0) }
    }
    @ViewBuilder private func pic(_ n: Int) -> some View {
        if let ui = UIImage(named: "ej-\(e.pic)-\(n).png") { Image(uiImage: ui).renderingMode(.template).resizable().scaledToFit().foregroundStyle(Color.primary) }
    }
}

/// miniatura cuadrada para las listas
struct EjercicioMini: View {
    var e: Ejercicio
    var size: CGFloat = 60
    var body: some View { EjercicioDibujo(e: e).padding(5).frame(width: size, height: size).background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)) }
}

func lista(_ l: [String]) -> String { l.count < 2 ? l.first ?? "" : l.dropLast().joined(separator: ", ") + " y " + l.last! }
func kilos(_ v: Double) -> String { v == v.rounded() ? "\(Int(v))" : String(format: "%.2f", v).replacingOccurrences(of: ".", with: ",").replacingOccurrences(of: "0$", with: "", options: .regularExpression) }
