import SwiftUI
import Security

// MARK: - Datos del panel (mismos nombres que en el servidor)

struct Vivo: Decodable { var cpu: Int; var ram: Int; var cpu_c: Int?; var baja: Double; var sube: Double }
struct Sistema: Decodable { struct Siembra: Decodable { var estado: String; var detalle: String }; var dia: [Double]; var disco_c: Int?; var reiniciar: Bool; var siembra: Siembra }
struct Espacio: Decodable { var libre: Double; var total: Double; var aviso: Double }
struct Servicio: Decodable, Identifiable, Hashable { var id: String; var n: String; var bien: Bool }
struct Grupo: Decodable, Identifiable { var id: String; var n: String; var q: String; var si: Bool }
struct Servicios: Decodable { var lista: [Servicio]; var grupos: [Grupo]; var caidos: [String] }
struct Direccion: Decodable, Identifiable, Hashable { var n: String; var p: Int; var q: String; var id: Int { p } }
struct Direcciones: Decodable { var lan: String; var fuera: String; var lista: [Direccion] }
struct Descarga: Decodable, Identifiable { var k: String; var n: String; var cartel: String?; var sub: String; var p: Double; var gb: Double; var v: Double; var eta: Double; var e: String; var motivo: String?; var h: String?; var id: String { k } }
struct Descargas: Decodable { var lista: [Descarga]; var pausado: Bool }
struct Viendo: Decodable, Identifiable { var quien: String?; var que: String; var p: Double; var donde: String?; var pausa: Bool?; var convierte: Bool?; var id: String { (quien ?? "") + que } }
struct Peticion: Decodable, Identifiable { var id: Int; var tipo: String; var quien: String; var fecha: String; var temporadas: [Int]; var titulo: String?; var cartel: String? }
struct Titulo: Decodable, Identifiable, Hashable { var tipo: String; var id: Int; var titulo: String; var ano: String?; var cartel: String?; var sub: String?; var estado: Int?; var clave: String { tipo + String(id) } }
struct Ideas: Decodable { var moda: [Titulo]; var pelis: [Titulo]; var series: [Titulo] }
struct Opcion: Decodable, Identifiable { var ref: String; var nombre: String; var donde: String; var gb: Double; var semillas: Int; var castellano: String; var nota: String; var id: String { ref } }
struct Atascada: Decodable, Identifiable { var app: String; var id: Int; var titulo: String; var ano: Int; var falta: String; var mirado: String?; var opciones: [Opcion]; var bajando: Bool; var clave: String { app + String(id) } }
struct Pieza: Decodable, Identifiable {
    var n: String; var gb: Double; var id: String { n }
    init(from d: Decoder) throws { var c = try d.unkeyedContainer(); n = try c.decode(String.self); gb = try c.decode(Double.self) }
    init(_ n: String, _ gb: Double) { self.n = n; self.gb = gb }
}
struct Reparto: Decodable { var libre: Double; var partes: [Pieza] }
struct Conversacion: Decodable, Identifiable { var id: String; var n: String; var estado: String }
struct Claude: Decodable { var lista: [Conversacion]; var login: Double?; var viejo: Bool }
struct Avisos: Decodable { var activo: Bool; var canal: String? }
struct Tracker: Decodable, Identifiable { var n: String; var ratio: Double?; var hnr: Int?; var siembra: Int?; var error: String?; var id: String { n } }
struct Guardado: Decodable, Identifiable, Hashable {
    var app: String; var id: Int; var titulo: String; var ano: String; var gb: Double; var tmdb: Int?; var calidad: String; var vista: [String: String]; var alta: String; var limpiar: Bool
    var clave: String { app + String(id) + titulo }
    enum K: String, CodingKey { case app, id, titulo, ano, gb, tmdb, calidad, vista, alta, limpiar }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        app = try c.decode(String.self, forKey: .app); id = try c.decode(Int.self, forKey: .id); titulo = try c.decode(String.self, forKey: .titulo)
        ano = (try? c.decode(Int.self, forKey: .ano)).map(String.init) ?? ""   // las carpetas sueltas no tienen año
        gb = try c.decode(Double.self, forKey: .gb); tmdb = try? c.decode(Int.self, forKey: .tmdb); calidad = try c.decode(String.self, forKey: .calidad)
        vista = try c.decode([String: String].self, forKey: .vista); alta = try c.decode(String.self, forKey: .alta); limpiar = try c.decode(Bool.self, forKey: .limpiar)
    }
    var visto: String {
        if gb == 0 { return "" }
        guard !vista.isEmpty else { return "Sin ver" }
        let f = vista.values.filter { !$0.isEmpty }.max(); return "Visto" + (f.map { " " + Dia.hace($0) } ?? "")
    }
}
struct Ficha: Decodable { var titulo: String?; var ano: String?; var cartel: String?; var fondo: String?; var sinopsis: String?; var nota: Double?; var generos: [String]?; var min: Int?; var temporadas: Int?; var estado: Int? }
struct Temporada: Decodable, Identifiable { var n: Int; var caps: Int; var ano: String; var estado: Int; var id: Int { n } }
struct Previa: Decodable { var titulo: String; var gb: Double; var compartidos: Int; var bloqueado: Bool; var bajando: Bool; var faltan_dias: Double }
struct Subida: Decodable, Identifiable { var hash: String; var nombre: String; var gb: Double; var videos: Int; var donde: String; var tipo: String; var buscar: String; var ano: String; var ya: Bool; var cabe: Bool; var libre: Double; var id: String { hash } }
struct Prueba: Decodable, Identifiable { var ok: Bool; var t: String; var id: String { t } }

