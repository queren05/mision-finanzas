import SwiftUI

/// «Esta semana» en Inicio: lo que queda del tope, los siete días y lo guardado de la nómina
struct WeekCard: View {
    @Environment(Store.self) private var store
    @Environment(\.dynamicTypeSize) private var type
    var onTap: (() -> Void)? = nil

    var body: some View {
        if let p = store.state.plan, p.on {
            if let onTap {
                Button { Haptic.tap(); onTap() } label: { content(p) }.buttonStyle(PressableStyle(scale: 0.97))
            } else { content(p) }
        } else if let onTap {
            Button { Haptic.tap(); onTap() } label: {
                Label("Crear plan de ahorro", systemImage: "leaf.fill").font(.headline).frame(maxWidth: .infinity).card()
            }
            .buttonStyle(PressableStyle())
        }
    }

    private func eur(_ v: Double) -> String { store.hideAmounts ? "•••• €" : Money.eur(v) }

    private func content(_ p: SavingPlan) -> some View {
        let today = Day.today, waiting = today < p.start
        let week = store.state.week(of: max(today, p.start))
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(waiting ? "Plan de ahorro" : "Esta semana").font(.title3.weight(.bold))
                Spacer()
                if onTap != nil { Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary) }
            }
            if let w = week {
                if waiting {
                    Text("Empieza el \(Day.header(p.start).lowercased())").font(.headline)
                    Text("\(eur(w.budget)) a la semana").font(.subheadline).foregroundStyle(.secondary)
                } else {
                    // si no cabe al lado (letra muy grande, pantalla estrecha), los datos van debajo
                    let fit = type >= .accessibility1 ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16)) : AnyLayout(HStackLayout(spacing: 20))
                    fit {
                        CoinRing(value: w.left / max(w.budget, 0.01), size: 148, color: w.left < w.budget * 0.2 ? .orange : .appAccent,
                                 track: .primary.opacity(0.08), coin: w.left < 0 ? .negative : Color(UIColor.label)) {
                            VStack(spacing: 0) {
                                AmountText(value: abs(w.left), font: .system(size: 25, weight: .bold, design: .rounded), color: w.left < 0 ? .negative : nil)
                                    .lineLimit(1).minimumScaleFactor(0.5)
                                Text(w.left < 0 ? "de más" : "te quedan").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                            }
                        }
                        VStack(alignment: .leading, spacing: 12) {
                            dato("Al día", eur(w.perDay))
                            dato("Gastado", eur(w.spent))
                            dato("Hasta el lunes", "\(w.daysLeft) \(w.daysLeft == 1 ? "día" : "días")")
                        }
                        Spacer(minLength: 0)
                    }
                    .animation(Motion.layout, value: w.left)
                    WeekBars(week: w, today: today)
                }
            }
            if !waiting {
                Divider()
                SavingRow(plan: p)
            }
        }
        .foregroundStyle(Color.primary)
        .card(20)
        .accessibilityElement(children: .combine)
    }
    private func dato(_ t: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(t).font(.caption).foregroundStyle(.secondary)
            Text(v).font(.headline).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

/// una barra por día, de lunes a domingo
private struct WeekBars: View {
    var week: WeekStatus
    var today: String
    var body: some View {
        let top = max(week.days.map(\.amount).max() ?? 0, week.budget / 7, 0.01)
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(week.days.enumerated()), id: \.element.id) { i, d in
                let v = max(0, d.amount), now = d.date == today
                VStack(spacing: 6) {
                    ZStack(alignment: .bottom) {
                        Capsule().fill(Color.primary.opacity(0.07))
                        if v > 0 {
                            Capsule().fill((v > week.budget / 7 * 1.5 ? Color.orange : Color.appAccent).gradient)
                                .frame(height: max(8, 54 * v / top))
                        }
                    }
                    .frame(height: 54)
                    Text(["L", "M", "X", "J", "V", "S", "D"][i]).font(.caption2.weight(now ? .heavy : .medium))
                        .foregroundStyle(now ? Color.appAccent : Color.secondary)
                }
                .frame(maxWidth: .infinity)
                .opacity(d.date > today ? 0.5 : 1)
            }
        }
        .animation(Motion.layout, value: week.spent)
    }
}

/// lo guardado de la última nómina
private struct SavingRow: View {
    @Environment(Store.self) private var store
    var plan: SavingPlan

