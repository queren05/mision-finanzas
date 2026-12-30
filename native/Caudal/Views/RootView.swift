import SwiftUI

enum MainTab: String, Hashable, Identifiable {
    case home, txs, debts, invest, stats, work, goals, more, plan
    var id: String { rawValue }

    /// la pestaña de un id de Ajustes (settings.tabs)
    static func of(_ s: String) -> MainTab? {
        switch s {
        case "movimientos": .txs
        case "cuentas": .debts
        case "inversiones": .invest
        case "analisis": .stats
        case "horas": .work
        case "objetivos": .goals
        default: nil
        }
    }
    static let names: [String: (name: String, icon: String)] = [
        "movimientos": ("Gastos", "list.bullet.rectangle.portrait.fill"),
        "cuentas": ("Cuentas", "person.2.fill"),
        "inversiones": ("Fondos", "chart.line.uptrend.xyaxis"),
        "analisis": ("Análisis", "chart.pie.fill"),
        "horas": ("Horas", "briefcase.fill"),
        "objetivos": ("Objetivos", "target"),
    ]
}

/// la pantalla de una pestaña. Si no está en la barra se abre desde Inicio, con su flecha de volver (`embedded`)
struct TabScreen: View {
    var tab: MainTab
    var embedded = false
    var body: some View {
        switch tab {
        case .txs: TransactionsView(embedded: embedded)
        case .debts: DebtsView(embedded: embedded)
        case .invest: InvestView(embedded: embedded)
        case .stats: StatsView(embedded: embedded)
        case .work: if embedded { WorkView() } else { NavigationStack { WorkView() } }
        case .goals: if embedded { GoalsList() } else { NavigationStack { GoalsList() } }
        case .plan: if embedded { PlanView() } else { NavigationStack { PlanView() } }
        default: EmptyView()
        }
    }
}

