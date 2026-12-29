import UIKit

/// pregunta a la IA qué has comido: primero al servidor de casa; si no llega y hay clave de Claude, directamente
enum IACliente {
    struct Sin: LocalizedError { var errorDescription: String? { "La IA no responde ahora mismo." } }

    private static var ahora: String { let f = DateFormatter(); f.locale = Locale(identifier: "es_ES"); f.dateFormat = "EEEE d 'de' MMMM, HH:mm"; return f.string(from: Date()) }

    static func pedir(_ vueltas: [VueltaIA], dia: String, hora: String) async throws -> RespuestaIA {
        let ahora = ahora
        let body: [String: Any] = ["ahora": ahora, "dia": dia, "turnos": vueltas.map { v in ["rol": v.mia ? "tu" : "ia", "texto": v.text, "fotos": v.fotos.map { $0.base64EncodedString() }] as [String: Any] }]
        var parts: [Claude.Part] = [.text("Ahora: \(ahora). Apunta en el día \(dia).")]
        for v in vueltas { parts += v.fotos.map { .image($0, "image/jpeg") }; parts.append(.text("\(v.mia ? "La persona" : "Tú respondiste"): \(v.text.isEmpty ? "(solo la foto)" : v.text)")) }
        return try await preguntar("comida", body, parts)
    }
    /// un consejo con tus datos delante
    static func consejo(_ vueltas: [(mia: Bool, text: String)], datos: String) async throws -> ConsejoIA {
        let ahora = ahora
        let body: [String: Any] = ["tipo": "consejos", "ahora": ahora, "datos": datos, "turnos": vueltas.map { ["rol": $0.mia ? "tu" : "ia", "texto": $0.text] }]
        let t = ["Hoy: \(ahora).", "<datos>\n\(datos)\n</datos>"] + vueltas.map { "\($0.mia ? "La persona" : "Tú respondiste"): \($0.text)" }
        return try await preguntar("consejos", body, [.text(t.joined(separator: "\n\n"))])
    }

    private static func preguntar<T: Decodable>(_ que: String, _ body: [String: Any], _ parts: [Claude.Part]) async throws -> T {
        var r = URLRequest(url: URL(string: "http://100.99.241.98:8790/rumbo/ia")!)
        r.httpMethod = "POST"; r.timeoutInterval = 100
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        // sin Tailscale no se llega: que no te tenga esperando
        if await vivo(), let (d, resp) = try? await URLSession.shared.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200, let x = try? JSONDecoder().decode(T.self, from: d) { return x }
        try Task.checkCancellation()
        guard Claude.hasKey, let guia = texto(que, "txt"), let forma = texto(que, "json") else { throw Sin() }
        let o = try await Claude.askJSON(system: guia + "\n\nEl JSON sigue este esquema: " + forma, parts: parts, effort: "low")
        return try JSONDecoder().decode(T.self, from: JSONSerialization.data(withJSONObject: o))
    }
    private static func vivo() async -> Bool {
        var r = URLRequest(url: URL(string: "http://100.99.241.98:8790/rumbo/ia")!); r.timeoutInterval = 5; r.cachePolicy = .reloadIgnoringLocalCacheData
        return (try? await URLSession.shared.data(for: r)) != nil
    }
    private static func texto(_ n: String, _ e: String) -> String? { Bundle.main.url(forResource: n, withExtension: e).flatMap { try? String(contentsOf: $0, encoding: .utf8) } }

    /// foto más pequeña, sin datos de dónde se hizo
    static func foto(_ i: UIImage) -> Data? {
        let k = min(1, 1280 / max(i.size.width, i.size.height)), s = CGSize(width: i.size.width * k, height: i.size.height * k)
        let f = UIGraphicsImageRendererFormat(); f.scale = 1
        return UIGraphicsImageRenderer(size: s, format: f).image { _ in i.draw(in: CGRect(origin: .zero, size: s)) }.jpegData(compressionQuality: 0.75)
    }
}
