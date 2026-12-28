import SwiftUI

// MARK: - Widget a medida: qué enseña, cómo y con qué colores

enum WQue: String, CaseIterable { case semana, ahorro, cuentas, gastos, inversiones }
enum WComo: String, CaseIterable { case anillo, barras, numero }
enum WFondo: String, CaseIterable { case oscuro, color, claro }

/// los colores que salen del fondo elegido
struct WTema {
    var bg: Color, ink: Color, fuerte: Color, pista: Color, moneda: Color
    init(_ fondo: WFondo, _ hex: String) {
        let c = Color(wHex: hex)
        switch fondo {
        case .oscuro: bg = Color(wHex: "#17131B"); ink = .white; fuerte = c; pista = .white.opacity(0.13); moneda = .white
        case .color: bg = c; ink = Color(wHex: "#1D1220"); fuerte = Color(wHex: "#1D1220"); pista = Color(wHex: "#1D1220").opacity(0.16); moneda = .white
        case .claro: bg = Color(wHex: "#F8F5F6"); ink = Color(wHex: "#1D1220"); fuerte = Color(wHex: "#1D1220"); pista = Color(wHex: "#1D1220").opacity(0.1); moneda = c
        }
    }
}

/// lo mismo para cualquier contenido: un título, una cifra, cuánto va lleno, las barras y la lista
struct WDatos {
    struct Fila: Identifiable { var id: Int; var icono: String; var nombre: String; var valor: Double }
    var titulo: String, valor: Double, pie: String
    var nivel: Double? = nil
    var barras: [(String, Double)] = []
    var filas: [Fila] = []
    var mal = false

    init(_ q: WQue, _ d: WidgetData) {
        func filas(_ l: [(String, String, Double)]) -> [Fila] { l.enumerated().map { Fila(id: $0.offset, icono: $0.element.0, nombre: $0.element.1, valor: $0.element.2) } }
        switch q {
        case .semana:
            let b = d.weekBudget ?? 0, s = d.weekSpent ?? 0, dias = d.daysLeft ?? 0
            titulo = b - s < 0 ? "Te has pasado" : "Te quedan"
            valor = abs(b - s); mal = b - s < 0
            pie = b <= 0 ? "Sin plan" : mal ? "de \(WMoney.eur(b))" : "\(WMoney.eur(d.perDay ?? 0)) al día"
            nivel = b > 0 ? (b - s) / b : 0
            barras = zip(["L", "M", "X", "J", "V", "S", "D"], d.weekDays ?? Array(repeating: 0, count: 7)).map { ($0, $1) }
            self.filas = filas([("", "Gastado", s), ("", "Al día", d.perDay ?? 0), ("", dias == 1 ? "Queda 1 día" : "Quedan \(dias) días", b)])
        case .ahorro:
            let k = d.saveKept ?? 0, t = d.saveTarget ?? 0
            titulo = "Guardado"; valor = k; mal = t > 0 && k < t - 0.5
            pie = t > 0 ? "de \(WMoney.eur(t))" : "Esperando la nómina"
            nivel = t > 0 ? k / t : 0
            self.filas = filas([("", "Efectivo", d.cash), ("", "Inversiones", d.invest), ("", "Total", d.netWorth)])
        case .cuentas:
            titulo = "En total"; valor = d.netWorth; pie = "Efectivo \(WMoney.eur(d.cash))"
            nivel = d.netWorth > 0 ? d.cash / d.netWorth : 0
            barras = d.accounts.prefix(4).map { (String($0.name.prefix(3)), max(0, $0.value)) }
            self.filas = filas(d.accounts.prefix(4).map { ($0.icon, $0.name, $0.value) })
        case .gastos:
            titulo = "Gastado en \(d.month.lowercased())"; valor = d.spent
            pie = d.budget > 0 ? "de \(WMoney.eur(d.budget))" : "Ingresos \(WMoney.eur(d.earned))"
            nivel = d.budget > 0 ? d.spent / d.budget : 0; mal = d.budget > 0 && d.spent > d.budget
            barras = d.cats.prefix(4).map { ($0.icon, $0.total) }
            self.filas = filas(d.cats.prefix(4).map { ($0.icon, $0.name, $0.total) })
        case .inversiones:
            titulo = "Inversiones"; valor = d.invest; pie = d.investChange.map { WMoney.pct($0) + " hoy" } ?? "Sin precio de hoy"
            nivel = d.netWorth > 0 ? d.invest / d.netWorth : 0
            barras = d.positions.prefix(4).map { (String($0.name.prefix(3)), $0.value) }
            self.filas = filas(d.positions.prefix(4).map { ("", $0.name, $0.value) })
        }
    }
}

