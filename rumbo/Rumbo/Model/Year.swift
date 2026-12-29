import Foundation

// MARK: - Propósitos

struct Meta: Codable, Identifiable, Hashable {
    /// de dónde sale si está hecho
    enum Source: String, Codable { case hand, smoke, gym, pills, money }
    var id: String = UUID().uuidString
    var name: String
    var icon: String
    var color: String
    /// días por semana (7 = todos los días); el ahorro va por semanas enteras
    var perWeek: Int = 7
    var source: Source = .hand
    var on: Bool = true
    /// primer día que cuenta (sin poner: desde siempre)
    var from: String? = nil
    func started(_ day: String) -> Bool { day >= (from ?? "") }

    static let year = "2027-01-01"
    static let defaults: [Meta] = [
        Meta(id: "gym", name: "Gimnasio", icon: "dumbbell.fill", color: "#8cc2ff", perWeek: 3, source: .gym, from: year),
        Meta(id: "smoke", name: "Sin fumar", icon: "wind", color: "#86ddb4", source: .smoke, from: year),
        Meta(id: "food", name: "Comer sano", icon: "fork.knife", color: "#ffa983", perWeek: 5, from: year),
        Meta(id: "pills", name: "Pastillas", icon: "pills.fill", color: "#bfaeff", source: .pills, from: "2026-12-23"),
        Meta(id: "money", name: "Ahorro", icon: "eurosign.circle.fill", color: "#f6c850", perWeek: 1, source: .money),
    ]
}

struct Pill: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    /// caja en marcha: cuántas traía y desde qué día (0 = sin contar)
    var count: Int = 0
    var from: String = ""
    /// último día para el que hay pastillas
    var ends: String? { count > 0 && !from.isEmpty ? Day.add(from, days: count - 1) : nil }
}

struct Win: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var date: String
    var text: String
    /// nombre del archivo de la foto
    var photo: String? = nil
}

/// lo que dice Caudal
struct MoneyWeeks: Codable, Hashable {
    /// lunes → si no se pasó del tope
    var done: [String: Bool] = [:]
    var left: Double? = nil
    var weekly: Double? = nil
    var updated: Date? = nil
}

