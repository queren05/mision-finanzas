import Foundation

// MARK: - 1. Panel de vida

struct TaskItem: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var title: String
    var done: Bool = false
    var priority: Bool = false
    /// yyyy-MM-dd o vacío
    var due: String = ""
    var created: Date = Date()
    var doneAt: Date? = nil
}

/// recordatorio con fecha y hora: salta una notificación
struct Reminder: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var title: String = ""
    var note: String = ""
    var date: Date = Date()
    /// "", "dia", "semana", "mes", "año"
    var repeats: String = ""

    init(title: String = "", note: String = "", date: Date = Date(), repeats: String = "") {
        self.title = title; self.note = note; self.date = date; self.repeats = repeats
    }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? UUID().uuidString
        title = (try? c.decodeIfPresent(String.self, forKey: .title)) ?? ""
        note = (try? c.decodeIfPresent(String.self, forKey: .note)) ?? ""
        date = (try? c.decodeIfPresent(Date.self, forKey: .date)) ?? Date()
        repeats = (try? c.decodeIfPresent(String.self, forKey: .repeats)) ?? ""
    }
}

struct Briefing: Codable, Hashable {
    var date: String
    var text: String
}

// MARK: - 2. Segundo cerebro

enum BrainFolder: String, Codable, CaseIterable, Identifiable {
    case contratos, alquileres, seguros, finanzas, salud, notas, recibos, documentos, otros
    var id: String { rawValue }
    var label: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
    var icon: String {
        switch self {
        case .contratos: "signature"
        case .alquileres: "house.fill"
        case .seguros: "shield.lefthalf.filled"
        case .finanzas: "eurosign.circle.fill"
        case .salud: "cross.case.fill"
        case .notas: "note.text"
        case .recibos: "receipt.fill"
        case .documentos: "doc.text.fill"
        case .otros: "folder.fill"
        }
    }
    var color: String {
        switch self {
        case .contratos: "#b39cff"
        case .alquileres: "#ff9f7a"
        case .seguros: "#7ac8ff"
        case .finanzas: "#6fd49b"
        case .salud: "#ff8686"
        case .notas: "#f0c46a"
        case .recibos: "#62cfd0"
        case .documentos: "#8fb4ff"
        case .otros: "#a9b3c2"
        }
    }
}

struct BrainDoc: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var title: String
    var folder: BrainFolder = .documentos
    /// "pdf", "image", "note"
    var kind: String = "note"
    /// archivo guardado en Documentos/files (si lo hay)
    var file: String? = nil
    /// texto del documento (de la nota, del PDF o reconocido en la foto)
    var text: String = ""
    var summary: String = ""
    var created: Date = Date()
    /// importe total (recibos y facturas)
    var amount: Double? = nil
    /// fecha del documento (yyyy-MM-dd) y fecha en que vence o se renueva
    var docDate: String = ""
    var due: String = ""
    /// tienda, empresa o quien lo emite
    var issuer: String = ""
}

extension BrainDoc {
    /// importe y fechas en una línea, para Claude
    var facts: String {
        var f: [String] = []
        if !issuer.isEmpty { f.append("Emisor: \(issuer)") }
        if let amount { f.append("Importe: \(String(format: "%.2f", amount)) €") }
        if !docDate.isEmpty { f.append("Fecha: \(docDate)") }
        if !due.isEmpty { f.append("Vence: \(due)") }
        return f.joined(separator: ". ")
    }
    enum CodingKeys: String, CodingKey { case id, title, folder, kind, file, text, summary, created, amount, docDate, due, issuer }
    // tolera documentos guardados por versiones anteriores
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? "Documento"
        folder = (try? c.decodeIfPresent(BrainFolder.self, forKey: .folder)) ?? .documentos
        kind = try c.decodeIfPresent(String.self, forKey: .kind) ?? "note"
        file = try c.decodeIfPresent(String.self, forKey: .file)
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        summary = try c.decodeIfPresent(String.self, forKey: .summary) ?? ""
        created = try c.decodeIfPresent(Date.self, forKey: .created) ?? Date()
        amount = try c.decodeIfPresent(Double.self, forKey: .amount)
        docDate = try c.decodeIfPresent(String.self, forKey: .docDate) ?? ""
        due = try c.decodeIfPresent(String.self, forKey: .due) ?? ""
        issuer = try c.decodeIfPresent(String.self, forKey: .issuer) ?? ""
    }
}

