import Foundation
// Pruebas de la lectura de avisos: sh native/Tests/probar.sh
var fallos = 0
func prueba(_ titulo: String?, _ mensaje: String, _ tipo: Aviso.Tipo, _ importe: Double = 0, _ quien: String = "") {
    let a = Aviso.leer(titulo: titulo, mensaje: mensaje)
    if a.tipo != tipo || abs(a.importe - importe) > 0.001 || a.quien != quien {
        fallos += 1
        print("FALLO: [\(titulo ?? "-")] \(mensaje)\n   sale \(a)\n   esperado \(tipo) \(importe) «\(quien)»")
    }
}
prueba("Mercadona", "Has pagado 12,50 € en Mercadona", .gasto, 12.5, "Mercadona")
prueba(nil, "Pagaste 3,90 € en Autoservicio Vergara 7. Tu saldo es de 38,12 €", .gasto, 3.9, "Autoservicio Vergara 7")
prueba("🛒 Mini Super", "Pago de 9,20 €", .gasto, 9.2, "Mini Super")
prueba("Uber Eats", "-26,88 €", .gasto, 26.88, "Uber Eats")
prueba("Uber Eats", "Has gastado €26.88 en Uber Eats", .gasto, 26.88, "Uber Eats")
prueba("Revolut", "Saldo: 45,00 €. Has pagado 5 € en Repsol", .gasto, 5, "Repsol")
prueba(nil, "Has pagado 1.234,56 € en Amazon.es con tu tarjeta", .gasto, 1234.56, "Amazon.es")
prueba("Bizum enviado", "Has enviado 5,59 € a Alvaro", .gasto, 5.59, "Alvaro")
prueba("Bizum", "Has recibido 12,46 € de Izantxu 🥵", .ingreso, 12.46, "Izantxu")
prueba("Miamor", "Miamor te ha enviado 6,50 €", .ingreso, 6.5, "Miamor")
prueba(nil, "Has recibido 100 € de NOMBRE APELLIDO SEGUNDO", .ingreso, 100, "NOMBRE APELLIDO SEGUNDO")
prueba("Aa Mama", "+50 €", .ingreso, 50, "Aa Mama")
prueba("Reembolso", "Has recibido un reembolso de 4,99 € de Steam", .reembolso, 4.99, "Steam")
prueba("Pago rechazado", "No tienes saldo suficiente para pagar 24,79 € en Amazon. Saldo insuficiente", .ignorar)
prueba("Miamor", "Miamor te ha pedido 5,25 €", .ignorar)
prueba("Revolut", "Descubre el nuevo plan Metal", .ignorar)
prueba("Revolut", "Consigue 10 € si invitas a un amigo", .duda, 10, "Revolut")
prueba("Estanco", "Has pagado 11,20\u{00A0}€ en Estanco\nSaldo disponible: 29,61\u{00A0}€", .gasto, 11.2, "Estanco")

func igual<T: Equatable>(_ q: String, _ a: T, _ b: T) { if a != b { fallos += 1; print("FALLO: \(q): sale \(a), esperado \(b)") } }

// plan semanal
var st = AppState()
st.settings.name = "David"
st.accounts = [Account(id: "r", name: "Revolut", type: .corriente, order: 0), Account(id: "tr", name: "Trade", type: .ahorro, order: 1), Account(id: "etf", name: "ETF", type: .broker, order: 2)]
st.categories = [Category(id: "c_super", name: "Súper", keywords: "mercadona, dia, alimentacion"), Category(id: "c_compras", name: "Compras", keywords: "mediamarkt, amazon"),
                 Category(id: "c_rest", name: "Rest", keywords: "bar, uber eats"), Category(id: "c_transp", name: "Transporte", keywords: "uber, metro"),
                 Category(id: "i_bizum", kind: .income, name: "Bizum", keywords: "bizum de"), Category(id: "i_nomina", kind: .income, name: "Nómina")]
