import Foundation

// MARK: - Lo que comes, contado con tus palabras

struct Macros: Codable, Hashable {
    var kcal = 0.0, prot = 0.0, carb = 0.0, fat = 0.0, fiber = 0.0
    static func + (a: Macros, b: Macros) -> Macros { Macros(kcal: a.kcal + b.kcal, prot: a.prot + b.prot, carb: a.carb + b.carb, fat: a.fat + b.fat, fiber: a.fiber + b.fiber) }
    static func * (a: Macros, k: Double) -> Macros { Macros(kcal: a.kcal * k, prot: a.prot * k, carb: a.carb * k, fat: a.fat * k, fiber: a.fiber * k) }
}

struct Bocado: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var name: String
    var grams: Double
    var macros: Macros
    /// la cantidad la has dicho tú (si no, es una ración normal)
    var exact: Bool = false
    /// pesado en crudo (pasta, arroz, legumbre)
    var raw: Bool = false
    /// es bebida: la cantidad va en mililitros
    var ml: Bool? = nil
    var unidad: String { ml == true ? "ml" : "g" }
}

/// cuánto trae un envase, para no tener que ponerlo a mano al leer el código de barras
struct Envase: Equatable {
    /// una unidad entera: la lata, la botella, la bolsa
    var entero: Double? = nil
    var racion: Double? = nil
    var ml = false

    /// `texto` es lo que pone en el envase («500 ml», «6 x 33 cl», «0,5 L»)
    static func leer(texto: String?, cantidad: Double?, unidad: String?, racion: Double?, textoRacion: String?, unidadRacion: String?) -> Envase {
        var e = Envase()
        if let (v, ml) = medida(texto ?? "") { e.entero = v; e.ml = ml }
        else if let q = cantidad, q > 0 { e.entero = q; e.ml = unidad?.lowercased() == "ml" }
        if let r = racion, r > 0 { e.racion = r; if e.entero == nil { e.ml = unidadRacion?.lowercased() == "ml" } }
        else if let (v, ml) = medida(textoRacion ?? "") { e.racion = v; if e.entero == nil { e.ml = ml } }
        if let r = e.racion, r > 3000 || r > (e.entero ?? r) { e.racion = nil }
        return e
    }
    /// la cantidad de una unidad: en un paquete de varias, lo que trae cada una
    private static func medida(_ s: String) -> (Double, Bool)? {
        let t = s.lowercased().replacingOccurrences(of: ",", with: ".")
        guard let re = try? NSRegularExpression(pattern: "(\\d+(?:\\.\\d+)?)\\s*(kg|gr|g|ml|cl|dl|l)\\b"), let m = re.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)),
              let n = Range(m.range(at: 1), in: t), let u = Range(m.range(at: 2), in: t), let v = Double(t[n]), v > 0 else { return nil }
        let k: [String: (Double, Bool)] = ["kg": (1000, false), "gr": (1, false), "g": (1, false), "ml": (1, true), "cl": (10, true), "dl": (100, true), "l": (1000, true)]
        guard let (f, ml) = k[String(t[u])] else { return nil }
        return (v * f, ml)
    }
    /// lo que se suele tomar de una vez: la lata entera, pero no la botella de dos litros
    var normal: Double {
        if let e = entero, e <= (ml ? 750 : 150) { return e }
        return racion ?? (ml ? 250 : 100)
    }
    var opciones: [(nombre: String, cantidad: Double)] {
        var l: [(String, Double)] = []
        if let e = entero { l += [("Entero", e), ("Medio", e / 2)] }
        if let r = racion, r != entero { l.append(("Ración", r)) }
        return l
    }
}

struct Comida: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var date: String
    var time: String
    var text: String
    var items: [Bocado]
    var total: Macros { items.reduce(Macros()) { $0 + $1.macros } }
    /// entre cuánto y cuánto: más margen si las cantidades las he puesto yo
    var range: ClosedRange<Double> {
        let m = items.reduce(0) { $0 + $1.macros.kcal * ($1.exact ? 0.1 : 0.25) }
        let lo = ((total.kcal - m) / 10).rounded() * 10, hi = ((total.kcal + m) / 10).rounded() * 10
        return max(0, lo)...max(lo, hi)
    }
    var slot: String {
        let h = Int(time.prefix(2)) ?? 12
        return h < 12 ? "Desayuno" : h < 17 ? "Comida" : h < 20 ? "Merienda" : "Cena"
    }
}

/// comidas que apunta Claude desde fuera: vienen con número de versión para poder corregirlas
struct ComidaFuera: Codable { var id: String; var rev: Int; var date: String; var time: String; var text: String; var items: [Bocado]; var borrada: Bool? }

