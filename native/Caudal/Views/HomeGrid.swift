import SwiftUI

// MARK: - Rejilla de Inicio: se adapta al ancho (2 columnas en el móvil, 4 en pantallas anchas)

private struct SpanKey: LayoutValueKey { static let defaultValue = 2 }
extension View { func span(_ n: Int) -> some View { layoutValue(key: SpanKey.self, value: n) } }

struct HomeGrid: Layout {
    var gap: CGFloat = 14

    private struct Plan { var frames: [CGRect] = []; var height: CGFloat = 0 }

    private func plan(_ width: CGFloat, _ subs: Subviews) -> Plan {
        let cols = width > 640 ? 4 : 2
        let col = max(1, (width - gap * CGFloat(cols - 1)) / CGFloat(cols))
        var p = Plan(), x = 0, y: CGFloat = 0, row: CGFloat = 0
        for s in subs {
            let n = min(s[SpanKey.self], cols)
            if x + n > cols { y += row + gap; x = 0; row = 0 }
            let w = col * CGFloat(n) + gap * CGFloat(n - 1)
            let h = s.sizeThatFits(ProposedViewSize(width: w, height: nil)).height
            p.frames.append(CGRect(x: (col + gap) * CGFloat(x), y: y, width: w, height: h))
            x += n; row = max(row, h)
        }
        p.height = y + row
        return p
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 360
        return CGSize(width: w, height: plan(w, subviews).height)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (s, f) in zip(subviews, plan(b.width, subviews).frames) {
            s.place(at: CGPoint(x: b.minX + f.minX, y: b.minY + f.minY), proposal: ProposedViewSize(width: f.width, height: f.height))
        }
    }
}

// MARK: - Lo que enseña cada tarjeta en pequeño y en mediano

struct Mini {
    var icon: String
    var title: String
    var value: Double
    var sub: String = ""
    /// anillo: cuánto va lleno
    var level: Double? = nil
    var bars: [Double] = []
    var rows: [(String, Double)] = []
    var bad = false
    var movs: [Tx] = []
}

