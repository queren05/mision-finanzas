import Foundation

// MARK: - Un deseo, tal y como está en la lista de los dos

struct Deseo: Codable, Identifiable, Hashable {
    struct Punto: Codable, Hashable { var fecha: String; var precio: Double }
    var id: String
    /// a o b
    var dueno: String
    var url: String?
    var titulo: String
    var imagen: String?
    var tienda: String?
    var precio: Double?
    var descripcion: String
    var porque: String
    var cuando: String
    var fecha: String?
    var ganas: Int
    var categoria: String
    var opciones: String
    var objetivo: Double?
    var manual: Bool
    /// es otra opción de este deseo
    var padre: String?
    /// quiero, conseguido, descartado
    var estado: String
    var reservado: String?
    /// el robot todavía está leyendo la tienda
    var pendiente: Bool
    var creado: String
    var historial: [Punto]

    enum CodingKeys: String, CodingKey {
        case id, dueno, url, titulo, imagen, tienda, precio, descripcion, porque, cuando, fecha, ganas, categoria, opciones, padre, estado, pendiente, creado, historial
        case objetivo = "precio_objetivo", manual = "precio_manual", reservado = "reservado_por"
    }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        func s(_ k: CodingKeys) -> String? { (try? c.decodeIfPresent(String.self, forKey: k)) ?? nil }
        func n(_ k: CodingKeys) -> Double? { ((try? c.decodeIfPresent(Double.self, forKey: k)) ?? nil) ?? s(k).flatMap(Double.init) }
        func b(_ k: CodingKeys) -> Bool { ((try? c.decodeIfPresent(Bool.self, forKey: k)) ?? nil) ?? false }
        id = try c.decode(String.self, forKey: .id); dueno = s(.dueno) ?? "a"
        url = s(.url); titulo = s(.titulo) ?? ""; imagen = s(.imagen); tienda = s(.tienda); precio = n(.precio)
        descripcion = s(.descripcion) ?? ""; porque = s(.porque) ?? ""; cuando = s(.cuando) ?? "algun-dia"; fecha = s(.fecha)
        ganas = n(.ganas).map { Int($0) } ?? 3; categoria = s(.categoria) ?? ""; opciones = s(.opciones) ?? ""; objetivo = n(.objetivo)
        manual = b(.manual); padre = s(.padre); estado = s(.estado) ?? "quiero"; reservado = s(.reservado); pendiente = b(.pendiente); creado = s(.creado) ?? ""
        // de la base llega como [["fecha", precio], …]; guardado aquí, como objetos
        if let l = try? c.decode([Punto].self, forKey: .historial) { historial = l }
        else if var l = try? c.nestedUnkeyedContainer(forKey: .historial) {
            var out: [Punto] = []
            while !l.isAtEnd, var p = try? l.nestedUnkeyedContainer() { if let f = try? p.decode(String.self), let v = try? p.decode(Double.self) { out.append(Punto(fecha: f, precio: v)) } }
            historial = out
        } else { historial = [] }
    }

    /// el precio de antes, si era otro
    var antes: Double? {
        guard let u = historial.last?.precio else { return nil }
        return historial.reversed().first { $0.precio != u }?.precio
    }
    enum Senal: Equatable { case objetivo, minimo(Int), baja(Int), sube(Int) }
    var senal: Senal? {
        guard let p = precio else { return nil }
        if let o = objetivo, p <= o { return .objetivo }
        guard historial.count > 1, let a = antes, a > 0 else { return nil }
        let pc = Int((abs(1 - p / a) * 100).rounded())
        if p < a { return p <= (historial.map(\.precio).min() ?? p) ? .minimo(pc) : .baja(pc) }
        return p > a ? .sube(pc) : nil
    }
    var dominio: String { url.flatMap { URL(string: $0)?.host() }.map { $0.hasPrefix("www.") ? String($0.dropFirst(4)) : $0 } ?? "" }
    var nombre: String { !titulo.isEmpty ? titulo : pendiente ? "Leyendo la tienda…" : dominio.isEmpty ? "Sin nombre" : dominio }

    static let cuandos: [(id: String, name: String)] = [("ya", "Cuanto antes"), ("mes", "Este mes"), ("cumple", "Cumpleaños"), ("navidad", "Navidad"), ("reyes", "Reyes"), ("sanvalentin", "San Valentín"), ("aniversario", "Aniversario"), ("algun-dia", "Algún día"), ("fecha", "Fecha concreta")]
    static let ganasTxt = ["", "Capricho", "Me haría ilusión", "Lo quiero", "Lo quiero mucho", "Lo necesito"]
    static let categorias: [(id: String, icon: String)] = [("Ropa", "tshirt.fill"), ("Tecnología", "headphones"), ("Casa", "lamp.desk.fill"), ("Belleza", "sparkles"), ("Libros", "book.fill"), ("Juegos", "gamecontroller.fill"), ("Deporte", "figure.run"), ("Joyas", "seal.fill"), ("Planes", "ticket.fill"), ("Viajes", "airplane"), ("Comida", "fork.knife"), ("Otros", "gift.fill")]
    var icono: String { Deseo.categorias.first { $0.id == categoria }?.icon ?? "gift.fill" }
    var cuandoTxt: String {
        if cuando == "fecha", let f = fecha { return Day.header(String(f.prefix(10))) }
        return Deseo.cuandos.first { $0.id == cuando }?.name ?? "Algún día"
    }
    var orden: Int { ["ya", "fecha", "mes", "cumple", "aniversario", "navidad", "reyes", "sanvalentin"].firstIndex(of: cuando) ?? 9 }

    /// el primer enlace que haya en un texto (al compartir, las tiendas añaden frases)
    static func enlace(_ s: String) -> String? {
        s.range(of: "https?://[^\\s]+", options: .regularExpression).map { String(s[$0]) }
    }
}
