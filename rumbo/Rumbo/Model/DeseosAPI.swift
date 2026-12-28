import SwiftUI
import UserNotifications

/// la lista de los dos: la misma que la web, siempre desde la base de datos
@MainActor @Observable
final class Deseos {
    static let shared = Deseos()
    private static let url = "https://crigyravdsifkffpchlg.supabase.co/rest/v1/rpc/"
    private static let key = "sb_publishable_6GUqiZP5JAf43jBGrjZ1YA_jmZ6n8R7"

    struct Fallo: LocalizedError { var errorDescription: String? }

    var items: [Deseo] = []
    var nombres = ["a": "", "b": ""]
    var yo: String = UserDefaults.standard.string(forKey: "deseos-yo") ?? "a"
    var token: String = Keychain.deseos
    var cargando = false
    var error: String? = nil
    var ultima: Date? = nil
    @ObservationIgnored private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("deseos.json")

    init() {
        // lo último que se vio, para abrir al momento y sin conexión
        if !token.isEmpty, let d = try? Data(contentsOf: file), let l = try? JSONDecoder().decode([Deseo].self, from: d) { items = l }
        if let n = UserDefaults.standard.dictionary(forKey: "deseos-nombres") as? [String: String] { nombres = n }
    }

    var otro: String { yo == "a" ? "b" : "a" }
    func nombre(_ q: String) -> String { let n = nombres[q] ?? ""; return n.isEmpty ? (q == yo ? "Yo" : "Tu pareja") : n }
    func opciones(_ d: Deseo) -> [Deseo] { items.filter { $0.padre == d.id }.sorted { ($0.precio ?? .infinity) < ($1.precio ?? .infinity) } }
    func item(_ id: String) -> Deseo? { items.first { $0.id == id } }

    private func rpc(_ f: String, _ body: [String: Any]) async throws -> Data {
        var r = URLRequest(url: URL(string: Self.url + f)!)
        r.httpMethod = "POST"; r.timeoutInterval = 20
        r.setValue(Self.key, forHTTPHeaderField: "apikey"); r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (d, resp) = try await URLSession.shared.data(for: r)
        guard (resp as? HTTPURLResponse)?.statusCode ?? 0 < 300 else {
            let m = ((try? JSONSerialization.jsonObject(with: d)) as? [String: Any])?["message"] as? String ?? "No se ha podido conectar"
            if m == "no existe" && f == "wl_lista" { salirAqui(); throw Fallo(errorDescription: "La sesión ha caducado. Entra otra vez.") }
            throw Fallo(errorDescription: m)
        }
        return d
    }

    // MARK: sesión

    func entrar(_ usuario: String, _ clave: String) async throws {
        let d = try await rpc("wl_entrar", ["p_usuario": usuario, "p_clave": clave])
        guard let j = try JSONSerialization.jsonObject(with: d) as? [String: String], let t = j["token"], let q = j["quien"] else { throw Fallo(errorDescription: "No se ha podido entrar") }
        Keychain.deseos = t; UserDefaults.standard.set(q, forKey: "deseos-yo")
        yo = q; token = t
        await cargar()
    }
    /// (solo para las capturas) el espacio de prueba
    func demo() { token = "demo-capturas-deseos-0001"; yo = "a" }
    private func salirAqui() { Keychain.deseos = ""; token = ""; items = []; try? FileManager.default.removeItem(at: file); UserDefaults.standard.removeObject(forKey: "deseos-precios") }
    func salir() async { let t = token; salirAqui(); _ = try? await rpc("wl_salir", ["p_token": t]) }

    // MARK: lista

    func cargar() async {
        guard !token.isEmpty, !cargando else { return }
        cargando = true; defer { cargando = false }
        do {
            let l = try JSONDecoder().decode([Deseo].self, from: try await rpc("wl_lista", ["p_codigo": token, "p_yo": yo]))
            if l != items { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { items = l }; guardarAqui() }
            ultima = Date(); error = nil
            if let j = try? JSONSerialization.jsonObject(with: try await rpc("wl_ajustes", ["p_codigo": token, "p_ajustes": NSNull()])) as? [String: Any] {
                for q in ["a", "b"] { if let n = (j[q] as? [String: Any])?["nombre"] as? String { nombres[q] = n } }
                UserDefaults.standard.set(nombres, forKey: "deseos-nombres")
            }
        } catch { if !(error is CancellationError) && (error as? URLError)?.code != .cancelled { self.error = error.localizedDescription } }
    }
    /// mientras el robot lee una tienda, se vuelve a mirar cada pocos segundos
    func seguir() async {
        for _ in 0..<20 {
            guard items.contains(where: \.pendiente) else { return }
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            if Task.isCancelled { return }
            await cargar()
        }
    }
    private func guardarAqui() { if token != "demo-capturas-deseos-0001", let d = try? JSONEncoder().encode(items) { try? d.write(to: file, options: .atomic) } }

    @discardableResult
    func guardar(_ cambios: [String: Any]) async -> Deseo? {
        do {
            var d = try JSONDecoder().decode(Deseo.self, from: try await rpc("wl_guardar", ["p_codigo": token, "p_item": cambios]))
            // lo que me van a regalar no se enseña
            if d.dueno == yo { d.reservado = nil }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { if let i = items.firstIndex(where: { $0.id == d.id }) { items[i] = d } else { items.insert(d, at: 0) } }
            guardarAqui(); Haptic.success()
            return d
        } catch { self.error = error.localizedDescription; Haptic.warning(); return nil }
    }
    func borrar(_ d: Deseo) async {
        do {
            _ = try await rpc("wl_borrar", ["p_codigo": token, "p_id": d.id])
            withAnimation(.spring) { items.removeAll { $0.id == d.id || $0.padre == d.id } }
            guardarAqui()
        } catch { self.error = error.localizedDescription }
    }
    func revisar(_ d: Deseo) async {
        do { _ = try await rpc("wl_revisar", ["p_codigo": token, "p_id": d.id]); await cargar(); await seguir() } catch { self.error = error.localizedDescription }
    }

    // MARK: bajadas de precio

    /// en segundo plano: avisa si algo ha bajado un 5 % o ha llegado al precio que querías
    func vigilar() async {
        guard !token.isEmpty, !token.hasPrefix("demo") else { return }
        await cargar()
        let old = UserDefaults.standard.dictionary(forKey: "deseos-precios") as? [String: Double] ?? [:]
        var now: [String: Double] = [:]
        for d in items where d.estado == "quiero" {
            guard let p = d.precio else { continue }
            now[d.id] = p
            guard let a = old[d.id], p < a else { continue }
            let hit = d.objetivo.map { p <= $0 && a > $0 } ?? false
            guard hit || p <= a * 0.95 else { continue }
            let n = UNMutableNotificationContent()
            n.title = hit ? "Ya está al precio que querías" : "Ha bajado de precio"
            n.body = "\(d.nombre): \(Money.eur(a)) → \(Money.eur(p))"
            n.sound = .default; n.userInfo = ["deseo": d.id]
            try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "deseo-" + d.id, content: n, trigger: nil))
        }
        UserDefaults.standard.set(now, forKey: "deseos-precios")
    }
}
