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
    static func == (a: Recipe, b: Recipe) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
    /// una ración, para el diario (hidratos y grasa, repartidos como en un plato normal)
    var bite: Bocado {
        let rest = max(0, Double(kcal) - Double(protein) * 4)
        return Bocado(name: name, grams: 400, macros: Macros(kcal: Double(kcal), prot: Double(protein), carb: rest * 0.6 / 4, fat: rest * 0.4 / 9, fiber: tags.contains("legumbre") ? 12 : 5))
    }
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

    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ k: CodingKeys, _ def: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? def }
        liked = v(.liked, []); disliked = v(.disliked, []); saved = v(.saved, []); maybe = v(.maybe, []); never = v(.never, []); menu = v(.menu, [:]); bought = v(.bought, []); people = v(.people, 1)
    }

    func allowed(_ r: Recipe) -> Bool { !r.tags.contains { never.contains($0) } }

    /// lo que te tira cada etiqueta, de -1 a 1, según lo que has ido eligiendo
    private var taste: [String: Double] {
        var like: [String: Double] = [:], n: [String: Double] = [:]
        for (ids, v) in [(liked, 1.0), (disliked, -1.0)] {
            for id in ids { for t in Recipes.by(id)?.tags ?? [] { like[t, default: 0] += v; n[t, default: 0] += 1 } }
        }
        return like.reduce(into: [:]) { $0[$1.key] = $1.value / ((n[$1.key] ?? 0) + 1.5) }
    }
    /// cuánto encaja cada receta (y, a igualdad, lo que sacia, es barato y rápido)
    func scores() -> [String: Double] {
        let t = taste
        var out: [String: Double] = [:]
        for r in Recipes.all {
            var v: Double = 0
            for x in r.tags { v += t[x] ?? 0 }
            v = v / Double(max(r.tags.count, 1)) * 3
            v += Double(r.filling) * 0.12
            v -= r.cost * 0.12
            v -= Double(r.minutes) * 0.006
            out[r.id] = v
        }
        return out
    }

    /// las que faltan por ver, de más a menos probable que te gusten; cada cinco va una distinta, para descubrir cosas
    func deck() -> [Recipe] {
        let sc = scores()
        var top = Recipes.all.filter { allowed($0) && !liked.contains($0.id) && !disliked.contains($0.id) }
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
        var pool = Recipes.all.filter { allowed($0) && liked.contains($0.id) && $0.tags.first != "avena" }
        if pool.count < 8 {
            let more = Recipes.all.filter { allowed($0) && $0.tags.first != "avena" && !liked.contains($0.id) && !disliked.contains($0.id) }.sorted { base($0) > base($1) }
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
    /// lo que se puede marcar como «no como»
    static let never: [(tag: String, name: String)] = [("pescado", "Pescado"), ("marisco", "Marisco"), ("cerdo", "Cerdo"), ("ternera", "Ternera"), ("pollo", "Pollo y pavo"), ("huevo", "Huevo"), ("lacteo", "Lácteos"), ("gluten", "Gluten"), ("legumbre", "Legumbre"), ("frutos secos", "Frutos secos"), ("picante", "Picante"), ("setas", "Setas")]

    // la primera etiqueta es el tipo de plato (para variar)
    static let all: [Recipe] = [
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
        for (w, tag) in [("pan ", "gluten"), ("pasta", "gluten"), ("tortilla de trigo", "gluten"), ("fideos", "gluten"), ("avena", "gluten"), ("soja", "gluten"), ("yogur", "lacteo"), ("queso", "lacteo"), ("quesito", "lacteo"), ("leche:", "lacteo"), ("mozzarella", "lacteo"), ("requesón", "lacteo"), ("huevo", "huevo"), ("champiñones", "setas"), ("atún", "pescado"), ("pavo", "pollo"), ("carne picada mixta", "cerdo")] where names.contains(w) && !t.contains(tag) { t.append(tag) }
        return Recipe(id: id, name: n, emoji: e, minutes: min, cost: c, kcal: k, protein: p, filling: f, tags: t,
                      items: items.split(separator: ",").map { let x = $0.split(separator: ":"); return (String(x[0]), Double(x[1]) ?? 0, String(x[2])) }, steps: steps.split(separator: "|").map(String.init))
    }
}
