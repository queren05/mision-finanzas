import SwiftUI

/// «Esta semana» en Inicio: lo que queda del tope, los siete días y lo guardado de la nómina
struct WeekCard: View {
    @Environment(Store.self) private var store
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
                    HStack(spacing: 20) {
                        CoinRing(value: w.left / max(w.budget, 0.01), size: 148, color: w.left < w.budget * 0.2 ? .orange : .appAccent,
                                 track: .primary.opacity(0.08), coin: w.left < 0 ? .negative : .primary) {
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
    @State private var hora = PlanAvisos.hora
    @State private var openPay: String? = nil
    @FocusState private var typing: Bool

    var body: some View {
        List {
            if let p = store.state.plan {
                if p.on {
                    Section { WeekCard().listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
                    let weeks = past(p)
                    if !weeks.isEmpty {
                        Section("Semanas anteriores") { ForEach(weeks) { row($0) } }
                    }
                }
                if p.on {
                    let pays = store.state.paydays()
                    Section("Cada nómina") { ForEach(pays) { payday($0) } }
                    Section("Avisos") {
                        Toggle("Lo que me queda cada día", isOn: $avisos)
                        if avisos {
                            DatePicker("Hora", selection: Binding(get: { Day.cal.date(bySettingHour: hora / 60, minute: hora % 60, second: 0, of: Date()) ?? Date() },
                                                                  set: { hora = Day.cal.component(.hour, from: $0) * 60 + Day.cal.component(.minute, from: $0) }), displayedComponents: .hourAndMinute)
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
        .onChange(of: avisos) { _, v in PlanAvisos.on = v; PlanAvisos.programar(store.state); if v { Task { await PlanAvisos.pedir(store.state) } } }
        .onChange(of: hora) { _, v in PlanAvisos.hora = v; PlanAvisos.programar(store.state) }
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
