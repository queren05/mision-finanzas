import SwiftUI

let foodColor = Color(hex: "#ffa983")
private let protC = Color(hex: "#8cc2ff"), carbC = Color(hex: "#f6c850"), fatC = Color(hex: "#f2afcb")

extension Store {
    var target: Macros { s.year.target(Day.today) }
    func meals(_ d: String) -> [Comida] { s.year.meals.filter { $0.date == d }.sorted { $0.time < $1.time } }
    func eaten(_ d: String) -> Macros { meals(d).reduce(Macros()) { $0 + $1.total } }
    /// lo que gastaste entrenando ese día
    func burned(_ d: String) -> Double { s.year.workouts.filter { $0.date == d }.reduce(0) { $0 + $1.kcal } }
    /// lo que toca comer ese día, con lo entrenado
    func goal(_ d: String) -> Macros { var t = target; t.kcal += burned(d) * 0.7; return t }
    func add(_ m: Comida) { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { s.year.meals.append(m) }; Haptic.success() }
}

/// ratos de comer
enum Rato: String, CaseIterable, Identifiable {
    case desayuno = "Desayuno", comida = "Comida", merienda = "Merienda", cena = "Cena"
    var id: String { rawValue }
    var icon: String { switch self { case .desayuno: "sunrise.fill"; case .comida: "sun.max.fill"; case .merienda: "cup.and.saucer.fill"; case .cena: "moon.stars.fill" } }
    private var time: String { switch self { case .desayuno: "09:00"; case .comida: "14:30"; case .merienda: "18:30"; case .cena: "21:30" } }
    /// ahora mismo, si es ese rato de hoy; si no, su hora normal
    func hour(_ day: String) -> String {
        let now = Day.time(Date())
        return day == Day.today && Comida(date: day, time: now, text: "", items: []).slot == rawValue ? now : time
    }
    static var now: Rato { let n = Comida(date: "", time: Day.time(Date()), text: "", items: []).slot; return Rato(rawValue: n) ?? .comida }
}

/// los últimos días, cada uno con lo que comiste
struct TiraDias: View {
    @Environment(Store.self) private var store
    @Binding var day: String
    var body: some View {
        let days = (0..<21).map { Day.add(Day.today, days: $0 - 20) }
        ScrollViewReader { sc in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(days, id: \.self) { d in
                        let on = d == day
                        Button { Haptic.select(); withAnimation(.snappy) { day = d } } label: {
                            VStack(spacing: 6) {
                                Text(String(Day.weekdayName(d).prefix(1)).uppercased()).font(.caption2.weight(.bold)).foregroundStyle(on ? foodColor : Color.secondary)
                                ZStack {
                                    if on { Circle().fill(foodColor.opacity(0.22)) }
                                    Ring(value: store.eaten(d).kcal / max(store.goal(d).kcal, 1), size: 40, line: 4, color: foodColor)
                                    Text(String(Int(d.suffix(2)) ?? 0)).font(.footnote.weight(.bold)).monospacedDigit()
                                }
                                .frame(width: 40, height: 40)
                            }
                            .frame(width: 47)
                        }
                        .buttonStyle(PressableStyle()).foregroundStyle(Color.primary).id(d).accessibilityLabel(Day.header(d)).accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 12)
            }
            .onAppear { sc.scrollTo(day, anchor: .trailing) }
            .onChange(of: store.day) { sc.scrollTo(Day.today, anchor: .trailing) }
        }
    }
}

