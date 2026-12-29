import Foundation

// MARK: - Cómo eres y qué buscas: de aquí salen las calorías, las rutinas y los consejos

struct Cuerpo: Codable, Hashable {
    var height: Double = 175
    var born: Int = 2000
    /// h, m
    var sex: String = "h"
    /// perder, recomponer, mantener, ganar
    var aim: String = "mantener"
    var ready: Bool = false

    /// suave, normal, rapido
    var pace: String = "normal"
    /// sentado, ligero, activo, fisico (sin contar los entrenos)
    var activity: String = "ligero"
    /// % de grasa, si se sabe
    var fat: Double? = nil
    var goalWeight: Double? = nil
    /// embarazo o lactancia: nunca déficit
    var pregnant: Bool = false
    /// equilibrado, mas, menos (hidratos)
    var carbs: String = "equilibrado"
    /// puestas a mano
    var kcal: Double? = nil
    var protein: Double? = nil

    /// entrenar: ya personalizado
    var gym: Bool = false
    /// nuevo, medio, avanzado
    var level: String = "nuevo"
    /// musculo, fuerza, salud
    var style: String = "musculo"
    var days: Int = 3
    var minutes: Int = 45
    var place: String = "gimnasio"
    var focus: [Musculo] = []
    /// molestias: hombro, espalda, rodilla, codo
    var avoid: [String] = []
}

