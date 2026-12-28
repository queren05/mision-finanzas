import SwiftUI
import Security
import ImageIO
import WidgetKit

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
struct Tracker: Decodable, Identifiable { var n: String; var ratio: Double?; var hnr: Int?; var siembra: Int?; var error: String?; var hasta_uno: Double?; var hasta_min: Double?; var minimo: Double?; var id: String { n } }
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
struct Ficha: Decodable { var titulo: String?; var ano: String?; var cartel: String?; var fondo: String?; var sinopsis: String?; var nota: Double?; var generos: [String]?; var min: Int?; var temporadas: Int?; var estado: Int?; var perfil: Int? }
struct Perfil: Codable, Identifiable { var id: Int; var n: String; var q: String; var tipos: [String] }
struct Temporada: Decodable, Identifiable { var n: Int; var caps: Int; var ano: String; var estado: Int; var id: Int { n } }
struct Previa: Decodable { var titulo: String; var gb: Double; var compartidos: Int; var bloqueado: Bool; var bajando: Bool; var faltan_dias: Double; var a_medias: [String: Int]? }
struct Guardada: Decodable, Identifiable { var n: Int; var gb: Double; var caps: Int; var id: Int { n } }
struct Subida: Decodable, Identifiable { var hash: String; var nombre: String; var gb: Double; var videos: Int; var donde: String; var tipo: String; var buscar: String; var ano: String; var ya: Bool; var cabe: Bool; var libre: Double; var id: String { hash } }
/// Jellyseerr o Jellyfin, sin salir de la app
struct Web: Identifiable { var puerto: Int; var id: Int { puerto }; var url: URL { URL(string: "http://\(Servidor.fuera):\(puerto)")! } }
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

/// @Observable: cada pantalla se repinta solo si cambia lo suyo
@MainActor @Observable final class Casa {
    static let demo = ProcessInfo.processInfo.arguments.contains("-demo")
    var token: String? = Casa.demo ? "demo" : Llavero.lee()
    var quien = UserDefaults.standard.string(forKey: "quien") ?? ""
    var tab: Pestana = .inicio
    var orden = "gb"
    var aviso: String?
    @ObservationIgnored var avisoMal = false
    var sinRed: String?
    var subida: Subida?
    var web: Web?

    var vivo: Vivo?; var sistema: Sistema?; var espacio: Espacio?; var servicios: Servicios?
    var direcciones: Direcciones?; var descargas: Descargas?; var viendo: [Viendo] = []; var peticiones: [Peticion] = []
    var nuevo: [Titulo]?; var ideas: Ideas?; var atascadas: [Atascada]?; var reparto: Reparto?
    var guardados: [Guardado]?; var claude: Claude?; var avisos: Avisos?; var trackers: [Tracker]?

    var perfiles: [Perfil] = []
    @ObservationIgnored private var host = Servidor.fuera
    @ObservationIgnored private var ultimo: [String: Date] = [:]
    @ObservationIgnored private var avisados = Date.distantPast
    @ObservationIgnored private var huellas: [String: Int] = [:]
    private static let cada: [String: Double] = ["vivo": 4, "espacio": 5, "servicios": 5, "sistema": 30, "descargas": 4, "viendo": 5, "peticiones": 5, "nuevo": 600, "pesados": 900, "ideas": 7200,
                                                 "atascadas": 30, "reparto": 60, "direcciones": 3600, "claude": 5, "avisos": 300, "trackers": 1800]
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
    /// la cookie para que el almacen de carteles pueda pedir los suyos
    var pase: (host: String, cookie: String)? { token.map { (host, "panel=" + $0) } }

    private func pon<T: Decodable>(_ p: ReferenceWritableKeyPath<Casa, T>, _ d: Data) { if let x = try? JSONDecoder().decode(T.self, from: d) { self[keyPath: p] = x } }
    private func pon<T: Decodable>(_ p: ReferenceWritableKeyPath<Casa, T?>, _ d: Data) { if let x = try? JSONDecoder().decode(T.self, from: d) { self[keyPath: p] = x } }
    private func aplica(_ n: String, _ d: Data) {
        switch n {
        case "vivo": pon(\.vivo, d)
        case "sistema": pon(\.sistema, d)
        case "espacio": pon(\.espacio, d)
        case "servicios": pon(\.servicios, d)
        case "direcciones": pon(\.direcciones, d)
        case "descargas":
            let antes = descargas.map { "\($0.pausado)" + $0.lista.map { $0.k + $0.e }.sorted().joined() }
            pon(\.descargas, d)
            // si cambia lo que baja o su estado, los widgets se enteran ya (como mucho una vez por minuto)
            if let antes, antes != descargas.map({ "\($0.pausado)" + $0.lista.map { $0.k + $0.e }.sorted().joined() }), Date().timeIntervalSince(avisados) > 60 { avisados = Date(); WidgetCenter.shared.reloadAllTimelines() }
        case "viendo": pon(\.viendo, d)
        case "peticiones": pon(\.peticiones, d)
        case "nuevo": pon(\.nuevo, d)
        case "ideas": pon(\.ideas, d); Almacen.adelanta((ideas?.moda ?? []).compactMap { Foto.tmdb($0.cartel, "w342") }, pase)
        case "atascadas": pon(\.atascadas, d)
        case "reparto": pon(\.reparto, d)
        case "pesados": pon(\.guardados, d)
        case "claude": pon(\.claude, d)
        case "avisos": pon(\.avisos, d)
        case "trackers": pon(\.trackers, d)
        default: break
        }
    }
    private static let guardables: Set<String> = ["sistema", "espacio", "servicios", "direcciones", "descargas", "nuevo", "ideas", "atascadas", "reparto", "pesados", "trackers", "claude"]
    private nonisolated static func fichero(_ n: String) -> URL { FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("b-\(n).json") }
    /// lo de la ultima vez, para no abrir nunca en blanco
    func recuerda() async {
        guard token != nil, !Casa.demo else { return }
        let l = await Task.detached { Casa.guardables.compactMap { n in (try? Data(contentsOf: Casa.fichero(n))).map { (n, $0) } } }.value
        for (n, d) in l where huellas[n] == nil { aplica(n, d) }
        if let p: [Perfil] = try? await pide("/api/perfiles") { perfiles = p }
    }

