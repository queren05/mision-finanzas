import SwiftUI

/// Lo que comparten la app y los widgets: direcciones, colores y lo que lee el widget
enum Servidor {
    /// solo se llega por Tailscale o desde casa
    static let fuera = "100.99.241.98", casa = "192.168.1.100", puerto = 7577
    static func url(_ host: String, _ ruta: String) -> URL { URL(string: "http://\(host):\(puerto)\(ruta)")! }

    static let sesion: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 60; c.waitsForConnectivity = false; c.httpShouldSetCookies = false; c.httpCookieAcceptPolicy = .never
        return URLSession(configuration: c)
    }()
}

extension Color {
    init(_ hex: UInt32) { self.init(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255) }
    static let acento = Color(0xA9C0FF), azul = Color(0x8FB4FF), rosa = Color(0xE4B3CB), verde = Color(0x72D6A0), arena = Color(0xF2C98A)
    static let bien = Color(0x4AD68F), mal = Color(0xFF6B6B), ojo = Color(0xFFB04D)
}

/// la marca: una Q hecha de un anillo, de un solo color y con el rabito corto
struct Marca: View {
    var size: CGFloat = 40
    var color: Color = .acento
    var body: some View {
        let e = size / 66, g = 12 * e   // el dibujo ocupa de 16 a 80 en una caja de 100
        ZStack {
            Circle().stroke(color, lineWidth: g).frame(width: 54 * e, height: 54 * e).position(x: 33 * e, y: 33 * e)
            Path { p in p.move(to: CGPoint(x: 46 * e, y: 46 * e)); p.addLine(to: CGPoint(x: 57.5 * e, y: 57.5 * e)) }.stroke(color, style: StrokeStyle(lineWidth: g, lineCap: .round))
        }
        .frame(width: size, height: size).accessibilityHidden(true)
    }
}

enum Txt {
    static func num(_ n: Double, _ d: Int = 1) -> String { n.formatted(.number.precision(.fractionLength(0...d)).locale(Locale(identifier: "es_ES")).grouping(.never)) }
    static func gb(_ n: Double) -> String { n >= 1000 ? num(n / 1000) + " TB" : num(n, n < 10 ? 1 : 0) + " GB" }
    static func vel(_ n: Double) -> String { num(n / 1_000_000) + " MB/s" }
    static func cuantos(_ n: Int, _ uno: String, _ varios: String) -> String { "\(n) \(n == 1 ? uno : varios)" }
    static func junta(_ x: String?...) -> String { x.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ") }
    static func eta(_ s: Double) -> String? {
        if s < 0 || s >= 8_640_000 { return nil }
        return s > 86400 ? cuantos(Int((s / 86400).rounded()), "día", "días") : s > 3600 ? "\(Int((s / 3600).rounded())) h" : "\(max(1, Int((s / 60).rounded()))) min"
    }
    static func estado(_ e: String) -> String? {
        ["pausa": "En pausa", "nadie": "Nadie lo comparte ahora", "espera": "Esperando", "turno": "En cola", "entrando": "Entrando en la biblioteca", "ayuda": "No ha entrado sola"][e]
    }
}

/// lista de numeros que se puede animar de una forma a otra
struct Serie: VectorArithmetic {
    var v: [Double]
    static var zero: Serie { Serie(v: []) }
    private static func junta(_ a: Serie, _ b: Serie, _ f: (Double, Double) -> Double) -> Serie {
        Serie(v: (0..<max(a.v.count, b.v.count)).map { f($0 < a.v.count ? a.v[$0] : 0, $0 < b.v.count ? b.v[$0] : 0) })
    }
    static func + (a: Serie, b: Serie) -> Serie { junta(a, b, +) }
    static func - (a: Serie, b: Serie) -> Serie { junta(a, b, -) }
    mutating func scale(by r: Double) { v = v.map { $0 * r } }
    var magnitudeSquared: Double { v.reduce(0) { $0 + $1 * $1 } }
}

/// linea suave con area
struct Onda: Shape {
    var v: [Double]
    var cerrada = false
    var animatableData: Serie { get { Serie(v: v) } set { v = newValue.v } }
    static func puntos(_ v: [Double], _ r: CGRect) -> [CGPoint] {
        guard v.count > 1, let hi = v.max(), let lo = v.min() else { return [] }
        let sp = max(24, hi - lo), base = max(0, lo - sp * 0.15), alto = sp * 1.25
        return v.enumerated().map { CGPoint(x: r.minX + r.width * CGFloat($0.offset) / CGFloat(v.count - 1), y: r.minY + r.height * CGFloat(1 - ($0.element - base) / alto) * 0.92 + r.height * 0.04) }
    }
    func path(in r: CGRect) -> Path {
        let p = Onda.puntos(v, r); guard !p.isEmpty else { return Path() }
        var c = Path(); c.move(to: p[0])
        for i in 1..<p.count { let m = (p[i - 1].x + p[i].x) / 2; c.addCurve(to: p[i], control1: CGPoint(x: m, y: p[i - 1].y), control2: CGPoint(x: m, y: p[i].y)) }
        if cerrada { c.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); c.addLine(to: CGPoint(x: r.minX, y: r.maxY)); c.closeSubpath() }
        return c
    }
}
struct Grafica: View {
    var v: [Double]
    var grosor: CGFloat = 3
    var body: some View {
        ZStack {
            Onda(v: v, cerrada: true).fill(LinearGradient(colors: [Color.acento.opacity(0.42), Color.acento.opacity(0)], startPoint: .top, endPoint: .bottom))
            Onda(v: v).stroke(Color.acento, style: StrokeStyle(lineWidth: grosor, lineCap: .round, lineJoin: .round))
        }
    }
}

