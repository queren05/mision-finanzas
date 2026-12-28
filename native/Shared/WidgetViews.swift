import SwiftUI

// MARK: - Widgets (también se enseñan dentro de la app, en Más → Widgets)

/// enlaces que abren la app en el sitio justo
enum WLink {
    static let new = URL(string: "caudal://nuevo")!
    static func tab(_ t: String) -> URL { URL(string: "caudal://tab/\(t)")! }
}

enum WFondo: String, CaseIterable { case noche, negro, color, claro }
enum WTam { case s, m, l }

/// colores según el fondo elegido
struct WTema {
    var bg: LinearGradient, ink: Color, sub: Color, main: Color, track: Color, good: Color, bad: Color, tile: Color
    var hide = false
    private var mono = false
    /// el elegido para ese widget
    init(_ kind: String, _ d: WidgetData?) {
        let l = d?.looks?[kind] ?? WLook()
        self.init(WFondo(rawValue: l.fondo) ?? .noche, l.color.isEmpty ? d?.accent ?? "#F2AFCB" : l.color, hide: l.hide)
    }
    init(_ f: WFondo, _ hex: String, hide: Bool = false) {
        self.hide = hide; mono = f == .color
        let c = Color(wHex: hex), dark = WTema.shade(hex, 0.17), darker = WTema.shade(hex, 0.07)
        func g(_ a: Color, _ b: Color) -> LinearGradient { LinearGradient(colors: [a, b], startPoint: .topLeading, endPoint: .bottomTrailing) }
        switch f {
        case .noche: bg = g(dark, darker); ink = .white; sub = .white.opacity(0.62); main = c; track = .white.opacity(0.12); good = Color(wHex: "#5FE3A1"); bad = Color(wHex: "#FF7B72"); tile = .white.opacity(0.07)
        case .negro: bg = g(.black, .black); ink = .white; sub = .white.opacity(0.6); main = .white; track = .white.opacity(0.16); good = Color(wHex: "#5FE3A1"); bad = Color(wHex: "#FF7B72"); tile = .white.opacity(0.1)
        case .color: let k = WTema.shade(hex, 0.13); bg = g(c, c); ink = k; sub = k.opacity(0.7); main = k; track = k.opacity(0.17); good = k; bad = Color(wHex: "#A3121C"); tile = k.opacity(0.09)
        case .claro: let k = Color(wHex: "#17131B"); bg = g(Color(wHex: "#FBF9FA"), Color(wHex: "#F1ECEF")); ink = k; sub = k.opacity(0.6); main = k; track = k.opacity(0.1); good = Color(wHex: "#137A46"); bad = Color(wHex: "#C22E2A"); tile = k.opacity(0.055)
        }
    }
    /// el mismo tono, mucho más oscuro
    static func shade(_ hex: String, _ k: Double) -> Color {
        var v: UInt64 = 0; Scanner(string: hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))).scanHexInt64(&v)
        return Color(red: Double((v >> 16) & 0xff) / 255 * k, green: Double((v >> 8) & 0xff) / 255 * k, blue: Double(v & 0xff) / 255 * k)
    }
    /// el color de una categoría o cuenta; con fondo de color, un tono de la tinta según su puesto
    func part(_ hex: String, _ i: Int) -> Color { mono ? ink.opacity(max(0.2, 1 - Double(i) * 0.17)) : Color(wHex: hex) }
    /// cifra sin el símbolo, para las filas estrechas
    func num(_ v: Double) -> String { hide ? "•••" : WMoney.whole(v).replacingOccurrences(of: " €", with: "") }
    func eur(_ v: Double, cents: Bool = true) -> String { hide ? "•••" : cents ? WMoney.eur(v) : WMoney.whole(v) }
}

// MARK: piezas

