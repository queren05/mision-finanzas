import Foundation

/// datos de ejemplo solo para las capturas del simulador (argumento -demo); nunca se usan en el iPhone
enum Demo {
    static func fill(_ store: Store) {
        var st = store.s
        st.films = [
            Film(kind: .pelicula, title: "Dune: Parte dos", year: "2024", director: "Denis Villeneuve", runtime: 166, status: .vista, rating: 4.5, liked: true, review: "Brutal en el cine.", watched: [Day.add(Day.today, days: -1)]),
            Film(kind: .pelicula, title: "Oppenheimer", year: "2023", director: "Christopher Nolan", runtime: 180, status: .vista, rating: 4, watched: [Day.add(Day.today, days: -5)]),
            Film(kind: .serie, title: "The Bear", year: "2022", season: "Temporada 1", status: .viendo, rating: 4.5, liked: true, watched: [Day.add(Day.today, days: -3)]),
            Film(kind: .pelicula, title: "Interstellar", year: "2014", director: "Christopher Nolan", runtime: 169, status: .vista, rating: 5, liked: true, watched: [Day.add(Day.today, days: -12), "2023-02-10"]),
            Film(kind: .serie, title: "Breaking Bad", year: "2008", status: .quiero),
            Film(kind: .pelicula, title: "La La Land", year: "2016", director: "Damien Chazelle", status: .quiero),
        ]
        st.films[0].imdb = "tt15239678"
        var sm = Smoke()
        let hace: TimeInterval = 796_980   // 9 días, 5 h y 23 min
        sm.start = Date().addingTimeInterval(-hace)
        sm.perDay = 18; sm.packPrice = 5.6
        sm.reasons = ["Respirar mejor cuando corro", "Ahorrar para el viaje a Japón"]
        sm.wish = "Viaje a Japón"; sm.wishPrice = 1200
        sm.cravings = [Date().addingTimeInterval(-86400), Date().addingTimeInterval(-3 * 86400)]
        sm.pledges = (0..<6).map { Day.add(Day.today, days: -$0) }
        sm.seen = smokeBadges.filter { badgeProgress($0, sm, Date()) >= 1 }.map(\.id)
        st.smoke = sm
        var y = YearState(); y.start = Day.add(Day.today, days: -60)
        if !ProcessInfo.processInfo.arguments.contains("-antes") { for i in y.metas.indices { y.metas[i].from = nil } }
        for k in 0..<60 {
            let d = Day.add(Day.today, days: -k), h = (k * 37 + 11) % 10
            if k > 0 { y.set("food", d, h < 7) }
            if k > 0 || true { y.set("pill:minoxidil", d, k == 0 ? true : h != 3, time: k == 0 ? "09:12" : "22:0\(h)") }
            y.set("pill:dutasterida", d, k == 0 ? true : h != 3, time: k == 0 ? "09:12" : "22:0\(h)")
        }
        func gym(_ t: String, _ k: Int) { y.workouts.append(GymParser.parse(t, date: Day.add(Day.today, days: -k), weight: 75)) }
        gym("Press banca 4x10 con 45 kg, jalón al pecho 3x12 con 50 y 20 min de cinta", 0)
        gym("Sentadilla 4x10 con 60 kg, prensa 3x12 con 100 kg, gemelos 3x15 con 40 kg", 2)
        gym("Press banca 4x10 con 42,5 kg, jalón al pecho 3x12 con 45, curl martillo 3x12 con 12", 5)
        gym("Sentadilla 4x10 con 55 kg, correr 4 km en 25 min", 7)
        gym("Press banca 4x10 con 40 kg, jalón al pecho 3x10 con 45", 9)
        y.wins = [Win(date: Day.today, text: "He subido de peso en press banca"), Win(date: Day.add(Day.today, days: -1), text: "Una semana sin pedir comida a domicilio")]
        y.money.left = 84.3; y.money.weekly = 130; y.money.updated = Date()
        for k in 1...3 { y.money.done[Day.add(YearState.monday(Day.today), days: -7 * k)] = true }
        for id in ["pollo-arroz", "fajitas", "lentejas", "pasta-atun", "tortilla-patata", "chili", "salmon-patata", "patata-asada", "wok-pollo", "garbanzos-espinacas"] { y.food.liked.append(id) }
        y.food.makeMenu(from: YearState.monday(Day.today))
        y.body = Cuerpo(height: 178, born: 1998, sex: "h", aim: "perder", ready: true, goalWeight: 72, gym: true, level: "medio", days: 4, focus: [.pecho])
        for k in 0..<18 { y.weights[Day.add(Day.today, days: -k)] = ((75 + Double(k) * 0.08 + [0.2, -0.3, 0.1, 0.3, -0.1][k % 5]) * 10).rounded() / 10 }
        y.weight = 75; y.food.saved = ["pollo-arroz", "chili"]; y.food.maybe = ["quinoa"]
        for (k, t, h) in [(0, "café con leche y 2 tostadas con aguacate", "08:40"), (0, "200 g de macarrones con tomate y carne picada", "14:30"), (0, "un yogur griego y un plátano", "18:10"), (1, "un plato de lentejas, una manzana y un café solo", "14:20"), (1, "hamburguesa con patatas fritas y una coca cola", "21:30"), (1, "avena con leche y un plátano", "09:00"), (2, "150 g de pollo con arroz y ensalada", "14:15"), (2, "tortilla de patatas con ensalada", "21:20"), (3, "salmón con patatas y brócoli", "14:30"), (3, "dos huevos con pan", "21:00"), (4, "paella y una cerveza", "15:00"), (4, "pizza", "21:30")] {
            y.meals.append(Alimentos.read(t, date: Day.add(Day.today, days: -k), time: h).meal)
        }
        if ProcessInfo.processInfo.arguments.contains("-sinpastilla") { for p in y.pills { y.set("pill:" + p.id, Day.today, nil) } }
        st.year = y
        store.vital = [VitalItem(id: "steps", title: "Pasos", value: "6.482", unit: "", color: "#86ddb4", symbol: "figure.walk"), VitalItem(id: "activeEnergy", title: "Kcal activas", value: "412", unit: "kcal", color: "#ffa983", symbol: "bolt.fill"),
                       VitalItem(id: "sleep", title: "Sueño", value: "7 h 12", unit: "", color: "#bfaeff", symbol: "bed.double.fill"), VitalItem(id: "restingHR", title: "En reposo", value: "58", unit: "lpm", color: "#f2afcb", symbol: "heart.fill")]
        store.s = st
        // pósteres de verdad para las capturas
        Task { @MainActor in
            for f in store.s.films where f.poster == nil {
                if let r = await FilmSearch.search(f.title, kind: f.kind).first { var n = f; n.posterURL = r.film.posterURL; await store.add(n) }
            }
        }
    }
}