struct RootView: View {
    @Environment(Store.self) fileprivate var store
    @State fileprivate var tab: MainTab = .home
    @State private var newTx = false
    @State private var fabSpin = false
    /// pantalla que no está en la barra, abierta encima de Inicio
    @State private var abierta: MainTab? = nil
    /// la que pide un widget: Inicio cierra lo que tenga abierto y la abre
    @State fileprivate var pide: MainTab? = nil
    @State private var repaso = false
    /// el botón de apuntar sale en Inicio y en Gastos
    private var fab: Bool { (tab == .txs || (tab == .home && (abierta == nil || abierta == .txs))) && !store.hideFAB }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: $tab) {
                HomeView(tab: $tab, abierta: $abierta, pide: $pide).tag(MainTab.home)
                    .tabItem { Label("Inicio", systemImage: "house.fill") }
                ForEach(store.state.settings.tabs, id: \.self) { id in
                    if let t = MainTab.of(id), let info = MainTab.names[id] {
                        TabScreen(tab: t).tag(t)
                            .tabItem { Label(info.name, systemImage: info.icon) }
                    }
                }
                MoreView().tag(MainTab.more)
                    .tabItem { Label("Más", systemImage: "ellipsis.circle.fill") }
            }
            .onChange(of: tab) { _, _ in Haptic.select() }
            .onChange(of: store.state.settings.tabs) { _, tabs in
                if tab != .home && tab != .more && !tabs.compactMap(MainTab.of).contains(tab) { tab = .home }
            }

            // botón de apuntar, siempre a mano
            ZStack(alignment: .bottomTrailing) {
            if fab {
                Button {
                    Haptic.heavy()
                    fabSpin.toggle()
                    newTx = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 26, weight: .bold))
                        .rotationEffect(.degrees(fabSpin ? 90 : 0))
                        .foregroundStyle(Color.appAccent.mix(.black, 0.85))
                        .frame(width: 62, height: 62)
                        .modifier(FabBackground())
                }
                .buttonStyle(PressableStyle(scale: 0.86))
                .padding(.trailing, 20)
                .padding(.bottom, 96)
                .transition(.scale.combined(with: .opacity))
                .animation(.spring(response: 0.4, dampingFraction: 0.6), value: fabSpin)
            }
            }
            // la animación se queda en el botón: si se pone en toda la pantalla, el contenido de la pestaña
            // nueva también se anima al cambiar y da tirones
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: fab)

            // aviso para deshacer el último borrado
            ZStack(alignment: .bottom) {
            if let t = store.lastDeleted {
                UndoToast(text: "«\(t.title.isEmpty ? t.type.label : t.title)» eliminado") {
                    Haptic.success(); store.undoDelete()
                } dismiss: {
                    withAnimation { store.lastDeleted = nil }
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 170)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .id(t.id)
            }
            }
            .frame(maxWidth: .infinity)
            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: store.lastDeleted)
        }
        .sheet(isPresented: $newTx) { TxEditor(original: nil) }
        .sheet(isPresented: $repaso) { RepasoView() }
        // al tocar un widget: caudal://nuevo · caudal://tab/txs|invest|debts|home|more
        .onOpenURL { url in
            switch url.host {
            case "nuevo":
                newTx = true
            case "repaso": repaso = true
            case "tab":
                let t = url.pathComponents.filter { $0 != "/" }.first ?? "home"
                switch t {
                case "txs": go(.txs)
                case "invest": go(.invest)
                case "debts": go(.debts)
                case "more": go(.more)
                case "plan": go(.plan)
                default: go(.home)
                }
            default: break
            }
        }
        .task {
            // (capturas automáticas: -tab txs|invest|stats|more, -new abre el teclado de apuntar)
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-tab"), i + 1 < args.count {
                switch args[i + 1] {
                case "txs": go(.txs)
                case "invest": go(.invest)
                case "debts": go(.debts)
                case "stats": go(.stats)
                case "goals": go(.goals)
                case "more": go(.more)
                default: break
                }
            }
            if args.contains("-new") { newTx = true }
            if args.contains("-repaso") { store.state.dudas = [Duda(date: Day.today, time: "18:20", text: "Pagaste 12 $ en Steam")]; repaso = true }
            if args.contains("-widgets") { tab = .more }
            if args.contains("-lookdemo") {   // (solo para las capturas del simulador)
                store.state.settings.background = "agua"
                store.state.settings.cardStyle = "cristal"
                if let i = store.state.home.firstIndex(where: { $0.id == "disponible" }) {
                    var h = store.state.home
                    var it = h.remove(at: i); it.on = true
                    h.insert(it, at: 1)
                    store.state.home = h
                }
            }
            if args.contains("-portfolio") {   // (solo para las capturas del simulador: datos inventados, nada real)
                var st = store.state
                let main = Account(name: "Cuenta nómina", type: .corriente, initial: 1450, color: "#8fb4ff", icon: "🏦", order: 0)
                let save = Account(name: "Ahorro", type: .ahorro, initial: 3200, color: "#c9a0dc", icon: "🐷", order: 1)
                let broker = Account(name: "Bróker", type: .broker, initial: 0, color: "#6fd49b", icon: "📈", order: 2)
                st.accounts = [main, save, broker]
                var txs: [Tx] = []
                let spend: [(String, String, Double)] = [("c_super", "Mercadona", 42.3), ("c_snack", "Café", 1.8), ("c_transp", "Metro", 12.2), ("c_rest", "Cena con amigos", 28.5),
                    ("c_subs", "Spotify", 10.99), ("c_super", "Lidl", 31.7), ("c_ocio", "Cine", 9), ("c_coche", "Gasolina", 45), ("c_compras", "Decathlon", 24.99),
                    ("c_snack", "Café", 1.8), ("c_super", "Mercadona", 38.9), ("c_fact", "Movil", 15), ("c_rest", "Menú del día", 13.5), ("c_salud", "Farmacia", 8.4)]
                for (k, s) in spend.enumerated() {
                    txs.append(Tx(type: .expense, amount: s.2, accountId: main.id, categoryId: s.0, date: Day.add(Day.today, days: -(k * 2)), time: "1\(k % 9):30", title: s.1))
                }
                txs.append(Tx(type: .income, amount: 1480, accountId: main.id, categoryId: "i_nomina", date: Day.add(Day.today, days: -22), time: "08:00", title: "Nómina"))
                txs.append(Tx(type: .transfer, amount: 250, accountId: main.id, toAccountId: save.id, date: Day.add(Day.today, days: -21), time: "09:00", title: "Ahorro del mes"))
                st.txs = txs
                st.assets = [
                    Asset(symbol: "S&P 500", ySymbol: "SXR8.DE", name: "S&P 500 (Acc)", accountId: broker.id, manualPrice: 600, color: "#f0c46a",
                          ops: [AssetOp(qty: 1.2, price: 560, date: Day.add(Day.today, days: -120), cashAccountId: save.id),
                                AssetOp(qty: 0.8, price: 585, date: Day.add(Day.today, days: -40), cashAccountId: save.id)]),
                    Asset(symbol: "MSCI World", ySymbol: "EUNL.DE", name: "MSCI World (Acc)", accountId: broker.id, manualPrice: 105, color: "#5fd3c8",
                          ops: [AssetOp(qty: 6, price: 98, date: Day.add(Day.today, days: -90), cashAccountId: save.id)]),
                ]
                st.job = Job(company: "Empresa", start: "2026-01-01", net: 1480, payDay: 30, accountId: save.id)
                st.companies = []; st.shifts = []; st.people = []; st.debts = []; st.recurring = [Recurring(name: "Spotify", amount: 10.99, accountId: main.id, categoryId: "c_subs", day: 5, next: Day.add(Day.today, days: 8)), Recurring(name: "Gimnasio", amount: 29.9, accountId: main.id, categoryId: "c_deporte", day: 12, next: Day.add(Day.today, days: 15))]
                st.plan = SavingPlan(start: Day.add(Day.today, days: -40), spendId: main.id, saveId: save.id, steps: [.init(from: "2026-01-01", weekly: 150, monthly: 660)])
                st.txs.append(Tx(type: .income, amount: 660, accountId: save.id, categoryId: "i_nomina", date: Day.add(Day.today, days: -22), time: "08:00", title: "Nómina"))
                st.home = [HomeItem(id: "semana")] + HomeItem.defaults.filter { $0.id != "semana" }
                store.state = st
            }
            if args.contains("-plan") { go(.plan) }
            if args.contains("-glass") { store.state.settings.glass = true; store.state.settings.background = "brillo" }
            if args.contains("-mezcla") {
                store.state.home = [HomeItem(id: "semana"), HomeItem(id: "patrimonio", size: .s), HomeItem(id: "mes", size: .s, color: "#86ddb4", fill: true),
                                    HomeItem(id: "cuentas", size: .m, with: ["deudas"]), HomeItem(id: "categorias", size: .s, color: "#f6c850"),
                                    HomeItem(id: "proximos", size: .s, color: "#8cc2ff", icon: false, fill: true), HomeItem(id: "recientes")]
            }
            if args.contains("-demodebts"), store.state.people.isEmpty {   // (solo para las capturas del simulador)
                let a = Person(name: "Jorlo", emoji: "🥸", color: "#5fe0a0", phone: "600000000")
                let b = Person(name: "Álvaro", emoji: "🦊", color: "#ffa94d")
                let c = Person(name: "Daria", emoji: "🌸", color: "#ff9ecf")
                store.state.people = [a, b, c]
                store.state.debts = [DebtMove(personId: a.id, amount: 12.5, kind: .split, concept: "Cena del viernes", date: Day.add(Day.today, days: -2), total: 37.5),
                                     DebtMove(personId: b.id, amount: 12.5, kind: .split, concept: "Cena del viernes", date: Day.add(Day.today, days: -2), total: 37.5),
                                     DebtMove(personId: c.id, amount: -8, kind: .debt, concept: "Entradas del cine", date: Day.add(Day.today, days: -1)),
                                     DebtMove(personId: a.id, amount: -5, kind: .pay, date: Day.today)]
            }
            await Prices.refresh(store)
        }
    }
}

extension RootView {
    /// a la pestaña si está en la barra; si no, encima de Inicio
    fileprivate func go(_ t: MainTab) {
        if t == .home || t == .more || store.state.settings.tabs.compactMap(MainTab.of).contains(t) { tab = t } else { tab = .home; pide = t }
    }
}

struct UndoToast: View {
    var text: String
    var undo: () -> Void
    var dismiss: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "trash.fill").foregroundStyle(.red)
            Text(text).font(.subheadline.weight(.medium)).lineLimit(1)
            Spacer(minLength: 4)
            Button("Deshacer", action: undo).font(.subheadline.weight(.bold))
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(.regularMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.35), radius: 16, y: 8)
        .padding(.horizontal, 20)
        .task {
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            dismiss()
        }
    }
}

private struct FabBackground: ViewModifier {
    func body(content: Content) -> some View {
        if Look.shared.s.glass { content.glassy(Circle(), tint: Look.shared.accent, interactive: true) }
        else { content.background(Color.appAccent, in: Circle()).shadow(color: .black.opacity(0.3), radius: 10, y: 5) }
    }
}
