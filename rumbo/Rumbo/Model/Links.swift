import SwiftUI
import HealthKit
import UserNotifications

// MARK: - Caudal: las semanas en las que no te has pasado

enum CaudalLink {
    private struct Root: Decodable { var state: St }
    private struct St: Decodable { var txs: [T]; var plan: P? }
    private struct T: Decodable { var type: String; var amount: Double; var accountId: String; var categoryId: String?; var date: String; var excluded: Bool?; var recurringId: String? }
    private struct P: Decodable { var on: Bool; var start: String; var spendId: String; var steps: [S] }
    private struct S: Decodable { var from: String; var weekly: Double }

    static func get(_ path: String) async throws -> Data {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 12
        let (d, r) = try await URLSession(configuration: c).data(from: URL(string: "http://100.99.241.98:8790/" + path)!)
        guard (r as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return d
    }

    /// las mismas cuentas que hace Caudal en «Esta semana»
    static func weeks() async throws -> MoneyWeeks? {
        let st = try JSONDecoder().decode(Root.self, from: try await get("caudal/estado")).state
        guard let p = st.plan, p.on else { return nil }
        var out = MoneyWeeks(), mon = YearState.monday(p.start)
        let today = Day.today, back: Set<String> = ["i_bizum", "i_pareja", "i_reemb"]
        out.updated = Date()
        for _ in 0..<120 where mon <= today {
            let end = Day.add(mon, days: 6), from = max(mon, p.start)
            let cap = p.steps.sorted { $0.from < $1.from }.last { $0.from <= from }?.weekly ?? p.steps.first?.weekly ?? 0
            var spent = 0.0
            for t in st.txs where t.date >= from && t.date <= end && t.accountId == p.spendId && t.excluded != true && t.recurringId == nil {
                if t.type == "expense" { spent += t.amount } else if t.type == "income", back.contains(t.categoryId ?? "") { spent -= t.amount }
            }
            if end < today { out.done[mon] = spent <= cap + 0.005 }
            else if today >= p.start { out.left = cap - spent; out.weekly = cap; if spent > cap + 0.005 { out.done[mon] = false } }
            mon = Day.add(mon, days: 7)
        }
        return out
    }
}

// MARK: - Vitalidad: lo último que ha mandado

struct VitalItem: Codable, Hashable, Identifiable {
    var id: String; var title: String; var value: String; var unit: String; var color: String; var symbol: String
    /// de qué hora es, si no es de ahora mismo
    var at: String? = nil
}

enum VitalLink {
    private struct Root: Decodable { var updated: Double; var items: [VitalItem] }
    static func today() async -> [VitalItem] {
        guard let d = try? await CaudalLink.get("vitalidad/widget"), let r = try? JSONDecoder().decode(Root.self, from: d) else { return [] }
        // lo de otro día no vale para hoy
        guard Day.str(Date(timeIntervalSinceReferenceDate: r.updated)) == Day.today else { return [] }
        let when = Date(timeIntervalSinceReferenceDate: r.updated), old = Date().timeIntervalSince(when) > 1200
        return ["steps", "activeEnergy", "sleep", "restingHR"].compactMap { id in
            guard var x = r.items.first(where: { $0.id == id }) else { return nil }
            if id == "activeEnergy" { x.symbol = "bolt.fill" }   // la llama es la racha
            // los pasos y las calorías cambian todo el día: si no son de ahora, se dice la hora
            if old && (id == "steps" || id == "activeEnergy") { x.at = Day.time(when) }
            return x
        }
    }
}

// MARK: - Salud del iPhone (si la firma de la app lo permite)

@MainActor
enum Health {
    private static let store = HKHealthStore()
    private static var read: Set<HKObjectType> { [HKQuantityType(.stepCount), HKQuantityType(.activeEnergyBurned), HKQuantityType(.bodyMass), HKQuantityType(.restingHeartRate), HKObjectType.workoutType(), HKCategoryType(.sleepAnalysis)] }
    private static var write: Set<HKSampleType> { [HKObjectType.workoutType(), HKQuantityType(.activeEnergyBurned)] }

    static func connect() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else { return false }
        do { try await store.requestAuthorization(toShare: write, read: read); return true } catch { return false }
    }

