import Foundation

/// Lee el texto de una notificación de Revolut (u otro banco) y saca qué ha pasado, cuánto y con quién.
/// Solo usa Foundation para poder probarlo suelto (native/Tests/main.swift).
struct Aviso: Equatable {
    enum Tipo: String { case gasto, ingreso, reembolso, ignorar, duda }
    var tipo: Tipo
    var importe: Double = 0
    /// comercio o persona
    var quien: String = ""

    static func leer(titulo: String?, mensaje: String) -> Aviso {
        let t = limpio(titulo ?? ""), m = limpio(mensaje)
        let todo = [t, m].filter { !$0.isEmpty }.joined(separator: ". ")
        let n = plano(todo)
        func hay(_ l: [String]) -> Bool { l.contains { n.range(of: "\\b" + $0, options: .regularExpression) != nil } }

        // no ha salido dinero: pagos rechazados, peticiones, códigos
        if hay(["rechazad", "denegad", "fallid", "insuficiente", "no se ha podido", "no se pudo", "no hemos podido", "declined", "failed",
                "te pide", "te ha pedido", "te solicita", "ha solicitado", "solicitud de", "requested", "codigo de"]) { return Aviso(tipo: .ignorar) }
        guard let (importe, signo, r) = dinero(todo) else {
            // un pago en otra moneda: no se sabe cuánto es en euros, pero no se puede perder
            let otra = todo.range(of: "[$£¥]\\s?\\d|\\d\\s?[$£¥]|\\b(USD|GBP|JPY|CHF|SEK|NOK|DKK|PLN|CZK|HUF|RON|TRY|MAD)\\b|\\d\\s?(zł|kr|Kč|Ft|lei)", options: .regularExpression) != nil
            return Aviso(tipo: otra && hay(["pagaste", "has pagado", "has gastado", "gastaste", "pago de", "compra de", "spent", "paid"]) ? .duda : .ignorar)
        }

        let entra = hay(["has recibido", "recibiste", "recibido", "recibes", "te ha enviado", "te envio", "te ha mandado", "te ha pagado", "te ha hecho un bizum",
                         "bizum de", "has anadido", "se han anadido", "se ha anadido", "anadiste", "recarga", "ingreso", "received", "sent you"])
        let sale = hay(["pagaste", "has pagado", "pagado", "pago", "has gastado", "gastaste", "gastado", "compra", "has enviado", "enviaste", "enviado",
                        "has mandado", "bizum a", "cargo", "cobro", "te ha cobrado", "te han cobrado", "spent", "paid", "you sent"])
        let tipo: Tipo
        if hay(["reembols", "devoluci", "te ha devuelto", "te han devuelto", "refund"]) { tipo = .reembolso }
        else if signo == "+" { tipo = .ingreso }
        else if signo == "-" { tipo = .gasto }
        else if entra { tipo = .ingreso }
        else if sale { tipo = .gasto }
        else { return Aviso(tipo: .duda, importe: importe, quien: nombre(t)) }
        return Aviso(tipo: tipo, importe: importe, quien: quien(tipo, titulo: t, todo: todo, tras: r.upperBound))
    }

    // MARK: importe

    private static let numero = "\\d{1,3}(?:\\.\\d{3})+(?:,\\d{1,2})?|\\d{1,3}(?:,\\d{3})+\\.\\d{1,2}|\\d+(?:[.,]\\d{1,2})?"

    /// el primer importe en euros que no sea el saldo
    private static func dinero(_ s: String) -> (Double, String?, Range<String.Index>)? {
        let p = "([+\\-−–])?\\s?(?:(?:€|EUR)\\s?(\(numero))|(\(numero))\\s?(?:€|EUR|euros?\\b))"
        guard let re = try? NSRegularExpression(pattern: p, options: .caseInsensitive) else { return nil }
        for x in re.matches(in: s, range: NSRange(s.startIndex..., in: s)) {
            guard let r = Range(x.range, in: s) else { continue }
            let antes = plano(String(s[..<r.lowerBound].suffix(26)))
            if antes.range(of: "(saldo|disponible|balance|te quedan?)[^.]*$", options: .regularExpression) != nil { continue }
            guard let g = Range(x.range(at: 2), in: s) ?? Range(x.range(at: 3), in: s), let v = valor(String(s[g])), v > 0 else { continue }
            var signo = Range(x.range(at: 1), in: s).map { s[$0] == "+" ? "+" : "-" }
            // «Bar 3 - 4,50 €»: un guion que separa no es un signo
            if signo == "-", r.lowerBound > s.startIndex, let c = Range(x.range(at: 1), in: s), c.upperBound < g.lowerBound, s[c.upperBound] == " " { signo = nil }
            return (v, signo, r)
        }
        return nil
    }