/// etiqueta pequeña y cifra grande
private struct Hero: View {
    var t: WTema, label: String, value: Double, size: CGFloat = 32, bad = false
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).font(.system(size: 13, weight: .semibold)).foregroundStyle(t.sub).lineLimit(1).minimumScaleFactor(0.8)
            Text(t.eur(value)).font(.system(size: size, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(bad ? t.bad : t.ink).lineLimit(1).minimumScaleFactor(0.5)
        }
        .fixedSize(horizontal: false, vertical: true).layoutPriority(2)
    }
}

/// los siete días con su importe encima si cabe
private struct Bars: View {
    var t: WTema, d: WidgetData, amounts = false
    var body: some View {
        let v = d.weekDays ?? Array(repeating: 0, count: 7), cap = (d.weekBudget ?? 0) / 7, top = max(v.max() ?? 0, cap * 1.2, 0.01), now = WDay.weekday
        HStack(alignment: .bottom, spacing: amounts ? 7 : 5) {
            ForEach(0..<7, id: \.self) { i in
                VStack(spacing: 3) {
                    if amounts { Text(v[i] > 0 ? t.eur(v[i], cents: false).replacingOccurrences(of: " €", with: "") : " ").font(.system(size: 10, weight: .semibold)).monospacedDigit().foregroundStyle(t.sub).lineLimit(1).minimumScaleFactor(0.6) }
                    GeometryReader { g in
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 5, style: .continuous).fill(t.track)
                            if v[i] > 0 { RoundedRectangle(cornerRadius: 5, style: .continuous).fill(v[i] > cap * 1.5 && cap > 0 ? t.bad : t.main).frame(height: max(5, g.size.height * min(1, v[i] / top))) }
                        }
                    }
                    Text(["L", "M", "X", "J", "V", "S", "D"][i]).font(.system(size: 10, weight: i == now ? .heavy : .medium)).foregroundStyle(i == now ? t.ink : t.sub)
                }
                .opacity(i > now ? 0.55 : 1)
            }
        }
    }
}

/// trozos de colores en una sola barra
private struct Split: View {
    var parts: [(Color, Double)], height: CGFloat = 12
    var body: some View {
        let total = max(parts.reduce(0) { $0 + $1.1 }, 0.01)
        GeometryReader { g in
            HStack(spacing: 2) {
                ForEach(parts.indices, id: \.self) { i in Capsule().fill(parts[i].0).frame(width: max(4, (g.size.width - 2 * CGFloat(parts.count - 1)) * parts[i].1 / total)) }
            }
        }
        .frame(height: height).clipShape(Capsule())
    }
}

