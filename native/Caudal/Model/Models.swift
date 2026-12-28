import Foundation

// MARK: - Modelo de datos (se guarda como JSON en Documentos)

enum AccountType: String, Codable, CaseIterable, Identifiable {
    case corriente, ahorro, efectivo, tarjeta, exchange, broker, activo, deuda, otro
    var id: String { rawValue }
    var label: String {
        switch self {
        case .corriente: "Cuenta corriente"
        case .ahorro: "Ahorro"
        case .efectivo: "Efectivo"
        case .tarjeta: "Tarjeta de crédito"
        case .exchange: "Exchange cripto"
        case .broker: "Bróker"
        case .activo: "Bien (casa, coche…)"
        case .deuda: "Préstamo o hipoteca"
        case .otro: "Otro"
        }
    }
    var icon: String {
        switch self {
        case .corriente: "🏦"
        case .ahorro: "🐷"
        case .efectivo: "💶"
        case .tarjeta: "💳"
        case .exchange: "🪙"
        case .broker: "📊"
        case .activo: "🏠"
        case .deuda: "📉"
        case .otro: "💼"
        }
    }
}

struct Account: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    var type: AccountType = .corriente
    var currency: String = "EUR"
    var initial: Double = 0
    var color: String = "#8fb4ff"
    var icon: String = "🏦"
    var includeInTotal: Bool = true
    var archived: Bool = false
    var order: Int = 0
    var note: String = ""
}

enum CatKind: String, Codable, CaseIterable, Identifiable {
    case expense, income
    var id: String { rawValue }
    var label: String { self == .expense ? "Gasto" : "Ingreso" }
}

struct Category: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var kind: CatKind = .expense
    var name: String
    var icon: String = "📦"
    var color: String = "#a9b3c2"
    var budget: Double = 0
    var keywords: String = ""
    var hidden: Bool = false
}

enum TxType: String, Codable, CaseIterable, Identifiable {
    case expense, income, transfer, adjust
    var id: String { rawValue }
    var label: String {
        switch self {
        case .expense: "Gasto"
        case .income: "Ingreso"
        case .transfer: "Transferencia"
        case .adjust: "Ajuste de saldo"
        }
    }
}

struct Tx: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var type: TxType = .expense
    /// Siempre positivo, salvo en los ajustes (llevan signo).
    var amount: Double
    var accountId: String
    var toAccountId: String? = nil
    var categoryId: String? = nil
    /// yyyy-MM-dd
    var date: String
    /// HH:mm
    var time: String = "12:00"
    var title: String = ""
    var note: String = ""
    var excluded: Bool = false
    var recurringId: String? = nil

    var sortKey: String { date + " " + time }
}

enum Freq: String, Codable, CaseIterable, Identifiable {
    case weekly, monthly, yearly
    var id: String { rawValue }
    var label: String {
        switch self {
        case .weekly: "Cada semana"
        case .monthly: "Cada mes"
        case .yearly: "Cada año"
        }
    }
}

struct Recurring: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    /// expense / income / transfer / invest (compra de un activo con el dinero de la cuenta)
    var type: String = "expense"
    var amount: Double
    var accountId: String
    var toAccountId: String? = nil
    var categoryId: String? = nil
    var assetId: String? = nil
    var freq: Freq = .monthly
    var day: Int = 1
    /// próxima fecha yyyy-MM-dd
    var next: String
    var active: Bool = true
    /// último pago (compras a plazos): después se para solo
    var until: String? = nil
}

enum OpSide: String, Codable, CaseIterable, Identifiable {
    case buy, sell, reward
    var id: String { rawValue }
    var label: String {
        switch self {
        case .buy: "Compra"
        case .sell: "Venta"
        case .reward: "Recompensa"
        }
    }
}

struct AssetOp: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var side: OpSide = .buy
    var qty: Double
    var price: Double
    var fee: Double = 0
    var date: String
    /// cuenta de la que sale (o a la que entra) el dinero
    var cashAccountId: String? = nil
}