struct QA: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var question: String
    var answer: String
    var sources: [String] = []
    var date: Date = Date()
}

// MARK: - 3. Agente de revisión

struct CheckIn: Codable, Identifiable, Hashable {
    var id: String { date }
    var date: String
    var mood: Int = 3
    var text: String = ""
    var wins: [String] = []
    var improve: [String] = []
}

struct WeeklyReview: Codable, Identifiable, Hashable {
    var id: String { weekStart }
    var weekStart: String
    var summary: [String] = []
    var improvements: [String] = []
    var focus: String = ""
    var goal: String = ""
    var habit: String = ""
}

// MARK: - 4. Kit de marca

struct BrandInfo: Codable, Hashable {
    var about = ""
    var samples = ""
    var visual = ""
    var audience = ""
    var offer = ""
    var avoid = ""
}

struct BrandColor: Codable, Hashable { var name: String; var hex: String }

struct BrandKit: Codable, Hashable {
    var name: String = ""
    var tagline: String = ""
    var colors: [BrandColor] = []
    var headingFont: String = "rounded"
    var bodyFont: String = "default"
    var tone: [String] = []
    var visual: [String] = []
    var created: Date = Date()
}

struct BrandPiece: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    /// post, email, web, propuesta
    var type: String
    var topic: String
    var title: String = ""
    var text: String
    var date: Date = Date()
}

// MARK: - 5. Biblioteca de vida

enum ItemKind: String, Codable, CaseIterable, Identifiable {
    case libro, articulo, podcast, video, curso
    var id: String { rawValue }
    var label: String {
        switch self {
        case .libro: "Libro"
        case .articulo: "Artículo"
        case .podcast: "Podcast"
        case .video: "Vídeo"
        case .curso: "Curso"
        }
    }
    var icon: String {
        switch self {
        case .libro: "book.closed.fill"
        case .articulo: "newspaper.fill"
        case .podcast: "mic.fill"
        case .video: "play.rectangle.fill"
        case .curso: "graduationcap.fill"
        }
    }
}

enum ItemStatus: String, Codable, CaseIterable, Identifiable {
    case pendiente, enCurso, terminado
    var id: String { rawValue }
    var label: String {
        switch self {
        case .pendiente: "Pendiente"
        case .enCurso: "En curso"
        case .terminado: "Terminado"
        }
    }
}

struct LibItem: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var kind: ItemKind = .libro
    var title: String
    var author: String = ""
    var status: ItemStatus = .pendiente
    var rating: Int = 0
    var notes: String = ""
    var ideas: [String] = []
    var color: String = "#b39cff"
    var created: Date = Date()
    var finished: String = ""
}

// MARK: - Ajustes y estado

struct Settings: Codable, Hashable {
    var name: String = "David"
    var accent: String = "#b39cff"
    var notifyBriefing: Bool = true
    var briefingHour: Int = 8
    var notifyCheckIn: Bool = true
    var checkInHour: Int = 22
    var notifyWeekly: Bool = true
    var faceID: Bool = false
    /// usar Claude (si está apagado no sale nada de IA)
    var ai: Bool = true
    /// tarjetas de Hoy, en orden, y las que están quitadas
    var todayOrder: [String] = Settings.allModules
    var todayHidden: [String] = ["cine"]
    /// pestañas entre Hoy y el final de la barra (máximo 4)
    var tabs: [String] = Settings.defaultTabs
    /// Jellyfin (la contraseña no se guarda; la sesión va en el Llavero)
    var jellyfinURL: String = "http://100.99.241.98:8097"
    var jellyfinUser: String = ""
    var jellyfinUserId: String = ""
    var jellyfinLastSync: Date? = nil
    var askRating: Bool = true
    var notifySmoke: Bool = true
    // aspecto (los mismos ajustes que en Caudal)
    var theme: String = "dark"
    var amoled: Bool = false
    var font: String = "sencilla"
    var textSize: String = "normal"
    var cardStyle: String = "solida"
    var corners: String = "redondas"
    var density: String = "comoda"
    var background: String = "liso"
    var glass: Bool = false
    var reducedMotion: Bool = false
    var haptics: Bool = true
    var appIcon: String = ""
    /// partes de Hoy que se ven, en orden, y cómo salen los propósitos (grande o cuadricula)
    var hoy: [String] = Settings.allHoy
    var hoyStyle: String = "grande"
    static let allHoy = ["propositos", "comida", "salud", "logros", "ano"]

