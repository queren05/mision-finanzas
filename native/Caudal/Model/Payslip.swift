import Foundation

/// una nómina y su desglose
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
    /// nombre del archivo de la foto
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