enum Dia {
    private static let f: DateFormatter = { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f }()
    static func hace(_ s: String) -> String {
        guard let d = f.date(from: s) else { return s }
        let n = Calendar.current.dateComponents([.day], from: d, to: Calendar.current.startOfDay(for: Date())).day ?? 0
        if n <= 0 { return "hoy" }; if n == 1 { return "ayer" }
        let es = Locale(identifier: "es_ES")
        return n < 7 ? "el " + d.formatted(.dateTime.weekday(.wide).locale(es)) : "el " + corto(s)
    }
    static func corto(_ s: String) -> String { f.date(from: s)?.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "es_ES"))) ?? s }
}

// MARK: - Sesion

enum Llavero {
    private static let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "querenserver", kSecAttrAccount as String: "sesion"]
    static func lee() -> String? {
        var q = base; q[kSecReturnData as String] = true; var r: AnyObject?
        if SecItemCopyMatching(q as CFDictionary, &r) == errSecSuccess, let d = r as? Data { return String(data: d, encoding: .utf8) }
        return nil
    }
    static func guarda(_ s: String?) {
        SecItemDelete(base as CFDictionary)
        guard let s else { return }
        var q = base; q[kSecValueData as String] = Data(s.utf8); q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(q as CFDictionary, nil)
    }
}

struct Fallo: LocalizedError { var texto: String; var errorDescription: String? { texto } }

enum Pestana: String, CaseIterable, Identifiable {
    case inicio, pedir, descargas, biblioteca, servidor
    var id: String { rawValue }
    var nombre: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
    var icono: String { ["inicio": "house", "pedir": "plus.circle", "descargas": "arrow.down.to.line", "biblioteca": "film.stack", "servidor": "server.rack"][rawValue]! }
}

@MainActor final class Casa: ObservableObject {
    static let demo = ProcessInfo.processInfo.arguments.contains("-demo")
    @Published var token: String? = Casa.demo ? "demo" : Llavero.lee()
    @Published var quien = UserDefaults.standard.string(forKey: "quien") ?? ""
    @Published var tab: Pestana = .inicio
    @Published var orden = "gb"
    @Published var aviso: String?
    var avisoMal = false
    @Published var sinRed: String?
    @Published var subida: Subida?

    @Published var vivo: Vivo?; @Published var sistema: Sistema?; @Published var espacio: Espacio?; @Published var servicios: Servicios?
    @Published var direcciones: Direcciones?; @Published var descargas: Descargas?; @Published var viendo: [Viendo] = []; @Published var peticiones: [Peticion] = []
    @Published var nuevo: [Titulo]?; @Published var ideas: Ideas?; @Published var atascadas: [Atascada]?; @Published var reparto: Reparto?
    @Published var guardados: [Guardado]?; @Published var claude: Claude?; @Published var avisos: Avisos?; @Published var trackers: [Tracker]?

