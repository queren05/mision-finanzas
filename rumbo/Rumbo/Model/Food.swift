import Foundation

// MARK: - Comer sano: recetas, gustos, menú y compra

struct Recipe: Identifiable, Hashable {
    var id: String
    var name: String
    var emoji: String
    var minutes: Int
    /// por ración, aproximado
    var cost: Double
    var kcal: Int
    var protein: Int
    /// 1…3
    var filling: Int
    var tags: [String]
    /// cantidad por persona
    var items: [(String, Double, String)]
    var steps: [String]
    /// desayunos y meriendas: no entran en el menú de comidas y cenas
    var breakfast: Bool { tags.first == "avena" || tags.first == "desayuno" }
    static func == (a: Recipe, b: Recipe) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
    /// una ración, para el diario (hidratos y grasa, repartidos como en un plato normal)
    var bite: Bocado {
        let rest = max(0, Double(kcal) - Double(protein) * 4)
        return Bocado(name: name, grams: 400, macros: Macros(kcal: Double(kcal), prot: Double(protein), carb: rest * 0.6 / 4, fat: rest * 0.4 / 9, fiber: tags.contains("legumbre") ? 12 : 5))
    }
}

extension Recipe {
    /// lo que lleva de verdad, mirando los ingredientes (las etiquetas son solo el tipo de plato)
    var lleva: Set<String> { Recipes.contiene[id] ?? Set(tags) }
    /// raciones para ti: una comida es más o menos un tercio del día
    func portion(_ t: Macros) -> Double { min(max((t.kcal * 0.33 / Double(max(kcal, 1)) * 4).rounded() / 4, 0.75), 1.75) }
}

struct FoodState: Codable, Hashable {
    var liked: [String] = []
    var disliked: [String] = []
    /// guardadas (también gustan) y «quizá»: vuelven a salir al final
    var saved: [String] = []
    var maybe: [String] = []
    /// lo que no comes (etiquetas)
    var never: [String] = []
    /// día → [comida, cena]
    var menu: [String: [String]] = [:]
    var bought: [String] = []
    var people: Int = 1
    /// "", pescetariana, vegetariana, vegana
    var diet: String = ""
    /// lo mismo que en el perfil, para ordenar los platos
    var aim: String = ""

    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ k: CodingKeys, _ def: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? def }
        liked = v(.liked, []); disliked = v(.disliked, []); saved = v(.saved, []); maybe = v(.maybe, []); never = v(.never, []); menu = v(.menu, [:]); bought = v(.bought, []); people = v(.people, 1); diet = v(.diet, ""); aim = v(.aim, "")
    }

    func allowed(_ r: Recipe) -> Bool {
        let l = r.lleva, out: Set<String> = diet == "vegana" ? ["pollo", "cerdo", "ternera", "pescado", "marisco", "huevo", "lacteo"] : diet == "vegetariana" ? ["pollo", "cerdo", "ternera", "pescado", "marisco"] : diet == "pescetariana" ? ["pollo", "cerdo", "ternera"] : []
        return l.isDisjoint(with: out) && !never.contains(where: l.contains)
    }

    /// lo que te tira cada etiqueta, de -1 a 1, según lo que has ido eligiendo
    private var taste: [String: Double] {
        var like: [String: Double] = [:], n: [String: Double] = [:]
        for (ids, v) in [(liked, 1.0), (disliked, -1.0)] {
            for id in ids { for t in Recipes.by(id)?.tags ?? [] { like[t, default: 0] += v; n[t, default: 0] += 1 } }
        }
        return like.reduce(into: [:]) { $0[$1.key] = $1.value / ((n[$1.key] ?? 0) + 1.5) }
    }
    /// cuánto encaja cada receta (y, a igualdad, lo que sacia y es barato, rápido y sencillo)
    func scores() -> [String: Double] {
        let t = taste
        var out: [String: Double] = [:]
        for r in Recipes.all {
            var v: Double = 0
            for x in r.tags { v += t[x] ?? 0 }
            v = v / Double(max(r.tags.count, 1)) * 3
            v += Double(r.filling) * 0.12
            v -= r.cost * 0.12
            v -= Double(r.minutes) * 0.014
            v -= Double(r.items.count) * 0.06
            if r.breakfast { v -= 0.35 }
            // proteína por caloría si quieres perder; más energía si quieres ganar
            let dense = Double(r.protein) * 4 / Double(max(r.kcal, 1))
            if aim == "perder" || aim == "recomponer" { v += (dense - 0.25) * 3 + Double(r.filling - 2) * 0.12 - Double(r.kcal - 500) / 1000 } else if aim == "ganar" { v += (dense - 0.25) * 2 + Double(r.kcal - 500) / 500 }
            out[r.id] = v
        }
        return out
    }

    /// las que faltan por ver, de más a menos probable que te gusten; cada cinco va una distinta, para descubrir cosas
    func deck() -> [Recipe] {
        let sc = scores()
        var top = Recipes.shown(self).filter { !liked.contains($0.id) && !disliked.contains($0.id) }
        top.sort { a, b in
            let x = sc[a.id] ?? 0, y = sc[b.id] ?? 0
            return x != y ? x > y : a.id < b.id
        }
        var out: [Recipe] = []
        let later = top.filter { maybe.contains($0.id) }
        top.removeAll { maybe.contains($0.id) }
        while !top.isEmpty { out.append(out.count % 5 == 4 ? top.removeLast() : top.removeFirst()) }
        return out + later.sorted { (maybe.firstIndex(of: $0.id) ?? 0) < (maybe.firstIndex(of: $1.id) ?? 0) }
    }

    /// el mazo, dejando delante y en su orden las cartas que ya se están viendo
    func queue(keeping seen: [String]) -> [String] {
        let all = deck().map(\.id), front = seen.filter(all.contains)
        return front + all.filter { !front.contains($0) }
    }

    enum Voto { case si, no, guardar, quiza }
    mutating func vote(_ r: Recipe, _ v: Voto) {
        forget(r.id)
        switch v {
        case .si: liked.append(r.id)
        case .no: disliked.append(r.id)
        case .guardar: saved.append(r.id); liked.append(r.id)
        case .quiza: maybe.append(r.id)
        }
    }
    mutating func forget(_ id: String) { liked.removeAll { $0 == id }; disliked.removeAll { $0 == id }; saved.removeAll { $0 == id }; maybe.removeAll { $0 == id } }
    mutating func vote(_ r: Recipe, _ yes: Bool) {
        liked.removeAll { $0 == r.id }; disliked.removeAll { $0 == r.id }
        if yes { liked.append(r.id) } else { disliked.append(r.id) }
    }

    /// siete días de comida y cena, variados: legumbre y pescado dos veces por semana como poco, si te gustan
    mutating func makeMenu(from monday: String, seed: Int = 0) {
        let sc = scores()
        func base(_ r: Recipe) -> Double { sc[r.id] ?? 0 }
        var pool = Recipes.shown(self).filter { liked.contains($0.id) && !$0.breakfast }
        if pool.count < 8 {
            let more = Recipes.shown(self).filter { !$0.breakfast && !liked.contains($0.id) && !disliked.contains($0.id) }.sorted { base($0) > base($1) }
            pool += more.prefix(14 - pool.count)
        }
        guard !pool.isEmpty else { return }
        var used: [String: Int] = [:], kinds: [String: Int] = [:], prev: [String] = []
        for k in 0..<7 {
            let d = Day.add(monday, days: k)
            var day: [String] = []
            for slot in 0..<2 {
                func value(_ r: Recipe) -> Double {
                    let kind = r.tags.first ?? "", times = kinds[kind] ?? 0
                    var v = base(r)
                    v -= Double(used[r.id] ?? 0) * 4
                    if day.contains(r.id) || prev.contains(r.id) { v -= 6 }
                    v -= Double(times) * 0.9
                    if (kind == "legumbre" || kind == "pescado") && times < 2 { v += 1.1 }
                    if slot == 1 {
                        v += r.kcal > 540 ? -0.8 : 0.3
                        if r.tags.contains("legumbre") { v -= 1.2 }
                    }
                    // algo de azar, distinto cada vez que se rehace
                    var h = 7
                    for u in "\(r.id)\(d)\(slot)\(seed)".unicodeScalars { h = (h * 31 + Int(u.value)) % 9973 }
                    return v + Double(h) / 9973 * 0.8
                }
                var best: (Recipe, Double)? = nil
                for r in pool { let v = value(r); if best == nil || v > best!.1 { best = (r, v) } }
                guard let r = best?.0 else { continue }
                used[r.id, default: 0] += 1; kinds[r.tags.first ?? "", default: 0] += 1; day.append(r.id)
            }
            menu[d] = day; prev = day
        }
        bought = []
    }

    func hasMenu(from monday: String) -> Bool { (0..<7).contains { !(menu[Day.add(monday, days: $0)] ?? []).isEmpty } }
    mutating func clearMenu(from monday: String) { for k in 0..<7 { menu[Day.add(monday, days: k)] = nil }; bought = [] }
    mutating func dropIdea(_ d: String, _ i: Int) {
        guard var l = menu[d], l.indices.contains(i) else { return }
        l.remove(at: i); menu[d] = l
        let m = YearState.monday(d)
        if !hasMenu(from: m) { clearMenu(from: m) }
    }
    /// otro plato que no esté ya esa semana, entre los que más le van
    mutating func swapIdea(_ d: String, _ i: Int, seed: Int) {
        guard var l = menu[d], l.indices.contains(i) else { return }
        let m = YearState.monday(d), used = Set((0..<7).flatMap { menu[Day.add(m, days: $0)] ?? [] }), sc = scores()
        let pool = Recipes.shown(self).filter { !$0.breakfast && !used.contains($0.id) && !disliked.contains($0.id) }
            .sorted { let x = sc[$0.id] ?? 0, y = sc[$1.id] ?? 0; return x != y ? x > y : $0.id < $1.id }.prefix(15)
        guard !pool.isEmpty else { return }
        l[i] = pool[seed % pool.count].id; menu[d] = l
    }

    /// lo que hay que comprar para esa semana
    func shopping(from monday: String) -> [(name: String, qty: Double, unit: String)] {
        var m: [String: Double] = [:]
        for k in 0..<7 {
            for id in menu[Day.add(monday, days: k)] ?? [] {
                for i in Recipes.by(id)?.items ?? [] { m[i.0 + "|" + i.2, default: 0] += i.1 * Double(people) }
            }
        }
        var out: [(name: String, qty: Double, unit: String)] = []
        for (k, v) in m { let p = k.split(separator: "|"); out.append((String(p[0]), v, String(p[1]))) }
        return out.sorted { $0.name < $1.name }
    }
    func cost(from monday: String) -> Double {
        var c = 0.0
        for k in 0..<7 { for id in menu[Day.add(monday, days: k)] ?? [] { c += Recipes.by(id)?.cost ?? 0 } }
        return c * Double(people)
    }
}