enum Buzon {
    /// junta lo que llega; `hechas` guarda la última versión recogida de cada una, para no pisar lo que cambies tú
    static func juntar(_ fuera: [ComidaFuera], en meals: inout [Comida], hechas: inout [String: Int]) -> Int {
        var n = 0
        for f in fuera where f.rev > hechas[f.id] ?? 0 {
            hechas[f.id] = f.rev; n += 1
            let c = Comida(id: f.id, date: f.date, time: f.time, text: f.text, items: f.items)
            if let i = meals.firstIndex(where: { $0.id == f.id }) { if f.borrada == true { meals.remove(at: i) } else { meals[i] = c } }
            else if f.borrada != true { meals.append(c) }
        }
        return n
    }
}

struct Alimento {
    var name: String
    var words: [String]
    /// por 100 g, como se come
    var per: Macros
    /// ración normal, ración cuando acompaña y lo que pesa una unidad
    var portion: Double, side: Double, unit: Double
    /// lo que crece al cocerse (1 = no cambia)
    var grow: Double
    var kind: String
}

enum Alimentos {
    static let all: [Alimento] = [
        // hidratos (cocidos)
        a("Pasta", "macarrones|espaguetis|espagueti|pasta|tallarines|fideos|espirales|lazos|tagliatelle|noodles|ravioli|raviolis", 155, 5.5, 30, 1, 1.8, 250, 120, 0, 2.3, "hidrato"),
        a("Arroz", "arroz|risotto", 130, 2.7, 28, 0.3, 0.4, 200, 120, 0, 2.7, "hidrato"),
        a("Arroz integral", "arroz integral", 123, 2.7, 25.5, 1, 1.8, 200, 120, 0, 2.6, "hidrato"),
        a("Quinoa", "quinoa", 120, 4.4, 21, 1.9, 2.8, 180, 100, 0, 2.7, "hidrato"),
        a("Cuscús", "cuscus|cous cous", 112, 3.8, 23, 0.2, 1.4, 180, 100, 0, 2.5, "hidrato"),
        a("Patata cocida", "patata|patatas|pure de patata|papas|patata cocida|patata asada|patatas asadas", 85, 1.9, 18.5, 0.1, 1.8, 200, 130, 150, 1, "hidrato"),
        a("Patatas fritas", "patatas fritas|patatas bravas|bravas|papas fritas|patatas deluxe|patatas gajo", 290, 3.4, 37, 14.5, 3.5, 130, 110, 0, 1, "frito"),
        a("Patatas fritas de bolsa", "patatas de bolsa|bolsa de patatas|chips|doritos|gublins|ruffles|pringles", 535, 6, 52, 34, 4.5, 45, 30, 0, 1, "ultra"),
        a("Boniato", "boniato|batata", 90, 2, 21, 0.2, 3.3, 180, 120, 180, 1, "hidrato"),
        a("Pan", "pan|barra de pan|pan blanco|tostada|tostadas|bocadillo|bocata|baguette|pan de hamburguesa|panecillo|pulga", 265, 8.5, 52, 1.8, 2.7, 60, 50, 35, 1, "hidrato"),
        a("Pan integral", "pan integral|tostada integral|tostadas integrales", 245, 9.5, 43, 3, 7, 60, 50, 35, 1, "hidrato"),
        a("Pan de molde", "pan de molde|sandwich|sandwiches", 260, 8, 48, 3.5, 3, 56, 56, 28, 1, "hidrato"),
        a("Tortilla de trigo", "tortilla de trigo|tortillas de trigo|fajita|fajitas|wrap|durum", 305, 8, 50, 7.5, 3, 60, 60, 60, 1, "hidrato"),
        a("Avena", "avena|copos de avena|porridge|gachas", 375, 13, 60, 7, 10, 50, 40, 0, 1, "hidrato"),
        a("Cereales", "cereales|muesli|granola|corn flakes", 385, 8, 75, 5, 6, 45, 40, 0, 1, "hidrato"),
        // legumbre
        a("Lentejas", "lentejas", 116, 9, 20, 0.4, 7.9, 300, 150, 0, 2.4, "legumbre"),
        a("Garbanzos", "garbanzos|garbanzo", 145, 8, 23, 2.5, 7, 220, 120, 0, 2.3, "legumbre"),
        a("Alubias", "alubias|judias blancas|judias pintas|frijoles|habichuelas|fabada", 115, 8, 20, 0.6, 7, 250, 130, 0, 2.4, "legumbre"),
        a("Hummus", "hummus|humus", 235, 7.5, 14, 16, 6, 60, 40, 0, 1, "legumbre"),
        a("Tofu", "tofu", 125, 13, 2, 7.5, 1, 150, 100, 0, 1, "proteina"),
        // carne
        a("Pechuga de pollo", "pollo|pechuga de pollo|pechuga|pollo a la plancha", 160, 30, 0, 4, 0, 150, 100, 0, 1, "proteina"),
        a("Muslo de pollo", "muslo de pollo|contramuslo|contramuslos|muslos de pollo|pollo asado|alitas|alita", 215, 25, 0, 12.5, 0, 180, 120, 0, 1, "proteina"),
        a("Pollo empanado", "pollo empanado|nuggets|nugget|pollo frito|kfc|san jacobo|tiras de pollo|escalope|milanesa|cachopo", 270, 18, 16, 15, 1, 180, 100, 20, 1, "frito"),
        a("Pavo", "pavo|pechuga de pavo", 135, 29, 0, 1.7, 0, 150, 90, 0, 1, "proteina"),
        a("Fiambre de pavo", "pavo en lonchas|fiambre de pavo|jamon york|jamon cocido|lonchas de pavo", 105, 17, 2, 3, 0, 50, 40, 20, 1, "proteina"),
        a("Jamón serrano", "jamon serrano|jamon iberico|jamon", 240, 31, 0.3, 13, 0, 50, 35, 15, 1, "proteina"),
        a("Embutido", "chorizo|salchichon|fuet|mortadela|salami|embutido|lomo embuchado|sobrasada", 430, 22, 3, 37, 0, 40, 30, 0, 1, "procesado"),
        a("Beicon", "bacon|beicon|panceta", 480, 27, 1, 41, 0, 50, 30, 12, 1, "procesado"),
        a("Salchichas", "salchicha|salchichas|frankfurt|perrito|perrito caliente", 280, 12.5, 3, 24, 0, 120, 60, 40, 1, "procesado"),
        a("Carne picada", "carne picada|carne picada mixta|boloñesa|carne|albondigas|albondiga", 235, 23, 1, 15.5, 0, 130, 80, 30, 1, "proteina"),
        a("Ternera", "ternera|filete|bistec|entrecot|solomillo|chuleton", 205, 28, 0, 10, 0, 170, 100, 0, 1, "proteina"),
        a("Cerdo", "cerdo|lomo|lomo de cerdo|secreto|chuleta|chuletas|magro|costillas", 230, 27, 0, 13.5, 0, 160, 100, 0, 1, "proteina"),
        a("Hamburguesa", "hamburguesa|burger|whopper|big mac|cheeseburger", 255, 13.5, 21, 13, 1.4, 240, 200, 240, 1, "rapida"),
        a("Kebab", "kebab|shawarma|doner", 215, 12.5, 19, 9.5, 1.7, 350, 300, 350, 1, "rapida"),
        // pescado y huevo
        a("Atún en lata", "atun|lata de atun|latas de atun|atun en lata|bonito", 150, 25, 0, 5.5, 0, 60, 56, 56, 1, "pescado"),
        a("Salmón", "salmon|salmon ahumado", 206, 22, 0, 13, 0, 150, 60, 0, 1, "pescado"),
        a("Pescado blanco", "merluza|bacalao|lubina|dorada|pescado|lenguado|rape|panga|tilapia", 105, 21, 0, 2, 0, 180, 120, 0, 1, "pescado"),
        a("Sardinas", "sardina|sardinas|caballa|boqueron|boquerones|anchoas", 205, 23, 0, 12, 0, 90, 60, 30, 1, "pescado"),
        a("Gambas", "gamba|gambas|langostinos|langostino", 95, 21, 0.5, 0.8, 0, 120, 70, 12, 1, "pescado"),
        a("Calamares", "calamares|calamar|sepia|chipirones|rabas", 190, 15, 12, 9, 0.5, 150, 90, 0, 1, "pescado"),
        a("Sushi", "sushi|maki|makis|nigiri|nigiris|uramaki|poke", 150, 6, 26, 2.5, 1, 260, 150, 28, 1, "hidrato"),
        a("Huevo", "huevo|huevos|huevo cocido|huevos fritos|huevo frito|huevos revueltos", 155, 13, 1.1, 11, 0, 110, 55, 55, 1, "proteina"),
        a("Claras", "clara|claras", 48, 11, 0.7, 0.2, 0, 100, 60, 33, 1, "proteina"),
        a("Tortilla francesa", "tortilla francesa|tortilla", 180, 12.5, 1, 14, 0, 120, 100, 120, 1, "proteina"),
        a("Tortilla de patata", "tortilla de patata|tortilla de patatas|tortilla española|pincho de tortilla", 185, 6.5, 14, 11.5, 1.4, 180, 120, 120, 1, "hidrato"),
        // lácteos
        a("Leche", "leche|vaso de leche|leche semidesnatada", 46, 3.3, 4.7, 1.6, 0, 200, 120, 0, 1, "lacteo"),
        a("Yogur natural", "yogur|yogures|yogur natural", 61, 4, 5, 3, 0, 125, 125, 125, 1, "lacteo"),
        a("Yogur griego", "yogur griego", 115, 5.5, 4, 9.5, 0, 125, 125, 125, 1, "lacteo"),
        a("Yogur de proteínas", "yogur proteico|yogur de proteinas|skyr|queso batido|yopro", 60, 10, 4, 0.3, 0, 180, 125, 160, 1, "proteina"),
        a("Queso", "queso|queso rallado|queso curado|gouda|cheddar|mozzarella|emmental|parmesano", 360, 24, 1.5, 29, 0, 35, 25, 20, 1, "lacteo"),
        a("Queso fresco", "queso fresco|burgos|requeson|cottage|feta", 165, 13, 3.5, 11, 0, 80, 50, 0, 1, "lacteo"),
        a("Helado", "helado|helados|cornete|magnum", 220, 3.8, 26, 11.5, 0.7, 100, 80, 80, 1, "dulce"),
        // verdura y fruta
        a("Ensalada", "ensalada|lechuga|rucula|canonigos|ensalada verde", 20, 1.4, 2.5, 0.3, 1.6, 150, 80, 0, 1, "verdura"),
        a("Tomate", "tomate|tomates|tomate natural|tomates cherry", 20, 0.9, 3.7, 0.2, 1.2, 150, 100, 120, 1, "verdura"),
        a("Tomate frito", "tomate frito|salsa de tomate|tomate triturado|salsa boloñesa", 75, 1.5, 9, 3.6, 1.5, 80, 80, 0, 1, "salsa"),
        a("Verdura", "verdura|verduras|menestra|parrillada de verduras|judias verdes|acelgas|espinacas|coliflor|calabacin|berenjena|esparragos|pimiento|pimientos|zanahoria|zanahorias|champiñones|setas|pepino|cebolla|repollo|col|alcachofas", 35, 2, 5, 0.6, 2.6, 200, 90, 90, 1, "verdura"),
        a("Brócoli", "brocoli|brecol", 35, 2.8, 4.5, 0.4, 3, 200, 100, 0, 1, "verdura"),
        a("Guisantes", "guisantes|maiz|habas", 85, 5, 14, 0.8, 5, 120, 60, 0, 1, "verdura"),
        a("Gazpacho", "gazpacho|salmorejo", 60, 1, 5, 4, 0.9, 250, 200, 0, 1, "verdura"),
        a("Crema de verduras", "crema de calabaza|crema de calabacin|pure de verduras|crema de verduras|sopa|caldo|sopa de verduras", 45, 1.2, 6, 1.8, 1.4, 300, 250, 0, 1, "verdura"),
        a("Aguacate", "aguacate|aguacates|guacamole", 160, 2, 3, 15, 6.7, 80, 50, 150, 1, "grasa"),
        a("Plátano", "platano|platanos|banana", 90, 1.1, 21, 0.3, 2.6, 120, 100, 120, 1, "fruta"),
        a("Manzana", "manzana|manzanas|pera|peras", 53, 0.3, 13, 0.2, 2.3, 170, 120, 170, 1, "fruta"),
        a("Naranja", "naranja|naranjas|mandarina|mandarinas|kiwi|kiwis|melocoton", 46, 0.9, 10, 0.2, 2.2, 140, 100, 120, 1, "fruta"),
        a("Fruta", "fruta|fresas|fresa|uvas|melon|sandia|piña|arandanos|frutos rojos|cerezas|mango", 45, 0.7, 10, 0.2, 1.6, 150, 100, 120, 1, "fruta"),
        a("Zumo", "zumo|zumo de naranja|jugo", 45, 0.6, 10.5, 0.1, 0.2, 220, 200, 200, 1, "dulce"),
        // grasas y salsas
        a("Aceite de oliva", "aceite|aceite de oliva|aove", 890, 0, 0, 100, 0, 10, 10, 0, 1, "grasa"),
        a("Mantequilla", "mantequilla|margarina", 735, 0.6, 0.6, 81, 0, 10, 10, 0, 1, "grasa"),
        a("Mayonesa", "mayonesa|alioli|salsa cesar|salsa de yogur", 620, 1.2, 3, 68, 0, 20, 20, 0, 1, "salsa"),
        a("Kétchup", "ketchup|barbacoa|salsa barbacoa|mostaza", 110, 1.3, 25, 0.3, 0.5, 20, 20, 0, 1, "salsa"),
        a("Nata", "nata|carbonara|bechamel|salsa de nata|salsa carbonara", 230, 4, 6, 21, 0, 80, 60, 0, 1, "salsa"),
        a("Pesto", "pesto", 460, 5, 6, 46, 2, 30, 30, 0, 1, "salsa"),
        a("Frutos secos", "nueces|almendras|frutos secos|cacahuetes|anacardos|pistachos|avellanas|pipas", 600, 20, 14, 51, 9, 30, 20, 1.5, 1, "grasa"),
        a("Crema de cacahuete", "crema de cacahuete|mantequilla de cacahuete", 610, 26, 14, 50, 7, 20, 20, 0, 1, "grasa"),
        a("Aceitunas", "aceitunas|olivas", 150, 1, 1.5, 15.5, 3, 40, 25, 4, 1, "grasa"),
        // comida rápida y platos
        a("Pizza", "pizza|pizzas|porcion de pizza|trozo de pizza", 265, 11, 31, 10.5, 2.2, 350, 200, 110, 1, "rapida"),
        a("Croquetas", "croquetas|croqueta", 240, 7, 21, 14, 1.2, 150, 90, 30, 1, "frito"),
        a("Empanada", "empanada|empanadilla|empanadillas", 290, 8, 28, 16, 1.6, 120, 80, 45, 1, "frito"),
        a("Paella", "paella|arroz con pollo", 155, 8, 20, 4.5, 0.8, 320, 250, 0, 1, "hidrato"),
        a("Cocido", "cocido|puchero|estofado|guiso", 135, 9, 11, 6, 2.2, 350, 250, 0, 1, "legumbre"),
        a("Taco", "taco|tacos|burrito|burritos|quesadilla|nachos", 220, 10, 22, 10, 2.8, 250, 150, 95, 1, "rapida"),
        a("Lasaña", "lasaña|canelones", 145, 8, 13, 6.8, 1.2, 320, 250, 0, 1, "hidrato"),
        // dulce y bebidas
        a("Chocolate", "chocolate|chocolatina|kitkat|bombones|onza de chocolate|onzas de chocolate|nutella|nocilla", 540, 6.5, 57, 31, 5, 30, 20, 10, 1, "dulce"),
        a("Galletas", "galleta|galletas|oreo|bizcocho|magdalena|magdalenas|muffin", 460, 6, 66, 19, 2.5, 40, 30, 10, 1, "dulce"),
        a("Bollería", "croissant|cruasan|donut|donuts|napolitana|bolleria|palmera|churros|churro|porras", 420, 6.5, 47, 23, 1.8, 70, 60, 70, 1, "dulce"),
        a("Turrón", "turron|polvorones|polvoron|mantecados|roscon|tarta|pastel", 440, 8, 50, 23, 3, 60, 40, 35, 1, "dulce"),
        a("Azúcar", "azucar|miel|mermelada", 350, 0.2, 87, 0, 0.3, 10, 10, 0, 1, "dulce"),
        a("Refresco", "coca cola|cocacola|refresco|fanta|sprite|nestea|aquarius", 40, 0, 10, 0, 0, 330, 330, 330, 1, "dulce"),
        a("Refresco sin azúcar", "coca cola zero|cocacola zero|zero|refresco zero|coca zero|refresco sin azucar|agua|agua con gas", 0.5, 0, 0, 0, 0, 330, 330, 330, 1, "bebida"),
        a("Bebida energética", "monster|red bull|redbull|bebida energetica|burn", 47, 0, 11.5, 0, 0, 500, 500, 500, 1, "dulce"),
        a("Bebida energética sin azúcar", "monster zero|monster blanco|monster ultra|monster sin azucar|red bull zero", 3, 0, 0.8, 0, 0, 500, 500, 500, 1, "bebida"),
        a("Café con leche", "cafe con leche|cortado|cafe|colacao|cola cao|capuchino", 35, 2, 4, 1.2, 0, 180, 150, 180, 1, "bebida"),
        a("Café solo o té", "cafe solo|te|infusion|te verde|americano", 1, 0.1, 0, 0, 0, 150, 150, 150, 1, "bebida"),
        a("Cerveza", "cerveza|cervezas|caña|cañas|tercio|botellin|jarra", 43, 0.4, 3.5, 0, 0, 330, 330, 330, 1, "alcohol"),
        a("Vino", "vino|copa de vino|tinto|cava|sidra", 80, 0.1, 2.5, 0, 0, 150, 150, 150, 1, "alcohol"),
        a("Cubata", "cubata|cubatas|copa|copas|gin tonic|ron cola|mojito|chupito", 95, 0, 9, 0, 0, 280, 280, 280, 1, "alcohol"),
        a("Batido de proteínas", "batido de proteinas|proteina|whey|scoop|cazo de proteina|batido", 385, 78, 7, 6, 0, 30, 30, 30, 1, "proteina"),
        a("Barrita", "barrita|barritas|barrita de proteinas", 370, 28, 36, 12, 6, 50, 50, 50, 1, "ultra"),
    ]
    private static func a(_ n: String, _ w: String, _ k: Double, _ p: Double, _ c: Double, _ f: Double, _ fi: Double, _ por: Double, _ side: Double, _ u: Double, _ g: Double, _ kind: String) -> Alimento {
        Alimento(name: n, words: w.split(separator: "|").map { plain(String($0)) }, per: Macros(kcal: k, prot: p, carb: c, fat: f, fiber: fi), portion: por, side: side, unit: u, grow: g, kind: kind)
    }
    static func plain(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES")).lowercased() }
    static func by(_ name: String) -> Alimento? { all.first { $0.name == name } }

    /// el que tenga la palabra más larga dentro del texto
    static func find(_ t: String) -> (food: Alimento, at: Int)? {
        let s = " " + t + " "
        var best: (Alimento, Int, Int)? = nil
        for f in all { for w in f.words where w.count > (best?.1 ?? 0) { if let r = s.range(of: " " + w + " ") { best = (f, w.count, s.distance(from: s.startIndex, to: r.lowerBound)) } } }
        return best.map { ($0.0, $0.2) }
    }

    // MARK: leer una frase

    static func read(_ text: String, date: String, time: String) -> (meal: Comida, unknown: [String]) {
        var items: [Bocado] = [], unknown: [String] = []
        for (part, side) in split(text) {
            guard let hit = find(part) else {
                let w = part.trimmingCharacters(in: .whitespaces)
                if w.count > 2 && !["nada", "mas", "algo", "todo"].contains(w) { unknown.append(w) }
                continue
            }
            var f = hit.food
            // «con tomate» en la pasta o la pizza es salsa, no una ensalada
            if side, f.name == "Tomate", let last = items.last, ["Pasta", "Arroz", "Pizza", "Lasaña"].contains(last.name), let t = by("Tomate frito") { f = t }
            let (g, exact) = amount(part, f, side)
            let raw = f.grow > 1 && part.contains("crudo")
            items.append(make(f, grams: g, exact: exact, raw: raw))
        }
        return (Comida(date: date, time: time, text: text.trimmingCharacters(in: .whitespacesAndNewlines), items: items), unknown)
    }
    static func make(_ f: Alimento, grams g: Double, exact: Bool, raw: Bool) -> Bocado { Bocado(name: f.name, grams: g, macros: f.per * (g * (raw ? f.grow : 1) / 100), exact: exact, raw: raw) }

    private static let numbers = ["un": 1.0, "una": 1, "uno": 1, "dos": 2, "tres": 3, "cuatro": 4, "cinco": 5, "seis": 6, "ocho": 8, "diez": 10, "doce": 12, "medio": 0.5, "media": 0.5, "par": 2]

    private static func amount(_ p: String, _ f: Alimento, _ side: Bool) -> (Double, Bool) {
        func num(_ re: String) -> Double? { group(re, p).flatMap(Double.init) }
        if let k = num("(\\d+(?:\\.\\d+)?)\\s*(?:kg|kilos?)\\b") { return (k * 1000, true) }
        if let g = num("(\\d+(?:\\.\\d+)?)\\s*(?:gr|grs|g|gramos|ml|mililitros)\\b") { return (g, true) }
        if let c = num("(\\d+(?:\\.\\d+)?)\\s*cl\\b") { return (c * 10, true) }
        if let l = num("(\\d+(?:\\.\\d+)?)\\s*(?:l|litros?)\\b") { return (l * 1000, true) }
        // cuántos: en cifra o en letra
        var n = 1.0, said = false
        if let d = num("\\b(\\d+(?:\\.\\d+)?)\\b") { n = d; said = true }
        else { for w in p.split(separator: " ") { if let v = numbers[String(w)] { n = v; said = true; break } } }
        func has(_ w: String) -> Bool { p.range(of: "\\b(?:" + w + ")\\b", options: .regularExpression) != nil }
        let base = side ? f.side : f.portion
        if has("cucharadas?|cucharas?") { return (n * (f.per.fat > 90 ? 10 : 15), true) }
        if has("cucharaditas?") { return (n * 5, true) }
        if has("vasos?|tazas?") { return (n * 200, true) }
        if has("puñados?|punados?") { return (n * 30, false) }
        if has("chorros?|chorrito|poco|poca|poquito") { return (base * 0.5, false) }
        if has("rebanadas?|lonchas?|onzas?|latas?|botes?|tercios?|botellines?|porcion|porciones|trozos?|piezas?|unidades|unidad|scoops?|cazos?") && f.unit > 0 { return (n * f.unit, said) }
        if has("platos?|raciones|racion|bol|boles|cuencos?|menus?") { return (n * f.portion * (has("platazo|grande") ? 1.4 : has("pequeñ[oa]|pequen[oa]") ? 0.7 : 1), false) }
        if said && f.unit > 0 { return (n * f.unit, true) }
        if said && n < 1 { return (base * n, false) }
        return (base * (has("grande|mucho|mucha|doble") ? 1.4 : has("pequen[oa]") ? 0.7 : 1), false)
    }

    /// trozos de la frase y si acompañan al anterior («con tomate»)
    private static func split(_ s: String) -> [(String, Bool)] {
        var t = " " + plain(s) + " "
        t = t.replacingOccurrences(of: "(\\d),(\\d)", with: "$1.$2", options: .regularExpression)
        t = t.replacingOccurrences(of: "(\\d)(kg|gr|g|ml|cl|l)\\b", with: "$1 $2", options: .regularExpression)
        // nombres que llevan «con» o «y» dentro
        for (k, v) in [("cafe con leche", "cafe_con_leche"), ("agua con gas", "agua_con_gas"), ("arroz con pollo", "arroz_con_pollo"), ("medio y", "medio")] { t = t.replacingOccurrences(of: k, with: v) }
        t = t.replacingOccurrences(of: "\\b(?:he comido|he cenado|he desayunado|me he tomado|me he comido|he tomado|para (?:comer|cenar|desayunar)|hoy|de postre|para beber|ademas|tambien|luego|despues|desayuno|comida|merienda|cena)\\b", with: "|", options: .regularExpression)
        t = t.replacingOccurrences(of: "[,;\\n+]|\\. ", with: "|", options: .regularExpression).replacingOccurrences(of: " y ", with: "|&").replacingOccurrences(of: " con ", with: "|>").replacingOccurrences(of: " sin ", with: "|-")
        var out: [(String, Bool)] = [], side = false
        for x in t.components(separatedBy: "|") {
            var p = x
            if p.hasPrefix("-") { continue }   // «sin azúcar» no se come
            if p.hasPrefix(">") { side = true; p.removeFirst() } else if p.hasPrefix("&") { p.removeFirst() } else { side = false }
            p = p.replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "[^a-z0-9ñ. ]", with: " ", options: .regularExpression).split(separator: " ").joined(separator: " ")
            if !p.isEmpty { out.append((p, side)) }
        }
        return out
    }
    private static func group(_ re: String, _ s: String) -> String? {
        guard let x = try? NSRegularExpression(pattern: re), let m = x.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)), let r = Range(m.range(at: 1), in: s) else { return nil }
        return String(s[r])
    }
}