st.plan = SavingPlan(start: "2026-12-30", spendId: "r", saveId: "tr", steps: [.init(from: "2026-12-30", weekly: 150, monthly: 660), .init(from: "2027-02-01", weekly: 125, monthly: 770)])
igual("lunes", AppState.monday("2027-01-10"), "2027-01-04")
igual("lunes en lunes", AppState.monday("2027-01-04"), "2027-01-04")
igual("sin semana antes de empezar", st.week(of: "2026-12-25") == nil, true)
igual("sin nómina", st.saving(today: "2026-12-30") == nil, true)
st.txs = [Tx(type: .income, amount: 1486.47, accountId: "tr", categoryId: "i_nomina", date: "2026-12-30"),
          Tx(type: .expense, amount: 99, accountId: "r", date: "2026-12-29"),
          Tx(type: .expense, amount: 30, accountId: "r", date: "2027-01-04"),
          Tx(type: .income, amount: 10, accountId: "r", categoryId: "i_bizum", date: "2027-01-05"),
          Tx(type: .expense, amount: 119.66, accountId: "r", date: "2027-01-05", recurringId: "x")]
igual("recién cobrado", st.saving(today: "2026-12-30")!.toMove.rounded(), 826)
st.txs.append(Tx(type: .transfer, amount: 826.47, accountId: "tr", toAccountId: "r", date: "2026-12-30"))
igual("guardado", st.saving(today: "2027-01-06")!.kept.rounded(), 660)
let w = st.week(of: "2027-01-05", today: "2027-01-05")!
igual("gastado", w.spent, 20); igual("quedan", w.left, 130); igual("días", w.daysLeft, 6)
igual("no cuenta lo de antes", st.week(of: "2026-12-30", today: "2026-12-30")!.spent, 0)
igual("días primera semana", st.week(of: "2026-12-30", today: "2026-12-28")!.daysLeft, 5)
igual("escalón de febrero", st.week(of: "2027-02-03", today: "2027-02-03")!.budget, 125)
igual("semana pasada", st.week(of: "2027-01-05", today: "2027-02-05")!.daysLeft, 1)
igual("avisa si sacas", st.breaksSaving(Tx(type: .transfer, amount: 100, accountId: "tr", toAccountId: "r", date: "2027-01-10"), today: "2027-01-10")!.kept.rounded(), 560)
igual("al fondo no avisa", st.breaksSaving(Tx(type: .transfer, amount: 100, accountId: "tr", toAccountId: "etf", date: "2027-01-10"), today: "2027-01-10") == nil, true)
st.txs.append(Tx(type: .income, amount: 1486.47, accountId: "tr", categoryId: "i_nomina", date: "2027-01-29"))
igual("nómina de febrero", st.saving(today: "2027-01-30")!.target, 770)

