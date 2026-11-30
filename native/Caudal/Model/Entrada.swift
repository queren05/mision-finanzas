import SwiftUI

/// gastos que deja Claude en el servidor de casa (`/caudal/entrada`): al abrir la app se apuntan solos
struct EntradaTx: Codable {
    var id: String
    var type: TxType?
    var amount: Double
    var accountId: String?
    var toAccountId: String?
    var categoryId: String?
    var date: String
    var time: String?
    var title: String?
    var note: String?
    /// p. ej. la nómina del contrato (r_nomina)
    var recurringId: String?
}

extension Store {
    private static let hechas = "entrada-hechas"

    /// trae la entrada del servidor y apunta lo que no esté ya (cada id solo una vez, aunque luego lo borres)
    @MainActor
    func mergeServerInbox() async {
        guard let d = try? await Store.server.entrada(), let lista = try? JSONDecoder().decode([EntradaTx].self, from: d), !lista.isEmpty else { return }
        var hechas = Set(UserDefaults.standard.stringArray(forKey: Store.hechas) ?? [])
        var n = 0
        for e in lista where !hechas.contains(e.id) {
            hechas.insert(e.id)
            let tipo = e.type ?? .expense
            let cuenta = e.accountId.flatMap { id in state.accounts.first { $0.id == id }?.id } ?? accounts.first { $0.type == .corriente }?.id ?? accounts.first?.id
            guard let cuenta else { continue }
            let ya = state.txs.contains { $0.id == e.id || ($0.date == e.date && $0.accountId == cuenta && $0.type == tipo && abs($0.amount - e.amount) < 0.005) }
            if ya { continue }
            let titulo = e.title ?? ""
            let cat = e.categoryId.flatMap { id in state.categories.first { $0.id == id }?.id }
                ?? (tipo == .transfer ? nil : guessCategory(titulo, kind: tipo == .income ? .income : .expense)?.id)
            var tx = Tx(id: e.id, type: tipo, amount: (e.amount * 100).rounded() / 100, accountId: cuenta, toAccountId: e.toAccountId, categoryId: cat,
                        date: e.date, time: e.time ?? "12:00", title: titulo, note: e.note ?? "")
            tx.recurringId = e.recurringId
            save(tx)
            n += 1
        }
        UserDefaults.standard.set(Array(hechas), forKey: Store.hechas)
        if n > 0 {
            saveNow()
            Haptic.success()
            _ = await backup(force: true)
        }
    }
}

extension ServerCopy {
    func entrada() async throws -> Data? {
        guard let u = URL(string: "http://100.99.241.98:8790/\(app)/entrada") else { return nil }
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 15
        let (d, r) = try await URLSession(configuration: c).data(from: u)
        return (r as? HTTPURLResponse)?.statusCode == 200 ? d : nil
    }
}

/// cambios que deja Claude en el servidor (`/caudal/cambios`) para cualquier parte de los datos, no solo movimientos.
/// Cada uno: {"id", "op": "set" | "add" | "update" | "remove", "path": "job" | "people" | "debts" | "txs" | …, "match": id, "value": {…}}
///  · set: mezcla `value` en ese apartado (o lo sustituye si no es un objeto)
///  · add: añade `value` a la lista (si no hay ya uno con ese id)
///  · update: mezcla `value` en el elemento de la lista con id `match`
///  · remove: quita de la lista el elemento con id `match`
extension Store {
    private static let cambiosHechos = "cambios-hechos"

    @MainActor
    func mergeServerChanges() async {
        guard let d = try? await Store.server.cambios(),
              let lista = (try? JSONSerialization.jsonObject(with: d)) as? [[String: Any]], !lista.isEmpty else { return }
        var hechos = Set(UserDefaults.standard.stringArray(forKey: Store.cambiosHechos) ?? [])
        guard let base = try? JSONEncoder().encode(state),
              var raiz = (try? JSONSerialization.jsonObject(with: base)) as? [String: Any] else { return }
        var n = 0
        for c in lista {
            guard let id = c["id"] as? String, !hechos.contains(id), let op = c["op"] as? String, let path = c["path"] as? String else { continue }
            hechos.insert(id)
            var prueba = raiz
            let valor = c["value"]
            let match = c["match"] as? String
            switch op {
            case "set":
                if let v = valor as? [String: Any], let viejo = prueba[path] as? [String: Any] {
                    prueba[path] = viejo.merging(v) { _, nuevo in nuevo }
                } else if let v = valor { prueba[path] = v }
            case "add":
                guard let v = valor as? [String: Any] else { continue }
                var arr = prueba[path] as? [[String: Any]] ?? []
                if let vid = v["id"] as? String, arr.contains(where: { $0["id"] as? String == vid }) { continue }
                arr.append(v); prueba[path] = arr
            case "update":
                guard let v = valor as? [String: Any], var arr = prueba[path] as? [[String: Any]],
                      let i = arr.firstIndex(where: { $0["id"] as? String == match }) else { continue }
                arr[i] = arr[i].merging(v) { _, nuevo in nuevo }; prueba[path] = arr
            case "remove":
                guard var arr = prueba[path] as? [[String: Any]] else { continue }
                arr.removeAll { $0["id"] as? String == match }; prueba[path] = arr
            default: continue
            }
            // solo se aplica si el resultado sigue siendo un estado válido
            if let dd = try? JSONSerialization.data(withJSONObject: prueba), (try? JSONDecoder().decode(AppState.self, from: dd)) != nil {
                raiz = prueba; n += 1
            }
        }
        UserDefaults.standard.set(Array(hechos), forKey: Store.cambiosHechos)
        guard n > 0, let dd = try? JSONSerialization.data(withJSONObject: raiz), let nuevo = try? JSONDecoder().decode(AppState.self, from: dd) else { return }
        withAnimation(Motion.layout) { state = nuevo }
        saveNow()
        Haptic.success()
        _ = await backup(force: true)
    }
}

extension ServerCopy {
    func cambios() async throws -> Data? {
        guard let u = URL(string: "http://100.99.241.98:8790/\(app)/cambios") else { return nil }
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 15
        let (d, r) = try await URLSession(configuration: c).data(from: u)
        return (r as? HTTPURLResponse)?.statusCode == 200 ? d : nil
    }
}
