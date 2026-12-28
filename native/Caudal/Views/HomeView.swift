import SwiftUI
import Charts

struct HomeView: View {
    @Environment(Store.self) private var store
    @Binding var tab: MainTab
    @State private var selected: Date? = nil
    @State private var editing: Tx? = nil
    @State private var showStats = false
    @State private var showWork = false
    @State private var showPlan = false
    @State private var showBills = false
    @State private var showAccounts = false
    @State private var customizing = false
    /// editando las tarjetas (se entra dejando pulsada una)
    @State private var edit = false
    @State private var options: HomeItem? = nil
    @State private var account: Account? = nil
    @State private var width: CGFloat = 360
    @State private var sheetTab: MainTab? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18 * Look.shared.space) {
                    HomeGrid(gap: (edit ? 22 : 16) * Look.shared.space) {
                        ForEach(Array(store.state.home.filter(\.on).enumerated()), id: \.element.id) { i, item in
                            cell(item).appear(Double(min(i, 6)) * 0.04).span(item.size == .s ? 1 : 2)
                        }
                    }
                    if edit {
                        Button { Haptic.tap(); customizing = true } label: {
                            Label("Añadir tarjetas", systemImage: "plus").font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).card(14)
                        }
                        .buttonStyle(PressableStyle())
                    } else {
                        Button { startEdit() } label: {
                            Label("Editar inicio", systemImage: "square.grid.2x2").font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).card(14)
                        }
                        .buttonStyle(PressableStyle())
                    }
                    Color.clear.frame(height: 80)
                }
                .animation(Motion.layout, value: store.state.home)
                .frame(maxWidth: 1100).frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, edit ? 10 : 0)
                .background(GeometryReader { g in Color.clear.onAppear { width = g.size.width - 32 }.onChange(of: g.size.width) { _, v in width = v - 32 } })
            }
            .appBackground()
            .refreshable { await Prices.refresh(store) }
            .navigationTitle(greeting)
            .toolbar {
                if edit { ToolbarItem(placement: .confirmationAction) { Button("Listo") { Haptic.success(); endEdit() }.bold() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptic.tap()
                        withAnimation(.snappy) { store.hideAmounts.toggle() }
                    } label: {
                        Image(systemName: store.hideAmounts ? "eye.slash.fill" : "eye.fill")
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
            }
            .navigationDestination(item: $account) { AccountDetail(accountId: $0.id) }
            .navigationDestination(isPresented: $showStats) { StatsView(embedded: true) }
            .navigationDestination(isPresented: $showWork) { WorkView() }
            .navigationDestination(isPresented: $showPlan) { PlanView() }
            .task { if ProcessInfo.processInfo.arguments.contains("-work") { showWork = true } }
            .sheet(item: $editing) { TxEditor(original: $0) }
            .sheet(isPresented: $customizing) { HomeCustomizer() }
            .sheet(item: $options) { HomeCardOptions(id: $0.id) }
            .onDisappear { if edit && options == nil && !customizing { endEdit() } }
            .navigationDestination(isPresented: $showBills) { RecurringList() }
            .navigationDestination(isPresented: $showAccounts) { AccountsList() }
            .sheet(item: $sheetTab) { TabScreen(tab: $0) }
            .task {
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-customize") { customizing = true }
                if args.contains("-editar") { try? await Task.sleep(nanoseconds: 1_500_000_000); startEdit() }
                if let i = args.firstIndex(of: "-accstyle"), i + 1 < args.count { store.state.accountsStyle = args[i + 1] }
            }
        }
    }

    private func startEdit() { Haptic.heavy(); withAnimation(Motion.layout) { edit = true }; store.hideFAB = true }
    private func endEdit() { withAnimation(Motion.layout) { edit = false }; store.hideFAB = false }

    @ViewBuilder private func cell(_ item: HomeItem) -> some View {
        if edit { HomeEditFrame(item: item, width: width, options: { options = item }) { inside(item) } }
        // en el gráfico grande, dejar pulsado es para mirar un día
        else if item.id == "patrimonio" && item.size == .l { inside(item) }
        else { inside(item).simultaneousGesture(LongPressGesture(minimumDuration: 0.6).onEnded { _ in startEdit() }) }
    }

    @ViewBuilder private func inside(_ item: HomeItem) -> some View {
        if !item.with.isEmpty {
            // combinadas: se pasa de una a otra deslizando, todas al mismo tamaño
            let it = item.size == .l ? HomeItem(id: item.id, size: .m, color: item.color, icon: item.icon, fill: item.fill, with: item.with) : item
            VStack(spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach([item.id] + item.with, id: \.self) { id in
                            Button { Haptic.tap(); open(id) } label: { MiniCard(item: it, id: id) }.buttonStyle(PressableStyle(scale: 0.97))
                                .containerRelativeFrame(.horizontal)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                HStack(spacing: 5) { ForEach(0...item.with.count, id: \.self) { _ in Circle().fill(Color.primary.opacity(0.3)).frame(width: 5, height: 5) } }
            }
        } else if item.size == .l {
            card(item.id).environment(\.cardTint, item.color)
        } else {
            Button { Haptic.tap(); open(item.id) } label: { MiniCard(item: item, id: item.id) }.buttonStyle(PressableStyle(scale: 0.97))
        }
    }

    /// al soltar después de dejar pulsada una tarjeta ya se está editando: ese toque no abre nada
    private func tap(_ f: () -> Void) { if !edit { f() } }

    private func open(_ id: String) {
        guard !edit else { return }
        switch id {
        case "semana", "disponible": showPlan = true
        case "horas": showWork = true
        case "recientes": go(.txs)
        case "inversiones": go(.invest)
        case "deudas": go(.debts)
        case "proximos": showBills = true
        case "cuentas": showAccounts = true
        default: showStats = true
        }
    }

    @ViewBuilder private func card(_ id: String) -> some View {
        switch id {
        case "semana": WeekCard { tap { showPlan = true } }
        case "patrimonio": hero
        case "cuentas": accountsStrip
        case "horas": if !store.state.companies.isEmpty || store.state.job != nil { WorkCard { tap { showWork = true } } }
        case "mes": monthCard
        case "categorias": categoriesCard
        case "proximos": upcomingCard
        case "recientes": recentCard
        case "inversiones": investCard
        case "deudas": debtsCard
        case "disponible": allowanceCard
        default: EmptyView()
        }
    }

    /// a la pestaña si está en la barra; si no, en una hoja
    private func go(_ t: MainTab) {
        guard !edit else { return }
        if store.state.settings.tabs.compactMap(MainTab.of).contains(t) { tab = t } else { sheetTab = t }
    }

    // MARK: disponible hoy

    private var allowanceCard: some View {
        let a = store.allowance()
        return HStack(spacing: 18) {
            CoinRing(value: a.base > 0 ? a.left / a.base : 0, size: 104, color: .appAccent, track: .primary.opacity(0.08), coin: a.left < 0 ? .negative : .primary) {
                Text(a.base > 0 ? "\(Int((max(0, a.left / a.base) * 100).rounded())) %" : "—").font(.headline.weight(.bold)).monospacedDigit()
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Disponible hoy").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                if a.base <= 0 { Text("Sin presupuesto").font(.title3.weight(.bold)) }
                else {
                    AmountText(value: a.perDay, font: .system(size: 32, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.6)
                    Text(store.hideAmounts ? "•••• €" : a.left >= 0 ? "\(Money.eur(a.left)) para \(a.daysLeft) \(a.daysLeft == 1 ? "día" : "días")" : "Te has pasado \(Money.eur(-a.left))")
                        .font(.subheadline).foregroundStyle(a.left >= 0 ? Color.secondary : Color.negative)
                }
            }
            Spacer(minLength: 0)
        }
        .card()
    }

    // MARK: inversiones

    @ViewBuilder private var investCard: some View {
        let assets = store.state.assets.filter { !$0.archived }.sorted { store.assetValue($0) > store.assetValue($1) }
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Inversiones", action: "Ver") { go(.invest) }
            HStack {
                AmountText(value: store.investValue, font: .title2.weight(.bold))
                Spacer()
            }
            if assets.isEmpty { Text("Sin inversiones").foregroundStyle(.secondary) }
            ForEach(assets.prefix(4)) { a in
                HStack {
                    Text(a.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                    Spacer()
                    if let ch = store.dayChange(a) {
                        Text((ch >= 0 ? "+" : "") + Money.num(ch) + " %").font(.caption.weight(.bold)).foregroundStyle(ch >= 0 ? Color.income : Color.negative)
                    }
                    AmountText(value: store.assetValue(a), font: .subheadline.weight(.semibold))
                }
            }
        }
        .card()
    }

    // MARK: cuentas claras

    @ViewBuilder private var debtsCard: some View {
        let people = store.peopleSorted.filter { abs(store.debtBalance($0.id)) > 0.004 }
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Cuentas claras", action: "Ver") { go(.debts) }
            HStack(spacing: 12) {
                tile("Te deben", store.owedToMe, "arrow.down.left.circle.fill", .income)
                tile("Debes", store.iOwe, "arrow.up.right.circle.fill", .negative)
            }
            ForEach(people.prefix(4)) { p in
                let b = store.debtBalance(p.id)
                HStack {
                    Text(p.emoji); Text(p.name).font(.subheadline.weight(.semibold))
                    Spacer()
                    AmountText(value: b, signed: true, font: .subheadline.weight(.semibold), color: b >= 0 ? .income : .negative)
                }
            }
        }
        .card()
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        let s = h < 6 ? "Buenas noches" : h < 14 ? "Buenos días" : h < 21 ? "Buenas tardes" : "Buenas noches"
        return "\(s), \(store.state.settings.name)"
    }

    // MARK: patrimonio con gráfico de 30 días

    private var hero: some View {
        let series = store.netWorthSeries(days: 30)
        let first = series.first?.value ?? 0
        let now = store.netWorth
        let point = selected.flatMap { s in series.min(by: { abs($0.date.timeIntervalSince(s)) < abs($1.date.timeIntervalSince(s)) }) }
        let diff = now - first
        return VStack(alignment: .leading, spacing: 6) {
            Text(point.map { Day.header(Day.str($0.date)) } ?? "Patrimonio")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            AmountText(value: point?.value ?? now, font: .system(size: 44, weight: .bold, design: .rounded))
            HStack(spacing: 6) {
                Image(systemName: diff >= 0 ? "arrow.up.right" : "arrow.down.right")
                AmountText(value: diff, signed: true, font: .subheadline.weight(.semibold), color: diff >= 0 ? .income : .negative)
                Text("en 30 días").font(.subheadline).foregroundStyle(.secondary)
            }
            .foregroundStyle(diff >= 0 ? Color.income : Color.negative)
            Chart(series) { p in
                AreaMark(x: .value("Día", p.date), y: .value("€", p.value))
                    .foregroundStyle(LinearGradient(colors: [Color.appAccent.opacity(0.45), Color.appAccent.opacity(0.0)], startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.monotone)
                LineMark(x: .value("Día", p.date), y: .value("€", p.value))
                    .foregroundStyle(Color.appAccent)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                    .interpolationMethod(.monotone)
                if let point, point.date == p.date {
                    RuleMark(x: .value("Día", p.date)).foregroundStyle(Color.primary.opacity(0.35))
                    PointMark(x: .value("Día", p.date), y: .value("€", p.value)).symbolSize(90).foregroundStyle(Color.primary)
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXSelection(value: $selected)
            .frame(height: 130)
            .padding(.top, 8)
            .onChange(of: selected) { _, v in if v != nil { Haptic.select() } }
            HStack {
                stat("Efectivo", store.cashTotal)
                Divider().frame(height: 30)
                stat("Inversiones", store.investValue)
            }
            .padding(.top, 6)
        }
        .card(20)
    }

    private func stat(_ label: String, _ v: Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            AmountText(value: v, font: .headline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: cuentas en tarjetas

    static let accountStyles: [(id: String, name: String, icon: String)] = [
        ("cuadricula", "Cuadrícula de 4", "square.grid.2x2"), ("carrusel", "Carrusel", "rectangle.split.2x1"),
        ("lista", "Lista", "list.bullet"), ("pequeno", "Pequeñas", "square.grid.3x3"), ("grande", "Grandes", "rectangle.stack"),
    ]

    private var accountsStrip: some View {
        let style = store.state.accountsStyle
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Cuentas").font(.title3.weight(.bold))
                Spacer()
                Menu {
                    Picker("Estilo", selection: Binding(get: { store.state.accountsStyle }, set: { v in Haptic.select(); withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.state.accountsStyle = v } })) {
                        ForEach(HomeView.accountStyles, id: \.id) { Label($0.name, systemImage: $0.icon).tag($0.id) }
                    }
                    Button { customizing = true } label: { Label("Ordenar cuentas", systemImage: "arrow.up.arrow.down") }
                } label: {
                    Image(systemName: HomeView.accountStyles.first { $0.id == style }?.icon ?? "square.grid.2x2")
                        .font(.subheadline.weight(.semibold)).frame(width: 34, height: 34)
                        .background(Color.cardBG, in: Circle())
                }
            }
            switch style {
            case "cuadricula":
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(store.accounts) { a in accountLink(a) { accountCard(a, height: 118) } }
                }
            case "lista":
                VStack(spacing: 0) {
                    ForEach(store.accounts) { a in
                        accountLink(a) {
                            HStack(spacing: 12) {
                                if store.state.settings.accountIcons { IconBubble(icon: a.icon, color: a.color, size: 38) }
                                else { Circle().fill(Color(hex: a.color)).frame(width: 10, height: 10) }
                                Text(a.name).font(.body.weight(.semibold)).lineLimit(1)
                                Spacer()
                                AmountText(value: store.value(a), font: .body.weight(.semibold))
                            }
                            .padding(.vertical, 9).contentShape(Rectangle())
                        }
                        if a.id != store.accounts.last?.id { Divider().padding(.leading, 50) }
                    }
                }
                .card(12)
            case "pequeno":
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(store.accounts) { a in
                        accountLink(a) {
                            VStack(alignment: .leading, spacing: 4) {
                                if store.state.settings.accountIcons { Text(a.icon).font(.title3) }
                                Spacer(minLength: 0)
                                Text(a.name).font(.caption.weight(.semibold)).foregroundStyle(ink(a).opacity(0.75)).lineLimit(1)
                                AmountText(value: store.value(a), font: .subheadline.weight(.bold), color: ink(a))
                                    .lineLimit(1).minimumScaleFactor(0.6)
                            }
                            .padding(11).frame(maxWidth: .infinity, alignment: .leading).frame(height: 92)
                            .modifier(AccountBackground(color: gradient(a), radius: 18))
                        }
                    }
                }
            case "grande":
                VStack(spacing: 12) {
                    ForEach(store.accounts) { a in
                        accountLink(a) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    if store.state.settings.accountIcons { Text(a.icon).font(.largeTitle) }
                                    Spacer()
                                    Text(a.type.label).font(.caption.weight(.bold)).padding(.horizontal, 10).padding(.vertical, 5)
                                        .background(ink(a).opacity(0.12), in: Capsule()).foregroundStyle(ink(a))
                                }
                                Spacer(minLength: 0)
                                Text(a.name).font(.headline).foregroundStyle(ink(a).opacity(0.75))
                                AmountText(value: store.value(a), font: .system(size: 34, weight: .bold, design: .rounded), color: ink(a))
                            }
                            .padding(20).frame(maxWidth: .infinity, alignment: .leading).frame(height: 170)
                            .modifier(AccountBackground(color: gradient(a), radius: 26))
                        }
                    }
                }
            default:
                // dos cuentas por pantalla, sin que asome la siguiente
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(store.accounts) { a in
                            accountLink(a) { accountCard(a, height: 128) }
                                .containerRelativeFrame(.horizontal, count: 2, spacing: 12)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollClipDisabled(false)
            }
        }
    }

    private func gradient(_ a: Account) -> Color {
        switch store.state.settings.accountFill {
        case "suave": Color(hex: a.color).opacity(0.22)
        case "oscuro": Color.cardBG
        default: Color(hex: a.color)
        }
    }
    /// tinta oscura del mismo tono, como en el icono
    private func ink(_ a: Account) -> Color { store.state.settings.accountFill == "color" ? Color(hex: a.color).mix(.black, 0.8) : .primary }
    private func accountLink<C: View>(_ a: Account, @ViewBuilder _ c: () -> C) -> some View {
        Button { tap { Haptic.tap(); account = a } } label: { c() }.buttonStyle(PressableStyle())
    }
    private func accountCard(_ a: Account, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                if store.state.settings.accountIcons { Text(a.icon).font(.title2) }
                Spacer()
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(ink(a).opacity(0.5))
            }
            Spacer(minLength: 0)
            Text(a.name).font(.subheadline.weight(.semibold)).foregroundStyle(ink(a).opacity(0.75)).lineLimit(1)
            AmountText(value: store.value(a), font: .title3.weight(.bold), color: ink(a)).lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading).frame(height: height)
        .modifier(AccountBackground(color: gradient(a), radius: 24))
    }

    // MARK: el mes

    private var monthCard: some View {
        let start = store.periodStart(for: Day.today)
        let r = store.periodRange(start)
        let prevR = store.periodRange(Day.add(start, months: -1))
        let spent = store.spent(in: r), earned = store.earned(in: r)
        let elapsed = Day.cal.dateComponents([.day], from: Day.date(start), to: Day.date(Day.today)).day ?? 0
        let prevSpent = store.spent(in: prevR.lowerBound...min(prevR.upperBound, Day.add(prevR.lowerBound, days: elapsed)))
        let prevMonthTotal = store.spent(in: prevR)
        let budget = store.state.categories.filter { $0.kind == .expense }.reduce(0) { $0 + $1.budget }
        return VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: Day.month(start))
            HStack(spacing: 12) {
                tile("Gastado", spent, "arrow.down.circle.fill", .negative)
                tile("Ingresado", earned, "arrow.up.circle.fill", .income)
            }
            HStack {
                Text("Balance del mes").foregroundStyle(.secondary)
                Spacer()
                AmountText(value: earned - spent, signed: true, font: .headline, color: earned - spent >= 0 ? .income : .negative)
            }
            if prevSpent > 0, prevMonthTotal >= 100 {
                let pct = (spent / prevSpent - 1) * 100
                Label(pct <= 0 ? "Llevas un \(Money.num(-pct)) % menos que el mes pasado" : "Llevas un \(Money.num(pct)) % más que el mes pasado",
                      systemImage: pct <= 0 ? "hand.thumbsup.fill" : "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(pct <= 0 ? Color.income : Color.orange)
            }
            if budget > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Presupuesto").font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(Money.eur(spent)) de \(Money.eur(budget))").font(.caption).foregroundStyle(.secondary)
                    }
                    ProgressBar(value: spent / budget, color: spent > budget ? .red : .appAccent)
                }
            }
        }
        .card()
    }

    private func tile(_ label: String, _ v: Double, _ icon: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).font(.title2).foregroundStyle(color)
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            AmountText(value: v, font: .title3.weight(.bold))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: en qué se va el dinero

    private var categoriesCard: some View {
        let r = store.periodRange(store.periodStart(for: Day.today))
        let cats = Array(store.byCategory(in: r).prefix(6))
        let total = cats.reduce(0) { $0 + $1.total }
        return VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "En qué gastas", action: "Análisis") { tap { showStats = true } }
            if cats.isEmpty {
                Text("Aún no hay gastos este mes").foregroundStyle(.secondary)
            } else {
                HStack(spacing: 18) {
                    Chart(cats) { c in
                        SectorMark(angle: .value("€", c.total), innerRadius: .ratio(0.62), angularInset: 2)
                            .cornerRadius(5)
                            .foregroundStyle(Color(hex: c.cat.color))
                    }
                    .frame(width: 120, height: 120)
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(cats.prefix(4))) { c in
                            HStack(spacing: 8) {
                                Text(c.cat.icon)
                                Text(c.cat.name).font(.subheadline).lineLimit(1)
                                Spacer(minLength: 4)
                                Text("\(Int((c.total / max(total, 0.01) * 100).rounded())) %").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .card()
    }

    // MARK: próximos cargos

    @ViewBuilder private var upcomingCard: some View {
        let up = Array(store.upcoming(days: 21).prefix(4))
        if !up.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Próximos cargos")
                ForEach(up) { u in
                    HStack(spacing: 12) {
                        Image(systemName: u.r.type == "invest" ? "chart.line.uptrend.xyaxis.circle.fill" : "calendar.circle.fill")
                            .font(.title).foregroundStyle(u.r.type == "invest" ? Color.income : Color.appAccent)
                        VStack(alignment: .leading) {
                            Text(u.r.name).font(.body.weight(.semibold))
                            Text(Day.header(u.date)).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        AmountText(value: -u.r.amount, font: .body.weight(.semibold))
                    }
                }
            }
            .card()
        }
    }

    // MARK: últimos movimientos

    private var recentCard: some View {
        let recent = Array(store.state.txs.sorted { $0.sortKey > $1.sortKey }.prefix(6))
        return VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Últimos movimientos", action: "Ver todos") { go(.txs) }
            ForEach(recent) { t in
                Button { tap { editing = t } } label: { TxRow(tx: t, showDate: true) }
                    .buttonStyle(.plain)
                    .transition(.asymmetric(insertion: .push(from: .top), removal: .opacity))
                if t.id != recent.last?.id { Divider().padding(.leading, 58) }
            }
        }
        .card()
    }
}