// reparto de las nóminas y avisos
do {
    var n = st; n.txs = []
    n.job = Job(company: "X", start: "2026-11-11", net: 1486.47, payDay: 30, accountId: "tr")
    n.recurring = [Recurring(name: "Fondo", type: "invest", amount: 100, accountId: "tr", day: 2, next: "2027-01-02"),
                   Recurring(name: "Música", amount: 16.99, accountId: "r", day: 5, next: "2027-01-05"),
                   Recurring(name: "Plazo", amount: 119.67, accountId: "r", freq: .yearly, day: 17, next: "2027-01-17", until: "2027-01-17")]
    n.recurring += [Recurring(name: "Pagado en otra", amount: 9, accountId: "etf", day: 5, next: "2027-01-05")]
    let x = n.paydays(14)
    igual("cobros", x.prefix(4).map(\.date), ["2026-12-30", "2027-01-30", "2027-02-28", "2027-03-30"])
    igual("recibos de enero", (x[0].bills * 100).rounded(), 13666)
    igual("recibos de febrero", (x[1].bills * 100).rounded(), 1699)
    igual("el plazo no vuelve al año", (x[12].bills * 100).rounded(), 1699)
    igual("fondos", x[0].funds, 100); igual("acumulado", x[1].total, 660 + 770)
    n.recurring.append(Recurring(name: "Conjunta", type: "transfer", amount: 50, accountId: "r", toAccountId: "etf", day: 2, next: "2027-01-02"))
    igual("aportación", (n.paydays(1)[0].bills * 100).rounded(), 18666)
    igual("sin empezar", n.progress(today: "2026-12-29")!.real, 0)
    n.txs = [Tx(type: .income, amount: 1486.47, accountId: "tr", categoryId: "i_nomina", date: "2026-12-30"),
             Tx(type: .transfer, amount: 926.47, accountId: "tr", toAccountId: "r", date: "2026-12-31")]
    igual("ahorrado", (n.progress(today: "2027-01-08")!.real).rounded(), 560)
    igual("tocaba", n.progress(today: "2027-01-08")!.goal, 660)
    n.txs = []
    let a = n.planNotices(today: "2027-01-04", hour: 21, minute: 0) { "\(Int($0.rounded())) €" }
    igual("aviso de hoy", a.first { $0.id == "plan-dia-2027-01-04" }!.body, "Vas bien: te quedan 150 € esta semana.")
    igual("lunes", a.filter { $0.id.hasPrefix("plan-lunes") }.map(\.date), ["2027-01-04", "2027-01-11"])
    igual("dos semanas", a.filter { $0.id.hasPrefix("plan-dia") }.count, 14)
    igual("domingo", a.first { $0.id == "plan-dia-2027-01-10" }!.body.hasPrefix("Semana conseguida"), true)
    igual("cobro", a.filter { $0.id.hasPrefix("plan-nomina") }.map(\.date), ["2027-01-30", "2027-02-28"])
    igual("ids distintos", Set(a.map(\.id)).count, a.count)
}

// categorías
igual("mediamarkt no es dia", st.guess("Mediamarkt", kind: .expense)?.id, "c_compras")
igual("dia", st.guess("DIA Coslada", kind: .expense)?.id, "c_super")
igual("barbería no es bar", st.guess("Barbería Paco", kind: .expense)?.id, nil)
igual("uber eats", st.guess("Uber Eats", kind: .expense)?.id, "c_rest")
igual("uber", st.guess("Uber", kind: .expense)?.id, "c_transp")
st.txs.append(Tx(type: .expense, amount: 5, accountId: "r", categoryId: "c_super", date: "2027-01-02", title: "Yu Chen"))
igual("aprende", st.guess("YU CHEN", kind: .expense)?.id, "c_super")

// avisos → movimientos
func mov(_ t: String?, _ m: String, _ f: String = "2027-01-08", _ h: String = "13:00") -> AppState.AvisoResultado {
    st.movimiento(Aviso.leer(titulo: t, mensaje: m), cuenta: nil, fecha: f, hora: h)
}
if case .apuntado(let t) = mov(nil, "Has recibido 100 € de DAVID UNO DOS") { igual("traspaso propio", [t.type.rawValue, t.accountId, t.toAccountId ?? ""], ["transfer", "tr", "r"]) } else { igual("traspaso propio", 0, 1) }
if case .apuntado(let t) = mov(nil, "Has recibido 8 € de David") { igual("otro David", t.type, .income) } else { igual("otro David", 0, 1) }
if case .apuntado(let t) = mov("Yu Chen", "Has pagado 2 € en Yu Chen") { igual("categoría", t.categoryId, "c_super"); st.txs.append(t) } else { igual("pago", 0, 1) }
igual("repetido", mov("Yu Chen", "Has pagado 2 € en Yu Chen", "2027-01-08", "13:03"), .repetido)
igual("otro igual más tarde", mov("Yu Chen", "Has pagado 2 € en Yu Chen", "2027-01-08", "14:03") == .repetido, false)
igual("recibo fijo", mov("Bambu", "Has pagado 119,66 € en Bambu", "2027-01-07"), .repetido)
igual("rechazado", mov("Amazon", "Pago rechazado de 24,79 €"), .nada)

