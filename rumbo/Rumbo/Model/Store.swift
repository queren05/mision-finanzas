import SwiftUI
import Observation
import UserNotifications

@Observable
final class Store {
    static let shared = Store()
    var s: RState {
        didSet {
            // los ajustes se guardan al momento; lo demás, un instante después
            if oldValue.settings != s.settings { Look.shared.s = s.settings; saveNow() } else { scheduleSave() }
            if !Sync.applying { Task { @MainActor in Sync.shared.localChange() } }
        }
    }
    /// el día que enseña la app
    var day = Day.today
    /// pasos, calorías, sueño y pulso de hoy
    var vital: [VitalItem] = []
    @ObservationIgnored var vitalTask: Task<Void, Never>? = nil
    /// copia del servidor esperando a que digas si la recuperas
    var pendingRestore: RState? = nil
    @ObservationIgnored var pendingKeys: [String: String] = [:]
    var lastBackup: Date? = ServerCopy.last
    var busy: Set<String> = []          // qué se está pidiendo a Claude ahora mismo
    var error: String? = nil

    @ObservationIgnored private var saveTask: Task<Void, Never>? = nil
    @ObservationIgnored private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("rumbo.json")

    init() {
        if let d = try? Data(contentsOf: url), let st = try? JSONDecoder().decode(RState.self, from: d) { s = st } else { s = Store.starter() }
        Look.shared.s = s.settings
        UNUserNotificationCenter.current().delegate = NotiDelegate.shared
        // no llegó a dejarlo el 4 de diciembre: fuera el contador, y a dejarlo el 1 de enero
        if !UserDefaults.standard.bool(forKey: "fumar-1ene") && !ProcessInfo.processInfo.arguments.contains("-demo") {
            s.smoke.start = nil; s.smoke.measuring = false; s.smoke.pledges = []; s.smoke.seen = []; s.smoke.slips = []; s.smoke.slipSize = [:]
            s.smoke.quitDay = Day.date(Meta.year)
            saveNow()
            UserDefaults.standard.set(true, forKey: "fumar-1ene")
        }
        if !UserDefaults.standard.bool(forKey: "pastillas-23dic") && !ProcessInfo.processInfo.arguments.contains("-demo") {
            s.year.startNotes()
            saveNow()
            UserDefaults.standard.set(true, forKey: "pastillas-23dic")
        }
        if !UserDefaults.standard.bool(forKey: "restaurado-24oct") && !ProcessInfo.processInfo.arguments.contains("-demo") {
            Store.restoreLost(&s)
            saveNow()
            UserDefaults.standard.set(true, forKey: "restaurado-24oct")
        }
        if !UserDefaults.standard.bool(forKey: "recaida-29oct") && !ProcessInfo.processInfo.arguments.contains("-demo") {
            Store.relapse29Oct(&s)
            saveNow()
            UserDefaults.standard.set(true, forKey: "recaida-29oct")
        }
        if !UserDefaults.standard.bool(forKey: "dejado-4dic") && !ProcessInfo.processInfo.arguments.contains("-demo") {
            Store.quit4Dec(&s)
            saveNow()
            UserDefaults.standard.set(true, forKey: "dejado-4dic")
            scheduleSmoke()
        }
        if !UserDefaults.standard.bool(forKey: "desliz-11dic") && !ProcessInfo.processInfo.arguments.contains("-demo") {
            Store.slip11Dec(&s)
            saveNow()
            UserDefaults.standard.set(true, forKey: "desliz-11dic")
        }
    }

