import Foundation

// MARK: - Entrenos escritos con tus palabras

struct Exercise: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var name: String
    var muscle: String = ""
    var sets: Int = 0
    var reps: Int = 0
    var kg: Double = 0
    var minutes: Double = 0
    var km: Double = 0
    /// cada serie, si lo has hecho con la rutina
    var series: [Serie]? = nil
    var cardio: Bool { minutes > 0 || km > 0 }
    var volume: Double { series.map { $0.reduce(0) { $0 + $1.kg * Double($1.reps) } } ?? Double(max(sets, 1) * reps) * kg }
    /// lo que levantarías a una repetición (Epley)
    var best: Double { series?.map { Self.una($0.kg, $0.reps) }.max() ?? Self.una(kg, reps) }
    private static func una(_ kg: Double, _ reps: Int) -> Double { kg > 0 && reps > 0 ? kg * (1 + Double(min(reps, 15)) / 30) : 0 }
}

struct Workout: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var date: String
    var text: String
    var items: [Exercise]
    var minutes: Double
    var kcal: Double
    var volume: Double { items.reduce(0) { $0 + $1.volume } }
}

enum GymParser {
    /// nombre, grupo, gasto (MET, solo cardio) y cómo se puede escribir
    static let known: [(name: String, muscle: String, met: Double, words: [String])] = basic + Ejercicios.all.filter { !$0.words.isEmpty }.map { (name: $0.name, muscle: $0.main[0].name, met: 0, words: $0.words) }
    private static let basic: [(name: String, muscle: String, met: Double, words: [String])] = [
        ("Press banca", "Pecho", 0, ["press banca", "press de banca", "banca", "bench"]),
        ("Press inclinado", "Pecho", 0, ["press inclinado", "banca inclinad", "inclinado"]),
        ("Aperturas", "Pecho", 0, ["aperturas", "apertura"]),
        ("Press de pecho en máquina", "Pecho", 0, ["maquina de pecho", "press de pecho", "press pecho", "chest press"]),
        ("Flexiones", "Pecho", 0, ["flexiones"]),
        ("Fondos", "Tríceps", 0, ["fondos", "dips"]),
        ("Dominadas", "Espalda", 0, ["dominadas", "dominada"]),
        ("Jalón al pecho", "Espalda", 0, ["jalon", "jalones", "polea al pecho", "lat pulldown"]),
        ("Remo", "Espalda", 0, ["remo con barra", "remo en maquina", "remo"]),
        ("Peso muerto", "Espalda y piernas", 0, ["peso muerto", "deadlift"]),
        ("Peso muerto rumano", "Femoral", 0, ["peso muerto rumano", "rumano"]),
        ("Press militar", "Hombro", 0, ["press militar", "press de hombro", "press hombro", "militar"]),
        ("Elevaciones laterales", "Hombro", 0, ["elevaciones laterales", "elevacion lateral", "laterales"]),
        ("Face pull", "Hombro", 0, ["face pull", "facepull"]),
        ("Curl de bíceps", "Bíceps", 0, ["curl de biceps", "curl biceps", "curl", "biceps"]),
        ("Curl martillo", "Bíceps", 0, ["curl martillo", "martillo"]),
        ("Tríceps en polea", "Tríceps", 0, ["triceps en polea", "extension de triceps", "extensiones de triceps", "triceps polea", "triceps"]),
        ("Press francés", "Tríceps", 0, ["press frances", "frances"]),
        ("Sentadilla", "Piernas", 0, ["sentadillas", "sentadilla", "squat"]),
        ("Prensa", "Piernas", 0, ["prensa de piernas", "prensa"]),
        ("Extensión de cuádriceps", "Cuádriceps", 0, ["extension de cuadriceps", "extensiones de cuadriceps", "cuadriceps", "extension de pierna"]),
        ("Curl femoral", "Femoral", 0, ["curl femoral", "femoral"]),
        ("Zancadas", "Piernas", 0, ["zancadas", "zancada", "bulgara", "bulgaras"]),
        ("Hip thrust", "Glúteo", 0, ["hip thrust", "gluteo", "gluteos"]),
        ("Gemelos", "Gemelos", 0, ["gemelos", "gemelo"]),
        ("Plancha", "Abdomen", 0, ["plancha", "planchas"]),
        ("Abdominales", "Abdomen", 0, ["abdominales", "abdominal", "crunch", "abs"]),
        ("Cinta (correr)", "Cardio", 9, ["correr en cinta", "corriendo", "correr", "carrera", "trote", "running"]),
        ("Cinta (andar)", "Cardio", 4.5, ["cinta", "andar", "andando", "caminar", "caminata"]),
        ("Bicicleta", "Cardio", 7, ["bicicleta", "bici", "spinning", "ciclo"]),
        ("Elíptica", "Cardio", 5, ["eliptica"]),
        ("Remo (máquina de cardio)", "Cardio", 7, ["remoergometro", "ergometro"]),
        ("Escaladora", "Cardio", 8.5, ["escaladora", "escaleras", "stairmaster"]),
        ("Natación", "Cardio", 7, ["natacion", "nadar", "piscina"]),
        ("HIIT", "Cardio", 8, ["hiit", "tabata", "crossfit"]),
        ("Comba", "Cardio", 11, ["comba", "saltar a la comba"]),
    ]

