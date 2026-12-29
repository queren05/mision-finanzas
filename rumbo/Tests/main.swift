import Foundation
// sh rumbo/Tests/probar.sh
var fallos = 0
func igual<T: Equatable>(_ q: String, _ a: T, _ b: T) { if a != b { fallos += 1; print("FALLO: \(q): sale \(a), esperado \(b)") } }
func g(_ t: String) -> Workout { GymParser.parse(t, date: "2027-01-05", weight: 75) }
func ej(_ w: Workout) -> [String] { w.items.map { e in "\(e.name) \(e.sets)x\(e.reps) \(e.kg) \(e.minutes) \(e.km)" } }
igual("normal", ej(g("Press banca 4x10 con 40 kg, sentadilla 3 series de 12 a 60 kg y 20 min de cinta")), ["Press banca 4x10 40.0 0.0 0.0", "Sentadilla 3x12 60.0 0.0 0.0", "Cinta (andar) 0x0 0.0 20.0 0.0"])
igual("decimales", ej(g("curl martillo 3x12 con 12,5")), ["Curl martillo 3x12 12.5 0.0 0.0"])
igual("palabras", ej(g("He hecho cuatro series de diez de jalón al pecho con 45 kilos")), ["Jalón al pecho 4x10 45.0 0.0 0.0"])
igual("suelto", ej(g("Hoy pecho: banca, 4x8 con 50. Luego corrí... correr 5 km en 30 min")).count, 2)
igual("correr", g("correr 5 km en 30 minutos").kcal, 375)
igual("una hora", g("una hora de gym, prensa 4x12 100kg").minutes, 60)
igual("rumano", ej(g("peso muerto rumano 3x10 60kg")), ["Peso muerto rumano 3x10 60.0 0.0 0.0"])
igual("desconocido", ej(g("Pullover 3x12 con 20 kg")), ["Pullover 3x12 20.0 0.0 0.0"])
igual("y con números", ej(g("dominadas 3x8 y fondos 3x10")).count, 2)
igual("vacío", g("me duele todo").items.count, 0)
igual("vacío kcal", g("me duele todo").kcal, 0)
var a = g("press banca 4x10 40kg"); a.date = "2027-01-01"; let b = g("press banca 4x10 42,5kg")
igual("récord", [a, b].change(b.items[0], before: b)?.text, "Récord")
let c0 = g("press banca 4x10 37,5kg"); igual("menos", [a, c0].change(c0.items[0], before: c0)?.text, "−2,5 kg")
igual("primera vez", [a].change(a.items[0], before: a) == nil, true)

// rachas
var y = YearState(); let nada: (String) -> Bool? = { _ in nil }
for i in y.metas.indices { y.metas[i].from = nil }
let food = y.metas[2], daily = Meta(id: "x", name: "X", icon: "", color: "")
for d in 1...10 { y.set("x", String(format: "2027-01-%02d", d), true) }
igual("racha", y.streak(daily, today: "2027-01-10", smoke: nada), 10)
igual("hoy sin decir", y.streak(daily, today: "2027-01-11", smoke: nada), 10)
y.set("x", "2027-01-05", false); igual("perdona uno", y.streak(daily, today: "2027-01-10", smoke: nada), 9)
y.set("x", "2027-01-08", false); igual("dos no", y.streak(daily, today: "2027-01-10", smoke: nada), 2 + 2)
igual("hoy no", { y.set("x", "2027-01-11", false); return y.streak(daily, today: "2027-01-11", smoke: nada) }(), 0)
for d in [4, 5, 6, 7, 8, 11, 12, 13, 14, 15] { y.set("food", String(format: "2027-01-%02d", d), true) }
igual("semanas", y.streak(food, today: "2027-01-19", smoke: nada), 2)
igual("días de la semana", y.week(food, of: "2027-01-09", smoke: nada), 5)
y.set("pill:minoxidil", "2027-01-01", true); igual("pastillas a medias", y.done(y.metas[3], "2027-01-01", smoke: nada), nil)
y.set("pill:dutasterida", "2027-01-01", true); igual("pastillas", y.done(y.metas[3], "2027-01-01", smoke: nada), true)
igual("caja", y.pills[0].ends, "2027-04-01")
y.money.done = ["2027-01-04": true, "2027-01-11": true, "2027-01-18": false]
igual("ahorro", y.streak(y.metas[4], today: "2027-01-19", smoke: nada), 2)
igual("medalla que no se pierde", { y.seen = ["x-30"]; y.metas.append(daily); return y.medals(today: "2027-02-20", smoke: nada).first { $0.id == "x-30" }!.got }(), true)
igual("se guarda", try! JSONDecoder().decode(YearState.self, from: JSONEncoder().encode(y)), y)
igual("vacío se lee", try! JSONDecoder().decode(YearState.self, from: Data("{}".utf8)).metas.count, 5)