struct Asset: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    /// "stock" o "crypto"
    var kind: String = "stock"
    var symbol: String
    /// símbolo de Yahoo Finance (p. ej. IUSQ.DE, BTC-EUR)
    var ySymbol: String
    var name: String
    var isin: String = ""
    var accountId: String? = nil
    var manualPrice: Double = 0
    var color: String = "#6fd49b"
    var archived: Bool = false
    var ops: [AssetOp] = []
}

struct Goal: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    var icon: String = "🎯"
    var color: String = "#f0c46a"
    var target: Double
    var saved: Double = 0
    /// yyyy-MM-dd o vacío
    var deadline: String = ""
    /// si está puesto, lo ahorrado es el valor de esa cuenta (si no, las aportaciones a mano)
    var accountId: String? = nil
}

struct Settings: Codable, Hashable {
    var name: String = "David"
    var accent: String = "#e4b3cb"
    var hideAmountsOnLaunch: Bool = false
    var faceID: Bool = false
    var monthStart: Int = 1

    // Personalizar (los valores por defecto son como ha sido siempre la app)
    /// dark, light o system
    var theme: String = "dark"
    var amoled: Bool = false
    /// sencilla, burbuja, elegante o maquina
    var font: String = "sencilla"
    /// pequena, normal o grande
    var textSize: String = "normal"
    /// solida, cristal o contorno
    var cardStyle: String = "solida"
    /// suaves, redondas o muy
    var corners: String = "redondas"
    /// comoda o compacta
    var density: String = "comoda"
    /// liso, agua, brillo o puntos
    var background: String = "liso"
    var hideCents: Bool = false
    var haptics: Bool = true
    var sounds: Bool = false
    var ripple: Bool = false
    var reducedMotion: Bool = false
    /// pestañas entre Inicio y Más, en orden
    var tabs: [String] = Settings.defaultTabs
    var mascot: Bool = false
    var mascotHat: String = "nada"
    /// "" = el color de la app
    var mascotColor: String = ""
    /// "" = el icono de siempre
    var appIcon: String = ""
    /// todo con Liquid Glass (iOS 26 o más)
    var glass: Bool = false
    /// las cuentas de Inicio: con su emoji y con qué fondo (color, suave, oscuro)
    var accountIcons: Bool = true
    var accountFill: String = "color"
    /// aspecto de cada widget
    var widgets: [String: WLook] = [:]

    static let defaultTabs = ["movimientos", "cuentas", "inversiones"]
    static let allTabs = ["movimientos", "cuentas", "inversiones", "analisis", "horas", "objetivos"]
}

extension Settings {
    // lee copias antiguas (sin los campos nuevos) y las de Android
    init(from d: Decoder) throws {
        self.init()
        let c = try d.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ k: CodingKeys, _ def: T) -> T { ((try? c.decodeIfPresent(T.self, forKey: k)) ?? nil) ?? def }
        name = v(.name, name); accent = v(.accent, accent); hideAmountsOnLaunch = v(.hideAmountsOnLaunch, hideAmountsOnLaunch)
        faceID = v(.faceID, faceID); monthStart = v(.monthStart, monthStart)
        theme = v(.theme, theme); amoled = v(.amoled, amoled); font = v(.font, font); textSize = v(.textSize, textSize)
        cardStyle = v(.cardStyle, cardStyle); corners = v(.corners, corners); density = v(.density, density)
        background = v(.background, background); hideCents = v(.hideCents, hideCents); haptics = v(.haptics, haptics)
        sounds = v(.sounds, sounds); ripple = v(.ripple, ripple); reducedMotion = v(.reducedMotion, reducedMotion)
        tabs = v(.tabs, tabs).filter { Settings.allTabs.contains($0) }
        mascot = v(.mascot, mascot); mascotHat = v(.mascotHat, mascotHat); mascotColor = v(.mascotColor, mascotColor)
        appIcon = v(.appIcon, appIcon); glass = v(.glass, glass); accountIcons = v(.accountIcons, accountIcons); accountFill = v(.accountFill, accountFill); widgets = v(.widgets, widgets)
    }
}