extension Store {
    /// los últimos movimientos; de un gasto repartido sale solo tu parte
    func recientes(_ n: Int) -> [Tx] {
        Array(state.txs.filter { !$0.id.hasSuffix("_otros") }.sorted { $0.sortKey > $1.sortKey }.prefix(n))
    }
    func mini(_ id: String) -> Mini {
        let info = HomeItem.info(id)
        let oculto = hideAmounts
        func eur(_ v: Double) -> String { oculto ? "•••• €" : Money.eur(v) }
        var m = Mini(icon: info.icon, title: info.name, value: 0)
        let r = periodRange(periodStart(for: Day.today))
        switch id {
        case "semana":
            guard let p = state.plan, p.on, let w = state.week(of: max(Day.today, p.start)) else { m.sub = "Sin plan"; return m }
            m.value = abs(w.left); m.bad = w.left < 0
            m.sub = w.left < 0 ? "de más" : "\(eur(w.perDay)) al día"
            m.level = w.left / max(w.budget, 0.01); m.bars = w.days.map { max(0, $0.amount) }
            m.rows = [("Gastado", w.spent), ("Tope", w.budget)] + (state.saving().map { [("Guardado", $0.kept)] } ?? [])
        case "patrimonio":
            m.title = "Patrimonio"; m.value = netWorth
            let s = netWorthSeries(days: 30), d = netWorth - (s.first?.value ?? 0)
            m.sub = "\(oculto ? "•••• €" : Money.signed(d)) en 30 días"
            let lo = s.map(\.value).min() ?? 0
            m.bars = stride(from: 0, to: s.count, by: 3).map { s[$0].value - lo * 0.92 }
            m.rows = [("Efectivo", cashTotal), ("Inversiones", investValue)]
        case "cuentas":
            m.value = cashTotal; m.sub = "\(accounts.count) cuentas"
            m.rows = accounts.prefix(4).map { ((state.settings.accountIcons ? $0.icon + " " : "") + $0.name, value($0)) }
        case "horas":
            let w = workSummary(month: Day.monthKey(Day.today))
            m.title = "Trabajo"; m.value = w.net; m.sub = "neto este mes"
            m.rows = [("Pendiente", w.pendingNet)] + (jobMonth(Day.monthKey(Day.today)).map { [("Al día", $0.dayNet)] } ?? [])
        case "mes":
            let s = spent(in: r), e = earned(in: r), b = state.categories.filter { $0.kind == .expense }.reduce(0) { $0 + $1.budget }
            m.title = "Gastado"; m.value = s; m.sub = Day.month(r.lowerBound)
            if b > 0 { m.level = s / b; m.bad = s > b }
            m.rows = [("Ingresado", e), ("Balance", e - s)]
        case "categorias":
            let c = byCategory(in: r)
            m.title = c.first.map { "\($0.cat.icon) \($0.cat.name)" } ?? "En qué gastas"; m.value = c.first?.total ?? 0; m.sub = "donde más gastas"
            m.bars = c.prefix(6).map(\.total); m.rows = c.dropFirst().prefix(4).map { ("\($0.cat.icon) \($0.cat.name)", $0.total) }
        case "proximos":
            let u = upcoming(days: 45)
            m.title = u.first?.r.name ?? "Próximos cargos"; m.value = u.first?.r.amount ?? 0; m.sub = u.first.map { Day.header($0.date) } ?? "Ninguno"
            m.rows = u.dropFirst().prefix(4).map { ("\(Day.shortLabel($0.date)) · \($0.r.name)", $0.r.amount) }
        case "recientes":
            // lo gastado cada día de los últimos siete y los movimientos más recientes
            m.title = "Movimientos"
            m.bars = (0..<7).reversed().map { (n: Int) -> Double in
                let d = Day.add(Day.today, days: -n)
                return spent(in: d...d)
            }
            m.value = m.bars.reduce(0, +); m.sub = "gastado en 7 días"
            m.movs = recientes(4)
        case "inversiones":
            let a = state.assets.filter { !$0.archived }.sorted { assetValue($0) > assetValue($1) }
            m.value = investValue; m.sub = investCost > 0 ? Money.pct((investValue / investCost - 1) * 100) : ""
            m.rows = a.prefix(4).map { ($0.name, assetValue($0)) }
        case "deudas":
            let b = owedToMe - iOwe
            m.title = b >= 0 ? "Te deben" : "Debes"; m.value = abs(b); m.bad = b < -0.005; m.sub = "Cuentas claras"
            m.rows = peopleSorted.filter { abs(debtBalance($0.id)) > 0.004 }.prefix(4).map { ($0.name, debtBalance($0.id)) }
        case "disponible":
            let a = allowance()
            m.value = a.perDay; m.sub = a.base > 0 ? "\(a.daysLeft) días" : "Sin presupuesto"; m.level = a.base > 0 ? a.left / a.base : nil; m.bad = a.left < 0
            m.rows = [("Queda", a.left)]
        default: break
        }
        return m
    }
}

/// la tarjeta en pequeño (media pantalla) y en mediano (con su lista al lado)
struct MiniCard: View {
    @Environment(Store.self) private var store
    var item: HomeItem
    var id: String
    static let height: CGFloat = 164

