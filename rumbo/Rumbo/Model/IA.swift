import Foundation

// MARK: - Lo que entiende la IA

struct RespuestaIA: Decodable, Equatable {
    struct Alimento: Decodable, Equatable {
        var nombre: String, cantidad: Double, unidad: String, exacto: Bool
        var kcal: Double, proteina: Double, hidratos: Double, grasa: Double, fibra: Double
        var dia: Int
        var bocado: Bocado {
            func ok(_ v: Double) -> Double { v.isFinite ? min(max(v, 0), 6000) : 0 }
            return Bocado(name: nombre, grams: max(ok(cantidad), 1), macros: Macros(kcal: ok(kcal), prot: ok(proteina), carb: ok(hidratos), fat: ok(grasa), fiber: ok(fibra)), exact: exacto, ml: unidad == "ml" ? true : nil)
        }
    }
    struct Pregunta: Decodable, Equatable { var texto: String; var opciones: [String] }
    var alimentos: [Alimento]
    var preguntas: [Pregunta]
    var nota: String
    var hora: String

    /// lo que se le recuerda en la siguiente vuelta
    var resumen: String {
        let a = alimentos.map { "\($0.nombre) \(Int($0.cantidad)) \($0.unidad), \(Int($0.kcal)) kcal\($0.dia < 0 ? " (el día anterior)" : "")" }.joined(separator: "; ")
        return "Apuntado de momento: \(a.isEmpty ? "nada" : a). \(preguntas.map(\.texto).joined(separator: " "))"
    }
}

/// una vuelta de la conversación
struct VueltaIA: Identifiable, Equatable {
    var id = UUID()
    var mia: Bool
    var text: String
    var fotos: [Data] = []
}

enum IAComida {
    /// una comida por día: lo de anoche va al suyo
    static func comidas(_ l: [(b: Bocado, dia: Int)], texto: String, dia: String, hora: String) -> [Comida] {
        let hoy = l.filter { $0.dia == 0 }.map(\.b), ayer = l.filter { $0.dia < 0 }.map(\.b)
        var out: [Comida] = []
        if !hoy.isEmpty { out.append(Comida(date: dia, time: hora, text: texto, items: hoy)) }
        if !ayer.isEmpty { out.append(Comida(date: Day.add(dia, days: -1), time: "21:30", text: texto, items: ayer)) }
        return out
    }
    static func horaValida(_ s: String) -> String? {
        let p = s.split(separator: ":").compactMap { Int($0) }
        guard p.count == 2, (0...23).contains(p[0]), (0...59).contains(p[1]) else { return nil }
        return String(format: "%02d:%02d", p[0], p[1])
    }
}

/// un consejo a tu medida
struct ConsejoIA: Decodable, Equatable {
    struct Punto: Decodable, Equatable { var titulo: String; var texto: String }
    var respuesta: String
    var puntos: [Punto]
    var texto: String { respuesta + puntos.map { "\n\($0.titulo): \($0.texto)" }.joined() }
}
