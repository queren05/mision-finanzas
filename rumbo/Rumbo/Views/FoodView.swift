import SwiftUI

/// Comer: lo que llevas hoy y, debajo, la cocina
struct FoodView: View {
    @Environment(Store.self) private var store
    @State private var day = Day.today
    @State private var path: [Cocina] = []
    @State private var open: Recipe? = nil
    @State private var apunte: Apunte? = nil
    @State private var editing: Comida? = nil
    @State private var scan = false

    enum Cocina: Hashable { case descubrir, recetas, menu, compra, guardados, gustos }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 14) {
                    TiraDias(day: $day).padding(.horizontal, -16)
                    ResumenDia(day: day)
                    ForEach(Rato.allCases) { r in
                        RatoCard(rato: r, day: day, add: { apunte = Apunte(day: day, time: r.hour(day)) }, edit: { editing = $0 })
                    }
                    let tips = Consejos.day(store.meals(day), target: store.goal(day), closed: day < Day.today || Calendar.current.component(.hour, from: Date()) >= 21, body: store.s.year.body, diet: store.s.year.food.diet, never: store.s.year.food.never)
                    if !tips.isEmpty { ConsejosDia(l: tips) }
                    PreguntaBoton(ideas: ["¿Qué ceno hoy?", "¿Cómo voy esta semana?", "¿Qué me falta para llegar a la proteína?", "¿Qué cambio primero de lo que como?"], color: foodColor)
                    cocina
                    PesoCard()
                    if store.s.year.meals.count >= 3 { WeekFood(goal: store.goal(day).kcal) }
                }
                .frame(maxWidth: 700).frame(maxWidth: .infinity)
                .padding(.horizontal, 16).padding(.bottom, 84)
            }
            .appBackground()
            .overlay(alignment: .bottomTrailing) { mas }
            .navigationTitle(day == Day.today ? "Comer" : Day.header(day))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { SettingsButton() } }
            .navigationDestination(for: Cocina.self) { pagina($0) }
            .onChange(of: store.day) { _, d in day = d }
            .onAppear {
                let a = ProcessInfo.processInfo.arguments
                if a.contains("-menu") { path = [.menu] } else if a.contains("-compra") { path = [.compra] } else if a.contains("-recetas") { path = [.recetas] } else if a.contains("-descubrir") { path = [.descubrir] }
                if a.contains("-ia") { apunte = Apunte(day: day, time: "17:30") }
            }
        }
        .sheet(item: $open) { RecipeSheet(r: $0) }
        .sheet(item: $editing) { MealEditor(meal: $0) }
        .sheet(item: $apunte) { ComidaIA(a: $0) }
        .fullScreenCover(isPresented: $scan) {
            ScanSheet(foto: { Task { try? await Task.sleep(nanoseconds: 600_000_000); apuntar(camara: true) } }) { b in store.add(Comida(date: day, time: Rato.now.hour(day), text: b.name, items: [b])) }
        }
    }

    private func apuntar(camara: Bool = false) { apunte = Apunte(day: day, time: Rato.now.hour(day), camara: camara && UIImagePickerController.isSourceTypeAvailable(.camera)) }

    /// siempre a mano, sin tapar: escribirlo, foto o código
    private var mas: some View {
        Menu {
            Button { Haptic.tap(); apuntar() } label: { Label("Escribir", systemImage: "text.bubble") }
            Button { Haptic.tap(); apuntar(camara: true) } label: { Label("Hacer foto", systemImage: "camera") }
            Button { Haptic.tap(); scan = true } label: { Label("Código de barras", systemImage: "barcode.viewfinder") }
        } label: {
            Image(systemName: "plus").font(.title2.weight(.bold)).foregroundStyle(.black).frame(width: 58, height: 58).background(foodColor, in: Circle()).contentShape(Circle())
        }
        .menuOrder(.fixed).buttonStyle(.plain).shadow(color: .black.opacity(0.35), radius: 10, y: 4)
        .padding(.trailing, 16).padding(.bottom, 12).accessibilityLabel("Apuntar comida")
    }

    private var cocina: some View {
        let f = store.s.year.food, mon = YearState.monday(Day.today)
        let deck = f.deck().first ?? Recipes.all[0], sig = Day.add(mon, days: 7), week = (0..<14).lazy.compactMap { f.menu[Day.add(mon, days: $0)]?.first }.first
        let left = f.shopping(from: !f.hasMenu(from: mon) && f.hasMenu(from: sig) ? sig : mon).filter { !f.bought.contains($0.name) }.count
        return VStack(alignment: .leading, spacing: 12) {
            Text("Cocina").font(.title2.weight(.bold)).padding(.top, 10)
            Button { Haptic.tap(); path = [.descubrir] } label: { foto(deck, "Descubrir", "Platos nuevos para ti", 190) }
            HStack(spacing: 12) {
                Button { Haptic.tap(); path = [.recetas] } label: { foto(Recipes.by("carbonara") ?? deck, "Recetas", "\(Recipes.all.count) platos", 150) }
                Button { Haptic.tap(); path = [.menu] } label: { foto(week.flatMap(Recipes.by) ?? Recipes.by("pollo-arroz") ?? deck, "Ideas", "Para la semana", 150) }
            }
            HStack(spacing: 12) {
                Button { Haptic.tap(); path = [.compra] } label: { liso("Compra", left > 0 ? "\(left) cosas" : "Nada pendiente", "cart.fill", Color(hex: "#86ddb4")) }
                Button { Haptic.tap(); path = [.guardados] } label: { liso("Mis platos", "\(Set(f.saved + f.liked).count)", "heart.fill", Color(hex: "#f2afcb")) }
            }
        }
        .buttonStyle(PressableStyle(scale: 0.97))
    }
    private func foto(_ r: Recipe, _ t: String, _ s: String, _ h: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 1) { Spacer(minLength: 0); Text(t).font(.system(.title3, design: .rounded, weight: .bold)); Text(s).font(.subheadline.weight(.medium)).opacity(0.85) }
            .foregroundStyle(.white).padding(16).frame(maxWidth: .infinity, alignment: .leading).frame(height: h)
            .background { LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom) }
            .background { RecipePhoto(r: r, emoji: 60) }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
    private func liso(_ t: String, _ s: String, _ i: String, _ c: Color) -> some View {
        HStack(spacing: 12) { Image(systemName: i).font(.headline).foregroundStyle(.black).frame(width: 40, height: 40).background(c, in: Circle()); VStack(alignment: .leading, spacing: 1) { Text(t).font(.headline).lineLimit(1).minimumScaleFactor(0.8); Text(s).font(.caption).foregroundStyle(.secondary).lineLimit(1) }; Spacer(minLength: 0) }
            .foregroundStyle(Color.primary).card(14)
    }

    @ViewBuilder private func pagina(_ p: Cocina) -> some View {
        Group {
            switch p {
            case .descubrir: Deck(open: $open).navigationTitle("Descubrir").toolbar { ToolbarItem(placement: .topBarTrailing) { Button { path.append(.gustos) } label: { Image(systemName: "slider.horizontal.3") }.accessibilityLabel("Preferencias") } }
            case .recetas: AllRecipes(open: $open).navigationTitle("Recetas").toolbar { ToolbarItem(placement: .topBarTrailing) { Button { path.append(.guardados) } label: { Image(systemName: "heart.fill") }.accessibilityLabel("Mis platos") } }
            case .menu: MenuWeek(open: $open).navigationTitle("Ideas para la semana").toolbar { ToolbarItem(placement: .topBarTrailing) { Button { path.append(.compra) } label: { Image(systemName: "cart.fill") }.accessibilityLabel("Compra") } }
            case .compra: Shopping().navigationTitle("Compra")
            case .guardados: Liked(open: $open).navigationTitle("Mis platos")
            case .gustos: FoodPrefs()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .frame(maxWidth: 700).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .appBackground()
    }
}

private struct Deck: View {
    @Environment(Store.self) private var store
    @Binding var open: Recipe?
    /// orden fijo: lo que ya se ve no cambia al votar
    @State private var queue: [String] = []
    /// las que están saliendo; la siguiente ya se puede tocar
    @State private var flying: [Flying] = []
    @State private var last: String? = nil

    struct Flying: Equatable { var id: String; var vote: FoodState.Voto }

    var body: some View {
        let waiting = queue.filter { id in !flying.contains { $0.id == id } }
        let shown = flying.map(\.id) + waiting.prefix(3)
        VStack(spacing: 20) {
            ZStack {
                if waiting.isEmpty && flying.isEmpty && store.s.year.food.deck().isEmpty {
                    VStack(spacing: 16) {
                        EmptyCard(icon: "checkmark.seal.fill", title: "Ya las has visto todas", text: "")
                        Button("Volver a ver las que no") { withAnimation { store.s.year.food.disliked = [] } }.buttonStyle(.bordered).disabled(store.s.year.food.disliked.isEmpty)
                    }
                }
                ForEach(shown.reversed(), id: \.self) { id in
                    if let r = Recipes.by(id) {
                        let out = flying.first { $0.id == id }?.vote
                        SwipeCard(r: r, depth: out == nil ? waiting.firstIndex(of: id) ?? 0 : 0, out: out, open: { open = r }) { cast(r, $0) }
                    }
                }
            }
            .frame(maxHeight: .infinity)
            if let top = waiting.first.flatMap({ Recipes.by($0) }) {
                HStack(spacing: 16) {
                    round("xmark", .negative, 62, "No me gusta") { cast(top, .no) }
                    round("questionmark", Color(hex: "#f6c850"), 50, "Quizá") { cast(top, .quiza) }
                    round("arrow.uturn.backward", .secondary, 42, "Deshacer", undo).disabled(last == nil).opacity(last == nil ? 0.35 : 1)
                    round("bookmark.fill", Color(hex: "#8cc2ff"), 50, "Guardar") { cast(top, .guardar) }
                    round("heart.fill", .income, 62, "Me gusta") { cast(top, .si) }
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 14)
        .onAppear { refill() }
        .onChange(of: store.s.year.food.never) { refill() }
        .onChange(of: store.s.year.food.disliked.isEmpty) { refill() }
    }

    private func refill() { queue = store.s.year.food.queue(keeping: Array(queue.prefix(2))) }

    private func cast(_ r: Recipe, _ v: FoodState.Voto) {
        // una carta, un voto
        guard !flying.contains(where: { $0.id == r.id }), queue.first(where: { id in !flying.contains { $0.id == id } }) == r.id else { return }
        if v == .no || v == .quiza { Haptic.soft() } else { Haptic.success() }
        withAnimation(.easeOut(duration: 0.3)) {
            flying.append(Flying(id: r.id, vote: v))
            store.s.year.food.vote(r, v)
            queue = store.s.year.food.queue(keeping: Array(queue.filter { $0 != r.id }.prefix(2)))
        } completion: {
            flying.removeAll { $0.id == r.id }
        }
        last = r.id
    }

    private func undo() {
        guard let l = last, !flying.contains(where: { $0.id == l }) else { return }
        Haptic.tap()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            store.s.year.food.forget(l)
            queue = store.s.year.food.queue(keeping: [l] + queue.filter { $0 != l }.prefix(2))
        }
        last = nil
    }

    private func round(_ icon: String, _ c: Color, _ s: CGFloat, _ label: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) { Image(systemName: icon).font(.system(size: s * 0.38, weight: .heavy)).foregroundStyle(c).frame(width: s, height: s).background(Color.cardBG, in: Circle()) }
            .buttonStyle(PressableStyle(scale: 0.86)).accessibilityLabel(label)
    }
}

/// una carta con su propio movimiento: no se lo pasa a la siguiente
private struct SwipeCard: View {
    var r: Recipe
    var depth: Int
    var out: FoodState.Voto?
    var open: () -> Void
    var vote: (FoodState.Voto) -> Void
    @State private var drag: CGSize = .zero
    @GestureState private var held = false

    var body: some View {
        RecipeCard(r: r)
            .overlay(alignment: .top) { stamp }
            .scaleEffect(1 - CGFloat(depth) * 0.05).offset(y: CGFloat(depth) * 16)
            .offset(place).rotationEffect(.degrees(Double(place.width / 18)), anchor: .bottom)
            .allowsHitTesting(depth == 0 && out == nil)
            .onTapGesture { Haptic.tap(); open() }
            .gesture(DragGesture(minimumDistance: 10)
                .updating($held) { _, h, _ in h = true }
                .onChanged { if out == nil { drag = $0.translation } }
                .onEnded(end))
            // al soltar sin llegar, o si el sistema corta el gesto, vuelve a su sitio
            .onChange(of: held) { if !held { withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { drag = .zero } } }
            .accessibilityAction(named: "Me gusta") { vote(.si) }
            .accessibilityAction(named: "No me gusta") { vote(.no) }
            .accessibilityAction(named: "Guardar") { vote(.guardar) }
            .accessibilityAction(named: "Quizá") { vote(.quiza) }
    }

    private var place: CGSize {
        switch out {
        case nil: drag
        case .si: CGSize(width: 700, height: 40)
        case .no: CGSize(width: -700, height: 40)
        case .guardar: CGSize(width: 0, height: -1000)
        case .quiza: CGSize(width: 0, height: 1000)
        }
    }

    /// manda hacia dónde has movido el dedo; el impulso solo ayuda a llegar
    private func end(_ g: DragGesture.Value) {
        let d = g.translation, p = g.predictedEndTranslation
        let side = abs(d.width) >= abs(d.height)
        let moved = side ? d.width : d.height, thrown = side ? p.width : p.height
        guard abs(moved) > 110 || (abs(moved) > 35 && abs(thrown) > 190 && (moved > 0) == (thrown > 0)) else { return }
        vote(side ? (moved > 0 ? .si : .no) : (moved < 0 ? .guardar : .quiza))
    }

    /// lo que pasará si sueltas
    private var stamp: some View {
        let x = place.width, y = place.height, side = abs(x) >= abs(y)
        let v: (String, Color, CGFloat) = side ? (x > 0 ? ("Me gusta", .income, x) : ("No", .negative, -x)) : (y < 0 ? ("Guardar", Color(hex: "#8cc2ff"), -y) : ("Quizá", Color(hex: "#f6c850"), y))
        return Text(v.0).font(.system(.title, design: .rounded, weight: .black)).foregroundStyle(.black).padding(.horizontal, 22).padding(.vertical, 12).background(v.1, in: Capsule())
            .opacity(Double(min(1, max(0, (v.2 - 20) / 80)))).padding(.top, 26)
    }
}

let foodColors = ["legumbre": "#f6c850", "pollo": "#ffa983", "pescado": "#8cc2ff", "marisco": "#8cc2ff", "huevo": "#ffd98a", "verdura": "#86ddb4", "ternera": "#ff9a8f", "cerdo": "#f2afcb", "pasta": "#ffc38a", "arroz": "#e8cf9a", "patata": "#e8cf9a", "tofu": "#c9e8b0", "avena": "#dcc7a5", "desayuno": "#dcc7a5", "lacteo": "#bfaeff"]

/// foto real del plato (o su dibujo, si no hay)
struct RecipePhoto: View {
    var r: Recipe
    var emoji: CGFloat = 60
    var body: some View {
        if let ui = UIImage(named: "foto-\(r.id).jpg") { Color.clear.overlay { Image(uiImage: ui).resizable().scaledToFill() }.clipped() }
        else { ZStack { Color(hex: foodColors[r.tags.first ?? ""] ?? "#86ddb4"); Text(r.emoji).font(.system(size: emoji)) } }
    }
    /// autor y licencia de cada foto
    static let credits: [String: String] = {
        guard let u = Bundle.main.url(forResource: "fotos", withExtension: "json"), let d = try? Data(contentsOf: u) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: d)) ?? [:]
    }()
}