    /// pide de una vez lo que toque de la pestaña abierta; con `todo`, aunque sea reciente
    func refresca(todo: Bool = false) async {
        guard token != nil, !Casa.demo else { return }
        let ns = (Casa.bloques[tab] ?? []).filter { n in todo || Date().timeIntervalSince(ultimo[n] ?? .distantPast) > (Casa.cada[n] ?? 60) }
        guard !ns.isEmpty else { return }
        for n in ns { ultimo[n] = Date() }
        do {
            let (d, r) = try await manda("/api/bloques?b=" + ns.joined(separator: ","), nil, espera: 30)
            if r.statusCode == 401 { sal(); return }
            let partes: [(String, Data, Int)] = await Task.detached {
                guard let o = try? JSONSerialization.jsonObject(with: d) as? [String: [String: Any]] else { return [] }
                return o.compactMap { n, x in
                    guard let y = x["datos"], !(y is NSNull), let z = try? JSONSerialization.data(withJSONObject: y, options: [.sortedKeys, .fragmentsAllowed]) else { return nil }
                    return (n, z, z.hashValue)
                }
            }.value
            for (n, z, h) in partes where huellas[n] != h {
                huellas[n] = h; aplica(n, z)
                if Casa.guardables.contains(n) { Task.detached(priority: .background) { try? z.write(to: Casa.fichero(n)) } }
            }
            if sinRed != nil { sinRed = nil }
        } catch is CancellationError { for n in ns { ultimo[n] = nil } }
        catch { if token != nil, sinRed != error.localizedDescription { sinRed = error.localizedDescription } }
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
            await recuerda(); await refresca(todo: true); return nil
        } catch { return error.localizedDescription }
    }
    func sal() {
        Llavero.guarda(nil); token = nil; ultimo = [:]; huellas = [:]; subida = nil
        for n in Casa.guardables { try? FileManager.default.removeItem(at: Casa.fichero(n)) }
    }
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
        web = nil
        switch url.host ?? "" {
        case "limpiar": orden = "limpiar"; tab = .biblioteca
        case "jellyseerr": tab = .pedir; web = Web(puerto: 5055)
        case "jellyfin": tab = .inicio; web = Web(puerto: 8097)
        case let h: if let t = Pestana(rawValue: h) { tab = t }
        }
    }
}

// MARK: - Carteles: memoria, disco y servidor, por ese orden

final class Almacen: @unchecked Sendable {
    static let uno = Almacen()
    private let memoria = NSCache<NSString, UIImage>()
    private let carpeta: URL
    private let sesion: URLSession
    private init() {
        memoria.totalCostLimit = 90_000_000
        carpeta = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("carteles", isDirectory: true)
        try? FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        let c = URLSessionConfiguration.ephemeral; c.httpMaximumConnectionsPerHost = 10; c.timeoutIntervalForRequest = 15; c.httpShouldSetCookies = false; c.urlCache = nil
        sesion = URLSession(configuration: c)
    }
    private func fichero(_ r: String) -> URL { carpeta.appendingPathComponent(String(r.map { $0.isLetter || $0.isNumber ? $0 : "_" })) }
    func enMemoria(_ r: String) -> UIImage? { memoria.object(forKey: r as NSString) }

    func trae(_ r: String, _ pase: (host: String, cookie: String)?) async -> UIImage? {
        if let m = enMemoria(r) { return m }
        let f = fichero(r)
        if let d = try? Data(contentsOf: f), let i = Almacen.lista(d) { guarda(r, i); return i }
        guard let pase else { return nil }
        var q = URLRequest(url: Servidor.url(pase.host, r)); q.setValue(pase.cookie, forHTTPHeaderField: "Cookie")
        var d: Data?
        if let (x, h) = try? await sesion.data(for: q), (h as? HTTPURLResponse)?.statusCode == 200 { d = x }
        else if !Task.isCancelled, r.hasPrefix("/img/"), let u = URL(string: "https://image.tmdb.org/t/p/w" + r.dropFirst(5)) { d = try? await sesion.data(from: u).0 }
        guard let d, let i = Almacen.lista(d) else { return nil }
        try? d.write(to: f); guarda(r, i); return i
    }
    private func guarda(_ r: String, _ i: UIImage) { memoria.setObject(i, forKey: r as NSString, cost: Int(i.size.width * i.size.height * i.scale * i.scale * 4)) }
    /// ya descomprimida, para que no se note al desplazarse
    private static func lista(_ d: Data) -> UIImage? {
        guard let s = CGImageSourceCreateWithData(d as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let i = CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceShouldCacheImmediately: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1000] as CFDictionary) else { return nil }
        return UIImage(cgImage: i)
    }
    static func adelanta(_ l: [String], _ pase: (host: String, cookie: String)?) {
        guard let pase else { return }
        Task.detached(priority: .utility) { await withTaskGroup(of: Void.self) { g in for r in l { g.addTask { _ = await uno.trae(r, pase) } } } }
    }
}
