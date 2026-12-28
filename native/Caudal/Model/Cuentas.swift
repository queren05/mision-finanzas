import Foundation

// Las cuentas de la app, sin nada de pantallas: el servidor compila este mismo archivo para tener los widgets al día.

struct NWPoint: Identifiable { var date: Date; var value: Double; var id: Date { date } }
struct CatTotal: Identifiable { var cat: Category; var total: Double; var id: String { cat.id } }
struct Upcoming: Identifiable { var r: Recurring; var date: String; var id: String { r.id + date } }

extension Store {
    var accounts: [Account] { state.accounts.filter { !$0.archived }.sorted { $0.order < $1.order } }
    func account(_ id: String?) -> Account? { state.accounts.first { $0.id == id } }
    func category(_ id: String?) -> Category? { state.categories.first { $0.id == id } }
    func asset(_ id: String?) -> Asset? { state.assets.first { $0.id == id } }
    func categories(_ kind: CatKind) -> [Category] { state.categories.filter { $0.kind == kind && !$0.hidden } }

    // MARK: saldos

    /// efecto de un movimiento en una cuenta
    func effect(_ t: Tx, on accId: String) -> Double {
        switch t.type {
        case .expense: return t.accountId == accId ? -t.amount : 0
        case .income: return t.accountId == accId ? t.amount : 0
        case .adjust: return t.accountId == accId ? t.amount : 0
        case .transfer:
            var v = 0.0
            if t.accountId == accId { v -= t.amount }
            if t.toAccountId == accId { v += t.amount }
            return v
        }
    }

    func balance(_ a: Account, upTo date: String? = nil) -> Double {
        var b = a.initial
        for t in state.txs where t.accountId == a.id || t.toAccountId == a.id {
            if let d = date, t.date > d { continue }
            b += effect(t, on: a.id)
        }
        for asset in state.assets {
            for op in asset.ops where op.cashAccountId == a.id {
                if let d = date, op.date > d { continue }
                switch op.side {
                case .buy: b -= op.qty * op.price + op.fee
                case .sell: b += op.qty * op.price - op.fee
                case .reward: break
                }
            }
        }
        return b
    }

    /// valor de la cuenta con sus inversiones
    func value(_ a: Account) -> Double {
        balance(a) + state.assets.filter { $0.accountId == a.id && !$0.archived }.reduce(0) { $0 + assetValue($1) }
    }

    var netWorth: Double {
        accounts.filter { $0.includeInTotal }.reduce(0) { $0 + value($1) }
    }
    var cashTotal: Double { accounts.filter { $0.includeInTotal }.reduce(0) { $0 + balance($1) } }

    /// patrimonio de los últimos días (cuentas con su historia + inversiones al valor de hoy).
    /// Se suma lo de cada día y se va arrastrando, en una sola pasada por los movimientos.
    func netWorthSeries(days: Int = 30) -> [NWPoint] {
        let mias = accounts.filter(\.includeInTotal), ids = Set(mias.map(\.id))
        let first = Day.add(Day.today, days: -days)
        var total = state.assets.filter { !$0.archived }.reduce(0) { $0 + assetValue($1) } + mias.reduce(0) { $0 + $1.initial }
        var delta: [String: Double] = [:]
        func add(_ d: String, _ v: Double) { if d <= first { total += v } else { delta[d, default: 0] += v } }
        for t in state.txs {
            let from = ids.contains(t.accountId)
            switch t.type {
            case .expense: if from { add(t.date, -t.amount) }
            case .income, .adjust: if from { add(t.date, t.amount) }
            case .transfer:
                if from { add(t.date, -t.amount) }
                if let to = t.toAccountId, ids.contains(to) { add(t.date, t.amount) }
            }
        }
        for asset in state.assets {
            for op in asset.ops {
                guard let c = op.cashAccountId, ids.contains(c) else { continue }
                switch op.side {
                case .buy: add(op.date, -(op.qty * op.price + op.fee))
                case .sell: add(op.date, op.qty * op.price - op.fee)
                case .reward: break
                }
            }
        }
        return (0...days).map { k in
            let d = Day.add(first, days: k)
            total += delta[d] ?? 0
            return NWPoint(date: Day.date(d), value: total)
        }
    }

    // MARK: inversiones