// deseos: como llegan de la base de datos
let js = """
[{"id":"1","url":"https://www.tienda.es/x","dueno":"a","fecha":null,"ganas":4,"padre":null,"creado":"2026-12-13T21:18:09+00:00","cuando":"reyes","estado":"quiero","imagen":null,"precio":90.0,"tienda":null,"titulo":"Bici","opciones":"","categoria":"Deporte","historial":[["2026-12-13T21:18:09+00:00",100],["2026-12-20T21:18:09+00:00",90.0]],"pendiente":false,"descripcion":"","porque":"","precio_manual":false,"reservado_por":null,"precio_objetivo":null}]
"""
let ds = try! JSONDecoder().decode([Deseo].self, from: Data(js.utf8))
igual("deseo", ds[0].historial.count, 2); igual("bajada", ds[0].senal, .minimo(10)); igual("dominio", ds[0].dominio, "tienda.es")
igual("se guarda el deseo", try! JSONDecoder().decode([Deseo].self, from: JSONEncoder().encode(ds)), ds)
igual("enlace en un texto", Deseo.enlace("Mira esto: https://amzn.eu/d/abc123 me encanta"), "https://amzn.eu/d/abc123")

// lo que ya iba desde diciembre
var z = YearState(); z.startNotes()
igual("pastillas desde el 23, hoy sin marcar", z.streak(z.metas[3], today: "2026-12-28", smoke: nada), 5)
for p in z.pills { z.set("pill:" + p.id, "2026-12-28", true) }
igual("mañana sin marcar", z.streak(z.metas[3], today: "2026-12-29", smoke: nada), 6)
igual("antes del 23 nada", z.done(z.metas[3], "2026-12-22", smoke: nada), nil)
igual("lo demás no cuenta aún", z.active(on: "2026-12-29").map(\.id), ["pills", "money"])
igual("en enero, todo", z.active(on: "2027-01-01").count, 5)
z.set("food", "2026-12-29", true); igual("comer, antes de enero", z.done(z.metas[2], "2026-12-29", smoke: nada), nil)
z.set("pill:minoxidil", "2026-12-29", true, time: "22:14"); igual("hora", z.time("pill:minoxidil", "2026-12-29"), "22:14")
z.set("pill:minoxidil", "2026-12-29", nil); igual("hora fuera", z.time("pill:minoxidil", "2026-12-29"), nil)
igual("fumar en diciembre", z.streak(z.metas[1], today: "2026-12-29", smoke: { _ in true }), 0)

// diario de comidas
func c(_ t: String) -> (meal: Comida, unknown: [String]) { Alimentos.read(t, date: "2027-01-02", time: "14:30") }
func q(_ t: String) -> [String] { c(t).meal.items.map { "\($0.name) \(Int($0.grams))" } }
igual("la tuya", q("he comido 200g de macarrones con tomate y carne picada"), ["Pasta 200", "Tomate frito 80", "Carne picada 80"])
igual("unidades", q("dos huevos y una tostada con aguacate"), ["Huevo 110", "Pan 35", "Aguacate 50"])
igual("platos", q("un plato de lentejas y un yogur"), ["Lentejas 300", "Yogur natural 125"])
igual("gramos", q("150 g de pollo, 80 gr de arroz en crudo y ensalada"), ["Pechuga de pollo 150", "Arroz 80", "Ensalada 150"])
igual("crudo", c("80 g de arroz en crudo").meal.total.kcal.rounded(), 281)
igual("bebidas", q("hamburguesa con patatas fritas y una coca cola zero"), ["Hamburguesa 240", "Patatas fritas 110", "Refresco sin azúcar 330"])
igual("cucharada", q("ensalada con 1 cucharada de aceite"), ["Ensalada 150", "Aceite de oliva 10"])
igual("café con leche", q("café con leche y 4 galletas"), ["Café con leche 180", "Galletas 40"])
igual("monster", q("un monster blanco"), ["Bebida energética sin azúcar 500"])
igual("sin azúcar", q("café solo sin azúcar"), ["Café solo o té 150"])
igual("media", q("media pizza"), ["Pizza 55"])
igual("no lo conoce", c("200 g de seitán").unknown, ["200 g de seitan"])
igual("margen", c("macarrones con tomate").meal.range.contains(c("macarrones con tomate").meal.total.kcal), true)
let obj = Cuerpo(height: 178, born: 2000, sex: "h", aim: "perder", ready: true).target(weight: 80, year: 2027)
print("objetivo:", obj, "| macarrones:", c("200g de macarrones con tomate y carne picada").meal.total, c("200g de macarrones con tomate y carne picada").meal.range)
igual("suma de macros", abs(obj.prot * 4 + obj.carb * 4 + obj.fat * 9 - obj.kcal) < 8, true)
var rep = Set<String>(); for a in Alimentos.all { for w in a.words { if !rep.insert(w).inserted { print("repetida:", w) } } }
for a in Alimentos.all { let k = a.per.prot * 4 + a.per.carb * 4 + a.per.fat * 9 + a.per.fiber * 2; if abs(k - a.per.kcal) > max(22, a.per.kcal * 0.13) && a.kind != "alcohol" { print("no cuadra:", a.name, a.per.kcal, Int(k)) } }

