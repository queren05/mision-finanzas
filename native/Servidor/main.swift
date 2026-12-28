// Lee un aviso de Revolut en el servidor con la misma lógica que la app.
// entrada: {state, titulo, mensaje, fecha, hora} · salida: {frase, tx?, recurrente?}
import Foundation

struct Pide: Decodable { var state: AppState; var titulo: String?; var mensaje: String; var fecha: String; var hora: String }
struct Recu: Encodable { var id: String; var next: String; var active: Bool }
struct Da: Encodable { var frase: String; var tx: Tx?; var recurrente: Recu?; var importe: Double? }

func eur(_ v: Double) -> String { String(format: "%.2f", abs(v)).replacingOccurrences(of: ".", with: ",") + " €" }
func di(_ d: Da) -> Never { FileHandle.standardOutput.write(try! JSONEncoder().encode(d)); exit(0) }

do {
    let p = try JSONDecoder().decode(Pide.self, from: FileHandle.standardInput.readDataToEndOfFile())
    var st = p.state
    let leido = Aviso.leer(titulo: p.titulo, mensaje: p.mensaje)
    switch st.movimiento(leido, cuenta: nil, fecha: p.fecha, hora: p.hora) {
    case .nada: di(Da(frase: "Nada que apuntar"))
    case .repetido: di(Da(frase: "Ya estaba apuntado"))
    case .duda: di(Da(frase: "Sin entender", importe: leido.importe))
    case .apuntado(var t):
        var recu: Recu? = nil
        // un recibo fijo que iba a apuntarse estos días: cuenta como ese recibo y no se repite
        if t.type == .expense, let r = st.recurring.first(where: {
            $0.active && $0.type == "expense" && $0.accountId == t.accountId && abs($0.amount - t.amount) < 0.005
                && $0.next >= Day.add(t.date, days: -4) && $0.next <= Day.add(t.date, days: 4) }) {
            t.recurringId = r.id
            t.categoryId = r.categoryId ?? t.categoryId
            let n = AppState.next(r, after: r.next)
            recu = Recu(id: r.id, next: n, active: r.until.map { n <= $0 } ?? true)
        }
        st.txs.append(t)
        var f = t.type == .transfer ? "Traspaso de \(eur(t.amount))" : "\(t.title): \(t.type == .income ? "+" : "")\(eur(t.amount))"
        if t.type != .transfer, let w = st.week(of: t.date), let pl = st.plan, t.date >= pl.start, st.weekly(t, pl) != 0 {
            f += w.left >= 0 ? ". Te quedan \(eur(w.left)) esta semana" : ". Te has pasado \(eur(w.left)) esta semana"
        }
        di(Da(frase: f, tx: t, recurrente: recu))
    }
} catch { FileHandle.standardError.write("\(error)\n".data(using: .utf8)!); exit(1) }
