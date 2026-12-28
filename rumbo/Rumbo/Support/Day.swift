import Foundation

// MARK: - Fechas (se guardan como texto yyyy-MM-dd, siempre en hora local)

enum Day {
    static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "es_ES")
        c.firstWeekday = 2
        return c
    }()
    private static let iso: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    private static let hm: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "HH:mm"
        return f
    }()
    private static let long: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = "d 'de' MMMM"
        return f
    }()
    private static let longYear: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = "d 'de' MMMM 'de' yyyy"
        return f
    }()
    private static let monthName: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = "LLLL"
        return f
    }()
    private static let monthYear: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = "LLLL yyyy"
        return f
    }()
    private static let short: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = "d MMM"
        return f
    }()

    static func str(_ d: Date) -> String { iso.string(from: d) }
    static func date(_ s: String) -> Date { iso.date(from: s) ?? Date() }
    static func time(_ d: Date) -> String { hm.string(from: d) }
    static var today: String { str(Date()) }
    static func add(_ s: String, days: Int) -> String { str(cal.date(byAdding: .day, value: days, to: date(s)) ?? date(s)) }
    static func add(_ s: String, months: Int) -> String { str(cal.date(byAdding: .month, value: months, to: date(s)) ?? date(s)) }

    /// "Hoy", "Ayer" o "12 de octubre"
    static func header(_ s: String) -> String {
        if s == today { return "Hoy" }
        if s == add(today, days: -1) { return "Ayer" }
        let d = date(s)
        if cal.component(.year, from: d) != cal.component(.year, from: Date()) { return longYear.string(from: d) }
        return long.string(from: d)
    }
    private static let weekday: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = "EEEE"
        return f
    }()
    static func weekdayName(_ s: String) -> String { weekday.string(from: date(s)) }
    static func shortLabel(_ s: String) -> String { short.string(from: date(s)) }
    static func month(_ s: String) -> String { monthName.string(from: date(s)).capitalized }
    static func monthYearLabel(_ s: String) -> String { monthYear.string(from: date(s)).capitalized }
    /// primer día del mes de la fecha (yyyy-MM-01)
    static func monthStart(_ s: String) -> String { String(s.prefix(7)) + "-01" }
    static func monthKey(_ s: String) -> String { String(s.prefix(7)) }
}

/// tramos de tiempo que se pueden pisar
enum Tramos {
    static func total(_ l: [(Date, Date)]) -> TimeInterval {
        var n: TimeInterval = 0, end = Date.distantPast
        for (a, b) in l.sorted(by: { $0.0 < $1.0 }) where b > end { n += b.timeIntervalSince(max(a, end)); end = b }
        return n
    }
}