    func price(_ a: Asset) -> Double { state.quotes[a.ySymbol]?.price ?? a.manualPrice }
    func dayChange(_ a: Asset) -> Double? {
        guard let q = state.quotes[a.ySymbol], q.previousClose > 0 else { return nil }
        return (q.price / q.previousClose - 1) * 100
    }
    func position(_ a: Asset) -> (qty: Double, cost: Double, realized: Double) {
        var qty = 0.0, cost = 0.0, realized = 0.0
        for op in a.ops.sorted(by: { $0.date < $1.date }) {
            switch op.side {
            case .buy: qty += op.qty; cost += op.qty * op.price + op.fee
            case .reward: qty += op.qty
            case .sell:
                let avg = qty > 0 ? cost / qty : 0
                let q = min(op.qty, qty)
                realized += q * (op.price - avg) - op.fee
                cost -= q * avg; qty -= q
            }
        }
        return (qty, cost, realized)
    }
    func assetValue(_ a: Asset) -> Double { position(a).qty * price(a) }
    var investValue: Double { state.assets.filter { !$0.archived }.reduce(0) { $0 + assetValue($1) } }
    var investCost: Double { state.assets.filter { !$0.archived }.reduce(0) { $0 + position($1).cost } }

    // MARK: periodos (mes financiero)

    /// inicio del mes que contiene la fecha (respetando el día de inicio)
    func periodStart(for d: String) -> String {
        let ms = max(1, min(28, state.settings.monthStart))
        let day = Int(d.suffix(2)) ?? 1
        var base = Day.monthStart(d)
        if day < ms { base = Day.add(base, months: -1) }
        return String(base.prefix(8)) + String(format: "%02d", ms)
    }
    func periodRange(_ start: String) -> ClosedRange<String> {
        start...Day.add(Day.add(start, months: 1), days: -1)
    }
    func txs(in r: ClosedRange<String>) -> [Tx] { state.txs.filter { r.contains($0.date) } }

    func spent(in r: ClosedRange<String>) -> Double {
        txs(in: r).filter { $0.type == .expense && !$0.excluded }.reduce(0) { $0 + $1.amount }
    }
    func earned(in r: ClosedRange<String>) -> Double {
        txs(in: r).filter { $0.type == .income && !$0.excluded }.reduce(0) { $0 + $1.amount }
    }
    func byCategory(in r: ClosedRange<String>, kind: TxType = .expense) -> [CatTotal] {
        var m: [String: Double] = [:]
        for t in txs(in: r) where t.type == kind && !t.excluded { m[t.categoryId ?? "", default: 0] += t.amount }
        return m.compactMap { (k, v) in
            let c = category(k) ?? Category(id: "none", kind: kind == .income ? .income : .expense, name: "Sin categoría", icon: "❔")
            return CatTotal(cat: c, total: v)
        }.sorted { $0.total != $1.total ? $0.total > $1.total : $0.cat.id < $1.cat.id }
    }

    func nextDate(_ r: Recurring, after d: String) -> String { AppState.next(r, after: d) }

    /// cargos de los próximos días
    func upcoming(days: Int = 14) -> [Upcoming] {
        let end = Day.add(Day.today, days: days)
        var out: [Upcoming] = []
        for r in state.recurring where r.active {
            var d = r.next; var n = 0
            while d <= end && d <= (r.until ?? d) && n < 10 { out.append(Upcoming(r: r, date: d)); d = nextDate(r, after: d); n += 1 }
        }
        return out.sorted { $0.date < $1.date }
    }

    func debtBalance(_ pid: String) -> Double {
        let v = state.debts.filter { $0.personId == pid }.reduce(0) { $0 + $1.amount }
        return (v * 100).rounded() / 100
    }
    var owedToMe: Double { state.people.map { debtBalance($0.id) }.filter { $0 > 0 }.reduce(0, +) }
    var iOwe: Double { -state.people.map { debtBalance($0.id) }.filter { $0 < 0 }.reduce(0, +) }

    // MARK: resumen para los widgets

