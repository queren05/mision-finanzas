import SwiftUI

/// Caudal en tiempo real: los datos están en el servidor de casa y aquí se manda cada cambio al momento.
/// El servidor junta lo de aquí con lo de la web (por id) y avisa a todos cuando hay una versión nueva.
@MainActor
final class Sync {
    static let shared = Sync()
    private let base = "http://100.99.241.98:8790/caudal/"

    /// versión del servidor de la que parten los datos de aquí
    private(set) var rev: Int {
        get { UserDefaults.standard.integer(forKey: "sync-rev") }
        set { UserDefaults.standard.set(newValue, forKey: "sync-rev") }
    }
    /// activo en cuanto se sabe que no hay que recuperar ninguna copia
    var on: Bool { ServerCopy.ready }

    private weak var store: Store?
    /// cambios hechos aquí (cuenta para saber si ha habido alguno mientras se mandaba)
    private var edits = 0
    private var sentEdits = 0
    private var pushTask: Task<Void, Never>? = nil
    private var pushing = false
    private var listenTask: Task<Void, Never>? = nil
    private(set) var applying = false
    private(set) var last: Date? = nil
    private(set) var failed = false

    private func session(_ timeout: TimeInterval) -> URLSession {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = timeout
        c.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: c)
    }

    func attach(_ s: Store) { store = s }

    /// algo ha cambiado aquí: se manda enseguida (juntando los cambios seguidos)
    func localChange() {
        guard on, !applying else { return }
        edits += 1
        pushTask?.cancel()
        pushTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            await self?.push()
        }
    }

    /// manda los datos de aquí; el servidor devuelve lo que queda tras juntarlos con lo de los demás
    func push() async {
        guard on, let store, !pushing else { return }
        pushing = true
        defer { pushing = false }
        let startEdits = edits
        let enc = JSONEncoder(); enc.outputFormatting = [.sortedKeys]
        guard let mine = try? enc.encode(store.state),
              let obj = try? JSONSerialization.jsonObject(with: mine),
              // la primera vez parte de la última copia que subió esta app (el servidor la tiene guardada)
              let body = try? JSONSerialization.data(withJSONObject: ["base": rev == 0 ? "copia" as Any : rev as Any, "state": obj]),
              let url = URL(string: base + "estado") else { return }
        var r = URLRequest(url: url)
        r.httpMethod = "PUT"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let bg = UIApplication.shared.beginBackgroundTask(withName: "sync")
        defer { UIApplication.shared.endBackgroundTask(bg) }
        do {
            let (d, resp) = try await session(30).upload(for: r, from: body)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw ServerCopyError("") }
            failed = false
            last = Date()
            ServerCopy.last = last
            store.lastBackup = last
            if edits != startEdits {
                // ha habido cambios mientras tanto: se vuelve a mandar desde la versión de antes, que el servidor ya junta bien
                localChangeAgain()
                return
            }
            apply(d, sent: mine)
            sentEdits = startEdits
        } catch {
            failed = true
        }
    }

    private func localChangeAgain() {
        pushTask?.cancel()
        pushTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            await self?.push()
        }
    }

    /// pone la versión que ha mandado el servidor (si es distinta de lo que hay)
    private func apply(_ data: Data, sent: Data?) {
        guard let store,
              let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let newRev = root["rev"] as? Int, let st = root["state"],
              let sd = try? JSONSerialization.data(withJSONObject: st),
              let nuevo = try? JSONDecoder().decode(AppState.self, from: sd) else { return }
        rev = newRev
        let enc = JSONEncoder(); enc.outputFormatting = [.sortedKeys]
        let now = sent ?? (try? enc.encode(store.state))
        if let a = try? enc.encode(nuevo), a == now { return }
        applying = true
        withAnimation(Motion.layout) { store.state = nuevo }
        applying = false
        store.saveNow()
    }

    /// trae la versión del servidor si hay una nueva
    func pull() async {
        guard on, store != nil else { return }
        if edits != sentEdits { await push(); return }
        guard let url = URL(string: base + "estado?desde=\(rev)") else { return }
        do {
            let (d, resp) = try await session(20).data(from: url)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            failed = !(code == 200 || code == 204)
            guard code == 200 else { return }
            if edits != sentEdits { await push(); return }
            apply(d, sent: nil)
        } catch {
            failed = true
        }
    }

    /// escucha los avisos del servidor mientras la app está abierta
    func listen() {
        guard on, listenTask == nil else { return }
        listenTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let url = URL(string: self.base + "eventos") else { return }
                do {
                    let (bytes, _) = try await self.session(60).bytes(from: url)
                    for try await line in bytes.lines {
                        if Task.isCancelled { return }
                        if line.hasPrefix("data:"), let n = Int(line.dropFirst(5).trimmingCharacters(in: .whitespaces)), n != self.rev {
                            await self.pull()
                        }
                    }
                } catch {}
                if Task.isCancelled { return }
                try? await Task.sleep(nanoseconds: 3_000_000_000)
            }
        }
    }

    func stopListening() {
        listenTask?.cancel()
        listenTask = nil
    }

    /// al ir a segundo plano: lo pendiente sale ya
    func flush() async {
        pushTask?.cancel()
        if edits != sentEdits { await push() }
    }
}