    private var host = Servidor.fuera
    private var ultimo: [String: Date] = [:]
    private static let cada: [String: Double] = ["vivo": 3, "espacio": 30, "servicios": 30, "sistema": 60, "descargas": 5, "viendo": 15, "peticiones": 60, "nuevo": 600, "pesados": 900, "ideas": 7200,
                                                 "atascadas": 120, "reparto": 300, "direcciones": 3600, "claude": 15, "avisos": 300, "trackers": 1800]
    private static let bloques: [Pestana: [String]] = [.inicio: ["vivo", "espacio", "servicios", "sistema", "descargas", "viendo", "peticiones", "nuevo", "pesados"], .pedir: ["ideas"], .descargas: ["descargas", "atascadas"],
                                                       .biblioteca: ["reparto", "pesados"], .servidor: ["servicios", "direcciones", "claude", "avisos", "trackers"]]

    var problemas: [(String, Pestana)] {
        var l: [(String, Pestana)] = []
        for c in servicios?.caidos ?? [] { l.append(("\(c) está parado", .servidor)) }
        if let e = espacio, e.libre < e.aviso { l.append(("Quedan \(Txt.gb(e.libre)) libres", .biblioteca)) }
        if let s = sistema { if s.siembra.estado != "OK" { l.append((s.siembra.detalle, .descargas)) }; if let d = s.disco_c, d >= 54 { l.append(("El disco está a \(d) °C", .servidor)) } }
        if let c = vivo?.cpu_c, c > 88 { l.append(("El procesador está a \(c) °C", .servidor)) }
        return l
    }

    // MARK: red
    private func manda(_ ruta: String, _ cuerpo: Data?, tipo: String = "application/json", espera: Double) async throws -> (Data, HTTPURLResponse) {
        var ultimoError: Error = Fallo(texto: "")
        for h in [host, host == Servidor.fuera ? Servidor.casa : Servidor.fuera] {
            var r = URLRequest(url: Servidor.url(h, ruta)); r.timeoutInterval = espera
            if let token { r.setValue("panel=" + token, forHTTPHeaderField: "Cookie") }
            if let cuerpo { r.httpMethod = "POST"; r.httpBody = cuerpo; r.setValue(tipo, forHTTPHeaderField: "Content-Type"); r.setValue("1", forHTTPHeaderField: "X-Panel") }
            do { let (d, x) = try await Servidor.sesion.data(for: r); host = h; return (d, x as! HTTPURLResponse) }
            catch is CancellationError { throw CancellationError() }
            catch let e as URLError {
                if e.code == .cancelled { throw CancellationError() }
                // una orden que ha podido llegar no se repite por el otro camino
                if cuerpo != nil && ![.cannotConnectToHost, .cannotFindHost, .notConnectedToInternet].contains(e.code) { throw Fallo(texto: "El servidor tarda en contestar. Mira si se ha hecho antes de repetirlo.") }
                ultimoError = e
            }
        }
        _ = ultimoError
        throw Fallo(texto: "No llego al servidor. ¿Tienes Tailscale o el wifi de casa?")
    }
    func pide<T: Decodable>(_ ruta: String, _ cuerpo: Data? = nil, tipo: String = "application/json", espera: Double = 40, como: T.Type = T.self) async throws -> T {
        let (d, r) = try await manda(ruta, cuerpo, tipo: tipo, espera: espera)
        if r.statusCode == 401 { sal(); throw Fallo(texto: "Entra otra vez.") }
        if r.statusCode != 200 { throw Fallo(texto: ((try? JSONDecoder().decode([String: String].self, from: d))?["error"]) ?? "El servidor ha contestado algo raro.") }
        do { return try JSONDecoder().decode(T.self, from: d) } catch { throw Fallo(texto: "No entiendo la respuesta del servidor.") }
    }
    func imagen(_ ruta: String) async -> Data? {
        if ruta.hasPrefix("https") { return try? await URLSession.shared.data(from: URL(string: ruta)!).0 }
        guard !Casa.demo, let (d, r) = try? await manda(ruta, nil, espera: 20), r.statusCode == 200 else { return nil }
        return d
    }