    var body: some View {
        let s = store.state.saving()
        HStack(spacing: 12) {
            Image(systemName: icon(s)).font(.title2).foregroundStyle(color(s))
            VStack(alignment: .leading, spacing: 5) {
                Text(text(s)).font(.subheadline.weight(.semibold))
                if let s, s.target > 0 { ProgressBar(value: s.kept / s.target, color: color(s), height: 6) }
            }
        }
    }
    private func eur(_ v: Double) -> String { store.hideAmounts ? "•••• €" : Money.eur(v) }
    private func text(_ s: SavingStatus?) -> String {
        guard let s else { return "Esperando la nómina" }
        if s.short > 0.5 { return "Has sacado \(eur(s.short)) del ahorro" }
        if s.toMove > 0.5 && Day.today <= Day.add(s.since, days: 5) { return "Pasa \(eur(s.toMove)) a \(store.account(plan.spendId)?.name ?? "tu cuenta")" }
        return "Guardados \(eur(s.kept))"
    }
    private func icon(_ s: SavingStatus?) -> String {
        guard let s else { return "clock.fill" }
        return s.short > 0.5 ? "exclamationmark.circle.fill" : "checkmark.seal.fill"
    }
    private func color(_ s: SavingStatus?) -> Color {
        guard let s else { return .secondary }
        return s.short > 0.5 ? .negative : .income
    }
}

/// el plan entero: cómo va, las semanas anteriores y sus números
struct PlanView: View {
    @Environment(Store.self) private var store
    @State private var pendingDelete: Int? = nil
    @State private var avisos = PlanAvisos.on
    @State private var cada = PlanAvisos.cadaGasto
    @State private var hora = PlanAvisos.hora
    @State private var openPay: String? = nil
    @State private var pending: [PlanAvisos.Pendiente] = []
    @State private var allowed: Bool? = nil
    @FocusState private var typing: Bool