enum Recipes {
    static func by(_ id: String) -> Recipe? { index[id] }
    private static let index = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    fileprivate static let contiene: [String: Set<String>] = {
        let words: [(String, [String])] = [
            ("pollo", ["pollo", "pavo"]), ("cerdo", ["jamon", "bacon", "chorizo", "lomo", "cerdo", "panceta", "fuet", "mixta"]), ("ternera", ["ternera", "carne picada"]), ("pescado", ["atun", "salmon", "merluza", "bacalao", "sardina", "caballa", "pescado", "anchoa"]),
            ("marisco", ["gamba", "mejillon", "calamar", "langostino", "marisco"]), ("huevo", ["huevo", "ensaladilla", "mayonesa"]), ("lacteo", ["queso", "leche", "yogur", "mozzarella", "nata", "parmesano", "mantequilla", "feta", "requeson", "pure de patata en copos"]),
            ("gluten", ["pan ", "pasta", "macarron", "espagueti", "tortilla de trigo", "harina", "cuscus", "fideos", "avena", "salsa de soja", "galleta", "pizza", "noodles"]), ("legumbre", ["lenteja", "garbanzo", "alubia", "judias blancas", "tofu", "soja", "guisante", "hummus"]),
            ("frutos secos", ["cacahuete", "nuez", "nueces", "almendra", "anacardo", "pesto", "avellana", "frutos secos"]), ("setas", ["champi", "seta"]), ("picante", ["guindilla", "chile", "cayena"])]
        return Dictionary(uniqueKeysWithValues: all.map { r in
            var out = Set(r.tags)
            for i in r.items {
                let n = i.0.folding(options: .diacriticInsensitive, locale: nil).lowercased() + " "
                // «leche de coco» y las bebidas vegetales no son lácteos
                for (t, l) in words where l.contains(where: n.contains) && !(t == "lacteo" && (n.contains("coco") || n.contains("soja") || n.contains("vegetal") || n.contains("cacahuete"))) { out.insert(t) }
            }
            return (r.id, out)
        })
    }()
    /// lo que se puede marcar como «no como»
    static let never: [(tag: String, name: String)] = [("pescado", "Pescado"), ("marisco", "Marisco"), ("cerdo", "Cerdo"), ("ternera", "Ternera"), ("pollo", "Pollo y pavo"), ("huevo", "Huevo"), ("lacteo", "Lácteos"), ("gluten", "Gluten"), ("legumbre", "Legumbre"), ("frutos secos", "Frutos secos"), ("picante", "Picante"), ("setas", "Setas")]