    static func parse(_ text: String, date: String, weight: Double) -> Workout {
        var items: [Exercise] = [], total = 0.0
        for part in split(text) {
            let t = " " + part + " "
            let name = find(t)
            var e = numbers(t)
            let any = e.sets + e.reps > 0 || e.kg > 0 || e.minutes > 0 || e.km > 0
            if let k = name {
                e.name = k.name; e.muscle = k.muscle
                items.append(e)
            } else if any {
                // «press banca, 4x10 con 40»: los números son del ejercicio de antes; «una hora»: lo que duró todo
                if e.sets == 0 && e.kg == 0 && e.km == 0 && e.minutes > 0 { total = max(total, e.minutes) }
                else if let i = items.indices.last, items[i].sets == 0, items[i].reps == 0, items[i].minutes == 0 {
                    let old = items[i]; e.name = old.name; e.muscle = old.muscle; items[i] = e
                } else {
                    let n = label(part)
                    if !n.isEmpty { e.name = n; items.append(e) }
                }
            }
        }
        for i in items.indices where known.contains(where: { $0.name == items[i].name && $0.met > 0 }) && !items[i].cardio { items[i].minutes = 15 }
        let cardio = items.filter { isCardio($0) }
        let strength = items.filter { !isCardio($0) }
        let cMin = cardio.reduce(0) { $0 + minutes($1) }
        // unos 2,5 minutos por serie contando el descanso
        var sMin = strength.reduce(0) { $0 + Double(max($1.sets, 3)) * 2.5 }
        if total > cMin { sMin = total - cMin }
        let kcal = cardio.reduce(0) { $0 + met($1) * weight * minutes($1) / 60 } + 5 * weight * (strength.isEmpty && total == 0 ? 0 : sMin) / 60
        return Workout(date: date, text: text.trimmingCharacters(in: .whitespacesAndNewlines), items: items, minutes: cMin + (strength.isEmpty && total == 0 ? 0 : sMin), kcal: (kcal / 5).rounded() * 5)
    }

    static func isCardio(_ e: Exercise) -> Bool { e.muscle == "Cardio" }
    private static func minutes(_ e: Exercise) -> Double {
        if e.minutes > 0 { return e.minutes }
        let speed = e.name.contains("correr") ? 9.0 : e.name.contains("andar") ? 5.0 : e.name == "Bicicleta" ? 20 : 8
        return e.km / speed * 60
    }
    private static func met(_ e: Exercise) -> Double {
        // corriendo, el gasto va con la velocidad (más o menos 1 MET por km/h)
        if e.name.contains("correr"), e.km > 0, e.minutes > 0 { return min(16, max(6, e.km / (e.minutes / 60))) }
        return known.first { $0.name == e.name }?.met ?? 5
    }