// repaso, dudas y devoluciones
prueba("Steam", "Pagaste 12 $ en Steam", .duda)
prueba("Revolut", "Gana hasta 200 $ invitando a tus amigos", .ignorar)
prueba("Revolut", "Has pagado 15,20 € (17,90 $) en Steam", .gasto, 15.2, "Steam")
do {
    var x = AppState(); let e = { (v: Double) in "\(v) €" }
    igual("sin plan también avisa", x.planNotices(today: "2027-01-04", hour: 21, minute: 0, eur: e).map(\.title).first, "¿Repasas los gastos de hoy?")
    x.txs = [Tx(id: "g", type: .expense, amount: 26.58, accountId: "r", date: "2026-12-18", title: "Papa John's", note: "Apuntado solo"), Tx(id: "p", type: .expense, amount: 5, accountId: "r", date: "2026-12-20"), Tx(id: "i", type: .income, amount: 13.29, accountId: "r", date: "2026-12-28", title: "Noelia")]
    x.dudas = [Duda(date: "2026-12-28", text: "Pagaste 12 $")]
    igual("cuerpo", x.planNotices(today: "2026-12-20", hour: 21, minute: 0, eur: e)[0].body, "1 gasto, 5.0 €. Queda 1 por aclarar.")
    igual("candidatos", x.devolubles(x.txs[2]).map(\.id), ["g"])
    let antes = x.txs[2].amount - x.txs[0].amount
    x.devolver("i", de: "p", eur: e); igual("no cabe", x.txs.count, 3)
    x.devolver("i", de: "g", eur: e)
    igual("neto", x.txs[0].amount, 13.29); igual("ingreso fuera", x.txs.count, 2); igual("mismo saldo", abs(-x.txs[0].amount - antes) < 0.001, true)
    let y = try! JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(x)); igual("dudas guardadas", y.dudas, x.dudas)
}

// cosas de otros en un gasto y lo que pagan después
do {
    var x = AppState(); x.accounts = [Account(id: "r", name: "Revolut", type: .corriente, initial: 200)]
    x.people = [Person(id: "a", name: "Ana"), Person(id: "b", name: "Beatriz", nick: "Bea"), Person(id: "c", name: "Anabel")]
    x.plan = SavingPlan(start: "2026-12-28", spendId: "r", saveId: "t", steps: [.init(from: "2026-12-28", weekly: 130, monthly: 0)])
    x.txs = [Tx(id: "g", type: .expense, amount: 60, accountId: "r", date: "2026-12-30", time: "11:00", title: "Compra")]
    func gastado() -> Double { x.week(of: "2026-12-30", today: "2026-12-30")!.spent }
    func neto() -> Double { x.txs.reduce(0) { $0 + ($1.type == .income ? $1.amount : -$1.amount) } }
    igual("no cabe el reparto", x.repartir("g", [("a", 61)]), false)
    igual("reparte", x.repartir("g", [("a", 15.5), ("b", 24.5)]), true)
    igual("solo lo tuyo", gastado(), 20); igual("sale todo de la cuenta", neto(), -60); igual("de otros", x.deOtros("g"), 40)
    igual("te deben", [x.saldo(con: "a"), x.saldo(con: "b")], [15.5, 24.5]); igual("una sola vez", x.repartir("g", [("a", 1)]), false)
    if case .repetido = x.movimiento(Aviso(tipo: .gasto, importe: 60, quien: "Compra"), cuenta: nil, fecha: "2026-12-30", hora: "11:02") {} else { igual("aviso repetido", false, true) }
    func bizum(_ q: String, _ v: Double) -> Tx { Tx(type: .income, amount: v, accountId: "r", categoryId: "i_bizum", date: "2026-12-31", title: q) }
    igual("Anabel no es Ana", x.cobro(bizum("Anabel", 5)) == nil, true); igual("más de lo que debe", x.cobro(bizum("Ana", 50)) == nil, true)
    for (q, v) in [("Ana García", 15.5), ("Bea", 10.0)] { let c = x.cobro(bizum(q, v))!; x.txs.append(c.tx); x.debts.append(c.pago) }
    igual("sigue lo tuyo", gastado(), 20); igual("saldos", [x.saldo(con: "a"), x.saldo(con: "b")], [0, 14.5]); igual("cuenta", neto(), -34.5)
    var y = x; y.debts.removeAll { $0.kind == .pay }; y.juntar("g"); igual("juntar", y.txs[0].amount, 60); igual("sin deudas", y.debts.count, 0); igual("sin resto", y.txs.contains { $0.id == "g_otros" }, false)
    x.txs.append(Tx(id: "h", type: .expense, amount: 9, accountId: "r", date: "2026-12-30")); x.repartir("h", [("c", 9)])
    igual("todo de otro", gastado(), 20); igual("todo de otros", x.deOtros("h"), 9); x.juntar("h"); igual("vuelve", gastado(), 29)
}