    var body: some View {
        List {
            if let p = store.state.plan {
                if p.on {
                    Section { WeekCard().listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
                    if let x = store.state.paydays(1).first, x.net > 0 { Section("Reparto de la nómina") { PaySplit(pay: current(x)) } }
                    if let g = store.state.progress() { Section("Cómo vas") { progress(g) } }
                }
                if p.on {
                    let pays = store.state.paydays()
                    Section("Mes a mes") { ForEach(pays) { payday($0) } }
                    let weeks = past(p)
                    if !weeks.isEmpty {
                        Section("Semanas anteriores") { ForEach(weeks) { row($0) } }
                    }
                    Section("Avisos") {
                        Toggle("Repaso cada noche", isOn: $avisos)
                        Toggle("Cada gasto que se apunte solo", isOn: $cada)
                        if avisos {
                            DatePicker("Hora", selection: Binding(get: { Day.cal.date(bySettingHour: hora / 60, minute: hora % 60, second: 0, of: Date()) ?? Date() },
                                                                  set: { hora = Day.cal.component(.hour, from: $0) * 60 + Day.cal.component(.minute, from: $0) }), displayedComponents: .hourAndMinute)
                            if allowed == false {
                                Button { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } } label: {
                                    Label("Permitir en Ajustes", systemImage: "bell.slash.fill").foregroundStyle(Color.negative)
                                }
                            } else {
                                Button { Haptic.tap(); Task { await PlanAvisos.probar(store.state); await look() } } label: { Label("Probar ahora", systemImage: "bell.badge.fill") }
                            }
                            ForEach(pending.prefix(4)) { x in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(x.titulo).font(.subheadline.weight(.semibold))
                                    Text(x.texto).font(.caption).foregroundStyle(.secondary)
                                    Text(Day.header(Day.str(x.cuando)) + " · " + Day.time(x.cuando)).font(.caption2).foregroundStyle(.tertiary)
                                }
                            }
                        }
                    }
                }
                Section("Plan") {
                    Toggle("Activo", isOn: bind(\.on, p))
                    DatePicker("Empieza", selection: Binding(get: { Day.date(p.start) }, set: { store.state.plan?.start = Day.str($0) }), displayedComponents: .date)
                    account("Gastas en", bind(\.spendId, p))
                    account("Guardas en", bind(\.saveId, p))
                }
                ForEach(p.steps.indices, id: \.self) { i in
                    Section {
                        DatePicker("Desde", selection: Binding(get: { Day.date(step(i).from) }, set: { set(i, \.from, Day.str($0)) }), displayedComponents: .date)
                        amount("A la semana", i, \.weekly)
                        amount("Guardar de la nómina", i, \.monthly)
                        if p.steps.count > 1 {
                            Button("Eliminar tramo", role: .destructive) { Haptic.warning(); pendingDelete = i }
                        }
                    }
                }
                Section {
                    Button {
                        Haptic.tap()
                        let l = p.steps.last ?? .init(from: Day.today, weekly: 150, monthly: 0)
                        withAnimation { store.state.plan?.steps.append(.init(from: Day.add(max(l.from, Day.today), months: 1), weekly: l.weekly, monthly: l.monthly)) }
                    } label: { Label("Añadir tramo", systemImage: "plus") }
                }
            } else {
                Section { Button { create() } label: { Label("Crear plan de ahorro", systemImage: "leaf.fill") }.disabled(store.accounts.count < 2) }
            }
        }
        .appList()
        .navigationTitle("Plan de ahorro")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Listo") { typing = false }.bold() } }
        .onChange(of: avisos) { _, v in PlanAvisos.on = v; PlanAvisos.programar(store.state); Task { if v { await PlanAvisos.pedir(store.state) }; await look() } }
        .onChange(of: cada) { _, v in PlanAvisos.cadaGasto = v }
        .onChange(of: hora) { _, v in PlanAvisos.hora = v; PlanAvisos.programar(store.state); Task { await look() } }
        .task { await PlanAvisos.pedir(store.state); PlanAvisos.programar(store.state); await look() }
        .onChange(of: store.state.plan) { _, _ in Task { try? await Task.sleep(nanoseconds: 800_000_000); await look() } }
        .onAppear { store.hideFAB = true }
        .onDisappear { store.hideFAB = false }
        .confirmationDialog("¿Seguro que quieres eliminar este tramo?", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }), titleVisibility: .visible) {
            Button("Eliminar", role: .destructive) {
                if let i = pendingDelete, store.state.plan?.steps.indices.contains(i) == true { withAnimation { _ = store.state.plan?.steps.remove(at: i) } }
                pendingDelete = nil
            }
        }
    }

    // MARK: piezas

    private func look() async {
        try? await Task.sleep(nanoseconds: 300_000_000)   // lo que tarda el iPhone en guardarlos
        pending = await PlanAvisos.pendientes(); allowed = await PlanAvisos.permitidos()
    }
    /// la nómina en la que estamos (o la primera, si aún no ha llegado)
    private func current(_ first: AppState.Payday) -> AppState.Payday {
        let limit = store.state.saving().map { Day.add($0.since, days: 5) } ?? Day.today
        return store.state.paydays(24).last { $0.date <= limit } ?? first
    }
    private func progress(_ g: (real: Double, goal: Double, year: Double)) -> some View {
        let ok = g.real >= g.goal - 0.5
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                AmountText(value: g.real, font: .title.weight(.bold), color: ok ? nil : .negative)
                Spacer()
                Text("de \(money(g.year)) en un año").font(.subheadline).foregroundStyle(.secondary)
            }
            ProgressBar(value: g.real / max(g.year, 0.01), color: ok ? .income : .negative, height: 12)
            if g.goal > 0 {
                Label(ok ? "Vas al día" : "Te faltan \(money(g.goal - g.real)) para ir al día", systemImage: ok ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(ok ? Color.income : Color.negative)
            }
        }
        .padding(.vertical, 4)
    }

    /// una nómina: lo que se guarda y lo acumulado; al tocarla, el reparto entero
    private func payday(_ x: AppState.Payday) -> some View {
        let open = openPay == x.id
        return VStack(alignment: .leading, spacing: 12) {
            Button { Haptic.select(); withAnimation(Motion.layout) { openPay = open ? nil : x.id } } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Day.header(x.date)).font(.body.weight(.semibold))
                        Text("Guardas \(money(x.save))").font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(money(x.total)).font(.body.weight(.bold)).monospacedDigit().foregroundStyle(Color.income)
                        Text("en total").font(.caption).foregroundStyle(.secondary)
                    }
                    Image(systemName: "chevron.down").font(.caption.weight(.bold)).foregroundStyle(.tertiary).rotationEffect(.degrees(open ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if open {
                VStack(spacing: 7) {
                    if x.net > 0 { line("Nómina", x.net) }
                    line("Efectivo guardado", -(x.save - x.funds))
                    if x.funds > 0 { line("A tus fondos", -x.funds) }
                    if x.bills > 0 { line("Recibos y plazos", -x.bills) }
                    line("Semanas", -x.weeks)
                    if x.net > 0 { Divider(); line(x.free >= 0 ? "Margen" : "Falta", x.free, bold: true) }
                }
                .transition(.opacity)
            }
        }
        .padding(.vertical, 2)
    }
    private func money(_ v: Double) -> String { store.hideAmounts ? "•••• €" : Money.eur(v) }
    private func line(_ t: String, _ v: Double, bold: Bool = false) -> some View {
        HStack { Text(t).foregroundStyle(bold ? Color.primary : Color.secondary); Spacer(); Text(money(v)).monospacedDigit().foregroundStyle(bold && v < 0 ? Color.negative : Color.primary) }
            .font(.subheadline.weight(bold ? .bold : .regular))
    }

    private func row(_ w: WeekStatus) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(Day.shortLabel(w.start)) – \(Day.shortLabel(w.end))").font(.subheadline.weight(.semibold))
                Spacer()
                AmountText(value: w.spent, font: .subheadline.weight(.semibold), color: w.left < 0 ? .negative : nil)
                Image(systemName: w.left < 0 ? "xmark.circle.fill" : "checkmark.circle.fill").foregroundStyle(w.left < 0 ? Color.negative : Color.income)
            }
            ProgressBar(value: w.spent / max(w.budget, 0.01), color: w.left < 0 ? .negative : .income, height: 6)
        }
        .padding(.vertical, 2)
    }
    private func account(_ t: String, _ b: Binding<String>) -> some View {
        Picker(t, selection: b) { ForEach(store.accounts) { Text("\($0.icon) \($0.name)").tag($0.id) } }
    }
    private func amount(_ t: String, _ i: Int, _ k: WritableKeyPath<SavingPlan.Step, Double>) -> some View {
        LabeledContent(t) {
            TextField("0", value: Binding(get: { step(i)[keyPath: k] }, set: { set(i, k, max(0, $0)) }), format: .currency(code: "EUR").precision(.fractionLength(0...2)))
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($typing)
        }
    }

    // MARK: datos

    private func step(_ i: Int) -> SavingPlan.Step {
        guard let s = store.state.plan?.steps, s.indices.contains(i) else { return .init(from: Day.today, weekly: 0, monthly: 0) }
        return s[i]
    }
    private func set<V>(_ i: Int, _ k: WritableKeyPath<SavingPlan.Step, V>, _ v: V) {
        guard store.state.plan?.steps.indices.contains(i) == true else { return }
        store.state.plan?.steps[i][keyPath: k] = v
    }
    private func bind<V>(_ k: WritableKeyPath<SavingPlan, V>, _ p: SavingPlan) -> Binding<V> {
        Binding(get: { (store.state.plan ?? p)[keyPath: k] }, set: { store.state.plan?[keyPath: k] = $0 })
    }
    /// las ocho últimas ya terminadas
    private func past(_ p: SavingPlan) -> [WeekStatus] {
        let now = AppState.monday(Day.today)
        return (1...8).compactMap { store.state.week(of: Day.add(now, days: -7 * $0)) }
    }
    private func create() {
        Haptic.success()
        let gasto = store.accounts.first { $0.type == .corriente } ?? store.accounts[0]
        let ahorro = store.accounts.first { $0.type == .ahorro && $0.id != gasto.id } ?? store.accounts.first { $0.id != gasto.id } ?? gasto
        withAnimation {
            store.state.plan = SavingPlan(start: Day.today, spendId: gasto.id, saveId: ahorro.id, steps: [.init(from: Day.today, weekly: 150, monthly: 0)])
            if let i = store.state.home.firstIndex(where: { $0.id == "semana" }) { store.state.home.remove(at: i) }
            store.state.home.insert(HomeItem(id: "semana"), at: 0)
        }
    }
}

