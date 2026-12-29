// Las cuentas de Rumbo para la versión web, con la misma lógica que la app.
// entrada: {op, …} por stdin · salida: JSON por stdout
import Foundation

struct Pide: Decodable {
    var op: String
    var state: RState?
    var text: String?, date: String?, time: String?, monday: String?, name: String?
    var caudal: Caudal?
    var seed: Int?, grams: Double?, exact: Bool?, raw: Bool?
}
/// lo de Caudal, para la semana de ahorro (las mismas cuentas que CaudalLink.weeks)
struct Caudal: Decodable {
    struct T: Decodable { var type: String; var amount: Double; var accountId: String; var categoryId: String?; var date: String; var excluded: Bool?; var recurringId: String? }
    struct S: Decodable { var from: String; var weekly: Double }
    struct P: Decodable { var on: Bool; var start: String; var spendId: String; var steps: [S] }
    var txs: [T]; var plan: P?
    var weeks: MoneyWeeks? {
        guard let p = plan, p.on else { return nil }
        var out = MoneyWeeks(), mon = YearState.monday(p.start)
        let today = Day.today, back: Set<String> = ["i_bizum", "i_pareja", "i_reemb"]
        for _ in 0..<120 where mon <= today {
            let end = Day.add(mon, days: 6), from = max(mon, p.start)
            let cap = p.steps.sorted { $0.from < $1.from }.last { $0.from <= from }?.weekly ?? p.steps.first?.weekly ?? 0
            var spent = 0.0
            for t in txs where t.date >= from && t.date <= end && t.accountId == p.spendId && t.excluded != true && t.recurringId == nil {
                if t.type == "expense" { spent += t.amount } else if t.type == "income", back.contains(t.categoryId ?? "") { spent -= t.amount }
            }
            if end < today { out.done[mon] = spent <= cap + 0.005 }
            else if today >= p.start { out.left = cap - spent; out.weekly = cap; if spent > cap + 0.005 { out.done[mon] = false } }
            mon = Day.add(mon, days: 7)
        }
        return out
    }
}
typealias J = [String: Any]
func json<T: Encodable>(_ x: T) -> Any { try! JSONSerialization.jsonObject(with: JSONEncoder().encode(x)) }
func di(_ x: Any) -> Never { FileHandle.standardOutput.write(try! JSONSerialization.data(withJSONObject: x)); exit(0) }
func opt(_ x: Any?) -> Any { x ?? NSNull() }
func mac(_ m: Macros) -> Any { json(m) }