/// lo que llevas ese día
struct ResumenDia: View {
    @Environment(Store.self) private var store
    var day: String
    @State private var setup = false
    var body: some View {
        Group { if store.s.year.body.ready { resumen(store.eaten(day), store.goal(day)) } else { empezar } }
            .sheet(isPresented: $setup) { PerfilView(parte: .comer) }
    }
    private func resumen(_ m: Macros, _ t: Macros) -> some View {
        let left = t.kcal - m.kcal
        return VStack(spacing: 18) {
            HStack(spacing: 20) {
                ZStack {
                    Ring(value: m.kcal / max(t.kcal, 1), size: 132, line: 14, color: left < -150 ? .orange : foodColor)
                    VStack(spacing: 0) {
                        Text("\(Int(abs(left).rounded()))").font(.system(size: 30, weight: .bold, design: .rounded)).monospacedDigit().contentTransition(.numericText())
                        Text(left >= 0 ? "kcal quedan" : "kcal de más").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    dato("Comido", "\(Int(m.kcal.rounded())) kcal")
                    dato("Objetivo", "\(Int(t.kcal.rounded())) kcal")
                    if store.burned(day) > 0 { dato("Gimnasio", "+\(Int((store.burned(day) * 0.7).rounded())) kcal") }
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 14) { macro("Proteína", m.prot, t.prot, protC); macro("Hidratos", m.carb, t.carb, carbC); macro("Grasa", m.fat, t.fat, fatC) }
        }
        .card(18)
        .contentShape(Rectangle()).onTapGesture { Haptic.tap(); setup = true }.accessibilityAddTraits(.isButton)
    }
    private func dato(_ t: String, _ v: String) -> some View { VStack(alignment: .leading, spacing: 1) { Text(t).font(.caption).foregroundStyle(.secondary); Text(v).font(.headline).monospacedDigit() } }
    private func macro(_ t: String, _ v: Double, _ g: Double, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(t).font(.caption.weight(.medium)).foregroundStyle(.secondary)
            Text("\(Int(v.rounded())) / \(Int(g.rounded())) g").font(.subheadline.weight(.bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            GeometryReader { g2 in ZStack(alignment: .leading) { Capsule().fill(Color.primary.opacity(0.1)); Capsule().fill(c).frame(width: max(6, g2.size.width * min(1, v / max(g, 1)))) } }.frame(height: 7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var empezar: some View {
        Button { Haptic.tap(); setup = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "figure.stand").font(.title2.weight(.bold)).foregroundStyle(.black).frame(width: 48, height: 48).background(foodColor, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                VStack(alignment: .leading, spacing: 2) { Text("Calcular lo que necesito").font(.headline); Text("Tu cuerpo, tu objetivo y cómo comes").font(.subheadline).foregroundStyle(.secondary) }
                Spacer(); Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .foregroundStyle(Color.primary).card()
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }

}

/// un rato del día con lo que has tomado
struct RatoCard: View {
    @Environment(Store.self) private var store
    var rato: Rato
    var day: String
    var plan: Recipe? = nil
    var add: () -> Void
    var edit: (Comida) -> Void
    var open: (Recipe) -> Void
    var body: some View {
        let l = store.meals(day).filter { $0.slot == rato.rawValue }, k = l.reduce(0) { $0 + $1.total.kcal }
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: rato.icon).font(.headline).foregroundStyle(foodColor).frame(width: 40, height: 40).background(foodColor.opacity(0.18), in: Circle())
                VStack(alignment: .leading, spacing: 1) { Text(rato.rawValue).font(.headline); if k > 0 { Text("\(Int(k.rounded())) kcal").font(.subheadline).foregroundStyle(.secondary).monospacedDigit().contentTransition(.numericText()) } }
                Spacer()
                Button { Haptic.tap(); add() } label: { Image(systemName: "plus").font(.headline.weight(.bold)).foregroundStyle(foodColor).frame(width: 44, height: 44).background(foodColor.opacity(0.18), in: Circle()) }.buttonStyle(PressableStyle()).accessibilityLabel("Añadir a \(rato.rawValue.lowercased())")
            }
            ForEach(l) { m in
                Button { Haptic.tap(); edit(m) } label: { VStack(spacing: 10) { ForEach(m.items) { BiteRow(b: $0) } }.contentShape(Rectangle()) }.buttonStyle(.plain)
            }
            if l.isEmpty, let r = plan {
                Button { Haptic.tap(); open(r) } label: {
                    HStack(spacing: 12) {
                        RecipePhoto(r: r, emoji: 24).frame(width: 54, height: 54).clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                        VStack(alignment: .leading, spacing: 1) { Text("En el menú").font(.caption).foregroundStyle(.secondary); Text(r.name).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading).lineLimit(2) }
                        Spacer(minLength: 0); Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }
}

struct ConsejosDia: View {
    var l: [(icon: String, text: String)]
    var color = foodColor
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(l, id: \.text) { t in HStack(alignment: .top, spacing: 12) { Image(systemName: t.icon).font(.headline).foregroundStyle(color).frame(width: 26); Text(t.text).font(.subheadline).fixedSize(horizontal: false, vertical: true) } }
        }
        .card()
    }
}

struct BiteRow: View {
    var b: Bocado
    var body: some View {
        HStack {
            Text(b.name).font(.subheadline.weight(.medium)).lineLimit(1)
            Text("\(b.exact ? "" : "≈ ")\(Int(b.grams.rounded())) \(b.unidad)\(b.raw ? " en crudo" : "")").font(.subheadline).foregroundStyle(.secondary).monospacedDigit().lineLimit(1)
            Spacer(minLength: 6)
            Text("\(Int(b.macros.kcal.rounded())) kcal").font(.subheadline.weight(.semibold)).monospacedDigit()
        }
    }
}

/// corregir gramos, quitar algo o añadir más
struct MealEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var meal: Comida
    @State private var more = ""
    @State private var ask = false
    @State private var busy = false
    var body: some View {
        let t = meal.total
        NavigationStack {
            List {
                Section {
                    ForEach($meal.items) { $b in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack { Text(b.name).font(.headline); Spacer(); Text("\(Int(b.macros.kcal.rounded())) kcal").monospacedDigit().foregroundStyle(.secondary) }
                            Stepper(value: Binding(get: { b.grams }, set: { g in let k = g / max(b.grams, 1); b.macros = b.macros * k; b.grams = g; b.exact = true }), in: 5...2000, step: b.grams >= 100 ? 10 : 5) { Text("\(Int(b.grams.rounded())) \(b.unidad)").monospacedDigit() }
                            if let f = Alimentos.by(b.name), f.grow > 1 {
                                Toggle("Pesado en crudo", isOn: Binding(get: { b.raw }, set: { v in let id = b.id; b = Alimentos.make(f, grams: b.grams, exact: b.exact, raw: v); b.id = id })).font(.subheadline)
                            }
                        }
                    }
                    .onDelete { meal.items.remove(atOffsets: $0) }
                    HStack { TextField("Añadir algo más", text: $more).onSubmit(add); if busy { ProgressView() } else { Button(action: add) { Image(systemName: "plus.circle.fill") }.disabled(more.isEmpty) } }
                }
                Section { LabeledContent("Energía", value: "\(Int(t.kcal.rounded())) kcal"); LabeledContent("Proteína", value: "\(Int(t.prot.rounded())) g"); LabeledContent("Hidratos", value: "\(Int(t.carb.rounded())) g"); LabeledContent("Grasa", value: "\(Int(t.fat.rounded())) g"); LabeledContent("Fibra", value: "\(Int(t.fiber.rounded())) g") }
                Section { DatePicker("Hora", selection: Binding(get: { let p = meal.time.split(separator: ":").compactMap { Int($0) }; return Calendar.current.date(bySettingHour: p.first ?? 12, minute: p.last ?? 0, second: 0, of: Date()) ?? Date() }, set: { meal.time = Day.time($0) }), displayedComponents: .hourAndMinute) }
                Section { Button("Eliminar", role: .destructive) { Haptic.warning(); ask = true } }
            }
            .appList()
            .navigationTitle(meal.slot).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Guardar") { if let i = store.s.year.meals.firstIndex(where: { $0.id == meal.id }) { withAnimation { store.s.year.meals[i] = meal } }; Haptic.success(); dismiss() }.bold() } }
            .confirmationDialog("¿Seguro que quieres eliminar esta comida?", isPresented: $ask, titleVisibility: .visible) { Button("Eliminar", role: .destructive) { withAnimation { store.s.year.meals.removeAll { $0.id == meal.id } }; dismiss() } }
        }
    }
    private func add() {
        let t = more; guard !t.isEmpty, !busy else { return }
        busy = true
        Task { @MainActor in
            defer { busy = false }
            var l = (try? await IACliente.pedir([VueltaIA(mia: true, text: t)], dia: meal.date, hora: meal.time))?.alimentos.map(\.bocado) ?? []
            if l.isEmpty { l = Alimentos.read(t, date: meal.date, time: meal.time).meal.items }
            if l.isEmpty { Haptic.warning() } else { withAnimation { meal.items += l }; more = ""; Haptic.tap() }
        }
    }
}

struct WeekFood: View {
    @Environment(Store.self) private var store
    var goal: Double
    var body: some View {
        let days = (0..<7).map { Day.add(Day.today, days: $0 - 6) }, v = days.map { store.eaten($0) }, on = v.filter { $0.kcal > 0 }
        let top = max(v.map(\.kcal).max() ?? 0, goal) * 1.05, n = Double(max(on.count, 1))
        let k = on.reduce(0) { $0 + $1.kcal } / n, p = on.reduce(0) { $0 + $1.prot } / n
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) { Text("7 días").font(.headline); Spacer(); Text("Media: \(Int(k.rounded())) kcal, \(Int(p.rounded())) g prot.").font(.subheadline).foregroundStyle(.secondary).monospacedDigit() }
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(days.indices, id: \.self) { i in
                    VStack(spacing: 6) {
                        GeometryReader { g in
                            ZStack(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.07))
                                if v[i].kcal > 0 { RoundedRectangle(cornerRadius: 7, style: .continuous).fill(v[i].kcal > goal * 1.15 ? Color.orange : foodColor).frame(height: g.size.height * v[i].kcal / top) }
                                Rectangle().fill(Color.primary.opacity(0.5)).frame(height: 1).offset(y: -g.size.height * goal / top)
                            }
                        }
                        .frame(height: 90)
                        Text(String(Day.weekdayName(days[i]).prefix(1)).uppercased()).font(.caption2.weight(days[i] == Day.today ? .heavy : .medium)).foregroundStyle(days[i] == Day.today ? foodColor : Color.secondary)
                    }
                }
            }
        }
        .card()
    }
}