private struct Line: View {
    var t: WTema, values: [Double], fill = true
    var body: some View {
        GeometryReader { g in
            let lo = values.min() ?? 0, hi = values.max() ?? 1, r = max(hi - lo, 0.01), n = max(values.count - 1, 1)
            let pt = values.indices.map { CGPoint(x: g.size.width * CGFloat($0) / CGFloat(n), y: 4 + (g.size.height - 8) * (1 - (values[$0] - lo) / r)) }
            if let f = pt.first, let l = pt.last {
                if fill { Path { p in p.move(to: CGPoint(x: f.x, y: g.size.height)); pt.forEach { p.addLine(to: $0) }; p.addLine(to: CGPoint(x: l.x, y: g.size.height)); p.closeSubpath() }.fill(LinearGradient(colors: [t.main.opacity(0.32), t.main.opacity(0)], startPoint: .top, endPoint: .bottom)) }
                Path { p in p.move(to: f); pt.dropFirst().forEach { p.addLine(to: $0) } }.stroke(t.main, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                Circle().fill(t.ink).frame(width: 7, height: 7).position(l)
            }
        }
    }
}

private struct Fila: View {
    var t: WTema, icon = "", dot: Color? = nil, name: String, value: String, color: Color? = nil, size: CGFloat = 13
    var body: some View {
        HStack(spacing: 7) {
            if let dot { RoundedRectangle(cornerRadius: 3, style: .continuous).fill(dot).frame(width: 9, height: 9) }
            if !icon.isEmpty { Text(icon).font(.system(size: size)) }
            Text(name).font(.system(size: size, weight: .medium)).foregroundStyle(t.ink.opacity(0.85)).lineLimit(1)
            Spacer(minLength: 4)
            Text(value).font(.system(size: size, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(color ?? t.ink).lineLimit(1).minimumScaleFactor(0.75)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// dato en su casilla
private struct Tile: View {
    var t: WTema, label: String, value: String, color: Color? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 11, weight: .medium)).foregroundStyle(t.sub).lineLimit(1).minimumScaleFactor(0.8)
            Text(value).font(.system(size: 16, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(color ?? t.ink).lineLimit(1).minimumScaleFactor(0.6)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 10).padding(.vertical, 7).frame(maxWidth: .infinity, alignment: .leading)
        .background(t.tile, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }
}

private struct Plus: View {
    var t: WTema
    var body: some View {
        Link(destination: WLink.new) { Image(systemName: "plus").font(.system(size: 15, weight: .heavy)).foregroundStyle(t.main).frame(width: 32, height: 32).background(t.track, in: Circle()) }
    }
}

private func change(_ t: WTema, _ now: Double, _ before: Double?) -> (String, Color)? {
    guard let b = before, b > 1 else { return nil }
    let p = Int(((now / b - 1) * 100).rounded())
    return (p == 0 ? "igual" : "\(p > 0 ? "+" : "−")\(abs(p)) %", p <= 0 ? t.good : t.bad)
}

// MARK: Semana

struct WSemana: View {
    var d: WidgetData, t: WTema, size: WTam
    var body: some View {
        let b = d.weekBudget ?? 0, s = d.weekSpent ?? 0, left = b - s, dias = d.daysLeft ?? 1, over = left < 0
        let hero = Hero(t: t, label: b <= 0 ? "Esta semana" : over ? "Te has pasado" : "Te quedan", value: b <= 0 ? s : abs(left), size: size == .s ? 30 : 34, bad: over && b > 0)
        let foot = b <= 0 ? "gastado" : over ? "de \(t.eur(b, cents: false))" : dias == 1 ? "para hoy" : "\(t.eur(d.perDay ?? 0)) al día"
        switch size {
        case .s:
            VStack(alignment: .leading, spacing: 2) {
                hero
                Text(foot).font(.system(size: 13, weight: .semibold)).foregroundStyle(t.main).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 4)
                Bars(t: t, d: d).frame(height: 56)
            }
        case .m:
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    hero
                    Text(foot).font(.system(size: 13, weight: .semibold)).foregroundStyle(t.main).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 4)
                    HStack(spacing: 6) { Tile(t: t, label: "Hoy", value: t.eur(d.today ?? 0, cents: false)); Tile(t: t, label: "Semana", value: t.eur(s, cents: false)) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Bars(t: t, d: d, amounts: true).frame(maxWidth: .infinity)
            }
        case .l:
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) { hero; Text(foot).font(.system(size: 13, weight: .semibold)).foregroundStyle(t.main) }
                    Spacer(minLength: 0); Plus(t: t)
                }
                Bars(t: t, d: d, amounts: true).frame(height: 82)
                HStack(spacing: 6) {
                    Tile(t: t, label: "Hoy", value: t.eur(d.today ?? 0)); Tile(t: t, label: "Tope", value: t.eur(b, cents: false))
                    if let c = change(t, s, d.lastWeek) { Tile(t: t, label: "Semana pasada", value: c.0, color: c.1) } else { Tile(t: t, label: "Quedan", value: "\(dias) \(dias == 1 ? "día" : "días")") }
                }
                VStack(spacing: 7) { ForEach(d.recent.prefix(3), id: \.self) { m in Fila(t: t, icon: m.icon, name: m.title, value: t.eur(m.amount), color: m.amount > 0 ? t.good : nil) } }
                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: Ahorro

struct WAhorro: View {
    var d: WidgetData, t: WTema, size: WTam
    var body: some View {
        let kept = max(0, d.saveKept ?? 0), goal = d.saveTarget ?? d.paySave ?? 0, year = d.yearSaved ?? 0, yg = d.yearGoal ?? 0
        let waiting = d.saveKept == nil, bad = !waiting && kept < goal - 0.5
        let ring = CoinRing(value: goal > 0 ? kept / goal : 0, size: size == .s ? 134 : 128, color: bad ? t.bad : t.main, track: t.track, coin: t.ink) {
            VStack(spacing: 0) {
                Text(t.eur(waiting ? goal : kept, cents: false)).font(.system(size: 21, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(t.ink).lineLimit(1).minimumScaleFactor(0.5)
                Text(waiting ? (d.payDate.map { "el \(WDay.short($0))" } ?? "por guardar") : bad ? "faltan \(t.eur(goal - kept, cents: false))" : "guardados").font(.system(size: 11, weight: .semibold)).foregroundStyle(bad ? t.bad : t.sub).lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        if size == .s { ring.frame(maxWidth: .infinity, maxHeight: .infinity) }
        else {
            HStack(spacing: 18) {
                ring
                VStack(alignment: .leading, spacing: 8) {
                    Hero(t: t, label: "En total", value: year, size: 26)
                    VStack(alignment: .leading, spacing: 4) {
                        GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(t.track); Capsule().fill(t.main).frame(width: max(8, g.size.width * min(1, yg > 0 ? year / yg : 0))) } }.frame(height: 8)
                        Text("Meta del año: \(t.eur(yg, cents: false))").font(.system(size: 11, weight: .medium)).foregroundStyle(t.sub).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 0)
                    if let p = d.payDate { Fila(t: t, name: "Nómina, \(WDay.short(p))", value: "+\(t.eur(d.paySave ?? 0, cents: false))", color: t.good, size: 12) }
                }
            }
        }
    }
}

// MARK: Cuentas

struct WCuentas: View {
    var d: WidgetData, t: WTema, size: WTam
    var body: some View {
        let s = d.series ?? [], diff = (s.last ?? 0) - (s.first ?? 0), acc = d.accounts.filter { abs($0.value) > 0.004 || size != .s }
        let parts = d.accounts.enumerated().filter { $0.element.value > 0.5 }.map { (t.part($0.element.color, $0.offset), $0.element.value) }
        let dot: (WidgetData.Acc) -> Color = { a in t.part(a.color, d.accounts.firstIndex(of: a) ?? 0) }
        let delta = Text("\(diff >= 0 ? "+" : "−")\(t.eur(abs(diff), cents: false)) en 30 días").font(.system(size: 12, weight: .semibold)).foregroundStyle(diff >= 0 ? t.good : t.bad).lineLimit(1).minimumScaleFactor(0.7)
        switch size {
        case .s:
            VStack(alignment: .leading, spacing: 5) {
                Hero(t: t, label: "En total", value: d.netWorth, size: 26)
                Split(parts: parts, height: 9)
                Spacer(minLength: 0)
                ForEach(acc.prefix(3), id: \.self) { a in Fila(t: t, dot: dot(a), name: a.name, value: t.num(a.value), size: 12) }
            }
        case .m:
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 2) { Hero(t: t, label: "En total", value: d.netWorth, size: 28); delta; Line(t: t, values: s).padding(.top, 4) }.frame(maxWidth: .infinity)
                VStack(spacing: 0) { ForEach(acc.prefix(4), id: \.self) { a in Fila(t: t, dot: dot(a), name: a.name, value: t.eur(a.value, cents: false)).frame(maxHeight: .infinity) } }.frame(maxWidth: .infinity)
            }
        case .l:
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) { VStack(alignment: .leading, spacing: 2) { Hero(t: t, label: "En total", value: d.netWorth, size: 36); delta }; Spacer(minLength: 0); Plus(t: t) }
                Line(t: t, values: s).frame(minHeight: 40, maxHeight: 74)
                Split(parts: parts)
                VStack(spacing: 9) { ForEach(acc.prefix(4), id: \.self) { a in Fila(t: t, dot: dot(a), name: a.name, value: t.eur(a.value), size: 14) } }
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    Tile(t: t, label: "Efectivo", value: t.eur(d.cash, cents: false)); Tile(t: t, label: "Inversiones", value: t.eur(d.invest, cents: false))
                    if let b = d.debts, abs(b) > 0.5 { Tile(t: t, label: b < 0 ? "Debes" : "Te deben", value: t.eur(abs(b), cents: false), color: b < 0 ? t.bad : t.good) }
                }
            }
        }
    }
}

// MARK: Gastos

struct WGastos: View {
    var d: WidgetData, t: WTema, size: WTam
    var body: some View {
        let parts = d.cats.enumerated().map { (t.part($0.element.color, $0.offset), $0.element.total) }
        let dot: (WidgetData.Cat) -> Color = { c in t.part(c.color, d.cats.firstIndex(of: c) ?? 0) }
        let ch = change(t, d.spent, d.lastMonth)
        let hero = Hero(t: t, label: d.month, value: d.spent, size: size == .s ? 26 : size == .m ? 28 : 36)
        let cmp = Group { if let ch { Text("\(ch.0) que el mes pasado").font(.system(size: 12, weight: .semibold)).foregroundStyle(ch.1).lineLimit(1).minimumScaleFactor(0.6) } }
        switch size {
        case .s:
            VStack(alignment: .leading, spacing: 5) {
                hero; Split(parts: parts, height: 9); Spacer(minLength: 0)
                ForEach(d.cats.prefix(3), id: \.self) { c in Fila(t: t, dot: dot(c), name: c.name, value: t.num(c.total), size: 12) }
            }
        case .m:
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    hero; cmp; Spacer(minLength: 4)
                    HStack(spacing: 6) { Tile(t: t, label: "Ingresado", value: t.eur(d.earned, cents: false)); Plus(t: t) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 0) {
                    Split(parts: parts, height: 9).padding(.bottom, 4)
                    ForEach(d.cats.prefix(4), id: \.self) { c in Fila(t: t, dot: dot(c), name: c.name, value: t.eur(c.total, cents: false)).frame(maxHeight: .infinity) }
                }
                .frame(maxWidth: .infinity)
            }
        case .l:
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) { VStack(alignment: .leading, spacing: 2) { hero; cmp }; Spacer(minLength: 0); Plus(t: t) }
                Split(parts: parts, height: 16)
                VStack(spacing: 8) { ForEach(d.cats.prefix((d.bills ?? []).isEmpty ? 6 : 5), id: \.self) { c in Fila(t: t, icon: c.icon, name: c.name, value: t.eur(c.total)) } }
                Spacer(minLength: 0)
                if let b = d.bills, !b.isEmpty {
                    Text("Próximos cargos").font(.system(size: 12, weight: .semibold)).foregroundStyle(t.sub)
                    VStack(spacing: 7) { ForEach(b.prefix(3), id: \.self) { x in Fila(t: t, name: "\(WDay.short(x.date)) · \(x.name)", value: t.eur(x.amount)) } }
                }
            }
        }
    }
}

