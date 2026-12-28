import SwiftUI
import CryptoKit

/// Rumbo en tiempo real, como Caudal: los datos están en el servidor de casa y aquí se manda cada cambio al momento.
/// El servidor junta lo de aquí con lo de la web (por id) y avisa cuando hay una versión nueva.
@MainActor
final class Sync {
    static let shared = Sync()
    /// mientras se pone lo que manda el servidor, para no volver a mandarlo
    nonisolated(unsafe) static var applying = false
    private let base = "http://100.99.241.98:8790/rumbo/"

    /// versión del servidor de la que parten los datos de aquí
    var rev: Int {
        get { UserDefaults.standard.integer(forKey: "sync-rev") }
        set { UserDefaults.standard.set(newValue, forKey: "sync-rev") }
    }
    /// activo en cuanto se sabe que no hay que recuperar ninguna copia
    var on: Bool { ServerCopy.ready && !ProcessInfo.processInfo.arguments.contains("-demo") }

    private var store: Store { Store.shared }
    private var edits = 0
    /// queda algo por mandar (se guarda: si la app se cierra sin conexión, al volver se manda antes de traer nada)
    private var dirty: Bool {
        get { UserDefaults.standard.bool(forKey: "sync-pendiente") }
        set { UserDefaults.standard.set(newValue, forKey: "sync-pendiente") }
    }
    private var pushTask: Task<Void, Never>? = nil
    private var pushing = false
    private var listenTask: Task<Void, Never>? = nil

    private func session(_ timeout: TimeInterval) -> URLSession {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = timeout
        c.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: c)
    }
    private func encode(_ s: RState) -> Data? { let e = JSONEncoder(); e.outputFormatting = [.sortedKeys]; return try? e.encode(s) }

    // MARK: las fotos de los deseos no viajan en cada cambio: en su sitio va su huella

    private func mark(_ b64: String) -> String { "@" + SHA256.hash(data: Data(b64.utf8)).map { String(format: "%02x", $0) }.joined() }
    private func light(_ st: [String: Any], _ photos: inout [String: String]) -> [String: Any] {
        guard var l = st["wishes"] as? [[String: Any]] else { return st }
        for i in l.indices { if let p = l[i]["photo"] as? String { let m = mark(p); photos[m] = p; l[i]["photo"] = m } }
        var out = st; out["wishes"] = l
        return out
    }
    /// nil si falta alguna foto
    private func full(_ st: [String: Any], _ photos: [String: String]) -> [String: Any]? {
        guard var l = st["wishes"] as? [[String: Any]] else { return st }
        for i in l.indices { if let p = l[i]["photo"] as? String, p.hasPrefix("@") { guard let f = photos[p] else { return nil }; l[i]["photo"] = f } }
        var out = st; out["wishes"] = l
        return out
    }

    // MARK: mandar

    /// algo ha cambiado aquí: se manda enseguida (juntando los cambios seguidos)
    func localChange() {
        guard on else { return }
        edits += 1; dirty = true
        again(700)
    }
    private func again(_ ms: UInt64) {
        pushTask?.cancel()
        pushTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: ms * 1_000_000)
            guard !Task.isCancelled else { return }
            await self?.push()
        }
    }

    func push() async {
        guard on, store.pendingRestore == nil else { return }
        guard !pushing else { again(500); return }
        pushing = true
        defer { pushing = false }
        let start = edits
        guard let mine = encode(store.s), let obj = (try? JSONSerialization.jsonObject(with: mine)) as? [String: Any] else { return }
        var photos: [String: String] = [:]
        let small = light(obj, &photos)
        let from: Any = rev == 0 ? "copia" : rev   // la primera vez parte de la última copia que subió esta app
        let bg = UIApplication.shared.beginBackgroundTask(withName: "sync")
        defer { UIApplication.shared.endBackgroundTask(bg) }
        do {
            var (d, code) = try await put(["base": from, "state": small])
            if code == 409 { (d, code) = try await put(["base": from, "state": obj]) }   // el servidor no tenía alguna foto
            guard code == 200 else { return }
            ServerCopy.last = Date(); store.lastBackup = ServerCopy.last
            // ha habido cambios mientras tanto: se vuelve a mandar desde la versión de antes, que el servidor ya junta bien
            if edits != start { again(300); return }
            dirty = false
            await apply(d, photos)
        } catch {}
    }
    private func put(_ body: [String: Any]) async throws -> (Data, Int) {
        var r = URLRequest(url: URL(string: base + "estado?ligero=1")!)
        r.httpMethod = "PUT"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let (d, resp) = try await session(60).upload(for: r, from: JSONSerialization.data(withJSONObject: body))
        return (d, (resp as? HTTPURLResponse)?.statusCode ?? 0)
    }

    // MARK: recibir

    private func apply(_ data: Data, _ photos: [String: String]) async {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], let r = root["rev"] as? Int, var st = root["state"] as? [String: Any] else { return }
        let start = edits
        if let f = full(st, photos) { st = f }
        else {
            // hay una foto que aquí no está: se trae todo
            guard let (d, _) = try? await session(60).data(from: URL(string: base + "estado")!), edits == start,
                  let x = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], let s = x["state"] as? [String: Any], x["rev"] as? Int == r else { return }
            st = s
        }
        guard let sd = try? JSONSerialization.data(withJSONObject: st), let nuevo = try? JSONDecoder().decode(RState.self, from: sd) else { return }
        rev = r
        if encode(nuevo) == encode(store.s) { return }
        Sync.applying = true
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { store.s = nuevo }
        Sync.applying = false
        store.saveNow()
        store.syncReminders(); store.scheduleSmoke(); store.scheduleYear()
        // fotos puestas desde la web
        let need = nuevo.year.wins.compactMap(\.photo) + nuevo.films.compactMap(\.poster)
        if need.contains(where: { !FileManager.default.fileExists(atPath: Extract.url($0).path) }) {
            Task { if (try? await Backup.server.downloadFiles(to: Backup.files)) ?? 0 > 0 { Sync.applying = true; store.s = store.s; Sync.applying = false } }
        }
    }

    /// trae la versión del servidor si hay una nueva
    func pull() async {
        guard on, store.pendingRestore == nil else { return }
        if dirty || rev == 0 { await push(); return }
        guard let (d, resp) = try? await session(30).data(from: URL(string: base + "estado?ligero=1&desde=\(rev)")!), (resp as? HTTPURLResponse)?.statusCode == 200 else { return }
        if dirty || pushing { await push(); return }
        var photos: [String: String] = [:]
        if let mine = encode(store.s), let obj = (try? JSONSerialization.jsonObject(with: mine)) as? [String: Any] { _ = light(obj, &photos) }
        await apply(d, photos)
    }

    /// escucha los avisos del servidor mientras la app está abierta
    func listen() {
        guard on, listenTask == nil else { return }
        listenTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if let (bytes, _) = try? await self.session(60).bytes(from: URL(string: self.base + "eventos")!) {
                    do {
                        for try await line in bytes.lines {
                            if Task.isCancelled { return }
                            if line.hasPrefix("data:"), let n = Int(line.dropFirst(5).trimmingCharacters(in: .whitespaces)), n != self.rev { await self.pull() }
                        }
                    } catch {}
                }
                if Task.isCancelled { return }
                try? await Task.sleep(nanoseconds: 3_000_000_000)
            }
        }
    }
    func stopListening() { listenTask?.cancel(); listenTask = nil }

    /// al ir a segundo plano: lo pendiente sale ya
    func flush() async {
        pushTask?.cancel()
        if dirty { await push() }
    }
}
