import Foundation
import UserNotifications

struct Novedad: Codable { var id: Int; var titulo: String; var texto: String; var urgente: Bool; var tipo: String; var ref: Int }

/// Recoge del servidor lo que este iPhone aun no ha visto y lo enseña como notificacion.
/// Lo llaman la app abierta, el refresco en segundo plano y el widget; el servidor apunta que se ha entregado, asi que no se repite.
enum Avisador {
    static let tarea = "es.david.querenserver.avisos"
    static func recoge() async {
        let c = UNUserNotificationCenter.current()
        guard await c.notificationSettings().authorizationStatus == .authorized else { return }
        var r = URLRequest(url: Servidor.url(Servidor.fuera, "/novedades")); r.timeoutInterval = 10
        guard let (d, h) = try? await Servidor.sesion.data(for: r), (h as? HTTPURLResponse)?.statusCode == 200, let l = try? JSONDecoder().decode([Novedad].self, from: d), !l.isEmpty else { return }
        var hasta = 0
        for n in l {
            let x = UNMutableNotificationContent()
            x.title = n.titulo; x.body = n.texto; x.sound = .default; x.threadIdentifier = n.tipo; x.interruptionLevel = n.urgente ? .timeSensitive : .active
            x.userInfo = ["tipo": n.tipo, "ref": n.ref]
            if n.ref > 0 { x.categoryIdentifier = "peticion" }
            do { try await c.add(UNNotificationRequest(identifier: "aviso-\(n.id)", content: x, trigger: nil)); hasta = n.id } catch { break }
        }
        if hasta > 0 { _ = await Resumen.orden("vistas", id: hasta) }
    }
}