// MARK: Inversiones

struct WInversiones: View {
    var d: WidgetData, t: WTema, size: WTam
    var body: some View {
        let ch = d.investChange ?? 0
        let hero = VStack(alignment: .leading, spacing: 2) {
            Hero(t: t, label: "Inversiones", value: d.invest, size: 28)
            Text("\(WMoney.pct(ch)) hoy").font(.system(size: 13, weight: .semibold)).foregroundStyle(ch >= 0 ? t.good : t.bad)
        }
        let rows = ForEach(d.positions.prefix(size == .s ? 2 : 4), id: \.self) { p in
            VStack(spacing: 1) {
                Fila(t: t, name: p.name, value: t.eur(p.value, cents: false), size: 12)
                if size != .s, let c = p.change { HStack { Spacer(); Text(WMoney.pct(c)).font(.system(size: 11, weight: .semibold)).foregroundStyle(c >= 0 ? t.good : t.bad) } }
            }
        }
        if size == .s { VStack(alignment: .leading, spacing: 6) { hero; Spacer(minLength: 0); rows } }
        else { HStack(spacing: 18) { VStack(alignment: .leading) { hero; Spacer(minLength: 0) }.frame(maxWidth: .infinity, alignment: .leading); VStack(spacing: 8) { rows; Spacer(minLength: 0) }.frame(maxWidth: .infinity) } }
    }
}