// saldo del banco
igual("saldo", Aviso.saldo("🛒 Has gastado 2,75\u{a0}€\nSaldo de EUR: 38,16\u{a0}€"), 38.16)
igual("saldo mil", Aviso.saldo("Pagaste 3 €. Tu saldo es de 1.038,16 €"), 1038.16)
igual("sin saldo", Aviso.saldo("Pagaste 3 € en Saldos Paco"), nil)
do {
    var x = AppState(); x.accounts = [Account(id: "r", name: "Revolut", type: .corriente, initial: 50)]
    x.txs = [Tx(type: .expense, amount: 5, accountId: "r", date: "2026-12-20"), Tx(type: .expense, amount: 9, accountId: "r", date: "2027-02-01")]
    let s = Store(x); func d(_ v: Double, _ n: String? = nil) -> [Duda] { s.dudasTras(v, cuenta: "r", fecha: "2026-12-28", hora: "18:00", nueva: n) }
    igual("cuadra", d(45).count, 0)
    igual("bizum enviado", d(35).map(\.amount), [10]); igual("sale", d(35)[0].id, Duda.sale); igual("entra", d(50)[0].id, Duda.entra)
    s.state.dudas = d(35); igual("no se repite", d(35).count, 1); igual("al cuadrar se quita", d(45).count, 0)
    s.state.dudas = [Duda(id: "u", date: "2026-12-28", text: "12 $")]
    igual("dólares", d(34.2, "u").map(\.amount), [10.8]); s.state.dudas = d(34.2, "u"); igual("sin doblar", d(34.2).count, 1)
    igual("dólares y bizum", d(24.2).map(\.amount), [10.8, 10])
    s.state.dudas = d(24.2) + [Duda(id: "v", date: "2026-12-28", text: "4 $")]
    igual("tres", d(20.7, "v").map(\.amount), [10.8, 3.5, 10])
}

// el plan se guarda y se lee, y los datos antiguos sin plan también
let copia = try! JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(st))
igual("se guarda", copia.plan, st.plan)
igual("sin plan", (try! JSONDecoder().decode(AppState.self, from: Data("{}".utf8))).plan, nil)
if CommandLine.arguments.count > 1 {   // con una copia de verdad: que se lea y dé números con sentido
    var r = try! JSONDecoder().decode(AppState.self, from: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])))
    r.plan = SavingPlan(start: "2026-11-23", spendId: "a_revolut", saveId: "a_tr", steps: [.init(from: "2026-11-23", weekly: 150, monthly: 660)])
    for d in ["2026-11-25", "2026-12-02", "2026-12-09", "2026-12-16"] { let w = r.week(of: d, today: d)!; print(w.start, w.spent, w.days.map(\.amount)) }
    print(r.saving(today: "2026-12-28") as Any)
    for t in Set(r.txs.filter { $0.type == .expense }.map(\.title)).sorted() { print(t, "→", r.guess(t, kind: .expense)?.name ?? "—", terminator: " | ") }
}
print(fallos == 0 ? "Pruebas: todo bien" : "Pruebas: \(fallos) fallos")
exit(fallos == 0 ? 0 : 1)