/// elige qué tarjetas salen en Inicio y en qué orden
struct HomeCustomizer: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("En inicio") {
                    ForEach(store.state.home.filter(\.on)) { item in row(item) }
                        .onMove { from, to in move(from, to, on: true) }
                }
                Section("Añadir") {
                    let off = store.state.home.filter { !$0.on }
                    if off.isEmpty { Text("Ya está todo en inicio").foregroundStyle(.secondary) }
                    ForEach(off) { item in row(item) }
                }
                Section("Cuentas") {
                    Picker("Estilo", selection: Binding(get: { store.state.accountsStyle }, set: { v in Haptic.select(); store.state.accountsStyle = v })) {
                        ForEach(HomeView.accountStyles, id: \.id) { Label($0.name, systemImage: $0.icon).tag($0.id) }
                    }
                    ForEach(store.accounts) { a in
                        HStack(spacing: 12) { Text(a.icon); Text(a.name) }
                    }
                    .onMove { from, to in store.moveAccounts(from: from, to: to); Haptic.select() }
                }
                Section {
                    Button("Restablecer") { Haptic.warning(); withAnimation { store.state.home = HomeItem.defaults } }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Personalizar inicio").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { Haptic.success(); dismiss() }.bold() } }
        }
    }

    private func row(_ item: HomeItem) -> some View {
        let info = HomeItem.info(item.id)
        return HStack(spacing: 12) {
            Button {
                Haptic.select()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    if let i = store.state.home.firstIndex(where: { $0.id == item.id }) {
                        var h = store.state.home
                        var it = h.remove(at: i); it.on.toggle()
                        // al añadir, va al final de lo que se ve
                        if it.on { h.insert(it, at: (h.lastIndex(where: \.on) ?? -1) + 1) } else { h.append(it) }
                        store.state.home = h
                    }
                }
            } label: {
                Image(systemName: item.on ? "minus.circle.fill" : "plus.circle.fill")
                    .font(.title2).foregroundStyle(item.on ? Color.red : Color.green)
            }
            .buttonStyle(.plain)
            Image(systemName: info.icon).foregroundStyle(Color.appAccent).frame(width: 26)
            Text(info.name)
        }
    }

    private func move(_ from: IndexSet, _ to: Int, on: Bool) {
        var visible = store.state.home.filter(\.on)
        visible.move(fromOffsets: from, toOffset: to)
        store.state.home = visible + store.state.home.filter { !$0.on }
        Haptic.select()
    }
}

private struct AccountBackground: ViewModifier {
    var color: Color
    var radius: CGFloat
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius * Look.shared.cornerScale, style: .continuous)
        if Look.shared.s.glass { content.glassy(shape, tint: Look.shared.s.accountFill == "oscuro" ? nil : color) }
        else { content.background(color, in: shape) }
    }
}