/// en qué se va la nómina: una barra partida y su leyenda
private struct PaySplit: View {
    @Environment(Store.self) private var store
    var pay: AppState.Payday

    var body: some View {
        let parts: [(String, Double, Color)] = [
            ("Ahorro", pay.save - pay.funds, .income), ("Fondos", pay.funds, Color(hex: "#8cc2ff")),
            ("Semanas", pay.weeks, .appAccent), ("Recibos y plazos", pay.bills, Color(hex: "#f6c850")),
            ("Margen", max(0, pay.free), Color.primary.opacity(0.25)),
        ].filter { $0.1 > 0.5 }
        let total = max(parts.reduce(0) { $0 + $1.1 }, 0.01)
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(Day.header(pay.date)).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                AmountText(value: pay.net, font: .headline)
            }
            GeometryReader { g in
                HStack(spacing: 3) {
                    ForEach(parts, id: \.0) { p in
                        RoundedRectangle(cornerRadius: 6, style: .continuous).fill(p.2)
                            .frame(width: max(4, (g.size.width - 3 * CGFloat(parts.count - 1)) * p.1 / total))
                    }
                }
            }
            .frame(height: 26)
            ForEach(parts, id: \.0) { p in
                HStack(spacing: 10) {
                    Circle().fill(p.2).frame(width: 10, height: 10)
                    Text(p.0).font(.subheadline)
                    Spacer()
                    Text("\(Int((p.1 / total * 100).rounded())) %").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    AmountText(value: p.1, font: .subheadline.weight(.semibold)).frame(minWidth: 84, alignment: .trailing)
                }
            }
            if pay.free < -0.5 {
                Label("Faltan \(store.hideAmounts ? "•••• €" : Money.eur(-pay.free))", systemImage: "exclamationmark.circle.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.negative)
            }
        }
        .padding(.vertical, 6)
    }
}