extension Cuerpo {
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self), x = Cuerpo()
        func v<T: Decodable>(_ k: CodingKeys, _ def: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? def }
        self.init(height: v(.height, x.height), born: v(.born, x.born), sex: v(.sex, x.sex), aim: v(.aim, x.aim), ready: v(.ready, false), pace: v(.pace, x.pace), activity: v(.activity, x.activity),
                  fat: try? c.decodeIfPresent(Double.self, forKey: .fat), goalWeight: try? c.decodeIfPresent(Double.self, forKey: .goalWeight), pregnant: v(.pregnant, false), carbs: v(.carbs, x.carbs),
                  kcal: try? c.decodeIfPresent(Double.self, forKey: .kcal), protein: try? c.decodeIfPresent(Double.self, forKey: .protein), gym: v(.gym, false), level: v(.level, x.level), style: v(.style, x.style),
                  days: min(max(v(.days, x.days), 1), 6), minutes: v(.minutes, x.minutes), place: v(.place, x.place), focus: v(.focus, []), avoid: v(.avoid, []))
    }

    static let aims: [(id: String, name: String)] = [("perder", "Perder grasa"), ("recomponer", "Perder grasa y ganar músculo"), ("mantener", "Mantenerme"), ("ganar", "Ganar músculo")]
    static let activities: [(id: String, name: String, k: Double)] = [("sentado", "Casi todo el día sentado", 1.35), ("ligero", "Me muevo algo", 1.45), ("activo", "Mucho rato de pie", 1.6), ("fisico", "Trabajo físico", 1.8)]
    var aimName: String { Self.aims.first { $0.id == aim }?.name ?? "" }

    func age(_ year: Int) -> Int { max(year - born, 0) }
    func bmi(_ w: Double) -> Double { w / (height / 100 * height / 100) }

    /// lo que se busca de verdad: sin déficit para menores, embarazo, peso bajo o si ya has llegado
    func realAim(_ w: Double, year: Int) -> String {
        guard aim == "perder" || aim == "recomponer" else { return aim }
        if age(year) < 18 || pregnant || bmi(w) < 18.5 { return "mantener" }
        if aim == "perder", let g = goalWeight, w <= g { return "mantener" }
        return aim
    }
    /// peso de referencia para la proteína: con mucho sobrepeso, contar todos los kilos la infla
    func reference(_ w: Double) -> Double {
        if let fat, fat > 5, fat < 60 { return min(w, w * (1 - fat / 100) / 0.8) }
        let top = 27 * height / 100 * height / 100
        return w <= top ? w : top + (w - top) * 0.25
    }
    /// gasto en reposo: con el % de grasa (Katch-McArdle) o sin él (Mifflin-St Jeor)
    func resting(_ w: Double, year: Int) -> Double {
        if let fat, fat > 5, fat < 60 { return 370 + 21.6 * w * (1 - fat / 100) }
        return 10 * w + 6.25 * height - 5 * Double(age(year)) + (sex == "h" ? 5 : -161)
    }
    /// lo que gastas en un día sin entrenar
    func spend(_ w: Double, year: Int) -> Double { resting(w, year: year) * (Self.activities.first { $0.id == activity }?.k ?? 1.45) }

    /// lo que toca comer; `real`: tu gasto medido con el peso y lo que comes
    func target(weight w: Double, year: Int, real: Double? = nil) -> Macros {
        let rest = resting(w, year: year), base = real ?? spend(w, year: year), a = realAim(w, year: year), p = pace == "suave" ? 0 : pace == "rapido" ? 2 : 1
        var k = base
        switch a {
        // como mucho el 1 % del peso por semana, y nunca menos de lo que gastas en reposo
        case "perder": k = max(rest, base - min(base * [0.1, 0.17, 0.24][p], w * 11))
        case "recomponer": k = max(rest, base * 0.95)
        case "ganar": k = base * (1 + [0.06, 0.11, 0.16][p] * (level == "avanzado" ? 0.6 : 1))
        default: break
        }
        if pregnant { k = max(k, base) }
        if let kcal { k = max(kcal, pregnant || age(year) < 18 ? base : rest * 0.9) }
        k = (k / 10).rounded() * 10
        let ref = reference(w), g = a == "perder" || a == "recomponer" ? 2.0 : a == "ganar" ? 1.8 : gym || age(year) >= 60 ? 1.6 : 1.4
        let prot = min(protein ?? ref * g, k * 0.4 / 4).rounded()
        let share = carbs == "mas" ? 0.24 : carbs == "menos" ? 0.42 : 0.3
        let f = min(max(k * share / 9, ref * 0.7), (k - prot * 4) / 9).rounded()
        return Macros(kcal: k, prot: prot, carb: max(0, ((k - prot * 4 - f * 9) / 4).rounded()), fat: f, fiber: max(25, (k * 0.014).rounded()))
    }
    /// kilos por semana que saldrían con ese objetivo
    func weekly(weight w: Double, year: Int, real: Double? = nil) -> Double { (target(weight: w, year: year, real: real).kcal - (real ?? spend(w, year: year))) * 7 / 7700 }
    /// semanas hasta el peso que quieres
    func weeks(weight w: Double, year: Int, real: Double? = nil) -> Int? {
        guard let g = goalWeight, abs(g - w) > 0.3 else { return nil }
        let k = weekly(weight: w, year: year, real: real)
        guard abs(k) > 0.03, (g - w) * k > 0 else { return nil }
        return Int((abs(g - w) / abs(k)).rounded(.up))
    }

    // MARK: entrenar

    /// series por semana que conviene hacer de cada zona
    func sets(_ z: Musculo) -> Double {
        var n: Double = level == "nuevo" ? 7 : level == "medio" ? 11 : 15
        if style == "salud" || aim == "mantener" { n = min(n, 8) }
        if !z.grande { n *= 0.75 }
        if focus.contains(z) { n *= 1.35 }
        // con pocos días no cabe todo
        if days <= 2 { n *= 0.75 }
        return n.rounded()
    }
    /// tu semana, repartida según los días que puedes
    var week: [(name: String, zones: [Musculo])] {
        let all: (String, [Musculo]) = ("Cuerpo entero", [.pecho, .espalda, .cuadriceps, .femoral, .hombro, .abdomen]), allB: (String, [Musculo]) = ("Cuerpo entero", [.espalda, .pecho, .gluteo, .cuadriceps, .biceps, .triceps])
        let up: (String, [Musculo]) = ("Torso", [.pecho, .espalda, .hombro, .biceps, .triceps]), low: (String, [Musculo]) = ("Pierna", [.cuadriceps, .femoral, .gluteo, .gemelos, .abdomen])
        let push: (String, [Musculo]) = ("Empuje", [.pecho, .hombro, .triceps]), pull: (String, [Musculo]) = ("Tirón", [.espalda, .biceps, .abdomen])
        let l: [(String, [Musculo])]
        switch days {
        case ...1: l = [all]
        // sin material hay pocos ejercicios de espalda: mejor todo el cuerpo cada día
        case _ where place == "casa": l = (0..<days).map { $0 % 2 == 0 ? all : allB }
        case 2: l = [all, allB]
        case 3: l = level == "nuevo" ? [all, allB, all] : [up, low, allB]
        case 4: l = [up, low, up, low]
        case 5: l = [push, pull, low, up, low]
        default: l = [push, pull, low, push, pull, low]
        }
        return l.map { (name: $0.0, zones: $0.1) }
    }
    func fits(_ e: Ejercicio) -> Bool {
        let bad: [String: Set<String>] = [
            "hombro": ["Fondos", "Flexiones en pica", "Fondos en banco", "Press militar", "Remo al mentón", "Press banca", "Aperturas", "Press Arnold", "Elevaciones frontales", "Extensión tras nuca", "Dominadas"],
            "espalda": ["Peso muerto", "Peso muerto rumano", "Buenos días", "Remo", "Sentadilla", "Remo en T", "Press militar", "Extensiones de espalda", "Rueda abdominal", "Gemelos de pie con barra", "Inclinaciones laterales"],
            "rodilla": ["Zancadas", "Zancadas sin peso", "Subidas al cajón", "Extensión de cuádriceps", "Sentadilla hack", "Sentadilla"],
            "codo": ["Press francés", "Flexiones cerradas", "Extensión tras nuca", "Curl en banco Scott", "Dominadas supinas", "Fondos", "Press cerrado", "Curl de bíceps"]]
        if avoid.contains(where: { bad[$0]?.contains(e.name) == true }) { return false }
        // piden técnica o fuerza que al empezar no se tiene
        return level != "nuevo" || !["Peso muerto", "Buenos días", "Dominadas", "Dominadas supinas", "Fondos", "Rueda abdominal", "Press francés", "Remo al mentón", "Remo en T"].contains(e.name)
    }
}