struct YearState: Codable, Hashable {
    var metas: [Meta] = Meta.defaults
    /// «propósito|día» → 1 sí, 0 no
    var marks: [String: Int] = [:]
    /// a qué hora se marcó (misma clave que `marks`)
    var times: [String: String] = [:]
    var pills: [Pill] = [Pill(id: "minoxidil", name: "Minoxidil", count: 100, from: "2026-12-23"), Pill(id: "dutasterida", name: "Dutasterida")]
    var wins: [Win] = []
    var workouts: [Workout] = []
    /// días con un entreno en Salud
    var healthDays: [String] = []
    var money = MoneyWeeks()
    var food = FoodState()
    var meals: [Comida] = []
    /// comidas de fuera ya recogidas (y su versión)
    var recogidas: [String: Int] = [:]
    var body = Cuerpo() { didSet { food.aim = body.aim } }
    /// el peso de cada día que te has pesado
    var weights: [String: Double] = [:]
    var start: String = Day.today
    var notify: Bool = true
    /// minutos desde las 00:00
    var hour: Int = 22 * 60
    var weight: Double = 75
    /// medallas ya celebradas
    var seen: [String] = []
    var health: Bool = false

    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self), x = YearState()
        func v<T: Decodable>(_ k: CodingKeys, _ def: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? def }
        metas = v(.metas, x.metas); marks = v(.marks, [:]); times = v(.times, [:]); pills = v(.pills, x.pills); wins = v(.wins, []); workouts = v(.workouts, [])
        healthDays = v(.healthDays, []); money = v(.money, x.money); food = v(.food, x.food); meals = v(.meals, []); recogidas = v(.recogidas, [:]); body = v(.body, x.body); weights = v(.weights, [:]); start = v(.start, x.start)
        notify = v(.notify, true); hour = v(.hour, x.hour); weight = v(.weight, x.weight); seen = v(.seen, []); health = v(.health, false)
    }

    var active: [Meta] { metas.filter(\.on) }

    // MARK: marcar

    func mark(_ id: String, _ day: String) -> Bool? { marks[id + "|" + day].map { $0 == 1 } }
    func time(_ id: String, _ day: String) -> String? { times[id + "|" + day] }
    mutating func set(_ id: String, _ day: String, _ v: Bool?, time: String? = nil) {
        marks[id + "|" + day] = v.map { $0 ? 1 : 0 }
        times[id + "|" + day] = v == true ? time : nil
    }
    /// las pastillas ya iban desde el 23 de diciembre, todos los días hasta el 27; lo demás empieza el 1 de enero
    mutating func startNotes() {
        for i in metas.indices where metas[i].from == nil { metas[i].from = Meta.defaults.first { $0.id == metas[i].id }?.from }
        for p in pills where p.id == "minoxidil" || p.id == "dutasterida" {
            for d in 23...27 where mark("pill:" + p.id, "2026-12-\(d)") == nil { set("pill:" + p.id, "2026-12-\(d)", true) }
        }
    }

    /// hecho, no hecho o sin decir. `smoke`: qué pasó ese día según Sin humo
    func done(_ m: Meta, _ day: String, smoke: (String) -> Bool?) -> Bool? {
        guard m.started(day) else { return nil }
        switch m.source {
        case .hand: return mark(m.id, day)
        case .smoke: return smoke(day)
        case .gym:
            if workouts.contains(where: { $0.date == day }) || healthDays.contains(day) { return true }
            return mark(m.id, day)
        case .pills:
            let l = pills.map { mark("pill:" + $0.id, day) }
            if l.isEmpty { return nil }
            if l.allSatisfy({ $0 == true }) { return true }
            return l.contains { $0 == false } ? false : nil
        case .money: return money.done[YearState.monday(day)]
        }
    }
    /// los que ya cuentan ese día
    func active(on day: String) -> [Meta] { active.filter { $0.started(day) } }

    static func monday(_ d: String) -> String { Day.add(d, days: -((Day.cal.component(.weekday, from: Day.date(d)) + 5) % 7)) }

    /// cuántos días lleva esa semana (el ahorro: 1 si la semana salió bien)
    func week(_ m: Meta, of day: String, smoke: (String) -> Bool?) -> Int {
        let mon = YearState.monday(day)
        if m.source == .money { return money.done[mon] == true ? 1 : 0 }
        return (0..<7).filter { done(m, Day.add(mon, days: $0), smoke: smoke) == true }.count
    }

    // MARK: rachas

    /// todos los días: días seguidos, perdonando un fallo cada siete. Por semanas: semanas seguidas cumplidas.
    func streak(_ m: Meta, today: String, smoke: (String) -> Bool?) -> Int {
        if m.perWeek >= 7 && m.source != .money {
            var d = today, n = 0, since = 99
            if done(m, d, smoke: smoke) == nil { d = Day.add(d, days: -1) }   // hoy aún no ha acabado
            for _ in 0..<800 {
                if done(m, d, smoke: smoke) == true { n += 1; since += 1 }
                else if since >= 6 && n > 0 && done(m, Day.add(d, days: -1), smoke: smoke) == true { since = 0 }
                else { break }
                d = Day.add(d, days: -1)
            }
            return n
        }
        let goal = m.source == .money ? 1 : m.perWeek
        var mon = YearState.monday(today), n = 0
        if week(m, of: mon, smoke: smoke) >= goal { n += 1 }
        mon = Day.add(mon, days: -7)
        for _ in 0..<120 {
            guard week(m, of: mon, smoke: smoke) >= goal else { break }
            n += 1; mon = Day.add(mon, days: -7)
        }
        return n
    }

    /// la llama se enciende cuando has cumplido hoy (o la semana, si va por semanas)
    func lit(_ m: Meta, today: String, smoke: (String) -> Bool?) -> Bool {
        if m.source == .money { return money.done[YearState.monday(today)] != false && streak(m, today: today, smoke: smoke) > 0 }
        return done(m, today, smoke: smoke) == true || (m.perWeek < 7 && week(m, of: today, smoke: smoke) >= m.perWeek)
    }

    /// 0…1: cuánto se hizo ese día (para los cuadritos del año)
    func level(_ day: String, smoke: (String) -> Bool?) -> Double {
        let l = active(on: day).filter { $0.source != .money }
        let d = l.filter { done($0, day, smoke: smoke) == true }.count
        // los de varios días por semana no restan si ese día no tocaba
        let tocan = l.filter { $0.perWeek >= 7 || done($0, day, smoke: smoke) != nil }.count
        return tocan == 0 ? 0 : Double(d) / Double(max(tocan, 1))
    }

    // MARK: medallas

    struct Medal: Identifiable { var id: String; var name: String; var icon: String; var color: String; var value: Int; var goal: Int; var got: Bool { value >= goal } }

    func medals(today: String, smoke: (String) -> Bool?) -> [Medal] {
        var out: [Medal] = []
        for m in active {
            let n = streak(m, today: today, smoke: smoke)
            if m.perWeek >= 7 && m.source != .money {
                for g in [7, 30, 100, 365] { out.append(Medal(id: "\(m.id)-\(g)", name: "\(m.name): \(g) días", icon: m.icon, color: m.color, value: best(m.id, n), goal: g)) }
            } else {
                for g in [2, 4, 12, 26, 52] { out.append(Medal(id: "\(m.id)-s\(g)", name: "\(m.name): \(g) semanas", icon: m.icon, color: m.color, value: best(m.id, n), goal: g)) }
            }
        }
        for g in [1, 10, 50, 100] { out.append(Medal(id: "w\(g)", name: g == 1 ? "Primer entreno" : "\(g) entrenos", icon: "figure.strengthtraining.traditional", color: "#8cc2ff", value: workouts.count, goal: g)) }
        for g in [1, 10, 50] { out.append(Medal(id: "l\(g)", name: g == 1 ? "Primer logro" : "\(g) pequeños logros", icon: "sparkles", color: "#f2afcb", value: wins.count, goal: g)) }
        return out
    }
    /// una medalla ganada no se pierde al romper la racha
    private func best(_ id: String, _ now: Int) -> Int {
        max(now, seen.compactMap { s -> Int? in
            guard s.hasPrefix(id + "-") else { return nil }
            return Int(s.dropFirst(id.count + 1).filter(\.isNumber))
        }.max() ?? 0)
    }
}