    /// el saldo en euros que queda según el propio aviso
    static func saldo(_ s: String) -> Double? {
        let p = "(?:saldo|balance)(?: de)?(?: EUR)?(?: es)?(?: de)?\\s*:?\\s*(-)?(\(numero))\\s?(?:€|EUR)"
        guard let re = try? NSRegularExpression(pattern: p, options: .caseInsensitive), let x = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
              let r = Range(x.range(at: 2), in: s), let v = valor(String(s[r])) else { return nil }
        return Range(x.range(at: 1), in: s) == nil ? v : -v
    }

    static func valor(_ s: String) -> Double? {
        guard let i = s.lastIndex(where: { $0 == "," || $0 == "." }) else { return Double(s) }
        let dec = s[s.index(after: i)...]
        if dec.count == 3 { return Double(s.filter(\.isNumber)) }
        return Double(s[..<i].filter(\.isNumber) + "." + dec)
    }

    // MARK: comercio o persona

    private static func quien(_ tipo: Tipo, titulo: String, todo: String, tras: String.Index) -> String {
        let fin = "(?=\\s*(?:[.;·|\\n(]\\s|[.;·|\\n]?$|\\s[-–—]\\s|,\\s|\\s(?:con|mediante|por|desde|el|a las|usando|tu saldo|saldo)\\s))"
        let pre = tipo == .gasto ? "(?:en|a|para|at|to)" : "(?:de parte de|de|from)"
        // primero lo que va detrás del importe, luego en todo el texto
        for zona in [String(todo[tras...]), todo] {
            if let q = captura("(?:^|\\s)\(pre)\\s+(.+?)\(fin)", zona), vale(q) { return nombre(q) }
        }
        if tipo == .ingreso, let q = captura("(?:^|\\. )([^.]+?)\\s+te (?:ha|han|envi)", todo), vale(q) { return nombre(q) }
        return vale(titulo) ? nombre(titulo) : ""
    }

    private static func captura(_ p: String, _ s: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: p, options: .caseInsensitive),
              let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)), let r = Range(m.range(at: 1), in: s) else { return nil }
        return String(s[r])
    }

    /// que parezca un nombre y no otra cosa del aviso
    private static func vale(_ s: String) -> Bool {
        let n = plano(s).trimmingCharacters(in: .whitespaces)
        if n.isEmpty || n.count > 60 || !n.contains(where: \.isLetter) || n.contains("€") { return false }
        if ["revolut", "tu cuenta", "tu tarjeta", "bizum", "personal", "ti"].contains(n) { return false }
        return n.range(of: "^(pago|pagaste|has |compra|bizum|dinero|transferencia|nueva? |tarjeta|reembolso|devolucion|ingreso|tu )", options: .regularExpression) == nil
    }

    /// sin emojis ni signos sueltos por los lados
    private static func nombre(_ s: String) -> String {
        let sin = String(s.unicodeScalars.filter { !($0.properties.isEmojiPresentation || $0.value == 0xFE0F || $0.value == 0x200D || ($0.value >= 0x1F000)) })
        return sin.trimmingCharacters(in: CharacterSet(charactersIn: " .,:;·-–—!¡\"«»\n\t")).replacingOccurrences(of: "  ", with: " ")
    }

    private static func limpio(_ s: String) -> String {
        s.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
            .replacingOccurrences(of: "\n", with: ". ").trimmingCharacters(in: .whitespacesAndNewlines)
    }
    static func plano(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES")).lowercased()
    }
}