struct RecipeCard: View {
    var r: Recipe
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Spacer(minLength: 0)
            Text(r.name).font(.system(.title, design: .rounded, weight: .bold)).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) { chip("\(r.minutes) min"); chip("≈ \(Money.eur(r.cost))"); chip("\(r.kcal) kcal"); chip("\(r.protein) g prot.") }
            HStack(spacing: 4) {
                Text("Sacia").font(.subheadline.weight(.semibold))
                ForEach(1...3, id: \.self) { Capsule().fill(Color.white.opacity($0 <= r.filling ? 1 : 0.3)).frame(width: 22, height: 6) }
            }
        }
        .foregroundStyle(.white)
        .padding(22).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .background { LinearGradient(colors: [.clear, .clear, .black.opacity(0.55), .black.opacity(0.85)], startPoint: .top, endPoint: .bottom) }
        .background { RecipePhoto(r: r, emoji: 130) }
        .frame(maxHeight: 560)
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
    }
    private func chip(_ t: String) -> some View { Text(t).font(.caption.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 10).padding(.vertical, 7).background(.ultraThinMaterial, in: Capsule()).environment(\.colorScheme, .dark) }
}

private func qty(_ v: Double, _ u: String) -> String {
    if u == "ud" {
        let w = Int(v), f = v - Double(w), s = abs(f - 0.5) < 0.01 ? "½" : abs(f - 0.25) < 0.01 ? "¼" : abs(f - 0.75) < 0.01 ? "¾" : ""
        return s.isEmpty ? "\(Int(v.rounded()))" : (w == 0 ? s : "\(w) \(s)")
    }
    return v >= 1000 ? String(format: "%.1f %@", v / 1000, u == "g" ? "kg" : "l").replacingOccurrences(of: ".", with: ",") : "\(Int(v.rounded())) \(u)"
}