// MARK: Todo

struct WTodo: View {
    var d: WidgetData, t: WTema
    var body: some View {
        let b = d.weekBudget ?? 0, s = d.weekSpent ?? 0, left = b - s
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                CoinRing(value: b > 0 ? left / b : 0, size: 112, color: left < 0 ? t.bad : t.main, track: t.track, coin: t.ink) {
                    VStack(spacing: 0) {
                        Text(t.eur(abs(left), cents: false)).font(.system(size: 20, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(t.ink).lineLimit(1).minimumScaleFactor(0.5)
                        Text(left < 0 ? "de más" : "te quedan").font(.system(size: 11, weight: .semibold)).foregroundStyle(t.sub)
                    }
                }
                VStack(spacing: 6) {
                    HStack(spacing: 6) { Tile(t: t, label: "Hoy", value: t.eur(d.today ?? 0, cents: false)); Tile(t: t, label: "Al día", value: t.eur(d.perDay ?? 0, cents: false)) }
                    HStack(spacing: 6) {
                        Tile(t: t, label: "En total", value: t.eur(d.netWorth, cents: false))
                        if let k = d.saveKept { Tile(t: t, label: "Guardado", value: t.eur(k, cents: false), color: k < (d.saveTarget ?? 0) - 0.5 ? t.bad : t.good) } else { Tile(t: t, label: "Efectivo", value: t.eur(d.cash, cents: false)) }
                    }
                }
            }
            Split(parts: d.cats.enumerated().map { (t.part($0.element.color, $0.offset), $0.element.total) }, height: 10)
            HStack(spacing: 0) {
                Text("\(d.month): \(t.eur(d.spent, cents: false))").font(.system(size: 13, weight: .bold)).foregroundStyle(t.ink)
                Spacer()
                if let c = change(t, d.spent, d.lastMonth) { Text("\(c.0) que el mes pasado").font(.system(size: 12, weight: .semibold)).foregroundStyle(c.1) }
            }
            VStack(spacing: 8) { ForEach(d.recent.prefix((d.bills ?? []).isEmpty ? 5 : 4), id: \.self) { m in Fila(t: t, icon: m.icon, name: m.title, value: t.eur(m.amount), color: m.amount > 0 ? t.good : nil) } }
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                if let x = d.bills?.first { Tile(t: t, label: "\(x.name), \(WDay.short(x.date))", value: t.eur(x.amount)) }
                Spacer(minLength: 0); Plus(t: t)
            }
        }
    }
}

enum WDay {
    private static let iso: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"; return f }()
    private static let out: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "es_ES"); f.dateFormat = "d MMM"; return f }()
    static func short(_ s: String) -> String { iso.date(from: s).map { out.string(from: $0) } ?? s }
    /// 0 = lunes
    static var weekday: Int { (Calendar(identifier: .gregorian).component(.weekday, from: Date()) + 5) % 7 }
}