struct Quote: Codable, Hashable {
    var price: Double
    var previousClose: Double
    var currency: String
    var updated: Date
}

struct Snapshot: Codable, Hashable {
    var d: String
    var v: Double
}

// MARK: - Cuentas Claras (deudas con amigos)

struct Person: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    var emoji: String = "😎"
    var color: String = "#b9a4ff"
    var nick: String = ""
    var phone: String = ""
    var photo: Data? = nil
}

enum DebtKind: String, Codable, CaseIterable, Identifiable {
    case owe, debt, split, theypaid, pay, ipay
    var id: String { rawValue }
    var label: String {
        switch self {
        case .owe: "Te debe"
        case .debt: "Le debes"
        case .split: "Gasto a medias"
        case .theypaid: "Pagó por ti"
        case .pay: "Te ha pagado"
        case .ipay: "Le has pagado"
        }
    }
}

/// amount > 0: esa persona te debe; amount < 0: tú le debes
struct DebtMove: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var personId: String
    var amount: Double
    var kind: DebtKind
    var concept: String = ""
    var date: String
    var created: Date = Date()
    var group: String? = nil
    var total: Double? = nil
}

/// un aviso del banco que no se ha podido apuntar solo: se resuelve en el repaso
struct Duda: Codable, Identifiable, Hashable {
    /// el saldo del banco no cuadra
    static let sale = "saldo-sale", entra = "saldo-entra"
    var id: String = UUID().uuidString
    var date: String
    var time: String = "12:00"
    var text: String
    /// 0 si no se sabe o no está en euros
    var amount: Double = 0
}

struct AppState: Codable {
    var version: Int = 3
    var seed: Int = 0
    var accounts: [Account] = []
    var categories: [Category] = []
    var txs: [Tx] = []
    var recurring: [Recurring] = []
    var assets: [Asset] = []
    var goals: [Goal] = []
    var settings = Settings()
    var quotes: [String: Quote] = [:]
    var snapshots: [Snapshot] = []
    var people: [Person] = []
    var debts: [DebtMove] = []
    var companies: [Company] = []
    var shifts: [Shift] = []
    /// contrato indefinido (sueldo fijo al mes)
    var job: Job? = nil
    /// tarjetas de la pantalla de inicio, en orden (y si se ven o no)
    var home: [HomeItem] = HomeItem.defaults
    /// cómo se ven las cuentas en Inicio: cuadricula, carrusel, lista, pequeno, grande
    var accountsStyle: String = "carrusel"
    /// nóminas guardadas (foto en el servidor y su desglose)
    var payslips: [Payslip] = []
    /// plan de ahorro: tope a la semana y lo que se guarda de cada nómina
    var plan: SavingPlan? = nil
    /// avisos por aclarar
    var dudas: [Duda] = []

    init() {}

    // lee también los datos guardados por versiones anteriores (a las que les faltan campos nuevos)
    enum CodingKeys: String, CodingKey { case version, seed, accounts, categories, txs, recurring, assets, goals, settings, quotes, snapshots, people, debts, companies, shifts, job, home, accountsStyle, payslips, plan, dudas }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 3
        seed = try c.decodeIfPresent(Int.self, forKey: .seed) ?? 0
        accounts = try c.decodeIfPresent([Account].self, forKey: .accounts) ?? []
        categories = try c.decodeIfPresent([Category].self, forKey: .categories) ?? []
        txs = try c.decodeIfPresent([Tx].self, forKey: .txs) ?? []
        recurring = try c.decodeIfPresent([Recurring].self, forKey: .recurring) ?? []
        assets = try c.decodeIfPresent([Asset].self, forKey: .assets) ?? []
        goals = try c.decodeIfPresent([Goal].self, forKey: .goals) ?? []
        settings = try c.decodeIfPresent(Settings.self, forKey: .settings) ?? Settings()
        quotes = try c.decodeIfPresent([String: Quote].self, forKey: .quotes) ?? [:]
        snapshots = try c.decodeIfPresent([Snapshot].self, forKey: .snapshots) ?? []
        people = try c.decodeIfPresent([Person].self, forKey: .people) ?? []
        debts = try c.decodeIfPresent([DebtMove].self, forKey: .debts) ?? []
        dudas = try c.decodeIfPresent([Duda].self, forKey: .dudas) ?? []
        companies = try c.decodeIfPresent([Company].self, forKey: .companies) ?? []
        shifts = try c.decodeIfPresent([Shift].self, forKey: .shifts) ?? []
        job = (try? c.decodeIfPresent(Job.self, forKey: .job)) ?? nil
        home = HomeItem.normalized((try? c.decodeIfPresent([HomeItem].self, forKey: .home)) ?? nil)
        accountsStyle = (try? c.decodeIfPresent(String.self, forKey: .accountsStyle)) ?? "carrusel"
        payslips = (try? c.decodeIfPresent([Payslip].self, forKey: .payslips)) ?? []
        plan = (try? c.decodeIfPresent(SavingPlan.self, forKey: .plan)) ?? nil
    }
}


