import Foundation

/// una nómina: la foto (archivo en el servidor de casa) y su desglose
struct Payslip: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    /// yyyy-MM
    var month: String
    var company: String = ""
    /// yyyy-MM-dd
    var from: String? = nil
    var to: String? = nil
    var days: Int? = nil
    var gross: Double? = nil
    var deductions: Double? = nil
    var net: Double? = nil
    var items: [PayItem] = []
    /// nombre del archivo en el servidor (`/caudal/archivo/<nombre>`)
    var image: String? = nil
    /// lo que hay que saber de esta nómina en concreto
    var note: String = ""
}

struct PayItem: Codable, Hashable, Identifiable {
    var id: String { name + (deduction ? "-" : "+") }
    var name: String
    var amount: Double
    var deduction: Bool = false
    /// % (en las deducciones)
    var pct: Double? = nil

    /// qué es cada concepto, en corto
    var meaning: String {
        let n = name.lowercased()
        func has(_ k: String...) -> Bool { k.contains { n.contains($0) } }
        if has("salario base") { return "Lo fijo de tu categoría según el convenio." }
        if has("plus convenio") { return "Un extra fijo que marca el convenio." }
        if has("absorbible") { return "Lo que la empresa pone por encima del convenio. Si el convenio sube, puede desaparecer." }
        if has("pagas extra", "prorrata") { return "Las pagas extra repartidas cada mes: no hay paga aparte en verano ni en Navidad." }
        if has("contingencias comunes") { return "Seguridad Social: tu pensión y las bajas por enfermedad." }
        if has("equidad", "mei") { return "Aporte extra para la hucha de las pensiones." }
        if has("formación", "formacion") { return "Para cursos de formación." }
        if has("desempleo") { return "Lo que te da derecho a paro." }
        if has("irpf") { return "Adelanto del impuesto de la renta; se ajusta en la declaración." }
        if has("horas extra") { return "Horas por encima de tu jornada." }
        if has("nocturn") { return "Extra por trabajar de noche." }
        if has("dieta", "kilometraje", "transporte") { return "Gastos que te devuelve la empresa; no cotizan." }
        return ""
    }
}

extension ServerCopy {
    /// un archivo suelto del servidor (nil si no está)
    func file(_ name: String) async throws -> Data? {
        guard let u = URL(string: "http://100.99.241.98:8790/\(app)/archivo/\(name)") else { return nil }
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 60
        let (d, r) = try await URLSession(configuration: c).data(from: u)
        return (r as? HTTPURLResponse)?.statusCode == 200 ? d : nil
    }
    func putFile(_ name: String, _ data: Data) async throws {
        guard let u = URL(string: "http://100.99.241.98:8790/\(app)/archivo/\(name)") else { return }
        var r = URLRequest(url: u)
        r.httpMethod = "PUT"
        r.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 120
        let (_, resp) = try await URLSession(configuration: c).upload(for: r, from: data)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw ServerCopyError("El servidor no ha aceptado la foto.") }
    }
}

/// lo que saca el servidor de una nómina en PDF (sin desglose si no la entiende)
struct NominaLeida: Decodable { var nomina: Payslip?; var image: String }
extension ServerCopy {
    func nomina(_ pdf: Data) async throws -> NominaLeida {
        guard let u = URL(string: "http://100.99.241.98:8790/\(app)/nomina") else { throw ServerCopyError("") }
        var r = URLRequest(url: u)
        r.httpMethod = "PUT"
        r.setValue("application/pdf", forHTTPHeaderField: "Content-Type")
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 90
        let (d, resp) = try await URLSession(configuration: c).upload(for: r, from: pdf)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw ServerCopyError("Ese archivo no se puede leer.") }
        return try JSONDecoder().decode(NominaLeida.self, from: d)
    }
}

/// fotos de nóminas: se guardan en el iPhone (Documentos/nominas) y en el servidor
enum PayslipFiles {
    static var dir: URL {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("nominas")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    static func load(_ name: String) async -> Data? {
        let local = dir.appendingPathComponent(name)
        if let d = try? Data(contentsOf: local) { return d }
        guard let d = try? await Store.server.file(name) else { return nil }
        try? d.write(to: local, options: .atomic)
        return d
    }
    static func save(_ name: String, _ data: Data) async throws {
        try? data.write(to: dir.appendingPathComponent(name), options: .atomic)
        try await Store.server.putFile(name, data)
    }
}

extension Payslip {
    /// para las capturas del simulador (-payslip): números de ejemplo
    static let demo = Payslip(id: "demo", month: "2026-11", company: "Empresa de ejemplo", from: "2026-11-01", to: "2026-11-30", days: 30,
        gross: 1500, deductions: 97.5, net: 1402.5,
        items: [PayItem(name: "Salario base", amount: 1100), PayItem(name: "Plus convenio", amount: 100), PayItem(name: "C. Absorbible", amount: 100),
                PayItem(name: "Pagas extras", amount: 200),
                PayItem(name: "Contingencias comunes", amount: 70.5, deduction: true, pct: 4.7), PayItem(name: "Mecanismo de Equidad Intergeneracional", amount: 2.25, deduction: true, pct: 0.15),
                PayItem(name: "Formación profesional", amount: 1.5, deduction: true, pct: 0.1), PayItem(name: "Desempleo", amount: 23.25, deduction: true, pct: 1.55)],
        note: "Sin IRPF este mes.")
}