    static func sum(_ t: HKQuantityTypeIdentifier, _ unit: HKUnit) async -> Double? {
        let p = HKQuery.predicateForSamples(withStart: Calendar.current.startOfDay(for: Date()), end: nil)
        return await withCheckedContinuation { c in
            store.execute(HKStatisticsQuery(quantityType: HKQuantityType(t), quantitySamplePredicate: p, options: .cumulativeSum) { _, s, _ in c.resume(returning: s?.sumQuantity()?.doubleValue(for: unit)) })
        }
    }
    static func last(_ t: HKQuantityTypeIdentifier, _ unit: HKUnit) async -> Double? {
        await withCheckedContinuation { c in
            store.execute(HKSampleQuery(sampleType: HKQuantityType(t), predicate: nil, limit: 1, sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]) { _, l, _ in
                c.resume(returning: (l?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit))
            })
        }
    }
    /// lo dormido anoche, en segundos; si lo apuntan el reloj y el móvil a la vez, no se cuenta dos veces
    static func slept() async -> TimeInterval? {
        let from = Calendar.current.startOfDay(for: Date()).addingTimeInterval(-6 * 3600)
        let p = HKQuery.predicateForSamples(withStart: from, end: nil)
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        return await withCheckedContinuation { c in
            store.execute(HKSampleQuery(sampleType: HKCategoryType(.sleepAnalysis), predicate: p, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, l, _ in
                let s = Tramos.total((l as? [HKCategorySample] ?? []).filter { asleep.contains($0.value) }.map { ($0.startDate, $0.endDate) })
                c.resume(returning: s > 0 ? s : nil)
            })
        }
    }
    /// lo de hoy, leído de Salud en este momento
    static func today() async -> [VitalItem] {
        async let st = sum(.stepCount, .count()), en = sum(.activeEnergyBurned, .kilocalorie()), sl = slept(), hr = last(.restingHeartRate, HKUnit.count().unitDivided(by: .minute()))
        var out: [VitalItem] = []
        if let v = await st { out.append(VitalItem(id: "steps", title: "Pasos", value: Int(v.rounded()).formatted(.number.grouping(.automatic).locale(Locale(identifier: "es_ES"))), unit: "", color: "#86ddb4", symbol: "figure.walk")) }
        if let v = await en { out.append(VitalItem(id: "activeEnergy", title: "Kcal activas", value: "\(Int(v.rounded()))", unit: "kcal", color: "#ffa983", symbol: "bolt.fill")) }
        if let v = await sl { let m = Int(v / 60); out.append(VitalItem(id: "sleep", title: "Sueño", value: "\(m / 60) h \(m % 60)", unit: "", color: "#bfaeff", symbol: "bed.double.fill")) }
        if let v = await hr { out.append(VitalItem(id: "restingHR", title: "En reposo", value: "\(Int(v.rounded()))", unit: "lpm", color: "#f2afcb", symbol: "heart.fill")) }
        return out
    }
    private static var watching = false
    /// avisa cuando Salud apunta más pasos o calorías
    static func watch(_ changed: @escaping @MainActor () -> Void) {
        guard !watching, HKHealthStore.isHealthDataAvailable() else { return }
        watching = true
        for t in [HKQuantityTypeIdentifier.stepCount, .activeEnergyBurned] {
            store.execute(HKObserverQuery(sampleType: HKQuantityType(t), predicate: nil) { _, done, e in
                if e == nil { Task { @MainActor in changed() } }
                done()
            })
        }
    }
    /// días con un entreno de 15 minutos o más (del reloj o de otras apps)
    static func workoutDays(since: String) async -> [String] {
        await withCheckedContinuation { c in
            let p = HKQuery.predicateForSamples(withStart: Day.date(since), end: nil)
            store.execute(HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: p, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, l, _ in
                let days = (l as? [HKWorkout] ?? []).filter { $0.duration >= 900 && $0.workoutActivityType != .walking }.map { Day.str($0.startDate) }
                c.resume(returning: Array(Set(days)).sorted())
            })
        }
    }
    /// guarda el entreno en Salud; de ahí lo coge también Vitalidad
    static func save(_ w: Workout) async {
        let end = w.date == Day.today ? Date() : Day.date(w.date).addingTimeInterval(19 * 3600)
        let start = end.addingTimeInterval(-max(w.minutes, 5) * 60)
        let conf = HKWorkoutConfiguration()
        conf.activityType = w.items.allSatisfy(GymParser.isCardio) && !w.items.isEmpty ? .mixedCardio : .traditionalStrengthTraining
        let b = HKWorkoutBuilder(healthStore: store, configuration: conf, device: .local())
        do {
            try await b.beginCollection(at: start)
            if w.kcal > 0 { try await b.addSamples([HKQuantitySample(type: HKQuantityType(.activeEnergyBurned), quantity: HKQuantity(unit: .kilocalorie(), doubleValue: w.kcal), start: start, end: end)]) }
            try await b.endCollection(at: end)
            _ = try await b.finishWorkout()
        } catch {}
    }
}