struct WPropio: View {
    var d: WidgetData
    var que: WQue = .semana
    var como: WComo = .anillo
    var tema: WTema
    var ocultar = false
    var ancho = false

    private func eur(_ v: Double) -> String { ocultar ? "•••• €" : WMoney.eur(v) }
    private func pie(_ x: WDatos) -> String { ocultar && x.pie.contains("€") ? " " : x.pie }

    var body: some View {
        let x = WDatos(que, d)
        HStack(spacing: 18) {
            Group {
                switch como {
                case .anillo: anillo(x)
                case .barras: if x.barras.isEmpty { numero(x) } else { barras(x) }
                case .numero: numero(x)
                }
            }
            .frame(maxWidth: ancho ? 134 : .infinity, maxHeight: .infinity)
            if ancho { lista(x) }
        }
        .foregroundStyle(tema.ink)
    }

    private func color(_ x: WDatos) -> Color { x.mal ? Color(wHex: "#E5484D") : tema.fuerte }

    private func anillo(_ x: WDatos) -> some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            CoinRing(value: x.nivel ?? 1, size: s, color: color(x), track: tema.pista, coin: tema.moneda) {
                VStack(spacing: 0) {
                    Text(x.titulo).font(.system(size: 10, weight: .semibold)).opacity(0.7).lineLimit(1).minimumScaleFactor(0.6)
                    Text(eur(x.valor)).font(.system(size: 20, weight: .bold, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.45)
                    Text(pie(x)).font(.system(size: 9, weight: .medium)).opacity(0.7).lineLimit(1).minimumScaleFactor(0.6)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
    }

    private func cifra(_ x: WDatos, _ size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(x.titulo).font(.system(size: 12, weight: .semibold)).opacity(0.7).lineLimit(1).minimumScaleFactor(0.7)
            Text(eur(x.valor)).font(.system(size: size, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(x.mal ? color(x) : tema.ink)
                .lineLimit(1).minimumScaleFactor(0.45)
        }
    }

    private func barras(_ x: WDatos) -> some View {
        let top = max(x.barras.map(\.1).max() ?? 0, 0.01)
        return VStack(alignment: .leading, spacing: 8) {
            cifra(x, 24)
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(x.barras.indices, id: \.self) { i in
                    VStack(spacing: 3) {
                        GeometryReader { g in
                            ZStack(alignment: .bottom) {
                                Capsule().fill(tema.pista)
                                if x.barras[i].1 > 0 { Capsule().fill(color(x)).frame(height: max(6, g.size.height * x.barras[i].1 / top)) }
                            }
                        }
                        Text(x.barras[i].0).font(.system(size: 9, weight: .semibold)).opacity(0.7).lineLimit(1)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func numero(_ x: WDatos) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Marca(size: 24, ink: tema.fuerte, coin: tema.moneda)
            Spacer(minLength: 0)
            cifra(x, 32)
            Text(pie(x)).font(.system(size: 12, weight: .medium)).opacity(0.7).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func lista(_ x: WDatos) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(x.filas.prefix(4)) { f in
                HStack(spacing: 6) {
                    if !f.icono.isEmpty { Text(f.icono).font(.system(size: 13)) }
                    Text(f.nombre).font(.system(size: 13, weight: .medium)).opacity(0.75).lineLimit(1)
                    Spacer(minLength: 4)
                    Text(eur(f.valor)).font(.system(size: 13, weight: .bold, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}