// MARK: - Lo que lee el widget

struct Resumen: Codable {
    struct Vivo: Codable { var cpu: Int?; var ram: Int?; var cpu_c: Int?; var disco_c: Int? }
    struct Titulo: Codable, Hashable { var k: String; var n: String; var sub: String; var p: Double; var gb: Double; var v: Double; var eta: Double; var e: String; var cartel: String? }
    struct Pedida: Codable, Hashable { var id: Int; var n: String?; var quien: String?; var tipo: String; var cartel: String? }
    struct Claude: Codable { struct Una: Codable { var n: String; var estado: String }; var lista: [Una]; var login: Double? }
    var libre_gb: Double; var usado: Double; var poco: Bool; var viendo: Int; var caidos: Int; var pausado: Bool; var hora: String
    var por_aprobar: Int; var bajando: Int; var baja: String
    var vivo: Vivo; var dia: [Double]?; var titulos: [Titulo]; var pedidas: [Pedida]; var claude: Claude?; var por_limpiar: Double?

    var problema: String? {
        if caidos > 0 { return Txt.cuantos(caidos, "servicio parado", "servicios parados") }
        if poco { return "Poco espacio" }
        if let c = vivo.cpu_c, c > 88 { return "Procesador a \(c) °C" }
        return nil
    }
    private static var fichero: URL { FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("resumen.json") }
    static func guardado() -> Resumen? { (try? Data(contentsOf: fichero)).flatMap { try? JSONDecoder().decode(Resumen.self, from: $0) } }
    /// el servidor deja leer esto a los aparatos de la cuenta de Tailscale, sin contraseña
    static func pide() async -> Resumen? {
        for host in [Servidor.fuera, Servidor.casa] {
            var r = URLRequest(url: Servidor.url(host, "/widget")); r.timeoutInterval = 9
            if let (d, h) = try? await Servidor.sesion.data(for: r), (h as? HTTPURLResponse)?.statusCode == 200, let x = try? JSONDecoder().decode(Resumen.self, from: d) {
                try? d.write(to: fichero); return x
            }
        }
        return nil
    }
    static func orden(_ accion: String, id: Int = 0) async -> Bool {
        var r = URLRequest(url: Servidor.url(Servidor.fuera, "/orden")); r.httpMethod = "POST"; r.timeoutInterval = 15
        r.setValue("1", forHTTPHeaderField: "X-Panel"); r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: ["accion": accion, "id": id])
        guard let (_, h) = try? await Servidor.sesion.data(for: r) else { return false }
        return (h as? HTTPURLResponse)?.statusCode == 200
    }
    static var muestra: Resumen {
        Resumen(libre_gb: 374, usado: 0.9, poco: false, viendo: 1, caidos: 0, pausado: false, hora: "21:30", por_aprobar: 2, bajando: 2, baja: "11,4 MB/s", vivo: Vivo(cpu: 12, ram: 47, cpu_c: 49, disco_c: 45),
                dia: [52, 54, 51, 55, 53, 57, 60, 55, 54, 58, 62, 57, 55, 53, 59, 66, 58, 54, 52, 55, 57, 53, 51, 49],
                titulos: [Titulo(k: "a", n: "Tokyo Vice", sub: "T2 10 capítulos", p: 0.64, gb: 18.3, v: 8e6, eta: 840, e: "baja"), Titulo(k: "b", n: "Dune", sub: "Peli · 2021", p: 0.2, gb: 5.9, v: 0, eta: -1, e: "turno")],
                pedidas: [Pedida(id: 1, n: "Braveheart", quien: "Ana", tipo: "movie"), Pedida(id: 2, n: "Dark", quien: "Luis", tipo: "tv")], claude: nil, por_limpiar: 1239)
    }
}