// MARK: - Pantalla de inicio personalizable

struct HomeItem: Codable, Hashable, Identifiable {
    enum Size: String, Codable, CaseIterable, Identifiable {
        case s, m, l
        var id: String { rawValue }
        var name: String { switch self { case .s: "Pequeña"; case .m: "Mediana"; case .l: "Grande" } }
    }
    var id: String
    var on: Bool = true
    var size: Size = .l
    /// "" = el de la app
    var color: String = ""
    var icon: Bool = true
    /// fondo entero de su color (en pequeña y mediana)
    var fill: Bool = false
    /// otras tarjetas en el mismo sitio: se pasa de una a otra deslizando
    var with: [String] = []

    init(id: String, on: Bool = true, size: Size = .l, color: String = "", icon: Bool = true, fill: Bool = false, with: [String] = []) {
        self.id = id; self.on = on; self.size = size; self.color = color; self.icon = icon; self.fill = fill; self.with = with
    }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        on = try c.decodeIfPresent(Bool.self, forKey: .on) ?? true
        size = (try? c.decodeIfPresent(Size.self, forKey: .size)) ?? .l
        color = (try? c.decodeIfPresent(String.self, forKey: .color)) ?? ""
        icon = (try? c.decodeIfPresent(Bool.self, forKey: .icon)) ?? true
        fill = (try? c.decodeIfPresent(Bool.self, forKey: .fill)) ?? false
        with = (try? c.decodeIfPresent([String].self, forKey: .with)) ?? []
    }

    static let all: [(id: String, name: String, icon: String)] = [
        ("semana", "Esta semana", "calendar.day.timeline.left"),
        ("patrimonio", "Patrimonio y gráfico", "chart.xyaxis.line"),
        ("cuentas", "Cuentas", "creditcard.fill"),
        ("horas", "Horas trabajadas", "clock.fill"),
        ("mes", "Resumen del mes", "calendar"),
        ("categorias", "En qué gastas", "chart.pie.fill"),
        ("proximos", "Próximos cargos", "calendar.badge.clock"),
        ("recientes", "Últimos movimientos", "list.bullet"),
        ("inversiones", "Inversiones", "chart.line.uptrend.xyaxis"),
        ("deudas", "Cuentas claras", "person.2.fill"),
        ("disponible", "Disponible hoy", "drop.fill"),
    ]
    static let defaults: [HomeItem] = all.map { HomeItem(id: $0.id, on: !["semana", "inversiones", "deudas", "disponible"].contains($0.id)) }
    static func info(_ id: String) -> (name: String, icon: String) {
        all.first { $0.id == id }.map { ($0.name, $0.icon) } ?? (id, "square")
    }
    /// quita lo desconocido y añade al final (apagado) lo que falte
    static func normalized(_ list: [HomeItem]?) -> [HomeItem] {
        guard let list, !list.isEmpty else { return defaults }
        var out = list.filter { i in all.contains { $0.id == i.id } }
        for d in defaults where !out.contains(where: { $0.id == d.id }) { out.append(HomeItem(id: d.id, on: false)) }
        return out
    }
}