    // la primera etiqueta es el tipo de plato (para variar)
    static let all: [Recipe] = diario + otras + sinCarne
    /// ya no se proponen (demasiado elaboradas o raras), salvo que te gusten
    static let retired: Set<String> = ["alubias-pavo", "hummus-plato", "calabacin-relleno", "bacalao-garbanzos", "tofu-wok", "quinoa", "shakshuka", "chili", "burrito-cerdo", "poke-atun", "crema-calabacin", "sardinas-tostada", "pasta-pesto"]
    /// las que se enseñan
    static func shown(_ f: FoodState) -> [Recipe] { all.filter { f.allowed($0) && (!retired.contains($0.id) || f.liked.contains($0.id)) } }
    /// para quien no come carne (sin huevo ni leche)
    private static let sinCarne: [Recipe] = [
        r("tofu-salteado", "Tofu salteado con arroz y brócoli", "🥦", 20, 2.0, 540, 29, 3, "tofu arroz verdura", "Tofu firme:180:g,Arroz:70:g,Brócoli:150:g,Ajo:1:ud,Salsa de soja:15:ml", "Cuece el arroz 15 minutos.|Seca el tofu, córtalo en dados y dóralo a fuego fuerte.|Añade el brócoli y el ajo cinco minutos.|Echa la soja y sirve con el arroz."),
        r("bolonesa-soja", "Pasta con boloñesa de soja", "🍝", 25, 1.3, 560, 36, 3, "pasta legumbre", "Pasta:80:g,Soja texturizada:40:g,Tomate triturado:150:g,Cebolla:0.5:ud,Ajo:1:ud", "Remoja la soja 10 minutos en agua caliente y escúrrela.|Sofríe la cebolla y el ajo, añade la soja y dórala.|Echa el tomate, 10 minutos a fuego medio.|Mezcla con la pasta cocida."),
        r("curry-garbanzos", "Curry de garbanzos con arroz", "🍛", 20, 1.4, 570, 19, 3, "legumbre arroz picante", "Garbanzos cocidos:200:g,Arroz:60:g,Tomate triturado:120:g,Leche de coco:60:ml,Cebolla:0.5:ud", "Cuece el arroz.|Sofríe la cebolla con una cucharadita de curry.|Añade tomate, garbanzos y leche de coco, 10 minutos.|Sirve con el arroz."),
        r("lentejas-arroz", "Ensalada de lentejas y arroz", "🥗", 10, 1.1, 480, 22, 3, "legumbre arroz fria rapida", "Lentejas cocidas:200:g,Arroz cocido:120:g,Tomate:1:ud,Pimiento verde:0.5:ud,Cebolla:0.25:ud", "Escurre y enjuaga las lentejas.|Pica la verdura pequeña.|Mezcla con el arroz y aliña con aceite, vinagre y sal."),
        r("revuelto-tofu", "Revuelto de tofu con tostadas", "🍞", 12, 1.6, 420, 28, 3, "tofu rapida", "Tofu firme:180:g,Pan integral:60:g,Tomate:1:ud,Ajo:1:ud", "Desmenuza el tofu con un tenedor.|Dóralo con el ajo, sal y una pizca de cúrcuma.|Añade el tomate picado dos minutos.|Sirve sobre el pan tostado."),
        r("fajitas-alubias", "Fajitas de alubias", "🌯", 15, 1.5, 520, 21, 3, "legumbre verdura rapida", "Tortilla de trigo:2:ud,Alubias rojas cocidas:180:g,Pimiento rojo:0.5:ud,Cebolla:0.5:ud,Aguacate:0.25:ud", "Saltea la cebolla y el pimiento en tiras.|Añade las alubias y aplasta la mitad.|Calienta las tortillas y rellena con el aguacate."),
        r("soja-verduras", "Soja salteada con verduras y patata", "🥔", 25, 1.3, 460, 33, 3, "legumbre patata verdura", "Soja texturizada:50:g,Patata:200:g,Calabacín:0.5:ud,Zanahoria:1:ud,Ajo:1:ud", "Remoja la soja 10 minutos y escúrrela bien.|Cuece la patata en dados.|Dora la soja con el ajo y añade la verdura.|Junta todo y rectifica de sal."),
        r("avena-soja", "Avena con bebida de soja y plátano", "🥣", 6, 0.8, 430, 19, 3, "desayuno avena rapida", "Avena:60:g,Bebida de soja:300:ml,Plátano:0.5:ud,Crema de cacahuete:10:g", "Calienta la avena con la bebida de soja cinco minutos.|Pon encima el plátano y la crema de cacahuete."),
    ]
    // comida de todos los días; kcal, proteína y precio, sumando los ingredientes
    private static let diario: [Recipe] = [
        r("arroz-pollo", "Arroz con pollo", "🍗", 20, 1.4, 530, 40, 3, "pollo arroz", "Pechuga de pollo:150:g,Arroz:75:g,Ajo:1:ud", "Cuece el arroz 15 minutos.|Corta el pollo en trozos y dóralo con el ajo, sal y pimienta.|Mézclalo todo."),
        r("pollo-tomate", "Pollo en salsa de tomate con arroz", "🍅", 25, 1.7, 600, 41, 3, "pollo arroz", "Pechuga de pollo:150:g,Tomate frito:120:g,Cebolla:0.5:ud,Arroz:65:g", "Pon a cocer el arroz.|Dora el pollo en trozos con la cebolla.|Añade el tomate y 8 minutos a fuego suave."),
        r("pollo-ensalada", "Pollo a la plancha con ensalada", "🥗", 12, 2.3, 450, 47, 2, "pollo verdura rapida", "Pechuga de pollo:170:g,Lechuga:100:g,Tomate:1:ud,Maíz:40:g,Pan integral:40:g", "Pollo a la plancha, 4 minutos por lado.|Aliña la lechuga, el tomate y el maíz.|Con un trozo de pan."),
        r("pollo-patata", "Pollo a la plancha con patata", "🥔", 15, 1.7, 460, 42, 3, "pollo patata rapida", "Pechuga de pollo:160:g,Patata:250:g", "Patata en trozos con sal y aceite, 8 minutos al microondas tapada.|Pollo a la plancha.|Dora la patata en la misma sartén 3 minutos."),
        r("pollo-limon", "Pollo al limón con arroz", "🍋", 20, 1.6, 520, 40, 3, "pollo arroz", "Pechuga de pollo:150:g,Limón:1:ud,Ajo:1:ud,Arroz:70:g", "Cuece el arroz.|Dora el pollo en tiras con el ajo.|Echa el zumo de limón y 2 minutos más."),
        r("pollo-ajillo", "Pollo al ajillo", "🧄", 30, 1.5, 560, 37, 3, "pollo patata", "Contramuslo de pollo:180:g,Ajo:4:ud,Patata:200:g", "Dora el pollo por todos los lados.|Añade los ajos y medio vaso de agua o vino, 15 minutos.|Con patata cocida al microondas."),
        r("pollo-empanado", "Pollo empanado al horno", "🍗", 25, 2.0, 400, 45, 3, "pollo horno", "Pechuga de pollo:160:g,Pan rallado:30:g,Huevo:0.5:ud,Lechuga:80:g,Tomate:1:ud", "Pasa el pollo por huevo y pan rallado.|Horno o freidora de aire a 200 °C, 15 minutos.|Con ensalada."),
        r("pollo-verduras", "Salteado de pollo y verduras", "🥦", 18, 1.9, 370, 43, 2, "pollo verdura rapida", "Pechuga de pollo:160:g,Verdura congelada:250:g,Salsa de soja:10:ml", "Dora el pollo en tiras y sácalo.|Saltea la verdura congelada a fuego fuerte 8 minutos.|Junta todo con la soja."),
        r("pollo-pasta", "Pasta con pollo y tomate", "🍝", 18, 1.3, 540, 39, 3, "pollo pasta rapida", "Pechuga de pollo:120:g,Pasta:80:g,Tomate frito:100:g", "Cuece la pasta.|Dora el pollo en trozos pequeños.|Añade el tomate, la pasta y orégano."),
        r("pollo-champinones", "Pollo con champiñones", "🍄", 20, 2.2, 540, 48, 3, "pollo setas arroz", "Pechuga de pollo:150:g,Champiñones:150:g,Ajo:1:ud,Queso batido:60:g,Arroz:60:g", "Cuece el arroz.|Dora el pollo y después los champiñones con el ajo.|Fuera del fuego, mezcla el queso batido."),
        r("wrap-pollo", "Wrap de pollo", "🌯", 12, 1.8, 590, 40, 2, "pollo rapida", "Pechuga de pollo:120:g,Tortilla de trigo:2:ud,Lechuga:40:g,Tomate:0.5:ud,Yogur natural:40:g", "Pollo en tiras a la plancha.|Mezcla el yogur con limón, ajo y sal.|Rellena las tortillas y enrolla."),
        r("quesadilla-pollo", "Quesadilla de pollo y queso", "🧀", 10, 1.8, 590, 35, 3, "pollo lacteo rapida", "Tortilla de trigo:2:ud,Pollo cocido en lonchas:80:g,Queso rallado:35:g,Tomate:0.5:ud", "Pon el pollo y el queso entre las dos tortillas.|Sartén tapada, 3 minutos por lado.|Con tomate aliñado."),
        r("sandwich-pollo", "Sándwich de pollo", "🥪", 8, 1.5, 310, 28, 2, "pollo fria rapida", "Pan de molde integral:80:g,Pollo cocido en lonchas:80:g,Lechuga:30:g,Tomate:0.5:ud,Queso batido:30:g,Mostaza:5:g", "Tuesta el pan.|Unta el queso batido con mostaza.|Pollo, lechuga y tomate."),
        r("pavo-judias", "Pavo a la plancha con judías verdes", "🫛", 15, 2.1, 420, 43, 2, "pollo verdura patata rapida", "Filete de pavo:160:g,Judías verdes congeladas:200:g,Patata:120:g,Ajo:1:ud", "Cuece las judías y la patata 12 minutos.|Pavo a la plancha.|Aliña con ajo dorado en aceite."),
        r("cuscus-pollo", "Cuscús con pollo y verduras", "🍲", 15, 1.6, 540, 40, 3, "pollo verdura rapida", "Cuscús:70:g,Pechuga de pollo:130:g,Calabacín:0.5:ud,Zanahoria:1:ud", "Cubre el cuscús con agua hirviendo y tapa 5 minutos.|Saltea la verdura en dados y el pollo.|Mézclalo todo."),
        r("patatas-pollo", "Guiso de patatas con pollo", "🍲", 35, 1.4, 560, 30, 3, "pollo patata cuchara", "Contramuslo de pollo:130:g,Patata:250:g,Zanahoria:1:ud,Cebolla:0.5:ud,Tomate triturado:50:g", "Dora el pollo con la cebolla.|Añade el tomate, una cucharadita de pimentón, la patata y la zanahoria.|Cubre con agua y 25 minutos."),
        r("sopa-pollo", "Sopa de pollo con fideos", "🍜", 15, 1.5, 380, 33, 2, "pollo cuchara rapida", "Caldo de pollo:400:ml,Fideos:45:g,Pechuga de pollo:80:g,Zanahoria:1:ud,Huevo:1:ud", "Hierve el caldo con la zanahoria en rodajas.|Echa el pollo en trocitos y los fideos, 7 minutos.|Con el huevo cocido."),
        r("carbonara", "Pasta a la carbonara", "🍝", 15, 1.1, 540, 29, 3, "pasta huevo cerdo rapida", "Pasta:80:g,Huevo:1:ud,Bacon:35:g,Parmesano:20:g", "Cuece la pasta y guarda medio vaso del agua.|Dora el bacon sin aceite.|Bate el huevo con el queso y mucha pimienta.|Fuera del fuego, mezcla todo con un poco del agua: queda cremosa sin nata."),
        r("macarrones-tomate", "Macarrones con tomate y queso", "🍝", 15, 0.7, 490, 19, 3, "pasta lacteo rapida", "Pasta:85:g,Tomate frito:130:g,Queso rallado:25:g", "Cuece la pasta.|Mezcla con el tomate caliente.|Queso por encima y, si quieres, gratina 5 minutos."),
        r("macarrones-carne", "Macarrones con carne", "🍝", 20, 1.2, 580, 29, 3, "pasta ternera rapida", "Pasta:75:g,Carne picada mixta:100:g,Tomate frito:110:g,Cebolla:0.25:ud", "Cuece la pasta.|Dora la carne con la cebolla.|Añade el tomate y 5 minutos| mezcla."),
        r("espaguetis-ajo", "Espaguetis con ajo y aceite", "🧄", 12, 0.7, 460, 16, 2, "pasta rapida", "Pasta:85:g,Ajo:3:ud,Parmesano:15:g", "Cuece la pasta y guarda un poco del agua.|Dora el ajo en láminas a fuego suave, con guindilla si te gusta.|Saltea la pasta con el agua y el queso."),
        r("pasta-gambas", "Espaguetis con gambas", "🍤", 15, 2.2, 480, 31, 2, "marisco pasta rapida", "Pasta:75:g,Gambas congeladas:120:g,Ajo:2:ud,Tomates cherry:80:g", "Cuece la pasta.|Dora el ajo, las gambas y los tomates, 4 minutos.|Mezcla con un poco del agua de cocción."),
        r("pasta-champi", "Pasta cremosa con champiñones", "🍄", 15, 1.3, 460, 26, 3, "pasta setas lacteo rapida", "Pasta:80:g,Champiñones:150:g,Ajo:1:ud,Queso batido:100:g,Parmesano:10:g", "Cuece la pasta.|Dora los champiñones con el ajo.|Fuera del fuego, mezcla el queso batido y la pasta."),
        r("pasta-calabacin", "Pasta con calabacín y pavo", "🍝", 15, 1.4, 490, 28, 3, "pollo pasta verdura rapida", "Pasta:75:g,Calabacín:0.5:ud,Pavo en lonchas:70:g,Parmesano:10:g", "Cuece la pasta.|Dora el calabacín en dados y luego el pavo.|Mezcla con el queso."),
        r("ensalada-pasta", "Ensalada de pasta", "🥗", 15, 1.7, 480, 31, 3, "pasta pescado fria rapida", "Pasta:70:g,Atún en lata:1:ud,Tomates cherry:80:g,Maíz:40:g,Huevo:1:ud", "Cuece la pasta y el huevo y enfríalos.|Mezcla con el atún, el tomate y el maíz.|Aliña al gusto."),
        r("pasta-espinacas", "Pasta con espinacas y queso", "🥬", 15, 1.0, 480, 22, 3, "pasta verdura lacteo rapida", "Pasta:80:g,Espinacas congeladas:150:g,Ajo:1:ud,Queso fresco:60:g", "Cuece la pasta.|Saltea las espinacas con el ajo.|Mezcla con el queso fresco y pimienta."),
        r("fideos-huevo", "Fideos salteados con huevo", "🍜", 12, 1.2, 550, 26, 2, "huevo verdura rapida", "Fideos:70:g,Huevo:2:ud,Verdura para wok:150:g,Salsa de soja:15:ml", "Cuece los fideos.|Saltea la verdura| aparta y cuaja los huevos.|Mezcla todo con la soja."),
        r("arroz-tres", "Arroz tres delicias", "🍚", 18, 1.1, 540, 24, 2, "arroz huevo cerdo rapida", "Arroz:75:g,Huevo:1:ud,Jamón cocido:50:g,Guisantes congelados:50:g,Zanahoria:0.5:ud", "Cuece el arroz con los guisantes y la zanahoria en daditos.|Haz una tortilla fina y córtala.|Saltea todo junto con el jamón."),
        r("arroz-huevo", "Arroz con huevo frito y tomate", "🍳", 18, 0.8, 590, 20, 3, "arroz huevo rapida", "Arroz:80:g,Huevo:2:ud,Tomate frito:90:g", "Cuece el arroz.|Fríe los huevos con poco aceite.|Sirve con el tomate caliente."),
        r("arroz-verduras", "Arroz con verduras", "🍚", 25, 1.1, 550, 18, 2, "arroz verdura", "Arroz:80:g,Pimiento rojo:0.5:ud,Calabacín:0.5:ud,Guisantes congelados:50:g,Tomate triturado:60:g,Huevo:1:ud", "Sofríe la verdura en dados y el tomate.|Añade el arroz y el doble de agua o caldo, 18 minutos.|Con un huevo cocido."),
        r("arroz-atun", "Arroz con atún", "🐟", 18, 1.3, 490, 22, 3, "arroz pescado rapida", "Arroz:80:g,Atún en lata:1:ud,Tomate frito:80:g,Maíz:40:g", "Cuece el arroz.|Calienta el tomate con el atún y el maíz.|Mezcla."),
        r("ensalada-arroz", "Ensalada de arroz", "🥗", 20, 1.7, 480, 27, 2, "arroz pescado fria", "Arroz:65:g,Atún en lata:1:ud,Huevo:1:ud,Tomate:1:ud,Maíz:30:g,Aceitunas:15:g", "Cuece el arroz y el huevo, y enfría bajo el grifo.|Corta el tomate y mézclalo todo.|Aliña."),
        r("arroz-carne", "Arroz con carne picada", "🍚", 20, 1.2, 530, 26, 3, "ternera arroz rapida", "Arroz:70:g,Carne picada mixta:110:g,Cebolla:0.5:ud,Tomate triturado:80:g", "Cuece el arroz.|Dora la carne con la cebolla.|Tomate, comino y pimentón, 6 minutos."),
        r("salmon-arroz", "Salmón con arroz", "🐟", 18, 2.9, 530, 32, 3, "pescado arroz rapida", "Salmón:130:g,Arroz:70:g,Pepino:0.5:ud,Salsa de soja:10:ml", "Cuece el arroz.|Salmón a la plancha, 4 minutos por lado.|Con pepino y soja."),
        r("tortilla-francesa", "Tortilla francesa con tomate", "🍳", 7, 0.9, 360, 20, 2, "huevo rapida", "Huevo:2:ud,Tomate:1:ud,Pan integral:60:g", "Bate los huevos con sal.|Cuaja en la sartén y dóblala.|Con tomate aliñado y pan."),
        r("tortilla-atun", "Tortilla de atún", "🍳", 8, 1.8, 370, 32, 2, "huevo pescado rapida", "Huevo:2:ud,Atún en lata:1:ud,Lechuga:80:g,Pan integral:40:g", "Mezcla el atún con los huevos batidos.|Cuaja por los dos lados.|Con ensalada y pan."),
        r("tortilla-jamon", "Tortilla de jamón y queso", "🧀", 8, 1.5, 420, 30, 2, "huevo cerdo lacteo rapida", "Huevo:2:ud,Jamón cocido:40:g,Queso en lonchas:20:g,Tomate:1:ud,Pan integral:40:g", "Cuaja los huevos batidos a medias.|Jamón y queso en el centro, y dobla.|Con tomate aliñado y pan."),
        r("tortilla-calabacin", "Tortilla de calabacín", "🥒", 15, 1.2, 450, 25, 2, "huevo verdura rapida", "Huevo:3:ud,Calabacín:0.5:ud,Cebolla:0.25:ud,Pan integral:40:g", "Pocha el calabacín y la cebolla 8 minutos.|Mezcla con los huevos.|Cuaja por los dos lados."),
        r("huevos-rotos", "Huevos rotos con jamón", "🍳", 15, 1.4, 500, 27, 3, "huevo patata cerdo rapida", "Huevo:2:ud,Patata:250:g,Jamón serrano:30:g", "Patata en rodajas, 9 minutos al microondas con aceite y sal.|Dórala en la sartén.|Huevos a la plancha y jamón por encima."),
        r("revuelto-gambas", "Revuelto de gambas", "🍤", 10, 2.0, 400, 35, 2, "huevo marisco rapida", "Huevo:2:ud,Gambas congeladas:100:g,Ajo:1:ud,Pan integral:50:g", "Saltea las gambas con el ajo.|Baja el fuego y echa los huevos.|Remueve y sirve jugoso con pan."),
        r("ensalada-mixta", "Ensalada completa con atún y huevo", "🥗", 12, 2.3, 450, 29, 2, "verdura pescado huevo fria rapida", "Lechuga:120:g,Tomate:1:ud,Atún en lata:1:ud,Huevo:1:ud,Maíz:40:g,Aceitunas:15:g,Pan integral:50:g", "Cuece el huevo 9 minutos.|Corta todo.|Aliña y acompaña con pan."),
        r("ensaladilla", "Ensaladilla rusa ligera", "🥔", 20, 1.8, 410, 32, 3, "patata pescado huevo fria", "Ensaladilla congelada:300:g,Atún en lata:1:ud,Huevo:1:ud,Yogur natural:60:g,Mostaza:5:g", "Cuece la ensaladilla y el huevo, y enfría.|Mezcla el yogur con mostaza, aceite y limón.|Junta todo con el atún."),
        r("judias-patata", "Judías verdes con patata y huevo", "🫛", 18, 1.1, 380, 15, 2, "verdura patata huevo rapida", "Judías verdes congeladas:200:g,Patata:200:g,Huevo:1:ud,Ajo:1:ud", "Cuece las judías, la patata y el huevo 14 minutos.|Dora el ajo con pimentón.|Échalo por encima."),
        r("pure-salchichas", "Puré de patata con salchichas de pavo", "🌭", 10, 1.3, 480, 28, 2, "pollo patata lacteo rapida", "Puré de patata en copos:45:g,Leche:150:ml,Salchichas de pavo:3:ud,Tomate:1:ud", "Prepara el puré con leche y agua calientes.|Salchichas a la plancha.|Con tomate aliñado."),
        r("filete-patatas", "Filete de ternera con patatas", "🥩", 20, 2.7, 510, 37, 3, "ternera patata rapida", "Filete de ternera:150:g,Patata:250:g,Lechuga:60:g", "Patatas en gajos: 8 minutos de microondas y 10 de horno o freidora de aire.|Filete a fuego fuerte, 2 minutos por lado.|Con un poco de ensalada."),
        r("hamburguesa-plato", "Hamburguesa al plato con ensalada", "🍔", 12, 1.9, 480, 34, 3, "ternera verdura rapida", "Carne picada mixta:150:g,Lechuga:80:g,Tomate:1:ud,Pan integral:50:g", "Forma la hamburguesa con sal y pimienta.|Plancha, 4 minutos por lado.|Con ensalada y pan."),
        r("albondigas", "Albóndigas con tomate", "🧆", 25, 1.5, 650, 31, 3, "ternera arroz", "Carne picada mixta:130:g,Pan rallado:10:g,Huevo:0.25:ud,Tomate frito:130:g,Arroz:50:g", "Haz bolitas con la carne, el huevo, el pan rallado y ajo.|Dóralas y añade el tomate, 12 minutos.|Con arroz blanco."),
        r("tacos-carne", "Tacos de carne picada", "🌮", 15, 1.6, 630, 31, 3, "ternera rapida", "Tortilla de trigo:2:ud,Carne picada mixta:110:g,Cebolla:0.25:ud,Tomate:0.5:ud,Lechuga:40:g", "Dora la carne con cebolla, comino y pimentón.|Calienta las tortillas.|Rellena con tomate y lechuga."),
        r("lomo-patatas", "Lomo a la plancha con patatas", "🥔", 15, 1.6, 500, 38, 3, "cerdo patata rapida", "Lomo de cerdo:150:g,Patata:250:g,Limón:0.5:ud", "Patata en trozos, 8 minutos al microondas.|Dórala en la sartén.|Lomo a la plancha 2 minutos por lado y limón."),
        r("lomo-pimientos", "Lomo con pimientos", "🫑", 15, 1.8, 500, 41, 2, "cerdo verdura rapida", "Lomo de cerdo:150:g,Pimiento verde:2:ud,Pan integral:60:g", "Pimientos en tiras a fuego medio, 8 minutos.|Lomo a la plancha.|Con pan, o en bocadillo."),
        r("solomillo-champi", "Solomillo de cerdo con champiñones", "🍄", 20, 2.2, 520, 40, 3, "cerdo setas arroz rapida", "Solomillo de cerdo:150:g,Champiñones:150:g,Ajo:1:ud,Arroz:55:g", "Cuece el arroz.|Solomillo en medallones, 3 minutos por lado.|Saltea los champiñones con el ajo en la misma sartén."),
        r("lentejas-bote", "Lentejas rápidas", "🍲", 12, 1.1, 460, 23, 3, "legumbre cuchara rapida", "Lentejas cocidas:300:g,Zanahoria:1:ud,Cebolla:0.5:ud,Tomate frito:40:g", "Sofríe la cebolla y la zanahoria ralladas.|Añade el tomate y pimentón.|Echa las lentejas de bote con medio vaso de agua, 6 minutos."),
        r("ensalada-lentejas", "Ensalada de lentejas", "🥗", 8, 1.3, 450, 26, 3, "legumbre fria rapida", "Lentejas cocidas:250:g,Tomate:1:ud,Pimiento verde:0.5:ud,Cebolla:0.25:ud,Huevo:1:ud", "Enjuaga las lentejas.|Corta la verdura pequeña.|Aliña y pon el huevo cocido."),
        r("garbanzos-jamon", "Garbanzos salteados con jamón", "🥘", 10, 1.3, 440, 27, 3, "legumbre cerdo rapida", "Garbanzos cocidos:250:g,Jamón serrano:30:g,Ajo:1:ud,Cebolla:0.25:ud", "Dora la cebolla, el ajo y el jamón.|Añade los garbanzos escurridos.|Pimentón y 5 minutos a fuego fuerte."),
        r("garbanzos-pollo", "Garbanzos con pollo", "🍗", 15, 1.8, 480, 41, 3, "legumbre pollo rapida", "Garbanzos cocidos:200:g,Pechuga de pollo:110:g,Tomate frito:60:g,Pimiento rojo:0.5:ud", "Dora el pollo en trozos y el pimiento.|Añade el tomate y los garbanzos.|5 minutos con comino."),
        r("alubias-verduras", "Alubias blancas con verduras", "🫘", 18, 1.2, 440, 21, 3, "legumbre verdura cuchara rapida", "Alubias cocidas:280:g,Zanahoria:1:ud,Pimiento verde:0.5:ud,Cebolla:0.5:ud,Tomate triturado:60:g", "Sofríe la verdura picada.|Añade el tomate y pimentón.|Echa las alubias con medio vaso de agua, 8 minutos."),
        r("guisantes-jamon", "Guisantes con jamón y huevo", "🟢", 12, 1.3, 390, 29, 2, "verdura cerdo huevo rapida", "Guisantes congelados:220:g,Jamón serrano:30:g,Cebolla:0.5:ud,Huevo:1:ud", "Sofríe la cebolla y el jamón.|Guisantes con un chorrito de agua, 7 minutos.|Con un huevo a la plancha."),
        r("merluza-plancha", "Merluza a la plancha con patata", "🐟", 15, 2.2, 390, 35, 2, "pescado patata rapida", "Merluza congelada:180:g,Patata:200:g,Limón:0.5:ud", "Patata al microondas, 8 minutos.|Merluza a la plancha, 4 minutos por lado.|Aceite, limón y perejil."),
        r("merluza-tomate", "Merluza con tomate", "🍅", 15, 2.2, 470, 36, 2, "pescado arroz rapida", "Merluza congelada:180:g,Tomate frito:120:g,Ajo:1:ud,Arroz:55:g", "Cuece el arroz.|Calienta el tomate con el ajo.|Pon la merluza dentro, tapa y 7 minutos."),
        r("bacalao-verduras", "Pescado al horno con verduras", "🐟", 30, 2.8, 410, 38, 2, "pescado horno verdura", "Bacalao congelado:180:g,Patata:180:g,Calabacín:0.5:ud,Cebolla:0.5:ud", "Verdura en rodajas finas con aceite, 18 minutos a 200 °C.|Pon el pescado encima.|10 minutos más."),
        r("gambas-ajillo", "Gambas al ajillo", "🍤", 10, 3.1, 430, 39, 2, "marisco rapida", "Gambas congeladas:180:g,Ajo:4:ud,Pan integral:70:g,Lechuga:60:g", "Dora el ajo en láminas con guindilla.|Gambas 3 minutos.|Con pan y ensalada."),
        r("sandwich-atun", "Sándwich de atún", "🥪", 7, 1.4, 300, 26, 2, "pescado fria rapida", "Pan de molde integral:80:g,Atún en lata:1:ud,Queso batido:40:g,Lechuga:30:g,Tomate:0.5:ud", "Mezcla el atún con el queso batido.|Tuesta el pan.|Monta con lechuga y tomate."),
        r("sandwich-mixto", "Sándwich mixto con ensalada", "🥪", 8, 1.4, 360, 25, 2, "cerdo lacteo rapida", "Pan de molde integral:80:g,Jamón cocido:50:g,Queso en lonchas:25:g,Lechuga:60:g,Tomate:1:ud", "Jamón y queso entre el pan.|Sartén, 3 minutos por lado.|Con ensalada."),
        r("pan-tomate", "Pan con tomate y jamón", "🍅", 5, 1.3, 400, 24, 2, "cerdo fria rapida", "Pan integral:90:g,Tomate:1:ud,Jamón serrano:45:g", "Tuesta el pan.|Ralla el tomate con sal y aceite.|Jamón por encima."),
        r("bocadillo-lomo", "Bocadillo de lomo y queso", "🥖", 10, 1.3, 440, 36, 3, "cerdo lacteo rapida", "Pan integral:90:g,Lomo de cerdo:100:g,Queso en lonchas:20:g,Tomate:0.5:ud", "Lomo a la plancha.|Funde el queso encima.|En el pan con tomate."),
        r("crema-verduras", "Crema de verduras", "🥣", 25, 1.1, 370, 12, 2, "verdura cuchara huevo", "Calabacín:0.5:ud,Puerro:0.5:ud,Zanahoria:1:ud,Patata:150:g,Huevo:1:ud", "Rehoga la verdura en trozos 3 minutos.|Cubre con agua y 18 minutos.|Tritura y añade el huevo cocido picado."),
        r("crema-zanahoria", "Crema de zanahoria", "🥕", 25, 1.0, 460, 11, 2, "verdura cuchara lacteo", "Zanahoria:4:ud,Patata:120:g,Cebolla:0.5:ud,Yogur natural:40:g,Pan integral:40:g", "Rehoga la cebolla y la zanahoria.|Añade la patata, cubre con agua y 18 minutos.|Tritura| yogur y pan tostado."),
        r("sopa-verduras", "Sopa de verduras con fideos", "🍲", 18, 1.3, 380, 18, 2, "verdura cuchara rapida", "Verdura congelada:200:g,Caldo de pollo:400:ml,Fideos:45:g,Huevo:1:ud", "Hierve el caldo con la verdura 8 minutos.|Añade los fideos, 6 minutos.|Echa el huevo batido y remueve."),
        r("brocoli-huevo", "Brócoli con ajo y huevo", "🥦", 12, 1.4, 430, 24, 2, "verdura huevo rapida", "Brócoli:250:g,Ajo:2:ud,Huevo:2:ud,Pan integral:40:g", "Brócoli al microondas con un poco de agua, 6 minutos.|Dora el ajo y saltéalo.|Con los huevos a la plancha."),
        r("berenjena-queso", "Berenjena con tomate y queso", "🍆", 25, 1.5, 470, 19, 2, "verdura horno lacteo", "Berenjena:1:ud,Tomate frito:90:g,Mozzarella:60:g,Pan integral:40:g", "Berenjena en rodajas, 8 minutos al microondas.|Capas de berenjena, tomate y queso.|Horno a 210 °C, 10 minutos."),
        r("gazpacho-tostada", "Gazpacho con tostada de pavo", "🍅", 6, 2.0, 440, 26, 2, "verdura pollo fria rapida", "Gazpacho:350:ml,Pan integral:70:g,Pavo en lonchas:60:g,Queso fresco:40:g", "Sirve el gazpacho frío.|Tuesta el pan.|Pavo y queso fresco encima."),
        r("espinacas-huevo", "Revuelto de espinacas y jamón", "🥬", 10, 1.3, 370, 29, 2, "huevo verdura cerdo rapida", "Huevo:2:ud,Espinacas congeladas:150:g,Jamón cocido:40:g,Pan integral:40:g", "Saltea las espinacas hasta que se sequen.|Añade el jamón y los huevos.|Remueve y apaga jugoso."),
        r("yogur-platano", "Yogur con avena y plátano", "🥣", 3, 0.8, 380, 14, 2, "desayuno lacteo fria rapida", "Yogur natural:200:g,Copos de avena:40:g,Plátano:1:ud", "Todo en un bol.|Canela por encima."),
        r("gachas", "Avena caliente con manzana", "🍎", 6, 0.6, 340, 15, 3, "desayuno avena lacteo rapida", "Copos de avena:50:g,Leche:250:ml,Manzana:0.5:ud", "Avena y leche 3 minutos al microondas, removiendo a la mitad.|Manzana en dados y canela."),
        r("tostada-pavo", "Tostada de tomate y pavo", "🍞", 5, 1.0, 300, 18, 2, "desayuno pollo rapida", "Pan integral:80:g,Tomate:0.5:ud,Pavo en lonchas:50:g", "Tuesta el pan.|Tomate rallado, aceite y sal.|Pavo encima."),
        r("huevos-tostada", "Huevos revueltos con tostada", "🍳", 7, 0.8, 330, 20, 2, "desayuno huevo rapida", "Huevo:2:ud,Pan integral:60:g,Tomate:0.5:ud", "Tuesta el pan.|Remueve los huevos a fuego bajo hasta que cuajen jugosos.|Con tomate."),
        r("tostada-aguacate", "Tostada de aguacate y huevo", "🥑", 8, 1.0, 360, 15, 3, "desayuno huevo rapida", "Pan integral:70:g,Aguacate:0.5:ud,Huevo:1:ud,Limón:0.25:ud", "Tuesta el pan.|Aplasta el aguacate con limón y sal.|Huevo a la plancha o cocido."),
        r("batido-platano", "Batido de plátano y avena", "🥤", 3, 0.7, 370, 16, 2, "desayuno lacteo fria rapida", "Leche:300:ml,Plátano:1:ud,Copos de avena:30:g,Cacao puro:5:g", "Todo a la batidora.|Un minuto y listo."),
        r("queso-fruta", "Queso batido con fresas", "🍓", 3, 1.4, 260, 24, 2, "desayuno lacteo fria rapida", "Queso batido:250:g,Fresas:120:g,Copos de avena:25:g,Miel:5:g", "Corta la fruta.|Mezcla con el queso y la avena."),
        r("tostada-cacahuete", "Tostada de crema de cacahuete y plátano", "🥜", 4, 0.5, 320, 12, 2, "desayuno frutos secos rapida", "Pan integral:60:g,Crema de cacahuete:20:g,Plátano:0.5:ud", "Tuesta el pan.|Unta la crema y pon el plátano en rodajas."),
    ]
    private static let otras: [Recipe] = [
        r("lentejas", "Lentejas con verduras", "🍲", 35, 1.1, 480, 24, 3, "legumbre cuchara verdura", "Lentejas pardinas:80:g,Zanahoria:1:ud,Patata:100:g,Cebolla:0.5:ud,Pimiento verde:0.5:ud,Tomate triturado:60:g", "Sofríe la cebolla, el pimiento y la zanahoria en trozos pequeños.|Añade el tomate, una cucharadita de pimentón y las lentejas.|Cubre con agua, echa la patata y cuece 30 minutos a fuego suave."),
        r("garbanzos-espinacas", "Garbanzos con espinacas", "🥬", 15, 1.2, 430, 20, 3, "legumbre verdura rapida", "Garbanzos cocidos:200:g,Espinacas:150:g,Ajo:2:ud,Tomate triturado:80:g,Huevo:1:ud", "Dora el ajo y añade comino y pimentón.|Echa el tomate, luego las espinacas, y deja que bajen.|Añade los garbanzos 5 minutos y sirve con un huevo cocido."),
        r("ensalada-garbanzos", "Ensalada de garbanzos y atún", "🥗", 10, 1.6, 450, 30, 3, "legumbre pescado fria rapida", "Garbanzos cocidos:200:g,Atún en lata:1:ud,Tomate:1:ud,Pepino:0.5:ud,Cebolla:0.25:ud", "Escurre y enjuaga los garbanzos.|Corta la verdura en dados y mézclalo todo.|Aliña con aceite, limón y sal."),
        r("alubias-pavo", "Alubias salteadas con pavo", "🫘", 15, 1.7, 460, 36, 3, "legumbre pollo rapida", "Alubias cocidas:200:g,Pechuga de pavo:100:g,Pimiento rojo:0.5:ud,Ajo:1:ud", "Dora el pavo en tiras y resérvalo.|Saltea el pimiento y el ajo.|Añade las alubias y el pavo 3 minutos."),
        r("chili", "Chili de pavo y alubias", "🌶️", 30, 2.1, 520, 40, 3, "legumbre pollo picante cuchara", "Pavo picado:120:g,Alubias rojas cocidas:150:g,Tomate triturado:150:g,Cebolla:0.5:ud,Arroz:40:g", "Dora la cebolla y el pavo.|Añade comino, pimentón picante y el tomate; 15 minutos.|Echa las alubias 5 minutos y sirve con arroz."),
        r("hummus-plato", "Plato de hummus con huevo y verdura", "🧆", 12, 1.5, 440, 20, 2, "legumbre huevo fria rapida", "Garbanzos cocidos:150:g,Tahini:15:g,Limón:0.5:ud,Huevo:1:ud,Zanahoria:1:ud,Pan integral:50:g", "Tritura los garbanzos con tahini, limón, ajo y un chorrito de agua.|Cuece el huevo 9 minutos.|Sirve con palitos de zanahoria y pan."),
        r("pollo-arroz", "Pollo con arroz y brócoli", "🍗", 25, 1.9, 540, 42, 3, "pollo arroz verdura", "Pechuga de pollo:150:g,Arroz:70:g,Brócoli:150:g,Salsa de soja:10:ml", "Cuece el arroz y, los últimos 4 minutos, el brócoli al vapor.|Marca el pollo en dados a fuego fuerte.|Júntalo todo con la soja."),
        r("pollo-horno", "Contramuslos al horno con patata", "🍗", 50, 1.8, 600, 38, 3, "pollo horno patata", "Contramuslo de pollo:200:g,Patata:200:g,Cebolla:0.5:ud,Limón:0.5:ud", "Horno a 200 °C.|Pon la patata y la cebolla en rodajas con aceite y sal, y el pollo encima.|Limón, romero y 45 minutos."),
        r("pollo-curry", "Pollo al curry con arroz", "🍛", 25, 2.1, 580, 40, 3, "pollo arroz picante", "Pechuga de pollo:150:g,Arroz:70:g,Cebolla:0.5:ud,Yogur natural:80:g,Tomate triturado:80:g", "Dora la cebolla y el pollo.|Añade una cucharada de curry y el tomate, 10 minutos.|Aparta del fuego, mezcla el yogur y sirve con arroz."),
        r("fajitas", "Fajitas de pollo y pimientos", "🌮", 20, 2.2, 520, 36, 3, "pollo verdura gluten rapida", "Pechuga de pollo:130:g,Pimiento rojo:0.5:ud,Pimiento verde:0.5:ud,Cebolla:0.5:ud,Tortilla de trigo:2:ud", "Corta todo en tiras.|Saltea a fuego fuerte con comino y pimentón.|Rellena las tortillas calientes."),
        r("wok-pollo", "Wok de pollo con verduras", "🥢", 18, 2.0, 480, 38, 2, "pollo verdura gluten rapida", "Pechuga de pollo:130:g,Verdura para wok:200:g,Fideos:60:g,Salsa de soja:15:ml", "Cuece los fideos.|Saltea el pollo y luego la verdura a fuego fuerte.|Mezcla con los fideos y la soja."),
        r("ensalada-cesar", "Ensalada césar ligera", "🥗", 15, 2.2, 430, 38, 2, "pollo fria lacteo gluten rapida", "Pechuga de pollo:130:g,Lechuga:150:g,Yogur natural:60:g,Queso rallado:15:g,Pan integral:30:g", "Marca el pollo y córtalo en tiras.|Tuesta el pan en dados.|Salsa: yogur, limón, mostaza, ajo y queso."),
        r("hamburguesa-pavo", "Hamburguesa de pavo casera", "🍔", 20, 2.0, 510, 38, 3, "pollo gluten rapida", "Pavo picado:150:g,Pan de hamburguesa:1:ud,Tomate:0.5:ud,Lechuga:30:g,Cebolla:0.25:ud", "Mezcla el pavo con ajo, sal y pimienta y forma la hamburguesa.|Plancha, 5 minutos por lado.|Monta con la verdura."),
        r("tortilla-patata", "Tortilla de patata al micro", "🥔", 18, 1.1, 460, 20, 3, "huevo patata rapida", "Huevo:3:ud,Patata:200:g,Cebolla:0.25:ud", "Patata y cebolla finas con una cucharada de aceite, 8 minutos al microondas tapadas.|Mezcla con los huevos batidos.|Cuaja en la sartén por los dos lados."),
        r("revuelto-setas", "Revuelto de champiñones", "🍄", 12, 1.4, 340, 24, 2, "huevo setas verdura rapida", "Huevo:3:ud,Champiñones:150:g,Ajo:1:ud,Pan integral:40:g", "Saltea los champiñones con el ajo hasta que se sequen.|Baja el fuego y añade los huevos.|Remueve y apaga antes de que cuajen del todo."),
        r("shakshuka", "Huevos en salsa de tomate", "🍳", 20, 1.3, 400, 22, 3, "huevo verdura picante", "Huevo:2:ud,Tomate triturado:250:g,Pimiento rojo:0.5:ud,Cebolla:0.5:ud,Pan integral:50:g", "Sofríe la cebolla y el pimiento.|Añade el tomate, comino y pimentón, 10 minutos.|Haz dos huecos, casca los huevos y tapa 5 minutos."),
        r("arroz-cubana", "Arroz a la cubana con plátano", "🍚", 20, 0.9, 520, 18, 3, "huevo arroz rapida", "Arroz:80:g,Huevo:2:ud,Tomate triturado:120:g,Plátano:0.5:ud", "Cuece el arroz.|Reduce el tomate con ajo y sal.|Huevos a la plancha y el plátano marcado al lado."),
        r("calabacin-relleno", "Calabacín relleno de atún", "🥒", 30, 1.6, 360, 30, 2, "pescado verdura horno lacteo", "Calabacín:1:ud,Atún en lata:1:ud,Tomate triturado:60:g,Queso rallado:20:g", "Parte el calabacín, vacíalo y hazlo 6 minutos al micro.|Saltea la pulpa con el tomate y el atún.|Rellena, queso y 10 minutos de horno."),
        r("salmon-patata", "Salmón al horno con patata", "🐟", 30, 3.4, 560, 35, 3, "pescado horno patata", "Salmón:150:g,Patata:200:g,Limón:0.5:ud,Calabacín:0.5:ud", "Horno a 200 °C.|Patata fina y calabacín 18 minutos.|Pon el salmón encima con limón y 10 minutos más."),
        r("merluza-pimientos", "Merluza con pimientos", "🐟", 20, 2.4, 330, 32, 2, "pescado verdura rapida", "Merluza congelada:180:g,Pimiento rojo:1:ud,Ajo:2:ud,Patata:120:g", "Patata al micro, 7 minutos.|Saltea el pimiento con el ajo.|Pon la merluza encima, tapa y 7 minutos."),
        r("pasta-atun", "Pasta integral con atún y tomate", "🍝", 15, 1.2, 520, 30, 3, "pescado pasta gluten rapida", "Pasta integral:80:g,Atún en lata:1:ud,Tomate triturado:150:g,Cebolla:0.25:ud", "Cuece la pasta.|Sofríe la cebolla, añade el tomate y reduce.|Mezcla con el atún y la pasta."),
        r("sardinas-tostada", "Tostada de sardinas y tomate", "🥪", 8, 1.3, 400, 26, 2, "pescado gluten fria rapida", "Sardinas en lata:1:ud,Pan integral:80:g,Tomate:1:ud", "Tuesta el pan.|Ralla el tomate con sal y aceite.|Sardinas encima y pimienta."),
        r("arroz-gambas", "Arroz salteado con gambas", "🍤", 20, 2.5, 500, 30, 2, "marisco arroz huevo rapida", "Arroz:70:g,Gambas congeladas:120:g,Huevo:1:ud,Guisantes:60:g,Salsa de soja:10:ml", "Cuece el arroz (mejor de ayer).|Saltea las gambas y los guisantes.|Añade el huevo, el arroz y la soja."),
        r("bacalao-garbanzos", "Potaje rápido de bacalao", "🍲", 25, 2.6, 470, 38, 3, "pescado legumbre cuchara verdura", "Bacalao desalado:130:g,Garbanzos cocidos:150:g,Espinacas:100:g,Tomate triturado:60:g", "Sofríe ajo, pimentón y tomate.|Añade los garbanzos, las espinacas y un vaso de agua.|Bacalao en trozos, 6 minutos."),
        r("poke-atun", "Bol de arroz con atún y aguacate", "🥑", 20, 2.6, 560, 30, 3, "pescado arroz fria", "Arroz:75:g,Atún en lata:1:ud,Aguacate:0.5:ud,Pepino:0.5:ud,Zanahoria:0.5:ud,Salsa de soja:10:ml", "Cuece el arroz y deja que temple.|Corta la verdura.|Monta el bol y aliña con soja y limón."),
        r("ternera-brocoli", "Ternera con brócoli", "🥩", 20, 2.9, 520, 40, 3, "ternera arroz verdura", "Ternera en tiras:140:g,Brócoli:200:g,Arroz:60:g,Salsa de soja:15:ml", "Arroz a cocer.|Marca la ternera a fuego fuerte y resérvala.|Saltea el brócoli, junta todo con la soja."),
        r("bolonesa", "Boloñesa ligera", "🍝", 30, 1.9, 580, 36, 3, "ternera pasta gluten", "Carne picada mixta:120:g,Pasta integral:75:g,Tomate triturado:150:g,Zanahoria:1:ud,Cebolla:0.5:ud", "Sofríe la cebolla y la zanahoria picadas.|Dora la carne y añade el tomate, 20 minutos.|Mezcla con la pasta."),
        r("lomo-verduras", "Lomo con verduras asadas", "🥕", 30, 2.0, 430, 36, 2, "cerdo verdura horno", "Lomo de cerdo:150:g,Calabacín:0.5:ud,Zanahoria:1:ud,Pimiento rojo:0.5:ud,Patata:120:g", "Verdura en trozos con aceite y sal, 25 minutos a 210 °C.|Lomo a la plancha, 3 minutos por lado."),
        r("burrito-cerdo", "Burrito de cerdo y alubias", "🌯", 20, 2.1, 590, 36, 3, "cerdo legumbre gluten rapida", "Magro de cerdo:110:g,Alubias cocidas:100:g,Tortilla de trigo:1:ud,Tomate:0.5:ud,Lechuga:40:g", "Saltea el cerdo en tiras con comino.|Añade las alubias 3 minutos.|Enrolla con tomate y lechuga."),
        r("crema-calabaza", "Crema de calabaza con huevo", "🎃", 25, 1.2, 330, 16, 2, "verdura cuchara huevo", "Calabaza:300:g,Patata:100:g,Cebolla:0.5:ud,Huevo:1:ud", "Rehoga la cebolla.|Añade la calabaza y la patata, cubre de agua y 18 minutos.|Tritura y sirve con huevo cocido."),
        r("crema-calabacin", "Crema de calabacín y tostada de atún", "🥣", 20, 1.5, 390, 26, 2, "verdura cuchara pescado gluten lacteo", "Calabacín:1:ud,Patata:80:g,Quesito:1:ud,Pan integral:50:g,Atún en lata:1:ud", "Cuece el calabacín y la patata 12 minutos.|Tritura con el quesito.|Acompaña con la tostada de atún."),
        r("pisto-huevo", "Pisto con huevo", "🍆", 30, 1.5, 380, 18, 2, "verdura huevo", "Calabacín:0.5:ud,Berenjena:0.5:ud,Pimiento verde:0.5:ud,Tomate triturado:150:g,Huevo:2:ud", "Verdura en dados, 15 minutos a fuego medio.|Añade el tomate, 10 minutos.|Huevos a la plancha encima."),
        r("tofu-wok", "Tofu crujiente con arroz", "🍚", 25, 2.1, 500, 26, 3, "tofu arroz verdura", "Tofu firme:150:g,Arroz:70:g,Verdura para wok:150:g,Salsa de soja:15:ml", "Seca el tofu y córtalo en dados.|Dóralo sin moverlo mucho, 8 minutos.|Saltea la verdura y mezcla con soja; sirve con arroz."),
        r("quinoa", "Quinoa con verduras y feta", "🥗", 20, 2.3, 470, 20, 2, "verdura lacteo fria", "Quinoa:75:g,Queso feta:50:g,Tomate:1:ud,Pepino:0.5:ud,Garbanzos cocidos:80:g", "Cuece la quinoa 12 minutos y enfríala.|Mezcla con la verdura y los garbanzos.|Feta por encima y limón."),
        r("pasta-pesto", "Pasta con brócoli y queso", "🍝", 18, 1.5, 540, 24, 3, "pasta verdura lacteo gluten rapida", "Pasta integral:80:g,Brócoli:180:g,Requesón:80:g,Ajo:1:ud", "Cuece la pasta con el brócoli los últimos 4 minutos.|Dora el ajo.|Mezcla con el requesón y un poco del agua."),
        r("pizza-tortilla", "Pizza rápida en tortilla", "🍕", 12, 1.6, 450, 28, 2, "lacteo gluten rapida pollo", "Tortilla de trigo integral:1:ud,Tomate triturado:50:g,Mozzarella:60:g,Pavo en lonchas:50:g,Champiñones:50:g", "Tomate, queso, pavo y champiñones sobre la tortilla.|Sartén con tapa o horno, 7 minutos.|Orégano al final."),
        r("patata-asada", "Patata asada rellena", "🥔", 15, 1.4, 470, 28, 3, "patata pescado lacteo rapida", "Patata:300:g,Atún en lata:1:ud,Queso batido:80:g,Maíz:40:g", "Pincha la patata y 9 minutos al micro.|Ábrela y aplasta un poco.|Rellena con atún, maíz y queso batido."),
        r("avena-noche", "Avena de la noche con fruta", "🥣", 5, 0.8, 380, 20, 3, "avena lacteo gluten fria rapida", "Copos de avena:60:g,Yogur natural:125:g,Leche:100:ml,Plátano:1:ud", "Mezcla la avena, el yogur y la leche.|Nevera toda la noche.|Plátano y canela por encima."),
        r("tortitas-avena", "Tortitas de avena y plátano", "🥞", 12, 0.9, 420, 22, 2, "avena huevo gluten rapida", "Copos de avena:50:g,Plátano:1:ud,Huevo:2:ud", "Tritura todo con canela.|Sartén antiadherente, 2 minutos por lado.|Con yogur, si te apetece."),
    ]
    private static func r(_ id: String, _ n: String, _ e: String, _ min: Int, _ c: Double, _ k: Int, _ p: Int, _ f: Int, _ tags: String, _ items: String, _ steps: String) -> Recipe {
        var t = tags.replacingOccurrences(of: "frutos secos", with: "frutos_secos").split(separator: " ").map { $0.replacingOccurrences(of: "_", with: " ") }
        let names = items.lowercased()
        // lo que no se come se mira también en los ingredientes
        for (w, tag) in [("pan ", "gluten"), ("pasta", "gluten"), ("tortilla de trigo", "gluten"), ("fideos", "gluten"), ("avena", "gluten"), ("soja", "gluten"), ("yogur", "lacteo"), ("queso", "lacteo"), ("quesito", "lacteo"), ("leche:", "lacteo"), ("mozzarella", "lacteo"), ("requesón", "lacteo"), ("huevo", "huevo"), ("champiñones", "setas"), ("atún", "pescado"), ("pavo", "pollo"), ("carne picada mixta", "cerdo"), ("carne picada mixta", "ternera"), ("cuscús", "gluten"), ("salchichas", "pollo"), ("parmesano", "lacteo"), ("leche", "lacteo"), ("jamón", "cerdo"), ("bacon", "cerdo"), ("gambas", "marisco"), ("de pollo", "pollo"), ("salmón", "pescado"), ("merluza", "pescado"), ("bacalao", "pescado"), ("cacahuete", "frutos secos"), ("garbanzos", "legumbre"), ("alubias", "legumbre")] where names.contains(w) && !t.contains(tag) { t.append(tag) }
        return Recipe(id: id, name: n, emoji: e, minutes: min, cost: c, kcal: k, protein: p, filling: f, tags: t,
                      items: items.split(separator: ",").map { let x = $0.split(separator: ":"); return (String(x[0]), Double(x[1]) ?? 0, String(x[2])) }, steps: steps.split(separator: "|").map(String.init))
    }
}