    private struct Caja<T: Decodable>: Decodable { var datos: T? }
    private func bloque<T: Decodable>(_ n: String, _ p: ReferenceWritableKeyPath<Casa, T?>) async {
        do { if let d = try await pide("/api/bloques?b=" + n, como: [String: Caja<T>].self)[n]?.datos { self[keyPath: p] = d }; sinRed = nil }
        catch is CancellationError {} catch { if token != nil { sinRed = error.localizedDescription } }
    }
    private func lista<T: Decodable>(_ n: String, _ p: ReferenceWritableKeyPath<Casa, [T]>) async {
        do { if let d = try await pide("/api/bloques?b=" + n, como: [String: Caja<[T]>].self)[n]?.datos { self[keyPath: p] = d }; sinRed = nil }
        catch is CancellationError {} catch { if token != nil { sinRed = error.localizedDescription } }
    }
    private func trae(_ n: String) async {
        ultimo[n] = Date()
        switch n {
        case "vivo": await bloque(n, \.vivo)
        case "sistema": await bloque(n, \.sistema)
        case "espacio": await bloque(n, \.espacio)
        case "servicios": await bloque(n, \.servicios)
        case "direcciones": await bloque(n, \.direcciones)
        case "descargas": await bloque(n, \.descargas)
        case "viendo": await lista(n, \.viendo)
        case "peticiones": await lista(n, \.peticiones)
        case "nuevo": await bloque(n, \.nuevo)
        case "ideas": await bloque(n, \.ideas)
        case "atascadas": await bloque(n, \.atascadas)
        case "reparto": await bloque(n, \.reparto)
        case "pesados": await bloque(n, \.guardados)
        case "claude": await bloque(n, \.claude)
        case "avisos": await bloque(n, \.avisos)
        case "trackers": await bloque(n, \.trackers)
        default: break
        }
    }
    /// pide lo que toque de la pestaña abierta; con `todo`, aunque sea reciente
    func refresca(todo: Bool = false) async {
        guard token != nil, !Casa.demo else { return }
        let ns = (Casa.bloques[tab] ?? []).filter { n in todo || Date().timeIntervalSince(ultimo[n] ?? .distantPast) > (Casa.cada[n] ?? 60) }
        await withTaskGroup(of: Void.self) { g in for n in ns { g.addTask { await self.trae(n) } } }
    }

    // MARK: ordenes
    @discardableResult func orden(_ accion: String, _ mas: [String: Any] = [:]) async -> Bool {
        if Casa.demo { return true }
        var d = mas; d["accion"] = accion
        do {
            let r: [String: String] = try await pide("/api/accion", try JSONSerialization.data(withJSONObject: d), espera: 200)
            avisoMal = false; aviso = r["ok"]; UINotificationFeedbackGenerator().notificationOccurred(.success)
            for n in ["pesados", "reparto", "atascadas", "peticiones"] { ultimo[n] = nil }
            await refresca(todo: true); return true
        } catch is CancellationError { return false }
        catch { avisoMal = true; aviso = error.localizedDescription; UINotificationFeedbackGenerator().notificationOccurred(.warning); return false }
    }
    func entra(_ usuario: String, _ clave: String) async -> String? {
        do {
            let (d, r) = try await manda("/api/entrar", try JSONSerialization.data(withJSONObject: ["usuario": usuario, "clave": clave]), espera: 20)
            if r.statusCode != 200 { return (try? JSONDecoder().decode([String: String].self, from: d))?["error"] ?? "No he podido entrar." }
            guard let c = r.value(forHTTPHeaderField: "Set-Cookie"), let i = c.range(of: "panel=") else { return "El servidor no me ha dado sesión." }
            let t = String(c[i.upperBound...].prefix { $0 != ";" }); Llavero.guarda(t); token = t
            if let y: [String: String] = try? await pide("/api/yo") { quien = y["quien"] ?? ""; UserDefaults.standard.set(quien, forKey: "quien") }
            await refresca(todo: true); return nil
        } catch { return error.localizedDescription }
    }
    func sal() { Llavero.guarda(nil); token = nil; ultimo = [:]; subida = nil }
    func cierra() async { _ = try? await pide("/api/salir", Data("{}".utf8), como: [String: String].self); sal() }

    /// un .torrent elegido o compartido desde Safari
    func recibe(_ url: URL) async {
        let abierto = url.startAccessingSecurityScopedResource(); defer { if abierto { url.stopAccessingSecurityScopedResource() } }
        guard let d = try? Data(contentsOf: url) else { avisoMal = true; aviso = "No puedo abrir ese archivo."; return }
        if d.count > 10_485_760 { avisoMal = true; aviso = "Eso no es un .torrent: es demasiado grande."; return }
        do { subida = try await pide("/api/torrent", d, tipo: "application/octet-stream", como: Subida.self) } catch { avisoMal = true; aviso = error.localizedDescription }
    }
    func abre(_ url: URL) {
        if url.isFileURL { Task { await recibe(url) }; return }
        guard url.scheme == "querenserver" else { return }
        if url.host == "limpiar" { orden = "limpiar"; tab = .biblioteca } else if let t = Pestana(rawValue: url.host ?? "") { tab = t }
    }
}