    static let allModules = ["resumen", "semana", "briefing", "agenda", "recordatorios", "prioridades", "tareas", "humo", "cine", "deseos"]
    static let defaultTabs = ["cerebro", "revision", "cine", "marca"]
    static let maxTabs = 4

    init() {}
    enum CodingKeys: String, CodingKey {
        case name, accent, notifyBriefing, briefingHour, notifyCheckIn, checkInHour, notifyWeekly, faceID
        case ai, todayOrder, todayHidden, tabs, jellyfinURL, jellyfinUser, jellyfinUserId, jellyfinLastSync, askRating, notifySmoke
        case theme, amoled, font, textSize, cardStyle, corners, density, background, glass, reducedMotion, haptics, appIcon, hoy, hoyStyle
    }
    // tolera ajustes guardados por versiones anteriores
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        let def = Settings()
        func v<T: Decodable>(_ k: CodingKeys, _ x: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? x }
        name = v(.name, def.name); accent = v(.accent, def.accent)
        notifyBriefing = v(.notifyBriefing, def.notifyBriefing); briefingHour = v(.briefingHour, def.briefingHour)
        notifyCheckIn = v(.notifyCheckIn, def.notifyCheckIn); checkInHour = v(.checkInHour, def.checkInHour)
        notifyWeekly = v(.notifyWeekly, def.notifyWeekly); faceID = v(.faceID, def.faceID)
        ai = v(.ai, def.ai); todayOrder = v(.todayOrder, def.todayOrder); todayHidden = v(.todayHidden, def.todayHidden)
        tabs = v(.tabs, def.tabs)
        jellyfinURL = v(.jellyfinURL, def.jellyfinURL); jellyfinUser = v(.jellyfinUser, def.jellyfinUser)
        jellyfinUserId = v(.jellyfinUserId, def.jellyfinUserId)
        jellyfinLastSync = (try? c.decodeIfPresent(Date.self, forKey: .jellyfinLastSync)) ?? nil
        askRating = v(.askRating, def.askRating); notifySmoke = v(.notifySmoke, def.notifySmoke)
        theme = v(.theme, def.theme); amoled = v(.amoled, def.amoled); font = v(.font, def.font); textSize = v(.textSize, def.textSize)
        cardStyle = v(.cardStyle, def.cardStyle); corners = v(.corners, def.corners); density = v(.density, def.density); background = v(.background, def.background)
        glass = v(.glass, def.glass); reducedMotion = v(.reducedMotion, def.reducedMotion); haptics = v(.haptics, def.haptics); appIcon = v(.appIcon, def.appIcon)
        hoy = v(.hoy, def.hoy).filter { Settings.allHoy.contains($0) }; hoyStyle = v(.hoyStyle, def.hoyStyle)
        // tarjetas nuevas de versiones futuras: al final
        for m in Settings.allModules where !todayOrder.contains(m) { todayOrder.append(m) }
        todayOrder = todayOrder.filter { Settings.allModules.contains($0) }
    }

    /// tarjetas de Hoy que se ven, en orden
    var todayModules: [String] { todayOrder.filter { !todayHidden.contains($0) } }
}

