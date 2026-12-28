import SwiftUI
import UserNotifications
import BackgroundTasks

extension Avisador {
    /// pide a iOS que despierte la app dentro de un rato; cuando exactamente lo decide el
    static func programa() {
        let r = BGAppRefreshTaskRequest(identifier: tarea); r.earliestBeginDate = Date().addingTimeInterval(15 * 60)
        try? BGTaskScheduler.shared.submit(r)
    }
    static func permiso() async -> Bool {
        let si = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if si { await recoge() }   // la primera vez solo apunta este iPhone en el servidor
        return si
    }
}

final class Delegado: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let c = UNUserNotificationCenter.current(); c.delegate = self
        c.setNotificationCategories([UNNotificationCategory(identifier: "peticion", actions: [UNNotificationAction(identifier: "aprobar", title: "Aprobar", icon: UNNotificationActionIcon(systemImageName: "checkmark")),
                                                                                                UNNotificationAction(identifier: "rechazar", title: "Rechazar", options: [.destructive], icon: UNNotificationActionIcon(systemImageName: "xmark"))], intentIdentifiers: [])])
        return true
    }
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .list, .sound] }
    func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse) async {
        let u = r.notification.request.content.userInfo, ref = u["ref"] as? Int ?? 0, tipo = u["tipo"] as? String ?? ""
        if ["aprobar", "rechazar"].contains(r.actionIdentifier) { _ = await Resumen.orden(r.actionIdentifier, id: ref); return }
        if let url = URL(string: "querenserver://" + (tipo.isEmpty ? "inicio" : tipo)) { await MainActor.run { UIApplication.shared.open(url) } }
    }
}

/// tarjeta en Inicio hasta que se decide
struct InvitaAvisos: View {
    @AppStorage("invitado") private var ya = false
    @State private var falta = false
    var body: some View {
        Group {
            if falta && !ya {
                HStack(spacing: 12) {
                    Redondo(icono: "bell.badge", color: .acento)
                    VStack(alignment: .leading, spacing: 2) { Text("¿Te aviso?").font(.headline); Text("Llegadas, peticiones y fallos").font(.subheadline).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8) }.frame(maxWidth: .infinity, alignment: .leading)
                    Button { withAnimation(.smooth) { ya = true } } label: { Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.secondary).frame(width: 32, height: 38) }.buttonStyle(Toca()).accessibilityLabel("Ahora no")
                    Button("Activar") { Task { _ = await Avisador.permiso(); withAnimation(.smooth) { ya = true } } }.buttonStyle(Pildora())
                }.tarjeta(14).transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }.task { if !Casa.demo { let s = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus; withAnimation(.smooth) { falta = s == .notDetermined } } }
    }
}

struct AjusteAvisos: View {
    @Environment(Casa.self) private var casa
    @Environment(\.scenePhase) private var fase
    @Environment(\.openURL) private var abre
    @State private var estado: UNAuthorizationStatus?
    var body: some View {
        let ntfy = casa.avisos?.activo == true
        Bloque(cab: Cabecera("Avisos"), pie: "Los de la app llegan cuando el iPhone la deja mirar: suele ser cuestión de minutos y va mejor con un widget puesto. Con ntfy llegan al instante y al tocarlos se abre esta app.") {
            Filas(ntfy ? [0, 1, 2, 3] : [0, 1], id: \.self) { i in
                switch i {
                case 0: fila("bell", "En esta app", estado == .authorized ? "Encendidos" : estado == .denied ? "Bloqueados en Ajustes" : "Sin activar") {
                    if estado == .authorized { Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color.bien) }
                    else { Button(estado == .denied ? "Ajustes" : "Activar") { if estado == .denied { abre(URL(string: UIApplication.openNotificationSettingsURLString)!) } else { Task { _ = await Avisador.permiso(); await mira() } } }.buttonStyle(Pildora()) } }
                case 1: fila("bolt", "Al instante, con ntfy", "Hace falta la app gratuita ntfy") { Toggle("ntfy", isOn: Binding(get: { ntfy }, set: { v in Task { await casa.orden(v ? "avisos_si" : "avisos_no") } })).labelsHidden().tint(.green) }
                default: Button { if i == 2 { UIPasteboard.general.string = casa.avisos?.canal; casa.avisoMal = false; casa.aviso = "Copiado. Pégalo en ntfy, en «+»." } else { Task { await casa.orden("avisos_prueba") } } } label: { fila(i == 2 ? "doc.on.doc" : "paperplane", i == 2 ? "Copiar canal para ntfy" : "Enviar una prueba", i == 2 ? "Hace de contraseña" : "Llega a los dos sitios") { EmptyView() }.contentShape(Rectangle()) }.buttonStyle(Toca())
                }
            }
        }.task(id: fase) { await mira() }
    }
    private func mira() async { estado = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus }
    private func fila<C: View>(_ i: String, _ t: String, _ s: String, @ViewBuilder _ c: () -> C) -> some View {
        HStack(spacing: 14) { Redondo(icono: i); VStack(alignment: .leading, spacing: 2) { Text(t).font(.headline); Text(s).font(.subheadline).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8) }; Spacer(minLength: 0); c() }
    }
}