extension YearState {
    /// tu gasto de verdad: con dos semanas de peso y de comidas apuntadas se sabe mejor que con una fórmula
    func realSpend(_ today: String) -> Double? {
        let year = Int(today.prefix(4)) ?? 2027, from = Day.add(today, days: -28)
        let w = weights.filter { $0.key > from && $0.key <= today }.sorted { $0.key < $1.key }
        guard w.count >= 6, let a = w.first?.key, let b = w.last?.key else { return nil }
        let start = Day.date(a), span = Day.date(b).timeIntervalSince(start) / 86400
        guard span >= 13 else { return nil }
        // la línea que mejor pasa por los pesos
        let xs = w.map { Day.date($0.key).timeIntervalSince(start) / 86400 }, ys = w.map(\.value), n = Double(w.count), mx = xs.reduce(0, +) / n, my = ys.reduce(0, +) / n
        let slope = zip(xs, ys).reduce(0) { $0 + ($1.0 - mx) * ($1.1 - my) } / max(xs.reduce(0) { $0 + ($1 - mx) * ($1 - mx) }, 1)
        let base = body.spend(my, year: year), rest = body.resting(my, year: year)
        var eat: [String: Double] = [:]
        for m in meals where m.date >= a && m.date <= b { eat[m.date, default: 0] += m.total.kcal }
        // un día a medio apuntar engaña
        let full = eat.filter { $0.value > rest * 0.6 }.map(\.value)
        guard full.count >= 10, Double(full.count) >= span * 0.7 else { return nil }
        let trained = workouts.filter { $0.date >= a && $0.date <= b }.reduce(0) { $0 + $1.kcal } * 0.7 / (span + 1)
        let real = full.reduce(0, +) / Double(full.count) - slope * 7700 - trained
        return min(max(real, base * 0.8), base * 1.2)
    }
    func target(_ day: String) -> Macros { body.target(weight: weight, year: Int(day.prefix(4)) ?? 2027, real: realSpend(day)) }
    mutating func weigh(_ kg: Double, _ day: String) { weight = kg; weights[day] = kg }