// MARK: - Código de barras (Open Food Facts)

struct ScanSheet: View {
    @Environment(\.dismiss) private var dismiss
    /// si no está en la lista de productos, con una foto
    var foto: () -> Void
    var done: (Bocado) -> Void
    @State private var torch = false
    @State private var camera = true
    @State private var paused = false
    @State private var found: (name: String, per: Macros, pack: Envase)? = nil
    @State private var grams = 100.0
    @State private var missing = false
    @State private var looking = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                if camera {
                    LectorBarras(torch: torch, paused: paused, ready: { camera = $0 }) { c in paused = true; Task { await look(c) } }.ignoresSafeArea()
                    if found == nil && !missing {
                        RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.9), lineWidth: 4).frame(width: 290, height: 170).frame(maxWidth: .infinity, maxHeight: .infinity).allowsHitTesting(false)
                        if looking { ProgressView().controlSize(.large).tint(.white).frame(maxWidth: .infinity, maxHeight: .infinity) }
                    }
                } else { ContentUnavailableView("La cámara no está disponible", systemImage: "barcode.viewfinder") }
                if let f = found {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(f.name).font(.headline)
                        let m = f.per * (grams / 100)
                        if !f.pack.opciones.isEmpty {
                            HStack(spacing: 8) {
                                ForEach(f.pack.opciones, id: \.nombre) { o in
                                    let on = abs(o.cantidad - grams) < 0.5
                                    Button { Haptic.select(); withAnimation(.snappy) { grams = o.cantidad } } label: { Text(o.nombre).font(.subheadline.weight(.semibold)).foregroundStyle(on ? Color.black : Color.primary).frame(maxWidth: .infinity).frame(height: 40).background(on ? foodColor : Color.primary.opacity(0.1), in: Capsule()) }.buttonStyle(PressableStyle())
                                }
                            }
                        }
                        Stepper(value: $grams, in: 1...5000, step: grams >= 100 ? 10 : 5) { Text("\(Int(grams.rounded())) \(f.pack.ml ? "ml" : "g") · \(Int(m.kcal.rounded())) kcal").font(.headline).monospacedDigit().contentTransition(.numericText()) }
                        Text("\(Int(m.prot.rounded())) g prot. · \(Int(m.carb.rounded())) g hid. · \(Int(m.fat.rounded())) g grasa").font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                        Button { done(Bocado(name: f.name, grams: grams, macros: m, exact: true, ml: f.pack.ml ? true : nil)); dismiss() } label: { Text("Apuntar").font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity).padding(.vertical, 14).background(foodColor, in: Capsule()) }.buttonStyle(PressableStyle())
                    }
                    .padding(18).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous)).padding(16).transition(.move(edge: .bottom))
                } else if missing {
                    VStack(spacing: 14) {
                        Text("Este producto no lo encuentro").font(.headline)
                        Button { Haptic.tap(); dismiss(); foto() } label: { Label("Hacerle una foto", systemImage: "camera.fill").font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity).padding(.vertical, 14).background(foodColor, in: Capsule()) }.buttonStyle(PressableStyle())
                        Button("Leer otro") { Haptic.tap(); withAnimation { missing = false; paused = false } }.font(.headline)
                    }
                    .padding(18).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous)).padding(16).transition(.move(edge: .bottom))
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } }
                ToolbarItem(placement: .primaryAction) { Button { Haptic.tap(); torch.toggle() } label: { Image(systemName: torch ? "flashlight.on.fill" : "flashlight.off.fill").foregroundStyle(torch ? Color.yellow : Color.primary) }.accessibilityLabel(torch ? "Apagar la linterna" : "Encender la linterna") }
            }
        }
    }
    private func look(_ code: String) async {
        struct R: Decodable { struct P: Decodable { var product_name: String?; var product_name_es: String?; var brands: String?; var nutriments: [String: V]?; var quantity: String?; var product_quantity: V?; var product_quantity_unit: String?; var serving_size: String?; var serving_quantity: V?; var serving_quantity_unit: String? }; var product: P? }
        enum V: Decodable { case n(Double), s; init(from d: Decoder) throws { let c = try d.singleValueContainer(); if let x = try? c.decode(Double.self) { self = .n(x) } else if let t = try? c.decode(String.self), let x = Double(t) { self = .n(x) } else { self = .s } }; var v: Double { if case .n(let x) = self { x } else { 0 } } }
        let digits = code.filter(\.isNumber)
        looking = true; defer { looking = false }
        var r = URLRequest(url: URL(string: "https://world.openfoodfacts.org/api/v2/product/\(digits).json?fields=product_name,product_name_es,brands,nutriments,quantity,product_quantity,product_quantity_unit,serving_size,serving_quantity,serving_quantity_unit")!); r.timeoutInterval = 15
        r.setValue("RecipePhotos/1.0", forHTTPHeaderField: "User-Agent")
        if let (d, _) = try? await URLSession.shared.data(for: r), let p = try? JSONDecoder().decode(R.self, from: d).product, let n = p.nutriments, let k = n["energy-kcal_100g"]?.v ?? n["energy_100g"].map({ $0.v / 4.184 }) {
            let name = [p.product_name_es, p.product_name].compactMap { $0 }.first { !$0.isEmpty } ?? p.brands ?? "Producto"
            let pack = Envase.leer(texto: p.quantity, cantidad: p.product_quantity?.v, unidad: p.product_quantity_unit, racion: p.serving_quantity?.v, textoRacion: p.serving_size, unidadRacion: p.serving_quantity_unit)
            grams = pack.normal
            withAnimation(.spring) { found = (name, Macros(kcal: k, prot: n["proteins_100g"]?.v ?? 0, carb: n["carbohydrates_100g"]?.v ?? 0, fat: n["fat_100g"]?.v ?? 0, fiber: n["fiber_100g"]?.v ?? 0), pack) }
        } else {
            Haptic.warning(); withAnimation(.spring) { missing = true }
        }
    }
}