// comida
do {
    var g = FoodState()
    igual("nada raro al empezar", g.deck().contains { Recipes.retired.contains($0.id) }, false)
    igual("muchas donde elegir", g.deck().count >= 100, true)
    igual("las primeras, sencillas", g.deck().prefix(4).allSatisfy { $0.minutes <= 20 && $0.cost <= 2 }, true)
    igual("retiradas que existen", Recipes.retired.allSatisfy { Recipes.by($0) != nil }, true)
    g.vote(Recipes.by("chili")!, .si); igual("lo que te gusta no se va", Recipes.shown(g).contains { $0.id == "chili" }, true)
    g.makeMenu(from: "2027-01-04"); igual("sin desayunos en el menú", g.menu.values.flatMap { $0 }.contains { Recipes.by($0)!.breakfast }, false)
    for r in Recipes.all { igual("receta \(r.id)", r.items.count >= 2 && r.steps.count >= 2 && r.items.allSatisfy { $0.1 > 0 } && r.kcal > r.protein * 4, true) }
    igual("carbonara sin cerdo", { var h = FoodState(); h.never = ["cerdo"]; return Recipes.shown(h).contains { $0.id == "carbonara" } }(), false)
}
igual("ids", Set(Recipes.all.map(\.id)).count, Recipes.all.count)
var f = FoodState(); let first = f.deck().map(\.id)
for r in Recipes.all where r.tags.contains("pescado") { f.vote(r, false) }
for r in Recipes.all.filter({ $0.tags.first == "pollo" }).prefix(3) { f.vote(r, true) }
igual("aprende", f.deck().first!.tags.contains("pollo"), true)
igual("no repite", f.deck().contains { f.liked.contains($0.id) || f.disliked.contains($0.id) }, false)
do {   // la llama solo se enciende al cumplir hoy
    var g = YearState(); let m = g.metas.first { $0.id == "pills" }!
    func toma(_ d: String, _ v: Bool?) { for p in g.pills { g.set("pill:" + p.id, d, v) } }
    for d in 23...27 { toma("2026-12-\(d)", true) }
    let hoy = "2026-12-28"
    igual("racha de ayer", g.streak(m, today: hoy, smoke: nada), 5); igual("apagada", g.lit(m, today: hoy, smoke: nada), false)
    toma(hoy, true)
    igual("racha con hoy", g.streak(m, today: hoy, smoke: nada), 6); igual("encendida", g.lit(m, today: hoy, smoke: nada), true)
    toma(hoy, false)
    igual("si dices que no", g.streak(m, today: hoy, smoke: nada), 0); igual("apagada si no", g.lit(m, today: hoy, smoke: nada), false)
    toma(hoy, nil); g.startNotes(); igual("hoy no se marca solo", g.done(m, hoy, smoke: nada), nil)
    let gym = Meta(id: "x", name: "X", icon: "", color: "", perWeek: 2)
    g.set("x", "2026-12-28", true); g.set("x", "2026-12-29", true)
    igual("semana cumplida", g.lit(gym, today: "2026-12-31", smoke: nada), true)
    let t0 = Date(timeIntervalSince1970: 0); func h(_ x: Double) -> Date { t0.addingTimeInterval(x * 3600) }
    igual("sueño sin repetir", Tramos.total([(h(0), h(3)), (h(1), h(2)), (h(2.5), h(5)), (h(6), h(7))]) / 3600, 6)
}
do {   // al votar, las dos cartas de detrás siguen siendo las mismas y en el mismo orden
    var g = FoodState(), q = g.queue(keeping: [])
    let votos: [FoodState.Voto] = [.si, .no, .guardar, .quiza]
    var vistas: [String] = []
    for i in 0..<30 {
        let top = q[0], detras = Array(q[1...2])
        vistas.append(top); g.vote(Recipes.by(top)!, votos[i % 4])
        q = g.queue(keeping: Array(q.filter { $0 != top }.prefix(2)))
        igual("las de detrás no cambian \(i)", Array(q.prefix(2)), detras)
        igual("sin repetidas \(i)", Set(q).count, q.count)
    }
    igual("una carta por voto", Set(vistas).count, 30)
}
f.never = ["huevo"]; f.makeMenu(from: "2027-01-04")
igual("menú", f.menu.count, 7); igual("sin huevo", f.menu.values.flatMap { $0 }.contains { Recipes.by($0)!.tags.contains("huevo") }, false)
do {
    var x = f; let d = "2027-01-06", antes = x.menu[d]!
    x.swapIdea(d, 0, seed: 3)
    igual("otra idea", x.menu[d]![0] != antes[0] && x.menu[d]![1] == antes[1] && !Recipes.by(x.menu[d]![0])!.tags.contains("huevo"), true)
    x.dropIdea(d, 0); igual("quitar una idea", x.menu[d]!, [antes[1]])
    for k in 0..<7 { let e = Day.add("2027-01-04", days: k); while !(x.menu[e] ?? []).isEmpty { x.dropIdea(e, 0) } }
    igual("sin ideas", x.menu.isEmpty && !x.hasMenu(from: "2027-01-04"), true)
}
igual("variado", Set(f.menu.values.flatMap { $0 }).count >= 7, true)
igual("sin repetir el mismo día", f.menu.values.allSatisfy { Set($0).count == $0.count }, true)
igual("compra", f.shopping(from: "2027-01-04").isEmpty, false)
let fuera = try! JSONDecoder().decode([ComidaFuera].self, from: Data("""
[{"id":"A","rev":1,"date":"2026-12-28","time":"14:30","text":"Pasta","items":[{"id":"x","name":"Pasta","grams":220,"macros":{"kcal":341,"prot":12,"carb":66,"fat":2.2,"fiber":4},"exact":false,"raw":false}]}]
""".utf8))
var mm: [Comida] = [], hh: [String: Int] = [:]
igual("recoge", Buzon.juntar(fuera, en: &mm, hechas: &hh), 1); igual("no repite comida", Buzon.juntar(fuera, en: &mm, hechas: &hh), 0)
mm = []; _ = Buzon.juntar(fuera, en: &mm, hechas: &hh); igual("borrada en la app no vuelve", mm.count, 0)
var f2 = fuera; f2[0].rev = 2; f2[0].text = "Pasta corregida"; _ = Buzon.juntar(f2, en: &mm, hechas: &hh); igual("corrige", mm.first?.text, "Pasta corregida")
f2[0].rev = 3; f2[0].borrada = true; _ = Buzon.juntar(f2, en: &mm, hechas: &hh); igual("borra", mm.count, 0)
print(Recipes.all.count, "recetas; primeras:", first.prefix(5)); print("semana:", f.menu.sorted { $0.key < $1.key }.map(\.value), f.cost(from: "2027-01-04"))
// envases del código de barras
func en(_ t: String?, _ c: Double? = nil, _ u: String? = nil, _ r: Double? = nil, _ tr: String? = nil) -> String { let e = Envase.leer(texto: t, cantidad: c, unidad: u, racion: r, textoRacion: tr, unidadRacion: nil); return "\(Int(e.normal))\(e.ml ? "ml" : "g") " + e.opciones.map { "\($0.nombre) \(Int($0.cantidad))" }.joined(separator: ", ") }
igual("monster", en("500ml", 500, "ml", 500, "500 ml"), "500ml Entero 500, Medio 250")
igual("monster l", en("0,5 l", 500, "ml", 500, "500 ml"), "500ml Entero 500, Medio 250")
igual("pack de latas", en("6 x 33 cl", 1980, "ml"), "330ml Entero 330, Medio 165")
igual("botella", en("2 L", 2000, "ml", 250, "250 ml"), "250ml Entero 2000, Medio 1000, Ración 250")
igual("galletas", en("400 g", 400, "g", 30, "30 g"), "30g Entero 400, Medio 200, Ración 30")
igual("yogur", en("4 x 125 g", 500, "g"), "125g Entero 125, Medio 62")
igual("sin datos", en(nil), "100g ")
igual("sin texto", en(nil, 330, "ml"), "330ml Entero 330, Medio 165")
igual("bocado antiguo", try! JSONDecoder().decode(Bocado.self, from: Data(#"{"id":"a","name":"Pan","grams":50,"macros":{"kcal":1,"prot":0,"carb":0,"fat":0,"fiber":0},"exact":true,"raw":false}"#.utf8)).unidad, "g")
// ejercicios y rutinas
for x in Ejercicios.all where !x.timed {
    let w = g("\(x.name) 3x10 con 20 kg"); igual("se entiende \(x.name)", w.items.map(\.name), [x.name])
}
igual("sin repetidos", Set(Ejercicios.all.map(\.name)).count, Ejercicios.all.count)
igual("pasos", Ejercicios.all.allSatisfy { $0.steps.count >= 3 && !$0.tip.isEmpty && !$0.main.isEmpty }, true)
for z in Musculo.zonas { for s in ["gimnasio", "mancuernas", "casa"] { for m in [30, 45, 60] {
    let l = Rutina.hacer([z], minutos: m, sitio: s)
    if s == "gimnasio" { igual("rutina \(z) \(m)", l.count >= 2, true) }
    igual("sin repetir \(z) \(s)", Set(l.map(\.name)).count, l.count)
    igual("cabe \(z) \(s)", l.allSatisfy { Rutina.cabe($0.ejercicio!, s) }, true)
} } }
let pe = Rutina.hacer([.pecho, .triceps], minutos: 45, sitio: "gimnasio"); igual("pecho y tríceps", pe.count >= 4, true); igual("empieza por el básico", pe[0].ejercicio!.level, 1)
print("pecho y tríceps:", pe.map(\.name)); print("espalda y bíceps:", Rutina.hacer([.espalda, .biceps], minutos: 60, sitio: "gimnasio").map(\.name)); print("pierna:", Rutina.hacer([.cuadriceps, .femoral, .gluteo, .gemelos], minutos: 60, sitio: "gimnasio").map(\.name)); print("casa:", Rutina.hacer([.pecho, .abdomen], minutos: 30, sitio: "casa").map(\.name))
let bank = Ejercicios.by("Press banca")!
igual("sube peso", Rutina.propuesta(bank, [g("press banca 4x10 con 40 kg")]), 42.5); igual("mismo peso", Rutina.propuesta(bank, [g("press banca 4x8 con 40 kg")]), 40.0); igual("sin historial", Rutina.propuesta(bank, []), 0.0)
var hp = g("press banca 4x10 con 40 kg"); hp.date = "2027-01-04"
igual("series", Ejercicios.series([hp])[.triceps], 2.0)
var ec = EnCurso(pe, start: Date(timeIntervalSince1970: 1_800_000_000)); igual("vacío no se guarda", ec.workout(weight: 75, end: Date(timeIntervalSince1970: 1_800_003_000)) == nil, true)
ec.blocks[0].filas[0] = .init(kg: 40, reps: 10, done: true); ec.blocks[0].filas[1] = .init(kg: 50, reps: 6, done: true)
let ew = ec.workout(weight: 75, end: Date(timeIntervalSince1970: 1_800_000_900))!
igual("volumen por series", ew.volume, 700.0); igual("mejor serie", ew.items[0].best, 60.0); igual("minutos", ew.minutes, 15.0); igual("texto se vuelve a entender", g(ew.text).items.map(\.name), [pe[0].name])
igual("entreno olvidado", ec.workout(weight: 75, end: Date(timeIntervalSince1970: 1_800_090_000))!.minutes, 20.0)
igual("ejercicio antiguo", try! JSONDecoder().decode(Exercise.self, from: Data(#"{"id":"a","name":"Remo","muscle":"Espalda","sets":3,"reps":10,"kg":40,"minutes":0,"km":0}"#.utf8)).volume, 1200.0)
// perfil
let ella = Cuerpo(height: 165, born: 2002, sex: "m", aim: "ganar", ready: true), el = Cuerpo(height: 180, born: 1995, sex: "h", aim: "perder", ready: true)
let te = ella.target(weight: 56, year: 2027), tl = el.target(weight: 92, year: 2027)
print("ella, ganar:", te, ella.weekly(weight: 56, year: 2027), "| él, perder:", tl, el.weekly(weight: 92, year: 2027))
igual("ella come más de lo que gasta", te.kcal > ella.spend(56, year: 2027), true); igual("él menos", tl.kcal < el.spend(92, year: 2027), true)
igual("pierde menos del 1 %", el.weekly(weight: 92, year: 2027) > -0.92, true)
for aim in ["perder", "recomponer", "mantener", "ganar"] { for pace in ["suave", "normal", "rapido"] { for sex in ["h", "m"] { for w in stride(from: 42.0, through: 170, by: 16) { for h in [145.0, 170, 200] { for c in ["mas", "menos", "equilibrado"] { for born in [1945, 1990, 2011] {
    let b = Cuerpo(height: h, born: born, sex: sex, aim: aim, pace: pace, carbs: c), m = b.target(weight: w, year: 2027)
    if m.kcal < b.resting(w, year: 2027) - 6 || m.carb < 0 || m.fat < 20 || abs(m.prot * 4 + m.carb * 4 + m.fat * 9 - m.kcal) > 8 || b.weekly(weight: w, year: 2027) < -w * 0.0101 { fallos += 1; print("FALLO objetivo", b.aim, pace, sex, w, h, c, m) }
    if born == 2011 && m.kcal < b.spend(w, year: 2027) - 6 { fallos += 1; print("FALLO menor en déficit") }
} } } } } } }
igual("sin déficit con peso bajo", Cuerpo(height: 170, aim: "perder").realAim(50, year: 2027), "mantener")
igual("sin déficit embarazada", Cuerpo(sex: "m", aim: "perder", pregnant: true).realAim(70, year: 2027), "mantener")
igual("a mano", Cuerpo(kcal: 2500).target(weight: 75, year: 2027).kcal, 2500.0)
igual("perfil antiguo", try! JSONDecoder().decode(Cuerpo.self, from: Data(#"{"height":180,"born":1999,"sex":"h","aim":"perder","ready":true}"#.utf8)), Cuerpo(height: 180, born: 1999, sex: "h", aim: "perder", ready: true))
// gasto medido: come 2500 y pierde medio kilo por semana -> gasta unas 3050
var gy = YearState(); gy.body = Cuerpo(height: 180, born: 1997, activity: "activo"); gy.weight = 80
for k in 0..<21 { let d = Day.add("2027-02-21", days: -k); gy.weights[d] = 80 + Double(k) * 0.5 / 7 + (k % 2 == 0 ? 0.3 : -0.3); gy.meals.append(Comida(date: d, time: "14:00", text: "", items: [Bocado(name: "x", grams: 1, macros: Macros(kcal: 2500, prot: 1, carb: 1, fat: 1, fiber: 1), exact: true)])) }
print("gasto real:", gy.realSpend("2027-02-21") ?? 0, "fórmula:", gy.body.spend(80, year: 2027)); igual("gasto real", abs((gy.realSpend("2027-02-21") ?? 0) - 3050) < 90, true)
gy.meals.removeLast(12); igual("sin datos no inventa", gy.realSpend("2027-02-21") == nil, true)
igual("objetivo llega a las recetas", gy.food.aim, "mantener")
// planes: ninguna rutina vacía ni pasada de tiempo, y respeta molestias
for days in 1...6 { for lv in ["nuevo", "medio", "avanzado"] { for st in ["musculo", "fuerza", "salud"] { for mi in [30, 45, 60, 90] { for pl in ["gimnasio", "mancuernas", "casa"] {
    let b = Cuerpo(level: lv, style: st, days: days, place: pl, focus: [.gluteo], avoid: ["rodilla", "espalda", "hombro"])
    igual("días \(days)", b.week.count, days)
    for s in b.week {
        let l = Rutina.hacer(s.zones, minutos: mi, sitio: pl, cuerpo: b)
        if l.count < 2 || Rutina.minutosDe(l) > mi + 6 || l.contains(where: { !b.fits($0.ejercicio!) }) { fallos += 1; print("FALLO plan", days, lv, st, mi, pl, s.name, l.map { "\($0.name) \($0.sets)" }, Rutina.minutosDe(l)) }
    }
} } } } }
for b in [Cuerpo(level: "nuevo", days: 3), Cuerpo(level: "nuevo", days: 3, place: "casa"), Cuerpo(level: "medio", style: "fuerza", days: 4), Cuerpo(level: "avanzado", days: 5, focus: [.gluteo])] { for s in b.week.prefix(3) { print(b.level, b.style, s.name, Rutina.hacer(s.zones, minutos: 60, sitio: b.place, cuerpo: b).map { "\($0.name) \($0.sets)x\($0.lo)-\($0.hi)" }) } }
var gw = YearState(); gw.body.days = 4; gw.workouts = [hp]
igual("semana", gw.gymWeek("2027-01-05").done, [true, false, false, false]); igual("toca pierna", gw.gymWeek("2027-01-05").next, 1)
// dietas y lo que no se come: por ingredientes
for (diet, bad) in [("vegana", ["pollo", "huevo", "queso", "leche ", "atún", "jamón", "yogur", "gambas", "carne", "bacon", "parmesano"]), ("vegetariana", ["pollo", "atún", "jamón", "gambas", "carne", "bacon", "salchichas"])] {
    var fv = FoodState(); fv.diet = diet; let l = Recipes.shown(fv); print(diet, l.count, "recetas")
    for r in l { for i in r.items { let n = i.0.lowercased() + " "; if bad.contains(where: n.contains) && !n.contains("coco") && !n.contains("soja") && !n.contains("cacahuete") { fallos += 1; print("FALLO \(diet):", r.id, i.0) } } }
    igual("menú \(diet)", { fv.makeMenu(from: "2027-01-04"); return fv.menu.count }(), 7)
}
var fg = FoodState(); fg.never = ["gluten", "huevo", "lacteo"]; for r in Recipes.shown(fg) { for i in r.items where i.0.lowercased().hasPrefix("pan ") || i.0 == "Pasta" || i.0 == "Huevo" || i.0.contains("ueso") || i.0.contains("ogur") { fallos += 1; print("FALLO alergia:", r.id, i.0) } }
var fa = FoodState(); fa.aim = "perder"; let da = fa.deck().prefix(4).map(\.id); fa.aim = "ganar"; print("perder:", da, "ganar:", fa.deck().prefix(4).map(\.id)); igual("orden distinto", da == fa.deck().prefix(4).map(\.id), false)
igual("ración ella y él", Recipes.by("arroz-pollo")!.portion(te) < Recipes.by("arroz-pollo")!.portion(Macros(kcal: 3200, prot: 1, carb: 1, fat: 1, fiber: 1)), true)
igual("consejo vegano", Consejos.day([c("arroz con tomate").meal, c("ensalada").meal], target: te, closed: true, body: ella, diet: "vegana").contains { $0.text.contains("huevos") || $0.text.contains("atún") }, false)
print(gw.resumenIA("2027-01-05"))
// la IA
let ia = try! JSONDecoder().decode(RespuestaIA.self, from: Data(#"{"alimentos":[{"nombre":"Pringles Sour Cream","cantidad":20,"unidad":"g","exacto":true,"kcal":106,"proteina":1.2,"hidratos":10.4,"grasa":6.8,"fibra":0.7,"dia":0},{"nombre":"Cerveza","cantidad":660,"unidad":"ml","exacto":true,"kcal":280,"proteina":2.6,"hidratos":22,"grasa":0,"fibra":0,"dia":-1}],"preguntas":[],"nota":"","hora":""}"#.utf8))
let ic = IAComida.comidas(ia.alimentos.map { ($0.bocado, $0.dia) }, texto: "x", dia: "2027-01-01", hora: "17:00")
igual("ia por días", ic.map(\.date), ["2027-01-01", "2026-12-31"]); igual("ia ml", ic[1].items[0].unidad, "ml"); igual("hora", IAComida.horaValida("7:5"), "07:05"); igual("hora mala", IAComida.horaValida("25:00"), nil)
print(fallos == 0 ? "Pruebas: todo bien" : "Pruebas: \(fallos) fallos"); exit(fallos == 0 ? 0 : 1)