    /// los entrenos de esta semana, cada uno en su hueco del plan; `next`: el que toca
    func gymWeek(_ today: String) -> (done: [Bool], next: Int?) {
        let plan = body.week, mon = Self.monday(today)
        var done = Array(repeating: false, count: plan.count)
        for w in workouts.filter({ $0.date >= mon && $0.date <= today }).sorted(by: { $0.date < $1.date }) {
            let z = Set(Ejercicios.series([w]).filter { $0.value >= 2 }.map(\.key.zona))
            guard !z.isEmpty else { continue }
            func like(_ i: Int) -> Double { let p = Set(plan[i].zones); return Double(p.intersection(z).count) / Double(p.union(z).count) }
            if let i = plan.indices.filter({ !done[$0] }).max(by: { like($0) != like($1) ? like($0) < like($1) : $0 > $1 }) { done[i] = true }
        }
        let left = plan.indices.filter { !done[$0] }
        // mejor lo que ya ha descansado
        let tired = Ejercicios.series(workouts.filter { $0.date >= Day.add(today, days: -1) && $0.date <= today })
        func load(_ i: Int) -> Double { plan[i].zones.prefix(3).reduce(0) { $0 + (tired[$1] ?? 0) } }
        return (done, left.min { load($0) != load($1) ? load($0) < load($1) : $0 < $1 })
    }

    // MARK: consejos de entreno

    func gymTips(_ today: String) -> [(icon: String, text: String)] {
        let since = Day.add(today, days: -14), l = workouts.filter { $0.date > since && $0.date <= today }
        guard l.count >= 2 else { return [] }
        var out: [(icon: String, text: String)] = []
        // un ejercicio atascado
        var names: [String] = []
        for w in workouts.sorted(by: { $0.date > $1.date }) { for x in w.items where !names.contains(x.name) { names.append(x.name) } }
        for n in names.prefix(12) {
            let h = workouts.history(n).suffix(4).map(\.value)
            if h.count == 4, let top = h.dropFirst().max(), top <= h[0] {
                out.append((icon: "arrow.left.arrow.right", text: "\(n) lleva cuatro días sin subir. Baja un 10 % el peso, hazlo limpio dos semanas y vuelve a subir, o cámbialo por uno parecido.")); break
            }
        }
        let s = Ejercicios.series(l), week = s.mapValues { $0 / 2 }
        let push = (s[.pecho] ?? 0) + (s[.hombro] ?? 0) * 0.5, pull = s[.espalda] ?? 0, legs = (s[.cuadriceps] ?? 0) + (s[.femoral] ?? 0)
        if push > 8 && push > pull * 1.7 { out.append((icon: "scalemass.fill", text: "Empujas bastante más de lo que tiras. Mete más remo y jalón: equilibra el hombro y mejora la postura.")) }
        if push + pull > 16 && legs < 5 { out.append((icon: "figure.walk", text: "La pierna va muy por detrás del torso. Con un día de pierna a la semana ya se nota.")) }
        if let f = body.focus.first(where: { (week[$0] ?? 0) < body.sets($0) * 0.6 }) { out.append((icon: "target", text: "\(f.name) es tu prioridad y va por \(Int((week[f] ?? 0).rounded())) series a la semana. Apunta a unas \(Int(body.sets(f))).")) }
        if let m = week.filter({ $0.value > 24 }).max(by: { $0.value < $1.value })?.key { out.append((icon: "bed.double.fill", text: "\(m.name) pasa de 24 series a la semana. A partir de ahí cuesta recuperarse: reparte ese trabajo.")) }
        let p = meals.filter { $0.date > Day.add(today, days: -7) && $0.date < today }, days = Set(p.map(\.date)).count
        if body.ready && days >= 4 {
            let avg = p.reduce(0) { $0 + $1.total.prot } / Double(days), t = target(today).prot
            if avg < t * 0.75 { out.append((icon: "fish.fill", text: "Entrenas, pero te quedas en \(Int(avg)) g de proteína al día. Para que se note en el músculo, acércate a \(Int(t)).")) }
        }
        return Array(out.prefix(3))
    }

