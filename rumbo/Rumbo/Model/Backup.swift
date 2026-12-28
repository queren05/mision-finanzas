import SwiftUI
import CryptoKit

/// copia de seguridad en el servidor de casa: todos los datos, los archivos (fotos, PDFs, carátulas)
/// y las claves del Llavero (Claude y Jellyfin)
enum Backup {
    static let server = ServerCopy(app: "rumbo")
    static var files: URL { Extract.filesDir }

    /// los datos y, metidas dentro, las claves
    static func pack(_ s: RState) -> Data? {
        guard let d = try? JSONEncoder().encode(s), var root = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        root["_claves"] = ["claude": Keychain.apiKey, "jellyfin": Keychain.jellyfinToken, "deseos": Keychain.deseos, "deseosYo": UserDefaults.standard.string(forKey: "deseos-yo") ?? ""]
        return try? JSONSerialization.data(withJSONObject: root)
    }
    static func keys(in d: Data) -> [String: String] {
        ((try? JSONSerialization.jsonObject(with: d)) as? [String: Any])?["_claves"] as? [String: String] ?? [:]
    }
}

extension Store {
    /// sube una copia (como mucho una cada 10 minutos, salvo que la pidas tú)
    @MainActor
    func backup(force: Bool = false) async {
        guard ServerCopy.ready || force else { return }
        await Sync.shared.flush()
        if !force, let l = lastBackup, Date().timeIntervalSince(l) < 600 { return }
        guard let d = Backup.pack(s) else { return }
        // los datos ya van al momento (Sync); la copia entera, solo si ha cambiado una clave
        let k = Backup.keys(in: d).sorted { $0.key < $1.key }.map { $0.key + $0.value }.joined(separator: "|"), mark = SHA256.hash(data: Data(k.utf8)).description
        do {
            if force || Sync.shared.rev == 0 || UserDefaults.standard.string(forKey: "copia-claves") != mark {
                try await Backup.server.upload(d)
                UserDefaults.standard.set(mark, forKey: "copia-claves")
            }
            try await Backup.server.uploadFiles(in: Backup.files)
            lastBackup = Date()
            ServerCopy.last = lastBackup
            ServerCopy.ready = true
            if force { Haptic.success() }
        } catch {
            if force { self.error = "No se ha podido hacer la copia. Mira que Tailscale esté conectado." }
        }
    }

    /// comidas apuntadas desde la conversación de Claude
    @MainActor
    func recogerComidas() async {
        guard pendingRestore == nil, let d = try? await CaudalLink.get("rumbo/entrada"), let l = try? JSONDecoder().decode([ComidaFuera].self, from: d) else { return }
        var hechas = s.year.recogidas, meals = s.year.meals
        guard Buzon.juntar(l, en: &meals, hechas: &hechas) > 0 else { return }
        withAnimation { s.year.meals = meals; s.year.recogidas = hechas }
    }

    /// al abrir: si es la primera vez y hay copia en el servidor, pregunta si recuperarla
    @MainActor
    func checkBackup() async {
        if ServerCopy.ready { await backup(); return }
        do {
            if let d = try await Backup.server.download(), let st = try? JSONDecoder().decode(RState.self, from: d) {
                pendingRestore = st; pendingKeys = Backup.keys(in: d)
            } else { ServerCopy.ready = true; await backup() }
        } catch {
            // sin conexión: se vuelve a mirar la próxima vez que se abra
        }
    }

    @MainActor
    func restore(_ st: RState) {
        s = st
        if let k = pendingKeys["claude"], !k.isEmpty { Keychain.apiKey = k }
        if let k = pendingKeys["jellyfin"], !k.isEmpty { Keychain.jellyfinToken = k }
        if let k = pendingKeys["deseos"], !k.isEmpty {
            Keychain.deseos = k; Deseos.shared.token = k
            if let y = pendingKeys["deseosYo"], !y.isEmpty { UserDefaults.standard.set(y, forKey: "deseos-yo"); Deseos.shared.yo = y }
        }
        saveNow()
        Sync.shared.rev = 0
        ServerCopy.ready = true
        pendingRestore = nil
        pendingKeys = [:]
        scheduleNotifications()
        Haptic.success()
        // fotos, PDFs y carátulas
        Task { @MainActor in
            if (try? await Backup.server.downloadFiles(to: Backup.files)) ?? 0 > 0 { s = s }
        }
    }

    /// trae la copia del servidor (pidiéndote confirmación antes de sustituir nada)
    @MainActor
    func fetchBackup() async {
        do {
            if let d = try await Backup.server.download(), let st = try? JSONDecoder().decode(RState.self, from: d) {
                pendingRestore = st; pendingKeys = Backup.keys(in: d)
            } else { self.error = "Todavía no hay ninguna copia en el servidor." }
        } catch {
            self.error = "No se ha podido traer la copia. Mira que Tailscale esté conectado."
        }
    }
}

extension RState {
    var backupSummary: String {
        var p: [String] = []
        func add(_ n: Int, _ one: String, _ many: String) { if n > 0 { p.append(n == 1 ? "1 \(one)" : "\(n) \(many)") } }
        add(year.workouts.count, "entreno", "entrenos"); add(year.wins.count, "logro", "logros"); add(tasks.count, "tarea", "tareas"); add(reminders.count, "recordatorio", "recordatorios"); add(docs.count, "nota", "notas")
        add(films.count, "película o serie", "películas y series"); add(pieces.count, "contenido de marca", "contenidos de marca")
        return p.isEmpty ? "una copia vacía" : p.joined(separator: ", ")
    }
}

/// apartado de Ajustes
struct BackupSettings: View {
    @Environment(Store.self) private var store
    @State private var busy = false
    var body: some View {
        Section("Copia de seguridad") {
            LabeledContent("Última copia") {
                if let l = store.lastBackup { Text(l, format: .relative(presentation: .named)) } else { Text("Ninguna") }
            }
            Button {
                busy = true
                Task { await store.backup(force: true); busy = false }
            } label: { HStack { Label("Hacer copia ahora", systemImage: "icloud.and.arrow.up"); if busy { Spacer(); ProgressView() } } }
            .disabled(busy)
            Button { Task { await store.fetchBackup() } } label: { Label("Recuperar la copia", systemImage: "icloud.and.arrow.down") }
        }
    }
}
