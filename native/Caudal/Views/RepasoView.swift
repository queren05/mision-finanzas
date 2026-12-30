import SwiftUI

/// el repaso del día: lo que no se pudo apuntar, los gastos con su categoría y las devoluciones
struct RepasoView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var day = Day.today
    @State private var editing: Tx? = nil
    @State private var paid: Tx? = nil
    @State private var drop: Duda? = nil
    @State private var nuevo = false

    private var list: [Tx] { store.state.txs.filter { $0.date == day && $0.type != .adjust }.sorted { $0.sortKey > $1.sortKey } }

    var body: some View {
        NavigationStack {
            List {
                if !store.state.dudas.isEmpty {
                    Section("Por aclarar") { ForEach(store.state.dudas) { doubt($0) } }
                }
                Section {
                    if list.isEmpty { Text("Nada apuntado").foregroundStyle(.secondary) }
                    ForEach(list) { row($0) }
                } header: { header }
                Section { Button { nuevo = true } label: { Label("Apuntar otro", systemImage: "plus.circle.fill") } }
            }
            .navigationTitle("Repaso").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } } }
            .safeAreaInset(edge: .bottom) {
                if day == Day.today && store.state.dudas.isEmpty {
                    Button {
                        PlanAvisos.repasado = Day.today
                        PlanAvisos.programar(store.state)
                        Haptic.success(); dismiss()
                    } label: { Text("Todo bien").font(.headline).frame(maxWidth: .infinity).frame(height: 30) }
                        .buttonStyle(.borderedProminent).controlSize(.large).foregroundStyle(.black).padding(.horizontal, 20).padding(.bottom, 8)
                }
            }
            .sheet(item: $editing) { TxEditor(original: $0) }
            .sheet(isPresented: $nuevo) { TxEditor(original: nil) }
            .sheet(item: $paid) { PaidBack(income: $0) }
            .confirmationDialog("¿Quitar este aviso?", isPresented: Binding(get: { drop != nil }, set: { if !$0 { drop = nil } }), titleVisibility: .visible, presenting: drop) { x in
                Button("Quitar", role: .destructive) { remove(x) }
            } message: { x in Text(x.text) }
        }
    }

    private var header: some View {
        HStack {
            Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 40, height: 32).contentShape(Rectangle()) }.accessibilityLabel("Día anterior")
            Spacer()
            Text(Day.header(day))
            Spacer()
            Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 40, height: 32).contentShape(Rectangle()) }.disabled(day >= Day.today).accessibilityLabel("Día siguiente")
        }
        .buttonStyle(.plain).font(.subheadline.weight(.bold)).textCase(nil)
    }
    private func move(_ n: Int) { Haptic.select(); withAnimation(.snappy) { day = Day.add(day, days: n) } }

    private func row(_ t: Tx) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { Haptic.tap(); editing = t } label: { TxRow(tx: t) }.buttonStyle(.plain)
            HStack(spacing: 8) {
                if t.type == .expense || t.type == .income { category(t) }
                let l = store.state.deudores(t)
                if !l.isEmpty {
                    Menu {
                        ForEach(l) { p in Button("\(p.name) · te debe \(Money.eur(store.debtBalance(p.id)))") { cobra(t, p) } }
                    } label: { chip("Me lo debían", "person.2.fill", .green) }
                }
                if !t.excluded, t.type == .income, t.recurringId == nil, t.categoryId != "i_nomina", !store.state.devolubles(t).isEmpty {
                    Button { Haptic.tap(); paid = t } label: { chip("Me devuelven un gasto", "arrow.uturn.backward", .green) }.buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 2)
    }
    private func cobra(_ t: Tx, _ p: Person) {
        let c = store.state.cobro(t, de: p)
        Haptic.success(); store.save(c.tx); store.add([c.pago])
    }
    private func category(_ t: Tx) -> some View {
        let c = store.category(t.categoryId)
        return Menu {
            ForEach(store.state.categories.filter { $0.kind == (t.type == .income ? .income : .expense) && !$0.hidden }) { x in
                Button { var n = t; n.categoryId = x.id; Haptic.success(); store.save(n) } label: {
                    if x.id == t.categoryId { Label(x.name, systemImage: "checkmark") } else { Text(x.name) }
                }
            }
        } label: { chip(c?.name ?? "Elegir categoría", c == nil ? "exclamationmark.circle.fill" : "tag.fill", c == nil ? .orange : .secondary) }
    }
    private func chip(_ t: String, _ icon: String, _ c: Color) -> some View {
        Label(t, systemImage: icon).font(.footnote.weight(.semibold)).foregroundStyle(c).lineLimit(1).padding(.horizontal, 12).frame(height: 34).background(c.opacity(0.14), in: Capsule())
    }

    private func doubt(_ x: Duda) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(x.text + (x.amount > 0 && (x.id == Duda.sale || x.id == Duda.entra) ? ": " + Money.eur(x.amount) : "")).font(.subheadline.weight(.semibold))
            Text(Day.header(x.date) + " · " + x.time).font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 8) {
                if x.amount > 0 {
                    if x.id != Duda.entra { Button { solve(x, .expense) } label: { chip("Gasto", "arrow.up.right", .orange) } }
                    if x.id != Duda.sale { Button { solve(x, .income) } label: { chip("Ingreso", "arrow.down.left", .green) } }
                } else {
                    Button { nuevo = true } label: { chip("Apuntarlo", "plus", .orange) }
                }
                Button { Haptic.warning(); drop = x } label: { chip("Quitar", "xmark", .secondary) }
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
    private func solve(_ x: Duda, _ type: TxType) {
        guard let acc = store.account(store.state.plan?.spendId) ?? store.accounts.first(where: { $0.type == .corriente }) ?? store.accounts.first else { return }
        let t = Tx(type: type, amount: x.amount, accountId: acc.id, categoryId: store.guessCategory(x.text, kind: type == .income ? .income : .expense)?.id, date: x.date, time: x.time, title: "", note: x.id == Duda.sale || x.id == Duda.entra ? "" : x.text)
        store.save(t); remove(x)
        editing = t
    }
    private func remove(_ x: Duda) { Haptic.success(); withAnimation { store.state.dudas.removeAll { $0.id == x.id } } }
}

/// de qué gasto es el dinero que te devuelven
private struct PaidBack: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let income: Tx
    @State private var pick: Tx? = nil

    var body: some View {
        NavigationStack {
            List {
                Section("\(income.title.isEmpty ? "Ingreso" : income.title) · \(Money.eur(income.amount))") {
                    ForEach(store.state.devolubles(income)) { t in Button { Haptic.tap(); pick = t } label: { TxRow(tx: t, showDate: true) }.buttonStyle(.plain) }
                }
            }
            .navigationTitle("¿De qué gasto?").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } } }
            .confirmationDialog("¿Restarlo de este gasto?", isPresented: Binding(get: { pick != nil }, set: { if !$0 { pick = nil } }), titleVisibility: .visible, presenting: pick) { t in
                Button("Restar \(Money.eur(income.amount))") {
                    withAnimation { store.state.devolver(income.id, de: t.id, eur: Money.eur) }
                    Haptic.success(); dismiss()
                }
            } message: { t in Text("\(t.title.isEmpty ? "El gasto" : t.title) pasa de \(Money.eur(t.amount)) a \(Money.eur(t.amount - income.amount)).") }
        }
    }
}