// MARK: - Propósitos en la tienda

extension Store {
    /// qué pasó ese día según Sin humo
    func smoked(_ day: String) -> Bool? {
        // el día en que lo dejaste aún fumaste
        guard let st = s.smoke.start, day > Day.str(st), day <= Day.today else { return nil }
        return !s.smoke.slipsNow.contains { Day.str($0) == day }
    }
    func done(_ m: Meta, _ day: String = Day.today) -> Bool? { s.year.done(m, day, smoke: smoked) }
    func streak(_ m: Meta) -> Int { s.year.streak(m, today: Day.today, smoke: smoked) }
    func lit(_ m: Meta) -> Bool { s.year.lit(m, today: Day.today, smoke: smoked) }
    func week(_ m: Meta, of day: String = Day.today) -> Int { s.year.week(m, of: day, smoke: smoked) }
    func level(_ day: String) -> Double { s.year.level(day, smoke: smoked) }
    var medals: [YearState.Medal] { s.year.medals(today: Day.today, smoke: smoked) }

    /// los propósitos que cuentan hoy y cuántos van
    var todayScore: (done: Int, total: Int) {
        let l = s.year.active(on: Day.today).filter { $0.source != .money && !($0.source == .smoke && s.smoke.start == nil) }
        return (l.filter { done($0) == true }.count, l.count)
    }