    static func plain(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES")).lowercased() }

    private static func split(_ s: String) -> [String] {
        var t = plain(s)
        t = re("(\\d),(\\d)", t, "$1.$2")
        t = re("\\bhora y media\\b", t, "90 min"); t = re("\\bmedia hora\\b", t, "30 min"); t = re("\\bhora y cuarto\\b", t, "75 min")
        t = re("\\buna hora\\b", t, "60 min"); t = re("\\bun (90|75) min", t, "$1 min"); t = re("\\b(?:una|1) (90|75) min", t, "$1 min")
        for (w, n) in [("dos", "2"), ("tres", "3"), ("cuatro", "4"), ("cinco", "5"), ("seis", "6"), ("ocho", "8"), ("diez", "10"), ("doce", "12"), ("quince", "15"), ("veinte", "20"), ("treinta", "30")] { t = re("\\b\(w)\\b", t, n) }
        t = re("(?:[;\\n•]|,|\\. |\\.$|\\s-\\s|\\by luego\\b|\\bluego\\b|\\bdespues\\b|\\by despues\\b|\\btambien\\b|\\bmas\\b(?! de)|\\+)", t, "|")
        // « y » separa solo si detrás viene otro ejercicio
        t = t.components(separatedBy: " y ").reduce("") { a, b in a.isEmpty ? b : a + (find(" " + (b.components(separatedBy: "|").first ?? b) + " ") != nil ? "|" : " y ") + b }
        return t.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    private static func find(_ t: String) -> (name: String, muscle: String, met: Double, words: [String])? {
        var best: (Int, Int)? = nil
        for (i, k) in known.enumerated() { for w in k.words where t.range(of: "\\b" + w, options: .regularExpression) != nil && w.count > (best?.1 ?? 0) { best = (i, w.count) } }
        return best.map { known[$0.0] }
    }

    private static func numbers(_ t: String) -> Exercise {
        var e = Exercise(name: "")
        if let g = groups("(\\d+)\\s*(?:x|por|series de|series x|series)\\s*(\\d+)", t) { e.sets = Int(g[0]) ?? 0; e.reps = Int(g[1]) ?? 0 }
        else if let g = groups("(\\d+)\\s*series", t) { e.sets = Int(g[0]) ?? 0 }
        if e.reps == 0, let g = groups("(\\d+)\\s*(?:rep|repeticiones|veces)", t) { e.reps = Int(g[0]) ?? 0; e.sets = max(e.sets, 1) }
        let kgs = all("(\\d+(?:\\.\\d+)?)\\s*(?:kg|kgs|kilos|k)\\b", t)
        if let m = kgs.max() { e.kg = m }
        else if let g = groups("(?:x|por|series de|series)\\s*\\d+\\s*(?:x|con|a|@|de)\\s*(\\d+(?:\\.\\d+)?)(?!\\s*(?:min|km|rep|seg|\\d|\\.))", t) { e.kg = Double(g[0]) ?? 0 }
        e.minutes = all("(\\d+(?:\\.\\d+)?)\\s*(?:min|minutos|minuto|')", t).reduce(0, +)
        if let g = groups("(\\d+(?:\\.\\d+)?)\\s*(?:h|hora|horas)\\b", t) { e.minutes += (Double(g[0]) ?? 0) * 60 }
        if let g = groups("(\\d+(?:\\.\\d+)?)\\s*(?:km|kilometros)", t) { e.km = Double(g[0]) ?? 0 }
        return e
    }

    /// un ejercicio que no conozco: las palabras de delante de los números
    private static func label(_ p: String) -> String {
        let w = re("\\d.*$", p, "").replacingOccurrences(of: "he hecho", with: "").replacingOccurrences(of: "hice", with: "").trimmingCharacters(in: .whitespaces)
        return w.count >= 3 && w.count <= 40 ? w.prefix(1).uppercased() + w.dropFirst() : ""
    }

    private static func re(_ p: String, _ s: String, _ r: String) -> String { s.replacingOccurrences(of: p, with: r, options: .regularExpression) }
    private static func groups(_ p: String, _ s: String) -> [String]? {
        guard let x = try? NSRegularExpression(pattern: p), let m = x.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        return (1..<m.numberOfRanges).map { Range(m.range(at: $0), in: s).map { r in String(s[r]) } ?? "" }
    }
    private static func all(_ p: String, _ s: String) -> [Double] {
        guard let x = try? NSRegularExpression(pattern: p) else { return [] }
        return x.matches(in: s, range: NSRange(s.startIndex..., in: s)).compactMap { m in Range(m.range(at: 1), in: s).flatMap { Double(s[$0]) } }
    }
}

extension Array where Element == Workout {
    /// cómo ha ido un ejercicio frente a lo anterior: récord, kilos de más o de menos
    func change(_ e: Exercise, before w: Workout) -> (text: String, up: Bool)? {
        let old = self.filter { $0.id != w.id && $0.date <= w.date }.flatMap { x in x.items.filter { $0.name == e.name }.map { (x.date, $0) } }
        guard !old.isEmpty else { return nil }
        func n(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",") }
        if e.best > 0 {
            let top = old.map { $0.1.best }.max() ?? 0
            guard top > 0 else { return nil }
            if e.best > top + 0.01 { return ("Récord", true) }
            let last = old.max { $0.0 < $1.0 }!.1
            let d = e.kg - last.kg
            if abs(d) >= 0.5 { return ("\(d > 0 ? "+" : "−")\(n(abs(d))) kg", d > 0) }
            let r = e.reps - last.reps
            return r == 0 ? nil : ("\(r > 0 ? "+" : "−")\(abs(r)) rep.", r > 0)
        }
        let last = old.max { $0.0 < $1.0 }!.1
        if e.km > 0 && last.km > 0 && abs(e.km - last.km) >= 0.1 { return ("\(e.km > last.km ? "+" : "−")\(n(abs(e.km - last.km))) km", e.km > last.km) }
        if e.minutes > 0 && last.minutes > 0 && abs(e.minutes - last.minutes) >= 1 { return ("\(e.minutes > last.minutes ? "+" : "−")\(n(abs(e.minutes - last.minutes))) min", e.minutes > last.minutes) }
        return nil
    }
    /// el mejor de cada sesión, para la gráfica
    func history(_ name: String) -> [(date: String, value: Double)] {
        sorted { $0.date < $1.date }.compactMap { w in w.items.filter { $0.name == name }.map(\.best).max().flatMap { $0 > 0 ? (w.date, $0) : nil } }
    }
}
