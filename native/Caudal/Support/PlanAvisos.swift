import Foundation
import UserNotifications

/// notificaciones del plan de ahorro: cada noche lo que queda, los lunes la semana nueva, el día de cobro y al pasar del 50, 80 y 100 %
enum PlanAvisos {
    private static let d = UserDefaults.standard
    static var on: Bool {
        get { d.object(forKey: "plan-avisos") as? Bool ?? true }
        set { d.set(newValue, forKey: "plan-avisos") }
    }
    /// minutos desde las 00:00
    static var hora: Int {
        get { d.object(forKey: "plan-hora") as? Int ?? 20 * 60 + 30 }
        set { d.set(newValue, forKey: "plan-hora") }
    }

    /// avisar también cada vez que se apunta un gasto solo
    static var cadaGasto: Bool {
        get { d.object(forKey: "avisos-cada-gasto") as? Bool ?? true }
        set { d.set(newValue, forKey: "avisos-cada-gasto") }
    }
    /// el último día repasado: esa noche ya no se avisa
    static var repasado: String {
        get { d.string(forKey: "avisos-repasado") ?? "" }
        set { d.set(newValue, forKey: "avisos-repasado") }
    }
    /// uno al momento, con el icono de Caudal
    static func ahora(_ t: String, _ b: String, id: String) {
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id + "-" + UUID().uuidString, content: texto(t, b), trigger: nil))
    }

    /// pide permiso la primera vez que hay plan
    static func pedir(_ st: AppState) async {
        guard on, !ProcessInfo.processInfo.arguments.contains("-tab"), !ProcessInfo.processInfo.arguments.contains("-portfolio") else { return }
        let c = UNUserNotificationCenter.current()
        guard await c.notificationSettings().authorizationStatus == .notDetermined else { return }
        if (try? await c.requestAuthorization(options: [.alert, .sound])) == true { programar(st) }
    }

    struct Pendiente: Identifiable { var id: String; var cuando: Date; var titulo: String; var texto: String }
    /// lo que el iPhone tiene programado de verdad, por orden
    static func pendientes() async -> [Pendiente] {
        await UNUserNotificationCenter.current().pendingNotificationRequests().compactMap { r in
            guard r.identifier.hasPrefix("plan-"), let f = (r.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() else { return nil }
            return Pendiente(id: r.identifier, cuando: f, titulo: r.content.title, texto: r.content.body)
        }
        .sorted { $0.cuando < $1.cuando }
    }
    static func permitidos() async -> Bool? {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: return nil
        case .denied: return false
        default: return true
        }
    }
    /// manda ahora uno de verdad, con los números de hoy
    static func probar(_ st: AppState) async {
        await pedir(st)
        let w = st.week(of: max(Day.today, st.plan?.start ?? Day.today))
        let x = texto(w.map { $0.left >= 0 ? "Te quedan \(Money.eur($0.left)) esta semana" : "Te has pasado \(Money.eur(-$0.left))" } ?? "Caudal", "Los avisos funcionan.")
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "aviso-prueba", content: x, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
    }

    /// quita los pendientes y los vuelve a poner con los números de ahora
    static func programar(_ st: AppState) {
        let c = UNUserNotificationCenter.current()
        let avisos = on ? st.planNotices(today: Day.today, hour: hora / 60, minute: hora % 60, eur: Money.eur) : []
        let ahora = Date()
        var nuevos: [UNNotificationRequest] = []
        for a in avisos where !(a.id == "plan-dia-" + Day.today && repasado == Day.today && st.dudas.isEmpty) {
            var f = Day.cal.dateComponents([.year, .month, .day], from: Day.date(a.date))
            f.hour = a.hour; f.minute = a.minute
            guard let cuando = Day.cal.date(from: f), cuando > ahora else { continue }
            nuevos.append(UNNotificationRequest(identifier: a.id, content: texto(a.title, a.body), trigger: UNCalendarNotificationTrigger(dateMatching: f, repeats: false)))
        }
        c.getPendingNotificationRequests { l in
            let ids = Set(nuevos.map(\.identifier))
            c.removePendingNotificationRequests(withIdentifiers: l.map(\.identifier).filter { $0.hasPrefix("plan-") && !ids.contains($0) })
            for r in nuevos { c.add(r) }
        }
        if on { tope(st, c) }
    }

    /// avisa una vez por semana al pasar de cada marca
    private static func tope(_ st: AppState, _ c: UNUserNotificationCenter) {
        guard let p = st.plan, Day.today >= p.start, let w = st.week(of: Day.today), w.budget > 0 else { return }
        let clave = "plan-tope-" + w.start
        let marca = [100, 80, 50].first { w.spent >= w.budget * Double($0) / 100 } ?? 0
        guard marca > d.integer(forKey: clave) else { return }
        d.set(marca, forKey: clave)
        let t = marca == 100 ? "Tope de la semana alcanzado" : "Llevas el \(marca) % de la semana"
        let b = marca == 100 ? "Has gastado \(Money.eur(w.spent)) de \(Money.eur(w.budget))." : "Te quedan \(Money.eur(w.left)): \(Money.eur(w.perDay)) al día."
        c.add(UNNotificationRequest(identifier: "aviso-" + clave + "-\(marca)", content: texto(t, b), trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)))
    }

    private static func texto(_ t: String, _ b: String) -> UNNotificationContent {
        let x = UNMutableNotificationContent()
        x.title = t; x.body = b; x.sound = .default
        return x
    }
}