    func mark(_ id: String, _ day: String, _ v: Bool?) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { s.year.set(id, day, v, time: day == Day.today ? Day.time(Date()) : nil) }
        if v == true { Haptic.success() } else { Haptic.tap() }
        if day == Day.today { scheduleYear() }
    }

    /// pone en marcha Sin humo desde el último cigarro
    func quit(_ last: Date) {
        withAnimation(.spring) {
            s.smoke.start = last; s.smoke.quitDay = nil; s.smoke.measuring = false; s.smoke.planSet = nil
            // si te adelantas a enero, cuenta desde ya
            for i in s.year.metas.indices where s.year.metas[i].source == .smoke { s.year.metas[i].from = min(s.year.metas[i].from ?? Day.str(last), Day.str(last)) }
        }
        Haptic.success(); scheduleSmoke(); scheduleYear()
    }

    func add(_ w: Workout) {
        withAnimation(.spring) { s.year.workouts.insert(w, at: 0) }
        Haptic.success()
        if s.year.health { Task { await Health.save(w) } }
        scheduleYear()
    }

    /// un entreno corregido sustituye al de antes
    func replace(_ w: Workout) {
        guard let i = s.year.workouts.firstIndex(where: { $0.id == w.id }) else { return }
        withAnimation(.spring) { s.year.workouts[i] = w }
        Haptic.success(); scheduleYear()
    }

    /// al volver a la app o pasar de medianoche: todo mira al día de hoy
    @MainActor
    func newDay() { if day != Day.today { withAnimation { day = Day.today; vital = [] }; scheduleYear() } }

    /// pasos, calorías, sueño y pulso: de Salud ahora mismo y, lo que falte, de Vitalidad
    @MainActor
    func syncVital() async {
        var out = s.year.health ? await Health.today() : []
        if out.count < 4 { let v = await VitalLink.today(); out += v.filter { x in !out.contains { $0.id == x.id } } }
        let order = ["steps", "activeEnergy", "sleep", "restingHR"]
        out.sort { (order.firstIndex(of: $0.id) ?? 9) < (order.firstIndex(of: $1.id) ?? 9) }
        if out != vital { withAnimation { vital = out } }
    }

    /// Salud, si está conectada: pide lo que falte por permitir y se queda atenta a los cambios
    @MainActor
    func startHealth() async {
        guard s.year.health, !ProcessInfo.processInfo.arguments.contains("-demo") else { return }
        _ = await Health.connect()
        Health.watch { [weak self] in
            guard let self, self.vitalTask == nil else { return }
            self.vitalTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                await self.syncVital(); self.vitalTask = nil
            }
        }
    }

    /// Caudal, Vitalidad y Salud
    @MainActor
    func syncYear() async {
        await syncVital()
        if let m = try? await CaudalLink.weeks(), m.done != s.year.money.done || m.left != s.year.money.left { s.year.money = m }
        if s.year.health {
            let d = await Health.workoutDays(since: Day.add(Day.today, days: -60))
            let all = Array(Set(s.year.healthDays + d)).sorted()
            if all != s.year.healthDays { s.year.healthDays = all }
            if let kg = await Health.last(.bodyMass, .gramUnit(with: .kilo)), kg > 30, abs(kg - s.year.weight) > 0.05 { s.year.weigh((kg * 10).rounded() / 10, Day.today) }
        }
    }

    // MARK: avisos

    func scheduleYear() {
        let c = UNUserNotificationCenter.current()
        c.setNotificationCategories([
            UNNotificationCategory(identifier: "propositos", actions: [
                UNNotificationAction(identifier: "PASTILLAS", title: "Me las he tomado", options: []),
                UNNotificationAction(identifier: "COMIDA", title: "He comido sano", options: []),
                UNNotificationAction(identifier: "TODO", title: "Las dos cosas", options: []),
            ], intentIdentifiers: [], options: []),
        ])
        var ids = (0..<7).flatMap { ["year-\($0)", "year-p\($0)"] } + ["year-domingo", "year-lunes", "year-inicio"]
        ids += s.year.pills.map { "year-caja-" + $0.id }
        c.removePendingNotificationRequests(withIdentifiers: ids)
        guard s.year.notify else { return }
        let cal = Calendar.current
        func add(_ id: String, _ day: String, _ min: Int, _ t: String, _ b: String, cat: String = "") {
            var f = cal.dateComponents([.year, .month, .day], from: Day.date(day)); f.hour = min / 60; f.minute = min % 60
            guard let at = cal.date(from: f), at > Date() else { return }
            let n = UNMutableNotificationContent()
            n.title = t; n.body = b; n.sound = .default; n.categoryIdentifier = cat; n.userInfo = ["year": day]
            c.add(UNNotificationRequest(identifier: id, content: n, trigger: UNCalendarNotificationTrigger(dateMatching: f, repeats: false)))
        }
        let best = s.year.active(on: Day.today).filter { $0.perWeek >= 7 }.map { ($0, streak($0)) }.max { $0.1 < $1.1 }
        for k in 0..<7 {
            let d = Day.add(Day.today, days: k)
            // hoy, solo lo que falta por contestar
            let left = s.year.active(on: d).filter { $0.source != .money && $0.source != .smoke && $0.perWeek >= 5 && (k > 0 || done($0) == nil) }
            // una hora después insiste con las pastillas, si siguen sin marcar
            if left.contains(where: { $0.source == .pills }) { add("year-p\(k)", d, min(s.year.hour + 60, 23 * 60 + 45), "Te faltan las pastillas", s.year.pills.map(\.name).joined(separator: " y ") + ".", cat: "propositos") }
            if left.isEmpty { continue }
            let extra = k > 0 ? "" : best.map { $0.1 >= 2 ? " \($0.0.name): llevas \($0.1) días." : "" } ?? ""
            add("year-\(k)", d, s.year.hour, "¿Qué tal el día?", left.map(\.name).joined(separator: " · ") + "." + extra, cat: "propositos")
        }
        add("year-inicio", Meta.year, 11 * 60, "Empieza tu 2027", s.smoke.start == nil ? "Cuando te fumes el último, dale al botón." : "Hoy cuentan todos tus propósitos.")
        let sun = Day.add(YearState.monday(Day.today), days: 6)
        add("year-domingo", sun, 20 * 60, "Tu semana", s.year.active(on: Day.today).filter { $0.source != .money }.map { "\($0.name) \(week($0))/\($0.perWeek)" }.joined(separator: " · "))
        for p in s.year.pills { if let e = p.ends { add("year-caja-" + p.id, Day.add(e, days: -10), 12 * 60, "Quedan 10 días de \(p.name.lowercased())", "La caja llega hasta el \(Day.header(e))." ) } }
    }

    /// botones del aviso
    func answer(_ action: String, _ info: [AnyHashable: Any]) {
        guard let day = info["year"] as? String else { return }
        let hora = day == Day.today ? Day.time(Date()) : nil
        if action == "PASTILLAS" || action == "TODO" { for p in s.year.pills { s.year.set("pill:" + p.id, day, true, time: hora) } }
        if action == "COMIDA" || action == "TODO" { s.year.set("food", day, true, time: hora) }
        if action == UNNotificationDefaultActionIdentifier { Router.shared.open("hoy") }
        saveNow(); scheduleYear()
    }
}