struct RecipeSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var r: Recipe
    @State private var mine = 0.0
    var body: some View {
        let n = store.s.year.food.people, p = mine > 0 ? mine : store.s.year.body.ready ? r.portion(store.goal(Day.today)) : 1
        NavigationStack {
            List {
                Section {
                    RecipePhoto(r: r, emoji: 90).frame(height: 230).listRowInsets(EdgeInsets())
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(r.name).font(.title3.weight(.bold))
                            Text("\(r.minutes) min · ≈ \(Money.eur(r.cost)) por persona").font(.subheadline).foregroundStyle(.secondary)
                            Text("≈ \(Int(Double(r.kcal) * p)) kcal · \(Int(Double(r.protein) * p)) g de proteína").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                Section { Stepper(value: Binding(get: { p }, set: { mine = $0 }), in: 0.5...3, step: 0.25) { LabeledContent("Tu ración", value: "× \(kilos(p))") } }
                Section(n == 1 ? "Para ti" : "Para \(n) personas") { ForEach(r.items, id: \.0) { i in LabeledContent(i.0, value: qty(i.1 * (Double(n - 1) + p), i.2)) } }
                Section {
                    Button {
                        store.add(Comida(date: Day.today, time: Day.time(Date()), text: r.name, items: [bite(p)])); dismiss()
                    } label: { Label("Me lo he comido", systemImage: "checkmark.circle.fill").font(.headline) }
                }
                Section("Cómo se hace") {
                    ForEach(Array(r.steps.enumerated()), id: \.offset) { i, s in
                        HStack(alignment: .firstTextBaseline, spacing: 12) { Text("\(i + 1)").font(.headline).foregroundStyle(Color(hex: "#ffa983")); Text(s) }
                    }
                }
                if let c = RecipePhoto.credits[r.id] { Section { Text("Foto: \(c)").font(.caption2).foregroundStyle(.secondary) }.listRowBackground(Color.clear) }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    let kept = store.s.year.food.saved.contains(r.id)
                    Button { Haptic.success(); withAnimation { if kept { store.s.year.food.saved.removeAll { $0 == r.id } } else { store.s.year.food.vote(r, .guardar) } } } label: { Image(systemName: kept ? "bookmark.fill" : "bookmark") }.accessibilityLabel("Guardar")
                }
            }
        }
        .presentationDragIndicator(.visible)
    }
    private func bite(_ p: Double) -> Bocado { var b = r.bite; b.macros = b.macros * p; b.grams *= p; return b }
}