    var body: some View {
        let m = store.mini(id), t = HomeTint(item)
        HStack(spacing: 18) {
            head(m, t).frame(maxWidth: item.size == .m && !m.movs.isEmpty ? 118 : .infinity, maxHeight: .infinity, alignment: .leading)
            if item.size == .m && !m.movs.isEmpty {
                VStack(spacing: 0) {
                    ForEach(m.movs) { x in mov(x, t).frame(maxHeight: .infinity) }
                }
                .frame(maxWidth: .infinity)
            } else if item.size == .m && !m.rows.isEmpty {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(Array(m.rows.prefix(4).enumerated()), id: \.offset) { _, r in
                        HStack(spacing: 6) {
                            Text(r.0).font(.footnote.weight(.medium)).opacity(0.75).lineLimit(1)
                            Spacer(minLength: 2)
                            AmountText(value: r.1, font: .footnote.weight(.bold), color: t.ink).lineLimit(1).fixedSize()
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .foregroundStyle(t.ink)
        .frame(height: MiniCard.height - 32)
        .modifier(HomeCardBackground(item: item, padding: 16))
    }

    /// un movimiento: el icono de su categoría, el nombre y el importe
    private func mov(_ x: Tx, _ t: HomeTint) -> some View {
        let c = store.category(x.categoryId), traspaso = x.type == .transfer
        let name = !x.title.isEmpty ? x.title : traspaso ? "A " + (store.account(x.toAccountId)?.name ?? "otra cuenta") : c?.name ?? x.type.label
        return HStack(spacing: 8) {
            if item.icon {
                if traspaso || x.type == .adjust {
                    Image(systemName: traspaso ? "arrow.left.arrow.right" : "slider.horizontal.3").font(.system(size: 10, weight: .bold)).foregroundStyle(t.strong)
                        .frame(width: 26, height: 26).background(t.strong.opacity(0.18), in: Circle())
                } else { IconBubble(icon: c?.icon ?? "❔", color: c?.color ?? "#a9b3c2", size: 26) }
            }
            Text(name).font(.footnote.weight(.semibold)).lineLimit(1)
            Spacer(minLength: 2)
            AmountText(value: x.type == .expense ? -x.amount : x.amount, signed: x.type == .income,
                       font: .footnote.weight(.bold), color: x.type == .income && !item.fill ? .income : t.ink).lineLimit(1).fixedSize()
        }
        .opacity(traspaso || x.excluded ? 0.6 : 1)
    }

    private func head(_ m: Mini, _ t: HomeTint) -> some View {
        let malo = item.fill ? t.ink : Color.negative
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                if item.icon { Image(systemName: m.icon).font(.footnote.weight(.bold)).foregroundStyle(t.strong) }
                Text(m.title).font(.footnote.weight(.semibold)).opacity(0.75).lineLimit(1)
                Spacer(minLength: 0)
                if let v = m.level {
                    CoinRing(value: v, size: 34, color: m.bad ? malo : t.strong, track: t.ink.opacity(0.14), coin: t.ink) { EmptyView() }
                }
            }
            Spacer(minLength: 0)
            if m.bars.count > 1 {
                let top = max(m.bars.max() ?? 0, 0.01)
                GeometryReader { g in
                    HStack(alignment: .bottom, spacing: 3) {
                        ForEach(m.bars.indices, id: \.self) { i in
                            Capsule().fill(m.bars[i] > 0 ? t.strong : t.ink.opacity(0.14)).frame(height: max(4, g.size.height * m.bars[i] / top))
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)
                }
                .frame(height: 30)
            }
            AmountText(value: m.value, font: .system(.title2, design: .rounded, weight: .bold), color: m.bad ? malo : t.ink)
                .lineLimit(1).minimumScaleFactor(0.5)
            Text(m.sub).font(.caption.weight(.medium)).opacity(0.7).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

/// los colores de una tarjeta según lo elegido
struct HomeTint {
    var ink: Color, strong: Color
    init(_ i: HomeItem) {
        let c = i.color.isEmpty ? Color.appAccent : Color(hex: i.color)
        ink = i.fill ? c.mix(.black, 0.85) : .primary
        strong = i.fill ? c.mix(.black, 0.85) : c
    }
}

struct HomeCardBackground: ViewModifier {
    var item: HomeItem
    var padding: CGFloat
    func body(content: Content) -> some View {
        let c = item.color.isEmpty ? Look.shared.accent : Color(hex: item.color)
        let shape = RoundedRectangle(cornerRadius: 22 * Look.shared.cornerScale, style: .continuous)
        if item.fill {
            if Look.shared.s.glass { content.padding(padding).frame(maxWidth: .infinity).glassy(shape, tint: c) }
            else { content.padding(padding).frame(maxWidth: .infinity).background(c, in: shape) }
        } else {
            content.modifier(CardBackground(padding: padding / Look.shared.space)).environment(\.cardTint, item.color)
        }
    }
}

// MARK: - Editar: tamaño arrastrando la esquina, opciones, quitar y mover

struct HomeEditFrame<Content: View>: View {
    @Environment(Store.self) private var store
    var item: HomeItem
    var width: CGFloat
    var options: () -> Void
    @ViewBuilder var content: () -> Content
    @State private var size: CGSize = .zero
    @State private var from: (width: CGFloat, size: HomeItem.Size)? = nil
    @State private var target = false

    var body: some View {
        content()
            .allowsHitTesting(false)
            .background(GeometryReader { g in Color.clear.onAppear { size = g.size }.onChange(of: g.size) { _, v in size = v } })
            .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(target ? Color.appAccent : Color.primary.opacity(0.18), lineWidth: target ? 3 : 1) }
            .contentShape(Rectangle())
            .onTapGesture { Haptic.tap(); options() }
            .draggable(item.id) { Label(HomeItem.info(item.id).name, systemImage: HomeItem.info(item.id).icon).padding(14).background(.regularMaterial, in: Capsule()) }
            .dropDestination(for: String.self) { ids, _ in
                guard let id = ids.first, id != item.id else { return false }
                Haptic.success(); store.moveHome(id, before: item.id); return true
            } isTargeted: { target = $0 }
            .overlay(alignment: .topLeading) {
                button("minus", .red, "Quitar") { store.homeItem(item.id) { $0.on = false } }.offset(x: -8, y: -8)
            }
            .overlay(alignment: .topTrailing) { button("paintbrush.fill", .appAccent, "Opciones", options).offset(x: 8, y: -8) }
            .overlay(alignment: .bottomTrailing) { handle }
    }

    private func button(_ icon: String, _ c: Color, _ label: String, _ act: @escaping () -> Void) -> some View {
        Button { Haptic.select(); withAnimation(Motion.layout) { act() } } label: {
            Image(systemName: icon).font(.system(size: 13, weight: .heavy)).foregroundStyle(c == .red ? Color.white : c.mix(.black, 0.85))
                .frame(width: 30, height: 30).background(c, in: Circle()).padding(7).contentShape(Circle())
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }

    private var handle: some View {
        Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 13, weight: .heavy)).foregroundStyle(.black)
            .rotationEffect(.degrees(90))
            .frame(width: 34, height: 34).background(.white, in: Circle()).shadow(color: .black.opacity(0.35), radius: 5, y: 2)
            .padding(10).contentShape(Circle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 2, coordinateSpace: .global)
                    .onChanged { g in
                        let f = from ?? (size.width, item.size)
                        if from == nil { from = f }
                        // de lado cambia entre media pantalla y entera; hacia abajo, entre mediana y grande
                        let w = f.width + g.translation.width, dy = g.translation.height
                        let half = min(width, 640) * 0.74
                        let new: HomeItem.Size = w < half && dy < 90 ? .s : f.size == .l ? (dy < -60 ? .m : .l) : (dy > 60 ? .l : .m)
                        if new != item.size { Haptic.heavy(); withAnimation(Motion.layout) { store.homeItem(item.id) { $0.size = new } } }
                    }
                    .onEnded { _ in from = nil })
            .offset(x: 10, y: 10)
            .accessibilityLabel("Cambiar tamaño")
            .accessibilityAdjustableAction { d in
                let all = HomeItem.Size.allCases, i = all.firstIndex(of: item.size) ?? 1
                let j = d == .increment ? min(i + 1, 2) : max(i - 1, 0)
                store.homeItem(item.id) { $0.size = all[j] }
            }
    }
}

extension Store {
    func homeItem(_ id: String, _ f: (inout HomeItem) -> Void) {
        guard let i = state.home.firstIndex(where: { $0.id == id }) else { return }
        f(&state.home[i])
    }
    func moveHome(_ id: String, before other: String) {
        guard let a = state.home.firstIndex(where: { $0.id == id }), let b = state.home.firstIndex(where: { $0.id == other }) else { return }
        withAnimation(Motion.layout) {
            var h = state.home
            let x = h.remove(at: a)
            // hacia abajo cae detrás; hacia arriba, delante
            let k = h.firstIndex { $0.id == other } ?? 0
            h.insert(x, at: a < b ? k + 1 : k)
            state.home = h
        }
    }
}

/// tamaño, color, iconos y con qué se combina una tarjeta
struct HomeCardOptions: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let id: String

    var body: some View {
        let item = store.state.home.first { $0.id == id } ?? HomeItem(id: id)
        NavigationStack {
            List {
                Section {
                    Picker("Tamaño", selection: bind(\.size, item)) { ForEach(HomeItem.Size.allCases) { Text($0.name).tag($0) } }.pickerStyle(.segmented)
                }
                Section("Color") {
                    ColorRow(color: Binding(get: { item.color }, set: { c in set { $0.color = c } }))
                    ColorPicker("Color libre", selection: Binding(get: { item.color.isEmpty ? .appAccent : Color(hex: item.color) }, set: { c in set { $0.color = c.hexString } }), supportsOpacity: false)
                    if !item.color.isEmpty { Button("El color de la app") { set { $0.color = "" } } }
                    if item.size != .l || !item.with.isEmpty { Toggle("Fondo de color", isOn: bind(\.fill, item)) }
                }
                if item.size != .l || !item.with.isEmpty { Section { Toggle("Icono", isOn: bind(\.icon, item)) } }
                Section("Combinar con") {
                    ForEach(HomeItem.all.filter { $0.id != id }, id: \.id) { o in
                        let on = item.with.contains(o.id)
                        Button { Haptic.select(); set { if on { $0.with.removeAll { $0 == o.id } } else { $0.with.append(o.id) } } } label: {
                            HStack {
                                Label(o.name, systemImage: o.icon).foregroundStyle(Color.primary)
                                Spacer()
                                Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Color.appAccent : Color.secondary)
                            }
                        }
                    }
                }
                if id == "cuentas" { AccountLookSections() }
            }
            .navigationTitle(HomeItem.info(id).name).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { dismiss() }.bold() } }
        }
        .presentationDetents([.medium, .large])
        .presentationBackgroundInteraction(.enabled(upThrough: .medium))
    }
    private func set(_ f: @escaping (inout HomeItem) -> Void) { withAnimation(Motion.layout) { store.homeItem(id, f) } }
    private func bind<V>(_ k: WritableKeyPath<HomeItem, V>, _ i: HomeItem) -> Binding<V> { Binding(get: { i[keyPath: k] }, set: { v in set { $0[keyPath: k] = v } }) }
}