    /// David volvió a fumar el jueves 29-oct-2026: cierra el intento que empezó el 25-oct y pasa a apuntar lo que fuma
    static func relapse29Oct(_ st: inout RState) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Madrid") ?? .current
        guard let start = st.smoke.start,
              let from = cal.date(from: DateComponents(year: 2026, month: 10, day: 24)),
              let thu = cal.date(from: DateComponents(year: 2026, month: 10, day: 29)),
              let fri = cal.date(from: DateComponents(year: 2026, month: 10, day: 30)),
              start >= from, start < thu else { return }
        // el cigarro apuntado el jueves por la noche es cuando volvió a fumar
        let slip = st.smoke.slips.filter { $0 >= thu && $0 < fri }.min()
        let end = slip ?? cal.date(from: DateComponents(year: 2026, month: 10, day: 29, hour: 20)) ?? thu
        st.smoke.attempts.append(SmokeAttempt(start: start, end: end))
        if let slip { st.smoke.slips.removeAll { $0 == slip } }
        st.smoke.start = nil
        st.smoke.measuring = true
        st.smoke.seen = []
    }

    /// David lo dejó de nuevo el viernes 4-dic-2026 a las 15:30 (último cigarro): empieza un intento nuevo desde ahí
    static func quit4Dec(_ st: inout RState) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Madrid") ?? .current
        guard let quit = cal.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 15, minute: 30)) else { return }
        if let old = st.smoke.start {
            if old >= quit { return }   // ya hay un intento que empieza después: no tocar
            // intento anterior: termina con el primer cigarro apuntado después, o justo antes del nuevo
            let end = (st.smoke.log + st.smoke.slips).filter { $0 > old && $0 <= quit }.min() ?? quit
            st.smoke.attempts.append(SmokeAttempt(start: old, end: end))
        }
        st.smoke.slips.removeAll { $0 >= quit }
        st.smoke.start = quit
        st.smoke.measuring = false
        st.smoke.quitDay = nil
        st.smoke.seen = []
    }

    /// cena de empresa del viernes 11-dic-2026: un cigarro entero y dos caladas de otro, sin volver a empezar
    static func slip11Dec(_ st: inout RState) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Madrid") ?? .current
        guard let start = st.smoke.start,
              let one = cal.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 23, minute: 30)),
              let two = cal.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 23, minute: 40)),
              start < one else { return }
        let from = one.addingTimeInterval(-6 * 3600), to = one.addingTimeInterval(8 * 3600)
        guard !st.smoke.slips.contains(where: { $0 >= from && $0 <= to }) else { return }
        for (d, size) in [(one, 1.0), (two, 0.3)] {
            st.smoke.slips.append(d)
            st.smoke.slipSize[Smoke.tagKey(d)] = size
            st.smoke.tags[Smoke.tagKey(d)] = "estres"
        }
    }

    /// vuelve a meter lo que había antes de que se borrara la app (24-oct-2026), sin duplicar nada
    static func restoreLost(_ st: inout RState) {
        // fuera las tareas de ejemplo que se crean al instalar
        let samples = Store.starter().tasks.map(\.title)
        st.tasks.removeAll { samples.contains($0.title) && !$0.done }
        let have = Set(st.tasks.map(\.title))
        let old = Date().addingTimeInterval(-2 * 86400)
        let tasks = [
            TaskItem(title: "Actualizar LinkedIn", priority: true),
            TaskItem(title: "Terminar web de experiencia", priority: true),
            TaskItem(title: "Cambiar las conversiones de la web", priority: true),
            TaskItem(title: "Descargar las fotos del Google Fotos"),
            TaskItem(title: "Mirar el nuevo capítulo de Hytale"),
            TaskItem(title: "Mirar el juego de hora de aventuras"),
            TaskItem(title: "Mirar el juego de zombies"),
            TaskItem(title: "Hacer un plan de futuro para Shrimp Zombies"),
            TaskItem(title: "Conseguir testers para Shrimp Zombies"),
            TaskItem(title: "Cambiar un poco la interfaz de Rumbo, añadiendo opciones de personalización como desactivar y añadir módulos", done: true, doneAt: old),
            TaskItem(title: "Verificar que Torrenteros está seedeando bien", done: true, doneAt: old),
        ]
        st.tasks += tasks.filter { !have.contains($0.title) }

        func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int) -> Date {
            Calendar.current.date(from: DateComponents(year: y, month: m, day: d, hour: h)) ?? Date()
        }
        let today = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        let rems = [
            Reminder(title: "Gominolas de vinagre de manzana", date: at(today.year ?? 2026, today.month ?? 10, today.day ?? 24, 14), repeats: "dia"),
            Reminder(title: "The Legend of Zelda: Ocarina of Time", date: at(2026, 11, 5, 10)),
            Reminder(title: "Rayman Legends Retold", date: at(2026, 12, 3, 10)),
        ]
        let haveR = Set(st.reminders.map(\.title))
        st.reminders += rems.filter { !haveR.contains($0.title) }

        // la barra de abajo y las tarjetas de Hoy como las tenías
        st.settings.tabs = ["cerebro", "revision", "cine", "humo"]
        st.settings.todayHidden = ["briefing", "agenda", "cine"]
    }

    static func starter() -> RState { RState() }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard let self, !Task.isCancelled else { return }
            self.saveNow()
        }
    }
    func saveNow() {
        do {
            let d = try JSONEncoder().encode(s)
            try d.write(to: url, options: .atomic)
        } catch {
            self.error = "No se han podido guardar los cambios: \(error.localizedDescription)"
        }
    }

    /// ejecuta una petición a Claude marcando la tarea como ocupada y guardando el error para enseñarlo
    @MainActor
    func run(_ key: String, _ work: @escaping () async throws -> Void) async {
        guard s.settings.ai else { return }
        busy.insert(key)
        defer { busy.remove(key) }
        do { try await work(); Haptic.success() } catch {
            Haptic.warning()
            self.error = error.localizedDescription
        }
    }

    // MARK: - Avisos

    func scheduleNotifications() {
        let c = UNUserNotificationCenter.current()
        c.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        c.removePendingNotificationRequests(withIdentifiers: ["briefing", "checkin", "weekly"])
        syncReminders()
        scheduleSmoke()
        scheduleYear()
    }
}