/// ideas para la semana: no se apuntan solas, y cada una se cambia o se quita
private struct MenuWeek: View {
    @Environment(Store.self) private var store
    @Binding var open: Recipe?
    @State private var next = false
    @State private var ask = false
    @State private var clear = false
    @State private var quitar: Idea? = nil
    private struct Idea: Equatable { var day: String; var i: Int; var name: String }
    private var monday: String { Day.add(YearState.monday(Day.today), days: next ? 7 : 0) }

    var body: some View {
        let f = store.s.year.food, has = f.hasMenu(from: monday)
        ScrollView {
            VStack(spacing: 14) {
                Picker("", selection: $next) { Text("Esta semana").tag(false); Text("La que viene").tag(true) }.pickerStyle(.menu)
                if has {
                    Text("≈ \(Money.eur(f.cost(from: monday))) en total").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    ForEach(0..<7, id: \.self) { k in
                        let d = Day.add(monday, days: k)
                        if !(f.menu[d] ?? []).isEmpty { day(d, f) }
                    }
                } else { EmptyCard(icon: "lightbulb.fill", title: "Sin ideas todavía", text: "") }
                Button { if has { ask = true } else { make() } } label: {
                    Label(has ? "Dame otras" : "Dame ideas", systemImage: "wand.and.stars").font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity).padding(.vertical, 15).background(foodColor, in: Capsule())
                }
                .buttonStyle(PressableStyle())
                .confirmationDialog("¿Cambiar todas las ideas de esta semana?", isPresented: $ask, titleVisibility: .visible) { Button("Cambiarlas", role: .destructive) { make() } }
                if has {
                    Button("Quitar todas", role: .destructive) { clear = true }.font(.headline).padding(.vertical, 8)
                        .confirmationDialog("¿Quitar todas las ideas de esta semana?", isPresented: $clear, titleVisibility: .visible) { Button("Quitar todas", role: .destructive) { Haptic.tap(); withAnimation { store.s.year.food.clearMenu(from: monday) } } }
                }
                Color.clear.frame(height: 20)
            }
            .padding(.horizontal, 16)
        }
        .alert("¿Quitar \(quitar?.name ?? "")?", isPresented: Binding(get: { quitar != nil }, set: { if !$0 { quitar = nil } }), presenting: quitar) { q in
            Button("Quitar", role: .destructive) { Haptic.tap(); withAnimation { store.s.year.food.dropIdea(q.day, q.i) } }
            Button("Cancelar", role: .cancel) {}
        }
    }
    private func make() { Haptic.success(); withAnimation(.spring) { store.s.year.food.makeMenu(from: monday, seed: Int.random(in: 0...99999)) } }
    private func day(_ d: String, _ f: FoodState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Day.weekdayName(d).capitalized).font(.subheadline.weight(.bold)).foregroundStyle(d == Day.today ? foodColor : Color.secondary)
            ForEach(Array((f.menu[d] ?? []).enumerated()), id: \.offset) { i, id in
                if let r = Recipes.by(id) {
                    HStack(spacing: 4) {
                        Button { Haptic.tap(); open = r } label: {
                            HStack(spacing: 12) {
                                RecipePhoto(r: r, emoji: 24).frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                VStack(alignment: .leading, spacing: 1) { Text(r.name).font(.body.weight(.semibold)).lineLimit(1); Text("\(r.minutes) min · \(r.kcal) kcal").font(.caption).foregroundStyle(.secondary) }
                                Spacer(minLength: 0)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Menu {
                            Button { Haptic.select(); withAnimation { store.s.year.food.swapIdea(d, i, seed: Int.random(in: 0...99999)) } } label: { Label("Otra idea", systemImage: "arrow.triangle.2.circlepath") }
                            Button(role: .destructive) { quitar = Idea(day: d, i: i, name: r.name) } label: { Label("Quitar", systemImage: "trash") }
                        } label: { Image(systemName: "ellipsis").font(.headline).foregroundStyle(.secondary).frame(width: 44, height: 44).contentShape(Rectangle()) }
                        .buttonStyle(.plain).accessibilityLabel("Opciones de \(r.name)")
                    }
                }
            }
        }
        .card(14)
    }
}