struct RState: Codable {
    var tasks: [TaskItem] = []
    var reminders: [Reminder] = []
    var briefing: Briefing? = nil
    var docs: [BrainDoc] = []
    var brainQA: [QA] = []
    var checkIns: [CheckIn] = []
    var weekly: [WeeklyReview] = []
    var brandInfo = BrandInfo()
    var kit: BrandKit? = nil
    var pieces: [BrandPiece] = []
    var library: [LibItem] = []
    var libraryQA: [QA] = []
    var films: [Film] = []
    var filmQA: [QA] = []
    var smoke = Smoke()
    var wishes: [Wish] = []
    var settings = Settings()
    /// propósitos, entrenos, comida y logros
    var year = YearState()

    init() {}
    enum CodingKeys: String, CodingKey { case tasks, reminders, briefing, docs, brainQA, checkIns, weekly, brandInfo, kit, pieces, library, libraryQA, films, filmQA, smoke, wishes, settings, year }
    // tolera datos guardados por versiones anteriores
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        tasks = try c.decodeIfPresent([TaskItem].self, forKey: .tasks) ?? []
        reminders = (try? c.decodeIfPresent([Reminder].self, forKey: .reminders)) ?? []
        briefing = try c.decodeIfPresent(Briefing.self, forKey: .briefing)
        docs = try c.decodeIfPresent([BrainDoc].self, forKey: .docs) ?? []
        brainQA = try c.decodeIfPresent([QA].self, forKey: .brainQA) ?? []
        checkIns = try c.decodeIfPresent([CheckIn].self, forKey: .checkIns) ?? []
        weekly = try c.decodeIfPresent([WeeklyReview].self, forKey: .weekly) ?? []
        brandInfo = try c.decodeIfPresent(BrandInfo.self, forKey: .brandInfo) ?? BrandInfo()
        kit = try c.decodeIfPresent(BrandKit.self, forKey: .kit)
        pieces = try c.decodeIfPresent([BrandPiece].self, forKey: .pieces) ?? []
        library = try c.decodeIfPresent([LibItem].self, forKey: .library) ?? []
        libraryQA = try c.decodeIfPresent([QA].self, forKey: .libraryQA) ?? []
        films = (try? c.decodeIfPresent([Film].self, forKey: .films)) ?? []
        filmQA = (try? c.decodeIfPresent([QA].self, forKey: .filmQA)) ?? []
        smoke = (try? c.decodeIfPresent(Smoke.self, forKey: .smoke)) ?? Smoke()
        wishes = (try? c.decodeIfPresent([Wish].self, forKey: .wishes)) ?? []
        settings = (try? c.decodeIfPresent(Settings.self, forKey: .settings)) ?? Settings()
        year = (try? c.decodeIfPresent(YearState.self, forKey: .year)) ?? YearState()
    }
}

/// algo que quieres comprarte
struct Wish: Codable, Identifiable, Hashable {
    var id = UUID().uuidString
    var title: String
    var price: Double? = nil
    var saved: Double = 0
    var link: String = ""
    var note: String = ""
    /// 0 algún día · 1 me gustaría · 2 lo quiero ya
    var priority: Int = 1
    var photo: Data? = nil
    var imageURL: String = ""
    var created = Date()
    var bought: Date? = nil

    init(title: String) { self.title = title }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        let x = Wish(title: "")
        func v<T: Decodable>(_ k: CodingKeys, _ def: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? def }
        id = v(.id, x.id); title = v(.title, ""); price = try? c.decodeIfPresent(Double.self, forKey: .price)
        saved = v(.saved, 0); link = v(.link, ""); note = v(.note, ""); priority = v(.priority, 1)
        photo = try? c.decodeIfPresent(Data.self, forKey: .photo); imageURL = v(.imageURL, "")
        created = v(.created, Date()); bought = try? c.decodeIfPresent(Date.self, forKey: .bought)
    }
    var progress: Double? {
        guard let p = price, p > 0 else { return nil }
        return min(1, saved / p)
    }
}
