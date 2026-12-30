import Foundation

/// Plan de ahorro: un tope a la semana en la cuenta de gastar y una parte de cada nómina que no se toca.
struct SavingPlan: Codable, Hashable {
    /// desde `from`, cuánto se puede gastar a la semana y cuánto se guarda al mes
    struct Step: Codable, Hashable { var from: String; var weekly: Double; var monthly: Double }
    var on: Bool = true
    /// yyyy-MM-dd
    var start: String
    var spendId: String
    var saveId: String
    var steps: [Step]

    func step(on d: String) -> Step {
        let s = steps.sorted { $0.from < $1.from }
        return s.last { $0.from <= d } ?? s.first ?? Step(from: start, weekly: 0, monthly: 0)
    }
    func next(after d: String) -> Step? { steps.filter { $0.from > d }.min { $0.from < $1.from } }
}

struct WeekStatus: Identifiable {
    struct DaySpent: Identifiable { var date: String; var amount: Double; var id: String { date } }
    var start: String
    var end: String
    var budget: Double
    var spent: Double
    /// contando hoy
    var daysLeft: Int
    var days: [DaySpent]
    var id: String { start }
    var left: Double { budget - spent }
    var perDay: Double { left > 0 ? left / Double(max(1, daysLeft)) : 0 }
}

/// lo guardado de la última nómina
struct SavingStatus {
    /// día en que entró la nómina
    var since: String
    var target: Double
    /// lo que queda en la cuenta de ahorro de esa nómina (y de lo que haya entrado después)
    var kept: Double
    /// lo que toca pasar a la cuenta de gastar
    var toMove: Double { max(0, kept - target) }
    /// lo que se ha sacado de más
    var short: Double { max(0, target - kept) }
}

extension AppState {
    private static let devuelto: Set<String> = ["i_bizum", "i_pareja", "i_reemb"]

    /// lunes de la semana de ese día
    static func monday(_ d: String) -> String {
        Day.add(d, days: -((Day.cal.component(.weekday, from: Day.date(d)) + 5) % 7))
    }

    /// lo que cuenta para el tope: gastos de la cuenta de gastar (sin recibos fijos ni excluidos) menos lo que te devuelven
    func weekly(_ t: Tx, _ p: SavingPlan) -> Double {
        guard t.accountId == p.spendId, !t.excluded, t.recurringId == nil else { return 0 }
        switch t.type {
        case .expense: return t.amount
        case .income: return AppState.devuelto.contains(t.categoryId ?? "") ? -t.amount : 0
        default: return 0
        }
    }

    /// la semana (de lunes a domingo) de ese día; nil si no hay plan o aún no había empezado
    func week(of d: String, today: String = Day.today) -> WeekStatus? {
        guard let p = plan, p.on else { return nil }
        let start = AppState.monday(d), end = Day.add(start, days: 6)
        guard end >= p.start else { return nil }
        let from = max(start, p.start)
        var m: [String: Double] = [:]
        for t in txs where t.date >= from && t.date <= end { m[t.date, default: 0] += weekly(t, p) }
        let days = (0..<7).map { k in let x = Day.add(start, days: k); return WeekStatus.DaySpent(date: x, amount: m[x] ?? 0) }
        let ref = max(from, min(today, end))
        let left = (Day.cal.dateComponents([.day], from: Day.date(ref), to: Day.date(end)).day ?? 0) + 1
        return WeekStatus(start: start, end: end, budget: p.step(on: from).weekly, spent: m.values.reduce(0, +), daysLeft: left, days: days)
    }

    /// cómo va lo guardado desde la última nómina; nil si con el plan en marcha aún no ha entrado ninguna
    func saving(today: String = Day.today) -> SavingStatus? {
        guard let p = plan, p.on else { return nil }
        let nominas = txs.filter { $0.type == .income && $0.accountId == p.saveId && $0.categoryId == "i_nomina" && $0.date <= today && $0.date >= Day.add(p.start, days: -3) }
        guard let since = nominas.map(\.date).max() else { return nil }
        var kept = 0.0
        for t in txs where t.date >= since && t.date <= today {
            switch t.type {
            case .expense: if t.accountId == p.saveId { kept -= t.amount }
            case .income, .adjust: if t.accountId == p.saveId { kept += t.amount }
            case .transfer:
                if t.accountId == p.saveId { kept -= t.amount }
                if t.toAccountId == p.saveId { kept += t.amount }
            }
        }
        // la nómina del 30 es la del mes siguiente: manda el escalón de unos días después
        return SavingStatus(since: since, target: p.step(on: Day.add(since, days: 4)).monthly, kept: kept)
    }