private struct Shopping: View {
    @Environment(Store.self) private var store
    private func amount(_ i: (name: String, qty: Double, unit: String)) -> String { qty(i.unit == "ud" ? i.qty.rounded(.up) : i.qty, i.unit) }
    private func listText(_ l: [(name: String, qty: Double, unit: String)], _ bought: [String]) -> String {
        var out: [String] = []
        for i in l where !bought.contains(i.name) { out.append(i.name + ": " + amount(i)) }
        return out.joined(separator: "\n")
    }
    var body: some View {
        let now = YearState.monday(Day.today), f = store.s.year.food
        let monday = !f.hasMenu(from: now) && f.hasMenu(from: Day.add(now, days: 7)) ? Day.add(now, days: 7) : now
        let l = f.shopping(from: monday)
        List {
            if l.isEmpty { ContentUnavailableView("Elige antes ideas para la semana", systemImage: "cart") }
            else {
                Section { Stepper("Para \(f.people) \(f.people == 1 ? "persona" : "personas")", value: Binding(get: { store.s.year.food.people }, set: { store.s.year.food.people = $0 }), in: 1...6) }
                Section("≈ \(Money.eur(f.cost(from: monday)))") {
                    ForEach(l, id: \.name) { i in
                        let on = f.bought.contains(i.name)
                        Button {
                            Haptic.select()
                            withAnimation { if on { store.s.year.food.bought.removeAll { $0 == i.name } } else { store.s.year.food.bought.append(i.name) } }
                        } label: {
                            HStack {
                                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(on ? Color.income : Color.secondary)
                                Text(i.name).strikethrough(on).foregroundStyle(on ? Color.secondary : Color.primary)
                                Spacer(); Text(amount(i)).foregroundStyle(.secondary).monospacedDigit()
                            }
                        }
                    }
                }
                Section { ShareLink(item: listText(l, f.bought)) { Label("Compartir la lista", systemImage: "square.and.arrow.up") } }
            }
        }
    }
}