/// cómo salen las cuentas: disposición, iconos, relleno y el color de cada una
struct AccountLookSections: View {
    @Environment(Store.self) private var store
    static let fills: [(id: String, name: String)] = [("color", "Color liso"), ("suave", "Suave"), ("oscuro", "Sin color")]

    var body: some View {
        @Bindable var store = store
        Section("Cuentas") {
            Picker("Disposición", selection: $store.state.accountsStyle.animation(Motion.layout)) { ForEach(HomeView.accountStyles, id: \.id) { Label($0.name, systemImage: $0.icon).tag($0.id) } }
            Picker("Fondo", selection: $store.state.settings.accountFill.animation(Motion.layout)) { ForEach(Self.fills, id: \.id) { Text($0.name).tag($0.id) } }
            Toggle("Iconos", isOn: $store.state.settings.accountIcons.animation(Motion.layout))
        }
        Section("Color de cada cuenta") {
            ForEach(store.accounts) { a in
                ColorPicker(selection: Binding(get: { Color(hex: store.account(a.id)?.color ?? a.color) },
                                               set: { c in if let i = store.state.accounts.firstIndex(where: { $0.id == a.id }) { store.state.accounts[i].color = c.hexString } }), supportsOpacity: false) {
                    Text("\(a.icon) \(a.name)")
                }
            }
        }
    }
}
