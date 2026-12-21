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
    /// expense / income / transfer
    var type: String = "expense"
    var amount: Double
    var accountId: String
    var toAccountId: String? = nil
    var categoryId: String? = nil
    var freq: Freq = .monthly
    var day: Int = 1
    /// próxima fecha yyyy-MM-dd
    var next: String
    var active: Bool = true
}

struct Settings: Codable, Hashable {
    var name: String = ""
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

    static let defaultTabs = ["movimientos", "analisis"]
    static let allTabs = ["movimientos", "analisis"]
}

extension Settings {
    // lee copias antiguas (sin los campos nuevos)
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
        appIcon = v(.appIcon, appIcon)
    }
}

struct Snapshot: Codable, Hashable {
    var d: String
    var v: Double
}

struct AppState: Codable {
    var version: Int = 3
    var seed: Int = 0
    var accounts: [Account] = []
    var categories: [Category] = []
    var txs: [Tx] = []
    var recurring: [Recurring] = []
    var settings = Settings()
    var snapshots: [Snapshot] = []
    /// tarjetas de la pantalla de inicio, en orden (y si se ven o no)
    var home: [HomeItem] = HomeItem.defaults
    /// cómo se ven las cuentas en Inicio: cuadricula, carrusel, lista, pequeno, grande
    var accountsStyle: String = "carrusel"

    init() {}

    // lee también los datos guardados por versiones anteriores (a las que les faltan campos nuevos)
    enum CodingKeys: String, CodingKey { case version, seed, accounts, categories, txs, recurring, settings, snapshots, home, accountsStyle }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 3
        seed = try c.decodeIfPresent(Int.self, forKey: .seed) ?? 0
        accounts = try c.decodeIfPresent([Account].self, forKey: .accounts) ?? []
        categories = try c.decodeIfPresent([Category].self, forKey: .categories) ?? []
        txs = try c.decodeIfPresent([Tx].self, forKey: .txs) ?? []
        recurring = try c.decodeIfPresent([Recurring].self, forKey: .recurring) ?? []
        settings = try c.decodeIfPresent(Settings.self, forKey: .settings) ?? Settings()
        snapshots = try c.decodeIfPresent([Snapshot].self, forKey: .snapshots) ?? []
        home = HomeItem.normalized((try? c.decodeIfPresent([HomeItem].self, forKey: .home)) ?? nil)
        accountsStyle = (try? c.decodeIfPresent(String.self, forKey: .accountsStyle)) ?? "carrusel"
    }
}


// MARK: - Pantalla de inicio personalizable

struct HomeItem: Codable, Hashable, Identifiable {
    var id: String
    var on: Bool = true

    static let all: [(id: String, name: String, icon: String)] = [
        ("patrimonio", "Saldo total y gráfico", "chart.xyaxis.line"),
        ("cuentas", "Cuentas", "creditcard.fill"),
        ("mes", "Resumen del mes", "calendar"),
        ("categorias", "En qué gastas", "chart.pie.fill"),
        ("proximos", "Próximos cargos", "calendar.badge.clock"),
        ("recientes", "Últimos movimientos", "list.bullet"),
        ("disponible", "Disponible hoy", "drop.fill"),
    ]
    static let defaults: [HomeItem] = all.map { HomeItem(id: $0.id, on: $0.id != "disponible") }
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