private struct RecipeTile: View {
    var r: Recipe
    var heart = false
    var tap: () -> Void
    var body: some View {
        Button { Haptic.tap(); tap() } label: {
            VStack(alignment: .leading, spacing: 0) {
                RecipePhoto(r: r, emoji: 50).frame(height: 118).clipped()
                    .overlay(alignment: .topTrailing) { if heart { Image(systemName: "heart.fill").font(.caption.weight(.bold)).foregroundStyle(Color.income).padding(7).background(.black.opacity(0.55), in: Circle()).padding(8).accessibilityLabel("Me gusta") } }
                VStack(alignment: .leading, spacing: 3) {
                    Text(r.name).font(.subheadline.weight(.bold)).lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                    Text("\(r.minutes) min · ≈ \(Money.eur(r.cost))").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                }
                .padding(12)
            }
            .foregroundStyle(Color.primary).background(Color.cardBG).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(PressableStyle())
    }
}

/// todas las recetas, con buscador y filtros
private struct AllRecipes: View {
    @Environment(Store.self) private var store
    @Binding var open: Recipe?
    @State private var text = ""
    @State private var kind = "rapida"
    private let kinds: [(String, String)] = [("", "Todas"), ("rapida", "Rápidas"), ("barata", "Baratas"), ("pollo", "Pollo"), ("pasta", "Pasta"), ("arroz", "Arroz"), ("huevo", "Huevo"), ("pescado", "Pescado"), ("carne", "Carne"), ("legumbre", "Legumbre"), ("cuchara", "De cuchara"), ("verdura", "Verdura"), ("desayuno", "Desayuno")]