    /// si esta transferencia saca dinero del ahorro: lo que quedaría guardado y lo que tocaba guardar
    func breaksSaving(_ t: Tx, today: String = Day.today) -> (kept: Double, target: Double)? {
        guard let p = plan, p.on, t.type == .transfer, t.accountId == p.saveId, let to = t.toAccountId,
              accounts.first(where: { $0.id == to })?.type != .broker, let s = saving(today: today), t.date >= s.since else { return nil }
        let old = txs.first { $0.id == t.id && $0.type == .transfer && $0.accountId == p.saveId }?.amount ?? 0
        let kept = s.kept + old - t.amount
        return kept < s.target - 0.5 ? (kept, s.target) : nil
    }

    // MARK: recibos y nóminas

    static func next(_ r: Recurring, after d: String) -> String {
        switch r.freq {
        case .weekly: return Day.add(d, days: 7)
        case .yearly: return Day.add(d, months: 12)
        case .monthly: return day(r.day, of: Day.add(Day.monthStart(d), months: 1))
        }
    }
    /// ese día del mes (o el último, si el mes es más corto)
    static func day(_ n: Int, of month: String) -> String {
        let days = Day.cal.range(of: .day, in: .month, for: Day.date(Day.monthStart(month)))?.count ?? 28
        return String(month.prefix(8)) + String(format: "%02d", max(1, min(n, days)))
    }

    /// el reparto de cada nómina, de una a la siguiente
    struct Payday: Identifiable {
        var date: String
        var net: Double
        var save: Double
        /// parte de lo guardado que va a los fondos
        var funds: Double
        /// recibos y plazos hasta la siguiente
        var bills: Double
        /// tope de la semana, llevado a los días que hay
        var weeks: Double
        /// guardado entre todas hasta esta
        var total: Double
        var id: String { date }
        var free: Double { net - save - bills - weeks }
    }

    func paydays(_ count: Int = 12) -> [Payday] {
        guard let p = plan, p.on else { return [] }
        let dia = job?.payDay ?? 30, net = job?.net ?? 0
        var mes = Day.monthStart(p.start)
        if AppState.day(dia, of: mes) < Day.add(p.start, days: -3) { mes = Day.add(mes, months: 1) }
        var out: [Payday] = [], total = 0.0
        for _ in 0..<count {
            let d = AppState.day(dia, of: mes), sig = AppState.day(dia, of: Day.add(mes, months: 1))
            let s = p.step(on: Day.add(d, days: 4))
            var bills = 0.0, funds = 0.0
            // cuenta lo que sale de tus dos cuentas del plan (lo que se paga desde otra ya va en la aportación a esa cuenta)
            let mias: Set<String> = [p.spendId, p.saveId]
            for r in recurring where r.active && mias.contains(r.accountId)
                && (r.type == "expense" || r.type == "invest" || (r.type == "transfer" && !mias.contains(r.toAccountId ?? ""))) {
                var x = r.next, n = 0
                while x < sig && x <= (r.until ?? x) && n < 60 {
                    if x >= d { if r.type == "invest" { funds += r.amount } else { bills += r.amount } }
                    x = AppState.next(r, after: x); n += 1
                }
            }
            let days = Day.cal.dateComponents([.day], from: Day.date(d), to: Day.date(sig)).day ?? 30
            total += s.monthly
            out.append(Payday(date: d, net: net, save: s.monthly, funds: min(funds, s.monthly), bills: bills, weeks: s.weekly * Double(days) / 7, total: total))
            mes = Day.add(mes, months: 1)
        }
        return out
    }

    /// lo ahorrado de verdad con el plan (sin lo que aún toca pasar a la cuenta de gastar) y lo que tocaría llevar
    func progress(today: String = Day.today) -> (real: Double, goal: Double, year: Double)? {
        guard let p = plan, p.on else { return nil }
        let pays = paydays(12), year = pays.last?.total ?? 0
        guard let s = saving(today: today) else { return (0, 0, year) }
        var real = 0.0
        let from = Day.add(p.start, days: -3)
        for t in txs where t.date >= from && t.date <= today {
            switch t.type {
            case .expense: if t.accountId == p.saveId { real -= t.amount }
            case .income, .adjust: if t.accountId == p.saveId { real += t.amount }
            case .transfer:
                if t.accountId == p.saveId { real -= t.amount }
                if t.toAccountId == p.saveId { real += t.amount }
            }
        }
        // cada nómina que ya ha entrado, a unos días de su fecha prevista
        let goal = pays.last { $0.date <= Day.add(s.since, days: 5) }?.total ?? s.target
        return (real - s.toMove, goal, year)
    }