// MARK: - Consejos

enum Consejos {
    /// lo más útil de ese día según lo que buscas y lo que comes
    static func day(_ meals: [Comida], target t: Macros, closed: Bool, body b: Cuerpo = Cuerpo(), diet: String = "", never: [String] = []) -> [(icon: String, text: String)] {
        guard !meals.isEmpty else { return [] }
        let m = meals.reduce(Macros()) { $0 + $1.total }, items = meals.flatMap(\.items), lose = b.aim == "perder" || b.aim == "recomponer", gain = b.aim == "ganar"
        func kind(_ k: String...) -> [Bocado] { items.filter { b in (Alimentos.by(b.name) ?? Alimentos.find(Alimentos.plain(b.name))?.food).map { k.contains($0.kind) } ?? false } }
        var out: [(String, String)] = []
        let veg = kind("verdura", "fruta").reduce(0) { $0 + $1.grams }, left = t.kcal - m.kcal
        if closed && m.kcal < t.kcal * 0.6 { out.append(("exclamationmark.circle.fill", "Muy poca comida para lo que gastas. Si no es que falta algo por apuntar, come más: quedarse tan corto cuesta músculo y suele acabar en atracón.")) }
        if m.prot < t.prot * (closed ? 0.8 : 0.4) && (closed || meals.count >= 2) {
            let g = Int(t.prot - m.prot)
            let ideas = proteina(diet, never)
            out.append(("fish.fill", "Te faltan unos \(g) g de proteína\(lose ? ", lo que protege el músculo mientras pierdes grasa" : gain ? ", y sin ella el músculo no crece" : ""). \(ideas)"))
        }
        if gain && !closed && meals.count >= 3 && left > t.kcal * 0.35 { out.append(("plus.circle.fill", "Te quedan \(Int((left / 50).rounded() * 50)) kcal para ganar peso. Lo más fácil: \(diet == "vegana" ? "frutos secos, pan con crema de cacahuete o un batido con avena" : "leche, frutos secos, arroz de más o un batido con avena").")) }
        if gain && closed && left > 250 && m.kcal >= t.kcal * 0.6 { out.append(("plus.circle.fill", "Te has quedado \(Int((left / 10).rounded() * 10)) kcal corto. Para ganar músculo hace falta llegar casi todos los días.")) }
        if lose && closed && left < -250 { out.append(("scalemass.fill", "Hoy te has pasado unas \(Int((-left / 10).rounded() * 10)) kcal. No lo compenses pasando hambre mañana: vuelve a lo tuyo y la semana sale igual.")) }
        if veg < 200 && meals.count >= 2 { out.append(("carrot.fill", lose ? "Poca verdura y fruta hoy. Media bandeja de verdura en la cena llena mucho por muy pocas calorías." : "Poca verdura y fruta hoy. Añade una ensalada a la cena o una pieza de fruta de postre.")) }
        let sweet = kind("dulce", "ultra").reduce(0) { $0 + $1.macros.kcal }
        if sweet > t.kcal * 0.15 { out.append(("cube.fill", "El \(Int(sweet / max(m.kcal, 1) * 100)) % de lo que has comido han sido dulces, refrescos o bolsas. \(lose ? "Cambiar la bebida por una sin azúcar es lo que menos cuesta." : "Deja sitio para comida que alimente más.")")) }
        if !kind("alcohol").isEmpty { out.append(("wineglass.fill", b.pregnant ? "En el embarazo y la lactancia, lo seguro es no beber alcohol." : gain || b.gym ? "El alcohol frena la recuperación del músculo y suma sin saciar." : "El alcohol suma sin saciar. Alternar con agua te lo deja en la mitad.")) }
        if closed && b.carbs != "menos" && m.fat > t.fat * 1.35 { out.append(("drop.fill", "La grasa se ha ido a \(Int(m.fat)) g de \(Int(t.fat)). Suele estar en el aceite, el queso y las salsas: ahí es donde más se recorta sin comer menos.")) }
        if kind("rapida", "frito").count >= 2 { out.append(("flame.fill", "Dos cosas fritas o de comida rápida en el día. Mañana, algo de horno o plancha y listo.")) }
        if closed && m.fiber < 15 && m.kcal > t.kcal * 0.6 { out.append(("leaf.fill", "Solo \(Int(m.fiber)) g de fibra, y te vienen bien \(Int(t.fiber)). Legumbre, fruta con piel o pan integral lo arreglan.")) }
        else if m.fiber >= t.fiber { out.append(("leaf.fill", "Muy bien de fibra. Es de lo que más ayuda a no tener hambre.")) }
        if closed && abs(left) < t.kcal * 0.1 && m.prot >= t.prot * 0.8 { out.insert(("star.fill", "Día redondo: energía justa y buena proteína."), at: 0) }
        return Array(out.prefix(3)).map { (icon: $0.0, text: $0.1) }
    }
    /// de dónde sacar la proteína con lo que sí comes
    private static func proteina(_ diet: String, _ never: [String]) -> String {
        let l: [(String, [String])] = diet == "vegana" ? [("tofu", []), ("un plato de lentejas", ["legumbre"]), ("yogur de soja", []), ("soja texturizada", [])]
            : diet == "vegetariana" ? [("yogur de proteínas", ["lacteo"]), ("dos huevos", ["huevo"]), ("queso batido", ["lacteo"]), ("tofu", []), ("un plato de lentejas", ["legumbre"])]
            : [("un yogur de proteínas", ["lacteo"]), ("dos huevos", ["huevo"]), ("una lata de atún", ["pescado"]), ("pechuga de pollo", ["pollo"]), ("tofu", [])]
        let ok = l.filter { !$0.1.contains(where: never.contains) }.map(\.0).prefix(3)
        let t = ok.count < 2 ? ok.first ?? "" : ok.dropLast().joined(separator: ", ") + " o " + ok.last!
        return "Ayudan mucho: \(t)."
    }
}