    private func plain(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es")) }
    private func fits(_ r: Recipe) -> Bool {
        switch kind {
        case "": return true
        case "rapida": return r.minutes <= 15 && !r.breakfast
        case "barata": return r.cost <= 1.3 && !r.breakfast
        case "carne": return r.tags.first == "ternera" || r.tags.first == "cerdo" || r.id.contains("carne") || r.id == "bolonesa"
        case "desayuno": return r.breakfast
        case "pescado": return r.tags.contains("pescado") || r.tags.contains("marisco")
        case "pollo", "huevo": return r.tags.contains(kind) && !r.breakfast
        default: return r.tags.contains(kind)
        }
    }
    private var list: [Recipe] {
        let f = store.s.year.food, words = plain(text).split(separator: " ").map(String.init), all = Recipes.shown(f)
        if !words.isEmpty {
            return all.filter { r in let hay = plain(r.name + " " + r.items.map(\.0).joined(separator: " ")); return words.allSatisfy { hay.contains($0) } }.sorted { $0.minutes < $1.minutes }
        }
        let sc = f.scores()
        return all.filter(fits).sorted { a, b in
            let x = sc[a.id] ?? 0, y = sc[b.id] ?? 0
            return x != y ? x > y : a.id < b.id
        }
    }

    var body: some View {
        let l = list, liked = store.s.year.food.liked
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Plato o ingrediente", text: $text).autocorrectionDisabled().submitLabel(.search)
                    if !text.isEmpty { Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.accessibilityLabel("Borrar") }
                }
                .padding(.horizontal, 14).frame(height: 46).background(Color.cardBG, in: Capsule()).padding(.horizontal, 16)
                if text.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(kinds, id: \.0) { k in
                                Button { Haptic.select(); withAnimation(.easeOut(duration: 0.2)) { kind = k.0 } } label: {
                                    Text(k.1).font(.footnote.weight(.bold)).foregroundStyle(kind == k.0 ? foodColor : Color.secondary).padding(.horizontal, 13).frame(height: 36).background(kind == k.0 ? foodColor.opacity(0.2) : Color.cardBG, in: Capsule())
                                }
                                .buttonStyle(PressableStyle())
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                if l.isEmpty { EmptyCard(icon: "magnifyingglass", title: "No hay ninguna", text: "").padding(.horizontal, 16) }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ForEach(l) { r in RecipeTile(r: r, heart: liked.contains(r.id)) { open = r } }
                }
                .padding(.horizontal, 16)
            }
            .padding(.vertical, 8)
        }
        .scrollDismissesKeyboard(.immediately)
    }
}