    // MARK: avisos del plan

    struct PlanNotice: Equatable { var id: String; var date: String; var hour: Int; var minute: Int; var title: String; var body: String }

    /// lo que se avisará los próximos días si no se gasta nada más (se rehace con cada gasto)
    func planNotices(today: String, hour: Int, minute: Int, eur: (Double) -> String) -> [PlanNotice] {
        var out: [PlanNotice] = []
        for k in 0..<14 {
            let d = Day.add(today, days: k)
            var partes: [String] = []
            // lo apuntado solo se sabe de hoy; para los demás días no se inventa nada
            if k == 0 {
                let g = txs.filter { $0.date == d && $0.type == .expense && !$0.excluded }
                if !g.isEmpty { partes.append("\(g.count) \(g.count == 1 ? "gasto" : "gastos"), \(eur(g.reduce(0) { $0 + $1.amount })).") }
            }
            if !dudas.isEmpty { partes.append(dudas.count == 1 ? "Queda 1 por aclarar." : "Quedan \(dudas.count) por aclarar.") }
            if let p = plan, p.on, d >= p.start, let w = week(of: d, today: d) {
                if d == w.start || d == p.start {
                    out.append(.init(id: "plan-lunes-" + d, date: d, hour: 9, minute: 0, title: "Semana nueva: \(eur(w.budget))", body: "Son \(eur(w.budget / Double(w.daysLeft))) al día."))
                }
                if d == w.end { partes.append(w.left >= 0 ? "Semana conseguida: te sobran \(eur(w.left))." : "Esta semana te has pasado \(eur(-w.left)).") }
                else if w.left < 0 { partes.append("Cuidado: te has pasado \(eur(-w.left)) esta semana.") }
                else if k == 0, w.spent > w.budget * Double(8 - w.daysLeft) / 7 * 1.15 { partes.append("Cuidado: te quedan \(eur(w.left)) para \(w.daysLeft - 1) \(w.daysLeft == 2 ? "día" : "días").") }
                else { partes.append((k == 0 ? "Vas bien: te" : "Te") + " quedan \(eur(w.left)) esta semana.") }
            }
            out.append(.init(id: "plan-dia-" + d, date: d, hour: hour, minute: minute, title: "¿Repasas los gastos de hoy?",
                             body: partes.isEmpty ? "Mira si falta alguno y si están en su categoría." : partes.joined(separator: " ")))
        }
        guard let p = plan, p.on else { return out }
        let nombre = { (id: String) in accounts.first { $0.id == id }?.name ?? "la cuenta" }
        for x in paydays(24) where x.date >= today && x.date <= Day.add(today, days: 62) {
            out.append(.init(id: "plan-nomina-" + x.date, date: x.date, hour: 11, minute: 0, title: "Día de cobro",
                             body: x.net > 0 ? "Deja \(eur(x.save)) en \(nombre(p.saveId)) y pasa \(eur(x.net - x.save)) a \(nombre(p.spendId))." : "Deja \(eur(x.save)) en \(nombre(p.saveId))."))
        }
        return out
    }

    // MARK: devoluciones

    /// gastos de los que puede venir ese dinero: del último mes y de ese importe o más
    func devolubles(_ i: Tx) -> [Tx] {
        txs.filter { $0.type == .expense && $0.amount >= i.amount - 0.005 && $0.date <= i.date && $0.date >= Day.add(i.date, days: -31) }.sorted { $0.sortKey > $1.sortKey }
    }
    /// te devuelven tu parte: el gasto se queda en lo que te ha costado a ti y el ingreso desaparece
    mutating func devolver(_ ingreso: String, de gasto: String, eur: (Double) -> String) {
        guard ingreso != gasto, let i = txs.first(where: { $0.id == ingreso && $0.type == .income }), let k = txs.firstIndex(where: { $0.id == gasto && $0.type == .expense }), txs[k].amount >= i.amount - 0.005 else { return }
        let antes = txs[k].amount, quien = i.title.isEmpty ? "Te devolvieron" : i.title + " te devolvió"
        let n = "Gastaste \(eur(antes)). \(quien) \(eur(i.amount)) (\(Day.shortLabel(i.date)))"
        txs[k].amount = max(0, ((antes - i.amount) * 100).rounded() / 100)
        txs[k].note = txs[k].note.isEmpty || txs[k].note == "Apuntado solo" ? n : txs[k].note + ". " + n
        txs.removeAll { $0.id == ingreso }
    }