    /// resumen para la IA: solo lo que hace falta para aconsejar
    func resumenIA(_ today: String) -> String {
        let year = Int(today.prefix(4)) ?? 2027, t = target(today), b = body
        var l = ["Persona: \(b.sex == "h" ? "hombre" : "mujer"), \(b.age(year)) años, \(Int(b.height)) cm, \(weight) kg (IMC \(String(format: "%.1f", b.bmi(weight)))), gasto en reposo \(Int(b.resting(weight, year: year))) kcal\(b.fat.map { ", \(Int($0)) % de grasa" } ?? "")\(b.pregnant ? ", embarazo o lactancia" : "").",
                 "Objetivo: \(b.aimName), ritmo \(b.pace)\(b.goalWeight.map { ", quiere llegar a \($0) kg" } ?? ""). Día a día: \(Cuerpo.activities.first { $0.id == b.activity }?.name ?? "").",
                 "Al día le tocan \(Int(t.kcal)) kcal, \(Int(t.prot)) g de proteína, \(Int(t.carb)) de hidratos, \(Int(t.fat)) de grasa\(realSpend(today) != nil ? " (ajustado con su peso real)" : "") (los entrenos suman aparte).",
                 "Come: \(food.diet.isEmpty ? "de todo" : food.diet). No come: \(food.never.isEmpty ? "nada en especial" : food.never.joined(separator: ", ")).",
                 "Entrena: nivel \(b.level), busca \(b.style), \(b.days) días de \(b.minutes) min, en \(b.place)\(b.focus.isEmpty ? "" : ", prioridad \(b.focus.map(\.name).joined(separator: ", "))")\(b.avoid.isEmpty ? "" : ", molestias en \(b.avoid.joined(separator: ", "))")."]
        let w = weights.filter { $0.key > Day.add(today, days: -28) }.sorted { $0.key < $1.key }
        if w.count > 1 { l.append("Peso: " + w.suffix(10).map { "\($0.key) \($0.value)" }.joined(separator: ", ")) }
        l.append("Comidas de los últimos 7 días:")
        for k in (0..<7).reversed() {
            let d = Day.add(today, days: -k), m = meals.filter { $0.date == d }.sorted { $0.time < $1.time }
            guard !m.isEmpty else { continue }
            let s = m.reduce(Macros()) { $0 + $1.total }
            l.append("\(d)\(k == 0 ? " (hoy)" : ""): \(Int(s.kcal)) kcal, P \(Int(s.prot)) H \(Int(s.carb)) G \(Int(s.fat)) fibra \(Int(s.fiber)). " + m.map { "\($0.time) " + $0.items.map { "\($0.name) \(Int($0.grams)) \($0.unidad)" }.joined(separator: ", ") }.joined(separator: " | "))
        }
        l.append("Entrenos de las últimas 4 semanas:")
        for x in workouts.filter({ $0.date > Day.add(today, days: -28) && $0.date <= today }).sorted(by: { $0.date < $1.date }).suffix(16) { l.append("\(x.date): \(x.text)") }
        return String(l.joined(separator: "\n").prefix(9000))
    }
}
