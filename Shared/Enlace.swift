import Foundation
import CryptoKit

/// Conversacion de los widgets con el servidor de casa: HTTPS a la direccion de Tailscale, con el certificado fijado.
/// No hay contraseña guardada: el servidor reconoce el aparato por su direccion de Tailscale y solo admite una lista corta de ordenes.
enum Enlace {
    private static let base = URL(string: "https://100.99.241.98:7578")!
    private static let huella = "dc77087ad5a62edc84e3b0dbb66eb664c095f79408b44e2dcbbfbbdd2cfe1141"

    private final class Vigia: NSObject, URLSessionDelegate {
        func urlSession(_ s: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler f: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
            guard c.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let t = c.protectionSpace.serverTrust,
                  let k = (SecTrustCopyCertificateChain(t) as? [SecCertificate])?.first,
                  SHA256.hash(data: SecCertificateCopyData(k) as Data).map({ String(format: "%02x", $0) }).joined() == huella else { return f(.cancelAuthenticationChallenge, nil) }
            f(.useCredential, URLCredential(trust: t))
        }
    }
    private static let sesion: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 9; c.timeoutIntervalForResource = 12; c.waitsForConnectivity = false; c.urlCache = nil
        return URLSession(configuration: c, delegate: Vigia(), delegateQueue: nil)
    }()

    /// lee el estado y, si es mas nuevo, lo guarda en la propia extension
    @discardableResult static func lee() async -> Bool {
        guard let (d, r) = try? await sesion.data(from: base.appendingPathComponent("estado")), (r as? HTTPURLResponse)?.statusCode == 200, let e = Estado(d) else { return false }
        if e.t >= (Estado.guardado()?.t ?? 0) { try? d.write(to: fichero("estado"), options: .atomic) }
        return true
    }
    /// true si el servidor la ha recibido; que haya hecho efecto lo dice el estado siguiente
    static func manda(_ n: String, _ a: String, id: Int? = nil) async -> Bool {
        var o: [String: Any] = ["n": n, "a": a]; if let id { o["id"] = id }
        var r = URLRequest(url: base.appendingPathComponent("orden")); r.httpMethod = "POST"; r.httpBody = try? JSONSerialization.data(withJSONObject: o)
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        guard let (_, h) = try? await sesion.data(for: r) else { return false }
        return (h as? HTTPURLResponse)?.statusCode == 200
    }
    static func fichero(_ n: String) -> URL {
        let d = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d.appendingPathComponent("w-\(n).json")
    }
}

/// El JSON de agente-widget, leido con manga ancha: lo que falte se queda vacio y lo demas se enseña
struct Estado {
    struct Bajada: Identifiable { var id: Int; var nombre: String; var pct: Int; var st: String; var min: Double; var mas: String }
    var t: Double; var dl: [Bajada]?; var dln: Int?; var baja: String?; var pausa: Bool; var libre: Double?; var limpiar: Double?
    init?(_ d: Data) {
        guard let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], let t = (o["t"] as? NSNumber)?.doubleValue else { return nil }
        self.t = t; dln = (o["dln"] as? NSNumber)?.intValue; baja = o["baja"] as? String; pausa = ((o["pausa"] as? NSNumber)?.intValue ?? 0) != 0
        libre = (o["libre"] as? NSNumber)?.doubleValue; limpiar = (o["limpiar"] as? NSNumber)?.doubleValue
        dl = (o["dl"] as? [Any])?.compactMap { $0 as? [Any] }.prefix(8).enumerated().map { i, x in
            func n(_ k: Int) -> Double? { x.indices.contains(k) ? (x[k] as? NSNumber)?.doubleValue : nil }
            func s(_ k: Int) -> String? { x.indices.contains(k) ? x[k] as? String : nil }
            return Bajada(id: i, nombre: s(0) ?? "Sin título", pct: min(100, max(0, Int((n(1) ?? 0).rounded()))), st: s(2) ?? "", min: n(3) ?? -1, mas: s(4) ?? "")
        }
    }
    static func guardado() -> Estado? { (try? Data(contentsOf: Enlace.fichero("estado"))).flatMap(Estado.init) }
}
/// orden mandada que aun no se ha comprobado, y pagina de la lista
struct Memoria: Codable {
    var a: String?; var at: Double = 0; var pag = 0; var pagT: Double = 0
    static func lee(_ n: String) -> Memoria { (try? Data(contentsOf: Enlace.fichero(n))).flatMap { try? JSONDecoder().decode(Memoria.self, from: $0) } ?? Memoria() }
    func guarda(_ n: String) { try? JSONEncoder().encode(self).write(to: Enlace.fichero(n), options: .atomic) }
}