    // MARK: gastos con cosas de otros

    /// saldo con alguien: > 0 te debe
    func saldo(con p: String) -> Double { (debts.filter { $0.personId == p }.reduce(0) { $0 + $1.amount } * 100).rounded() / 100 }
    /// la parte de los demás de un gasto repartido
    func deOtros(_ id: String) -> Double {
        if let o = txs.first(where: { $0.id == id + "_otros" }) { return o.amount }
        return repartido(id) ? txs.first { $0.id == id }?.amount ?? 0 : 0
    }
    func repartido(_ id: String) -> Bool { debts.contains { $0.group == id && $0.amount > 0 } }

    /// lo que has pagado por otros no cuenta como gasto tuyo: queda aparte, excluido (el saldo de la cuenta no cambia), y te lo deben en Cuentas claras
    @discardableResult
    mutating func repartir(_ id: String, _ partes: [(persona: String, cuanto: Double)], kind: DebtKind = .owe) -> Bool {
        guard let k = txs.firstIndex(where: { $0.id == id && $0.type == .expense }), !repartido(id) else { return false }
        let partes = partes.filter { $0.cuanto > 0 }
        let total = txs[k].amount, otros = (partes.reduce(0) { $0 + $1.cuanto } * 100).rounded() / 100
        guard otros > 0, otros <= total + 0.005 else { return false }
        let t = txs[k], nombres = partes.compactMap { x in people.first { $0.id == x.persona }?.name }.joined(separator: ", ")
        if total - otros < 0.005 { txs[k].excluded = true }
        else {
            txs[k].amount = ((total - otros) * 100).rounded() / 100
            var o = t
            o.id = id + "_otros"; o.amount = otros; o.excluded = true; o.recurringId = nil; o.note = "Para " + nombres
            txs.append(o)
        }
        for x in partes { debts.append(DebtMove(personId: x.persona, amount: (x.cuanto * 100).rounded() / 100, kind: kind, concept: t.title, date: t.date, group: id, total: total)) }
        return true
    }
    /// deshace el reparto: el gasto vuelve a ser entero tuyo
    mutating func juntar(_ id: String) {
        guard repartido(id), let k = txs.firstIndex(where: { $0.id == id }) else { return }
        if let o = txs.first(where: { $0.id == id + "_otros" }) {
            txs[k].amount = ((txs[k].amount + o.amount) * 100).rounded() / 100
            txs.removeAll { $0.id == o.id }
        } else { txs[k].excluded = false }
        debts.removeAll { $0.group == id }
    }

    /// quién te puede estar pagando con ese ingreso
    func deudores(_ t: Tx) -> [Person] {
        guard t.type == .income, !t.excluded, t.recurringId == nil, t.categoryId != "i_nomina" else { return [] }
        return people.filter { saldo(con: $0.id) >= t.amount - 0.005 }.sorted { $0.name < $1.name }
    }
    /// ese ingreso es lo que te debía: ni cuenta como ingreso ni resta de otros gastos
    func cobro(_ t: Tx, de p: Person) -> (tx: Tx, pago: DebtMove) {
        var x = t
        x.excluded = true; x.note = "Lo que te debía (en Cuentas claras)"
        return (x, DebtMove(personId: p.id, amount: -t.amount, kind: .pay, date: t.date))
    }
    /// el Bizum de alguien que te debe dinero (por su nombre o su apodo); nil si no está claro
    func cobro(_ t: Tx) -> (tx: Tx, pago: DebtMove)? {
        let q = AppState.words(t.title)
        let l = deudores(t).filter { p in [p.name, p.nick].map(AppState.words).contains { $0.count > 3 && q.hasPrefix($0) } }
        return l.count == 1 ? cobro(t, de: l[0]) : nil
    }

    // MARK: categoría automática