func calculo(_ s: RState, dia: String) -> J {
    let y = s.year, today = Day.today, now = Date()
    // lo mismo que Store.smoked
    let fallos = Set(s.smoke.slipsNow.map(Day.str)), dejado = s.smoke.start.map(Day.str)
    func smoke(_ d: String) -> Bool? {
        guard let st = dejado, d > st, d <= today else { return nil }
        return !fallos.contains(d)
    }
    var out: J = ["hoy": today]
    let cuentan = y.active(on: today).filter { $0.source != .money && !($0.source == .smoke && s.smoke.start == nil) }
    out["money"] = json(y.money)
    out["score"] = ["done": cuentan.filter { y.done($0, today, smoke: smoke) == true }.count, "total": cuentan.count]
    let first = min(YearState.monday(Day.add(today, days: -370)), YearState.monday(String(today.prefix(4)) + "-01-01"))
    var days: [String] = [], d = first
    while d <= today { days.append(d); d = Day.add(d, days: 1) }
    out["metas"] = y.metas.map { m -> J in
        var marks: J = [:]
        for d in days { if let v = y.done(m, d, smoke: smoke) { marks[d] = v } }
        return ["id": m.id, "done": opt(y.done(m, today, smoke: smoke)), "streak": y.streak(m, today: today, smoke: smoke), "lit": y.lit(m, today: today, smoke: smoke),
                "week": y.week(m, of: today, smoke: smoke), "started": m.started(today), "days": marks]
    }
    out["levels"] = Dictionary(uniqueKeysWithValues: days.map { ($0, y.level($0, smoke: smoke)) }.filter { $0.1 > 0 })
    out["medals"] = y.medals(today: today, smoke: smoke).map { ["name": $0.name, "color": $0.color, "icon": $0.icon, "value": $0.value, "goal": $0.goal] as J }
    // comer
    let t = y.target(dia)
    let quemado = y.workouts.filter { $0.date == dia }.reduce(0) { $0 + $1.kcal }
    var g = t; g.kcal += quemado * 0.7
    out["goal"] = mac(g); out["burned"] = quemado
    let meals = y.meals.filter { $0.date == dia }.sorted { $0.time < $1.time }
    out["consejos"] = Consejos.day(meals, target: g, closed: dia < today || Calendar.current.component(.hour, from: now) >= 21, body: y.body, diet: y.food.diet, never: y.food.never).map { ["icon": $0.icon, "text": $0.text] }
    out["mazo"] = y.food.deck().map(\.id)
    let mon = YearState.monday(today)
    out["compra"] = Dictionary(uniqueKeysWithValues: [mon, Day.add(mon, days: 7)].map { m in
        (m, ["cost": y.food.cost(from: m), "items": y.food.shopping(from: m).map { ["name": $0.name, "qty": $0.qty, "unit": $0.unit] as J }] as J)
    })
    // gimnasio
    var ch: J = [:]
    for w in y.workouts { for e in w.items { if let c = y.workouts.change(e, before: w) { ch[w.id + "|" + e.id] = ["text": c.text, "up": c.up] as J } } }
    out["cambios"] = ch
    var n: [String: Int] = [:]
    for w in y.workouts { for e in w.items where e.best > 0 { n[e.name, default: 0] += 1 } }
    out["progreso"] = n.filter { $0.value >= 2 }.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.prefix(6).map { ["name": $0.key, "values": y.workouts.history($0.key).map(\.value)] as J }
    // sin humo
    let sm = s.smoke, got = smokeBadges.filter { sm.start != nil && badgeProgress($0, sm, now) >= 1 }, lv = smokeLevel(got.count)
    out["humo"] = ["seconds": sm.seconds(now), "money": sm.money(now), "cigs": sm.cigarettes(now), "life": sm.lifeMinutes(now), "daily": sm.dailySaving, "got": got.count,
                   "level": lv.n, "levelName": lv.name, "daysToQuit": opt(sm.daysToQuit(now)), "limit": opt(sm.limit(now)), "today": sm.count(on: now),
                   "pledged": sm.pledgedToday, "pledgeStreak": sm.pledgeStreak, "cravings": sm.cravingsNow, "slips": sm.slipsNow.count,
                   "last7": Smoke.amount(sm.slipped(days: 7, now)),
                   "steps": healthSteps.map { ["when": $0.when, "title": $0.title, "text": $0.text, "p": sm.start == nil ? 0 : min(1, sm.healthSeconds($0.seconds, now) / $0.seconds)] as J },
                   "badges": smokeBadges.map { ["id": $0.id, "kind": SmokeBadge.name($0.kind), "color": $0.color, "title": $0.title, "p": sm.start == nil ? 0 : badgeProgress($0, sm, now)] as J }] as J
    return out
}

do {
    let p = try JSONDecoder().decode(Pide.self, from: FileHandle.standardInput.readDataToEndOfFile())
    switch p.op {
    case "estado":
        guard var s = p.state else { exit(2) }
        let normal = json(s)
        if let m = p.caudal?.weeks { s.year.money = m }
        di(["normal": normal, "calc": calculo(s, dia: p.date ?? Day.today)])
    case "comida":
        let r = Alimentos.read(p.text ?? "", date: p.date ?? Day.today, time: p.time ?? "12:00")
        di(["meal": json(r.meal), "unknown": r.unknown, "lo": r.meal.range.lowerBound, "hi": r.meal.range.upperBound])
    case "bocado":
        guard let f = Alimentos.by(p.name ?? "") else { exit(3) }
        di(json(Alimentos.make(f, grams: p.grams ?? 100, exact: p.exact ?? true, raw: p.raw ?? false)))
    case "entreno":
        di(json(GymParser.parse(p.text ?? "", date: p.date ?? Day.today, weight: p.state?.year.weight ?? p.grams ?? 75)))
    case "menu":
        guard var f = p.state?.year.food, let m = p.monday else { exit(2) }
        f.makeMenu(from: m, seed: p.seed ?? 0)
        di(["menu": f.menu, "bought": f.bought])
    case "datos":
        di(["recetas": Recipes.all.map { r in
                ["id": r.id, "name": r.name, "emoji": r.emoji, "minutes": r.minutes, "cost": r.cost, "kcal": r.kcal, "protein": r.protein, "filling": r.filling, "tags": r.tags,
                 "items": r.items.map { [$0.0, $0.1, $0.2] as [Any] }, "steps": r.steps, "bite": json(r.bite)] as J },
            "never": Recipes.never.map { ["tag": $0.tag, "name": $0.name] },
            "crudo": Alimentos.all.filter { $0.grow > 1 }.map(\.name),
            "quotes": smokeQuotes, "tips": cravingTips,
            "triggers": smokeTriggers.map { ["id": $0.id, "name": $0.name, "tip": $0.tip] }, "prep": smokePrep.map { ["id": $0.id, "text": $0.text] }] as J)
    default: exit(4)
    }
} catch { FileHandle.standardError.write("\(error)\n".data(using: .utf8)!); exit(1) }