/// los objetivos que salen del plan: la semana, la nómina de este mes y lo ahorrado de aquí a fin de 2027. Se completan solos.
struct PlanGoals: View {
    @Environment(Store.self) private var store

    var body: some View {
        if let p = store.state.plan, p.on {
            let today = Day.today, pays = store.state.paydays(24)
            let sv = store.state.saving(), pr = store.state.progress()
            let year = String(max(p.start, today).prefix(4)) == "2026" ? "2027" : String(today.prefix(4))
            let inYear = pays.filter { $0.date <= year + "-12-29" }
            VStack(spacing: 14) {
                NavigationLink { PlanView() } label: {
                    card("Ahorrar este mes", "leaf.fill", .income, sv.map { max(0, min($0.kept, $0.target)) } ?? 0, sv?.target ?? pays.first?.save ?? 0,
                         sv.map { $0.short > 0.5 ? "Has sacado \(eur($0.short))" : "Conseguido, no lo toques" } ?? pays.first.map { "Empieza el \(Day.header($0.date).lowercased())" } ?? "", bad: (sv?.short ?? 0) > 0.5)
                }
                NavigationLink { PlanView() } label: {
                    card("Ahorro de \(year)", "flag.checkered", Color(hex: "#f6c850"), max(0, pr?.real ?? 0), inYear.last?.total ?? 0, "\(inYear.count) nóminas")
                }
                if today >= p.start, let w = store.state.week(of: today) {
                    NavigationLink { PlanView() } label: {
                        card("No pasarme esta semana", "calendar", .appAccent, w.spent, w.budget, w.left >= 0 ? "Quedan \(eur(w.left))" : "Te has pasado \(eur(-w.left))", bad: w.left < 0)
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("Mes a mes").font(.headline)
                    ForEach(pays.prefix(12)) { x in
                        let ok = sv.map { x.date <= Day.add($0.since, days: 5) && $0.short <= 0.5 } ?? false
                        HStack(spacing: 12) {
                            Image(systemName: ok ? "checkmark.circle.fill" : "circle").foregroundStyle(ok ? Color.income : Color.secondary)
                            Text(Day.monthYearLabel(Day.add(x.date, days: 4)))
                            Spacer()
                            VStack(alignment: .trailing, spacing: 1) {
                                Text(eur(x.save)).font(.body.weight(.semibold)).monospacedDigit()
                                Text("\(eur(x.total)) en total").font(.caption).foregroundStyle(.secondary).monospacedDigit()
                            }
                        }
                    }
                }
                .card()
            }
            .buttonStyle(PressableStyle(scale: 0.97))
        }
    }

    private func eur(_ v: Double) -> String { store.hideAmounts ? "•••• €" : Money.eur(v) }
    private func card(_ t: String, _ icon: String, _ c: Color, _ v: Double, _ goal: Double, _ sub: String, bad: Bool = false) -> some View {
        let col = bad ? Color.negative : c
        return HStack(spacing: 16) {
            CoinRing(value: goal > 0 ? v / goal : 0, size: 74, color: col, track: .primary.opacity(0.1), coin: Color(UIColor.label)) { Image(systemName: icon).font(.headline).foregroundStyle(col) }
            VStack(alignment: .leading, spacing: 3) {
                Text(t).font(.headline)
                Text("\(eur(v)) de \(eur(goal))").font(.subheadline.weight(.semibold)).monospacedDigit()
                Text(sub).font(.caption).foregroundStyle(bad ? Color.negative : Color.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
        }
        .foregroundStyle(Color.primary)
        .card()
    }
}