    /// palabras sueltas, sin acentos: «E.S. Repsol» → « e s repsol »
    static func words(_ s: String) -> String {
        let f = s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES")).lowercased()
        return " " + f.map { $0.isLetter || $0.isNumber ? String($0) : " " }.joined().split(separator: " ").joined(separator: " ") + " "
    }

    /// la categoría que encaja: la que pusiste la última vez a ese mismo concepto o, si es nuevo, por palabras clave
    func guess(_ text: String, kind: CatKind) -> Category? {
        let t = AppState.words(text)
        guard t.count >= 5 else { return nil }
        let visibles = categories.filter { $0.kind == kind && !$0.hidden }
        // con las personas no: cada vez puede ser una cosa distinta
        let persona = people.contains { AppState.words($0.name) == t || (!$0.nick.isEmpty && AppState.words($0.nick) == t) }
        if !persona {
            let type: TxType = kind == .income ? .income : .expense
            let antes = txs.filter { $0.type == type && $0.categoryId != nil && AppState.words($0.title) == t }.max { $0.sortKey < $1.sortKey }
            if let c = visibles.first(where: { $0.id == antes?.categoryId }) { return c }
        }
        // gana la palabra clave más larga; las cortas («dia», «bar») tienen que ser una palabra entera
        var best: (c: Category, n: Int)? = nil
        for c in visibles {
            for k in c.keywords.split(separator: ",") {
                let kw = AppState.words(String(k)), n = kw.count - 2
                guard n >= 2, n > (best?.n ?? 0) else { continue }
                if t.contains(kw) || (n >= 5 && t.contains(kw.dropLast())) { best = (c, n) }
            }
        }
        return best?.c
    }

    // MARK: avisos del banco

    enum AvisoResultado: Equatable { case apuntado(Tx), repetido, nada, duda }

    /// convierte un aviso en un movimiento (sin guardarlo)
    func movimiento(_ a: Aviso, cuenta: String?, fecha: String, hora: String) -> AvisoResultado {
        guard a.tipo != .ignorar else { return .nada }
        guard a.tipo != .duda, a.importe > 0 else { return .duda }
        let activas = accounts.filter { !$0.archived }.sorted { $0.order < $1.order }
        let c = AppState.words(cuenta ?? "")
        guard let acc = activas.first(where: { c.count > 2 && AppState.words($0.name) == c }) ?? activas.first(where: { $0.type == .corriente }) ?? activas.first else { return .duda }
        let importe = (a.importe * 100).rounded() / 100
        let entra = a.tipo != .gasto
        var t = Tx(type: entra ? .income : .expense, amount: importe, accountId: acc.id, date: fecha, time: hora,
                   title: a.quien.isEmpty ? (entra ? "Ingreso" : "Pago") : a.quien, note: "Apuntado solo")

        // de ti para ti (nombre y apellidos): es un traspaso con la cuenta de ahorro
        let q = AppState.words(a.quien).split(separator: " ")
        if a.tipo != .reembolso, let otra = plan?.saveId, otra != acc.id, q.count >= 3, let yo = AppState.words(settings.name).split(separator: " ").first, q.first == yo {
            t.type = .transfer; t.title = ""
            t.accountId = entra ? otra : acc.id
            t.toAccountId = entra ? acc.id : otra
        } else if a.tipo == .reembolso { t.categoryId = "i_reemb" }
        else if entra { t.categoryId = guess(t.title, kind: .income)?.id ?? "i_bizum" }
        else { t.categoryId = guess(t.title, kind: .expense)?.id }

        // ya está: lo mismo hace nada (Apple Pay y el aviso llegan a la vez) o un recibo fijo que se apunta solo
        let mins = AppState.minutes(hora)
        for x in txs where x.type == t.type && x.accountId == t.accountId && (abs(x.amount - importe) < 0.005 || (repartido(x.id) && abs(x.amount + deOtros(x.id) - importe) < 0.005)) {
            if x.date == fecha && abs(AppState.minutes(x.time) - mins) <= 5 { return .repetido }
            if x.recurringId != nil && abs(Day.cal.dateComponents([.day], from: Day.date(x.date), to: Day.date(fecha)).day ?? 99) <= 4 { return .repetido }
        }
        return .apuntado(t)
    }

    static func minutes(_ h: String) -> Int {
        let p = h.split(separator: ":").compactMap { Int($0) }
        return p.count == 2 ? p[0] * 60 + p[1] : 0
    }
}