private struct Liked: View {
    @Environment(Store.self) private var store
    @Binding var open: Recipe?
    var body: some View {
        let f = store.s.year.food
        let saved = f.saved.reversed().compactMap(Recipes.by), liked = f.liked.reversed().filter { !f.saved.contains($0) }.compactMap(Recipes.by), maybe = f.maybe.compactMap(Recipes.by)
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if saved.isEmpty && liked.isEmpty && maybe.isEmpty { EmptyCard(icon: "bookmark", title: "Aún no has guardado ninguno", text: "") }
                group("Guardados", saved); group("Me gustan", liked); group("Quizá", maybe)
            }
            .padding(16)
        }
    }
    @ViewBuilder private func group(_ t: String, _ l: [Recipe]) -> some View {
        if !l.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(t).font(.title3.weight(.bold))
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ForEach(l) { r in
                        RecipeTile(r: r) { open = r }
                        .contextMenu { Button { Haptic.tap(); withAnimation { store.s.year.food.forget(r.id) } } label: { Label("Devolver a Descubrir", systemImage: "arrow.uturn.backward") } }
                    }
                }
            }
        }
    }
}

struct FoodPrefs: View {
    @Environment(Store.self) private var store
    var body: some View {
        List {
            Section("No como") {
                ForEach(Recipes.never, id: \.tag) { t in
                    Toggle(t.name, isOn: Binding(get: { store.s.year.food.never.contains(t.tag) }, set: { on in if on { store.s.year.food.never.append(t.tag) } else { store.s.year.food.never.removeAll { $0 == t.tag } } }))
                }
            }
        }
        .navigationTitle("Preferencias")
    }
}