    func widgetData() -> WidgetData {
        var w = WidgetData()
        w.netWorth = netWorth; w.cash = cashTotal; w.invest = investValue
        let assets = state.assets.filter { !$0.archived }
        let ch = assets.compactMap { a in dayChange(a).map { (assetValue(a), $0) } }
        let tot = ch.reduce(0) { $0 + $1.0 }
        if tot > 0 { w.investChange = ch.reduce(0) { $0 + $1.0 * $1.1 } / tot }
        w.accounts = accounts.map { WidgetData.Acc(name: $0.name, icon: $0.icon, color: $0.color, value: value($0)) }
        let start = periodStart(for: Day.today), r = periodRange(start)
        w.month = Day.month(start); w.spent = spent(in: r); w.earned = earned(in: r)
        w.budget = state.categories.filter { $0.kind == .expense }.reduce(0) { $0 + $1.budget }
        w.cats = byCategory(in: r).prefix(6).map { WidgetData.Cat(name: $0.cat.name, icon: $0.cat.icon, color: $0.cat.color, total: $0.total) }
        w.positions = assets.sorted { assetValue($0) > assetValue($1) }.prefix(4).map { WidgetData.Pos(name: $0.name, value: assetValue($0), change: dayChange($0)) }
        w.recent = state.txs.filter { $0.type != .adjust }.sorted { $0.sortKey > $1.sortKey }.prefix(6).map { t in
            let c = category(t.categoryId)
            return WidgetData.Mov(title: t.title.isEmpty ? (c?.name ?? "Movimiento") : t.title, icon: c?.icon ?? (t.type == .transfer ? "🔁" : "💸"),
                                  amount: t.type == .income ? t.amount : -t.amount, date: t.date)
        }
        w.accent = state.settings.accent
        w.name = state.settings.name
        // la semana se enseña siempre, también antes de que empiece el plan
        if var p = state.plan, p.on {
            let today = Day.today
            var st = state
            if today < p.start { p.start = AppState.monday(today); st.plan = p }
            if let wk = st.week(of: today) {
                w.weekBudget = wk.budget; w.weekSpent = wk.spent; w.weekDays = wk.days.map { max(0, $0.amount) }
                w.today = wk.days.first { $0.date == today }?.amount ?? 0
                w.perDay = wk.perDay; w.left = wk.left; w.daysLeft = wk.daysLeft; w.weekly = true
            }
            p.start = Day.add(AppState.monday(today), days: -7); st.plan = p
            w.lastWeek = st.week(of: p.start)?.spent
            if let x = state.paydays(24).first(where: { $0.date > today }) { w.payDate = x.date; w.paySave = x.save }
            if let pr = state.progress() { w.yearSaved = max(0, pr.real); w.yearGoal = pr.year }
        }
        let gone = Day.cal.dateComponents([.day], from: Day.date(start), to: Date()).day ?? 0
        let prev = Day.add(start, months: -1)
        w.lastMonth = spent(in: prev...min(Day.add(prev, days: gone), Day.add(start, days: -1)))
        w.bills = upcoming(days: 45).filter { $0.r.type != "invest" }.prefix(5).map { WidgetData.Bill(name: $0.r.name, amount: $0.r.amount, date: $0.date) }
        w.series = netWorthSeries(days: 30).map { ($0.value * 100).rounded() / 100 }
        w.debts = owedToMe - iOwe
        w.looks = state.settings.widgets
        if let sv = state.saving() { w.saveKept = sv.kept; w.saveTarget = sv.target }
        if w.weekly == nil { let a = allowance(); w.weekly = a.weekly; w.perDay = a.perDay; w.left = a.left; w.daysLeft = a.daysLeft }
        return w
    }

    // MARK: saldo del banco

    /// compara el saldo que dice el banco con el de aquí; si no cuadra, queda para el repaso
    func descuadre(_ saldo: Double, cuenta: String, fecha: String, hora: String) -> Duda? {
        guard let a = account(cuenta) else { return nil }
        let dif = ((saldo - balance(a, upTo: fecha)) * 100).rounded() / 100
        guard abs(dif) >= 0.01 else { return nil }
        return Duda(id: dif < 0 ? Duda.sale : Duda.entra, date: fecha, time: hora, text: dif < 0 ? "Ha salido dinero de \(a.name) sin apuntar" : "Ha entrado dinero en \(a.name) sin apuntar", amount: abs(dif))
    }
    /// lo que queda por aclarar después de un aviso con saldo
    func dudasTras(_ saldo: Double, cuenta: String, fecha: String, hora: String, nueva: String? = nil) -> [Duda] {
        var l = state.dudas.filter { $0.id != Duda.sale && $0.id != Duda.entra }
        guard var x = descuadre(saldo, cuenta: cuenta, fecha: fecha, hora: hora) else { return l }
        if x.id == Duda.sale {
            // lo que ya está por aclarar no se cuenta dos veces
            x.amount = ((x.amount - l.reduce(0) { $0 + $1.amount }) * 100).rounded() / 100
            // un pago en otra moneda: el saldo dice cuántos euros han sido, quitando lo que ya faltaba antes
            if let n = nueva, let i = l.firstIndex(where: { $0.id == n }), l[i].amount == 0 {
                let previa = state.dudas.first { $0.id == Duda.sale }
                let v = ((x.amount - (previa?.amount ?? 0)) * 100).rounded() / 100
                if v > 0 { l[i].amount = v; if let previa { l.append(previa) }; return l }
            }
            guard x.amount >= 0.01 else { return l }
        }
        l.append(x); return l
    }
}
