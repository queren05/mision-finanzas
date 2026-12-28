import SwiftUI
import VisionKit

let foodColor = Color(hex: "#ffa983")
private let protC = Color(hex: "#8cc2ff"), carbC = Color(hex: "#f6c850"), fatC = Color(hex: "#f2afcb")

extension Store {
    var target: Macros { s.year.body.target(weight: s.year.weight, year: Int(Day.today.prefix(4)) ?? 2027) }
    func meals(_ d: String) -> [Comida] { s.year.meals.filter { $0.date == d }.sorted { $0.time < $1.time } }
    func eaten(_ d: String) -> Macros { meals(d).reduce(Macros()) { $0 + $1.total } }
    /// lo que gastaste entrenando ese día
    func burned(_ d: String) -> Double { s.year.workouts.filter { $0.date == d }.reduce(0) { $0 + $1.kcal } }
    /// lo que toca comer ese día, con lo entrenado
    func goal(_ d: String) -> Macros { var t = target; t.kcal += burned(d) * 0.7; return t }
    func add(_ m: Comida) { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { s.year.meals.append(m) }; Haptic.success() }
}

/// Diario: escribes lo que has comido y sale lo que lleva
struct Diario: View {
    @Environment(Store.self) private var store
    @State private var day = Day.today
    @State private var text = ""
    @State private var editing: Comida? = nil
    @State private var scan = false
    @State private var setup = false
    @FocusState private var typing: Bool

    var body: some View {
        let meals = store.meals(day), m = store.eaten(day), t = goal
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 44, height: 36) }
                    Spacer(); Text(Day.header(day)).font(.headline).contentTransition(.numericText()); Spacer()
                    Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 44, height: 36) }.disabled(day >= Day.today)
                }
                if store.s.year.body.ready { resumen(m, t) } else { empezar }
                escribir
                ForEach(meals) { x in Button { Haptic.tap(); editing = x } label: { MealCard(m: x) }.buttonStyle(PressableStyle(scale: 0.98)) }
                let tips = Consejos.day(meals, target: t, closed: day < Day.today || Calendar.current.component(.hour, from: Date()) >= 21)
                if !tips.isEmpty { consejos(tips) }
                if store.s.year.meals.count >= 3 { WeekFood(goal: t.kcal) }
            }
            .frame(maxWidth: 700).frame(maxWidth: .infinity)
            .padding(.horizontal, 16).padding(.bottom, 20)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: store.day) { _, d in day = d }
        .sheet(item: $editing) { MealEditor(meal: $0) }
        .sheet(isPresented: $setup) { BodySetup() }
        .fullScreenCover(isPresented: $scan) { ScanSheet { b in store.add(Comida(date: day, time: Day.time(Date()), text: b.name, items: [b])) } }
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-escribe") { text = "200 g de macarrones con tomate y carne picada" } }
    }

    private var goal: Macros { store.goal(day) }
    private func move(_ n: Int) { Haptic.select(); withAnimation(.easeOut(duration: 0.2)) { day = Day.add(day, days: n) } }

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
        .contextMenu { Button { setup = true } label: { Label("Cambiar mis datos", systemImage: "slider.horizontal.3") } }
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
                VStack(alignment: .leading, spacing: 2) { Text("Calcular lo que necesito").font(.headline); Text("Altura, edad y objetivo").font(.subheadline).foregroundStyle(.secondary) }
                Spacer(); Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .foregroundStyle(Color.primary).card()
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }

    private var escribir: some View {
        let r = Alimentos.read(text, date: day, time: day == Day.today ? Day.time(Date()) : "14:00"), empty = text.trimmingCharacters(in: .whitespaces).isEmpty
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom, spacing: 10) {
                TextField("200 g de macarrones con tomate y carne picada", text: $text, axis: .vertical).lineLimit(1...5).focused($typing)
                if empty { Button { Haptic.tap(); scan = true } label: { Image(systemName: "barcode.viewfinder").font(.title2) }.accessibilityLabel("Leer código de barras") }
            }
            .padding(14).background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            if !empty {
                ForEach(r.meal.items) { BiteRow(b: $0) }
                if !r.unknown.isEmpty { Label("No conozco: \(r.unknown.joined(separator: ", "))", systemImage: "questionmark.circle").font(.subheadline).foregroundStyle(.orange) }
                if !r.meal.items.isEmpty {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Entre \(Int(r.meal.range.lowerBound)) y \(Int(r.meal.range.upperBound)) kcal").font(.headline).monospacedDigit()
                            Text("\(Int(r.meal.total.prot.rounded())) g prot. · \(Int(r.meal.total.carb.rounded())) g hid. · \(Int(r.meal.total.fat.rounded())) g grasa").font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                        Spacer()
                        Button { typing = false; store.add(r.meal); text = "" } label: { Text("Apuntar").font(.headline).foregroundStyle(.black).padding(.horizontal, 22).padding(.vertical, 12).background(foodColor, in: Capsule()) }.buttonStyle(PressableStyle())
                    }
                }
            }
        }
        .card()
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: text)
    }

    private func consejos(_ l: [(icon: String, text: String)]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(l, id: \.text) { t in
                HStack(alignment: .top, spacing: 12) { Image(systemName: t.icon).font(.headline).foregroundStyle(foodColor).frame(width: 26); Text(t.text).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
            }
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

private struct MealCard: View {
    var m: Comida
    var body: some View {
        let t = m.total
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) { Text(m.slot).font(.headline); Text(m.time).font(.subheadline).foregroundStyle(.secondary).monospacedDigit(); Spacer(); Text("≈ \(Int(t.kcal.rounded())) kcal").font(.headline).monospacedDigit() }
            Text(m.items.map(\.name).joined(separator: ", ")).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.leading)
            GeometryReader { g in
                let p = t.prot * 4, c = t.carb * 4, f = t.fat * 9, s = max(p + c + f, 1), w = g.size.width - 4
                HStack(spacing: 2) { Capsule().fill(protC).frame(width: w * p / s); Capsule().fill(carbC).frame(width: w * c / s); Capsule().fill(fatC).frame(width: w * f / s) }
            }
            .frame(height: 6)
        }
        .foregroundStyle(Color.primary).card()
    }
}

/// corregir gramos, quitar algo o añadir más
private struct MealEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var meal: Comida
    @State private var more = ""
    @State private var ask = false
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
                    HStack { TextField("Añadir algo más", text: $more).onSubmit(add); Button(action: add) { Image(systemName: "plus.circle.fill") }.disabled(more.isEmpty) }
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
    private func add() { let r = Alimentos.read(more, date: meal.date, time: meal.time); if r.meal.items.isEmpty { Haptic.warning() } else { withAnimation { meal.items += r.meal.items }; more = ""; Haptic.tap() } }
}

private struct WeekFood: View {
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

struct BodySetup: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        @Bindable var store = store
        let t = store.target
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $store.s.year.weight, in: 40...180, step: 0.5) { LabeledContent("Peso", value: "\(store.s.year.weight.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "es_ES")))) kg") }
                    Stepper(value: $store.s.year.body.height, in: 140...215, step: 1) { LabeledContent("Altura", value: "\(Int(store.s.year.body.height)) cm") }
                    Picker("Año en que naciste", selection: $store.s.year.body.born) { ForEach((1940...2010).reversed(), id: \.self) { Text(String($0)).tag($0) } }
                    Picker("Sexo", selection: $store.s.year.body.sex) { Text("Hombre").tag("h"); Text("Mujer").tag("m") }
                }
                Section("Quiero") { Picker("", selection: $store.s.year.body.aim) { Text("Perder grasa").tag("perder"); Text("Mantenerme").tag("mantener"); Text("Ganar músculo").tag("ganar") }.pickerStyle(.segmented).labelsHidden() }
                Section("Al día") { LabeledContent("Energía", value: "≈ \(Int(t.kcal)) kcal"); LabeledContent("Proteína", value: "\(Int(t.prot)) g"); LabeledContent("Hidratos", value: "\(Int(t.carb)) g"); LabeledContent("Grasa", value: "\(Int(t.fat)) g") }
            }
            .navigationTitle("Lo que necesito").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { store.s.year.body.ready = true; Haptic.success(); dismiss() }.bold() } }
        }
    }
}

// MARK: - Código de barras (Open Food Facts)

private struct ScanSheet: View {
    @Environment(\.dismiss) private var dismiss
    var done: (Bocado) -> Void
    @State private var found: (name: String, per: Macros, pack: Envase)? = nil
    @State private var grams = 100.0
    @State private var fail: String? = nil
    @State private var key = 0

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                if DataScannerViewController.isSupported && DataScannerViewController.isAvailable { BarcodeScanner { c in Task { await look(c) } }.id(key).ignoresSafeArea() }
                else { ContentUnavailableView("La cámara no está disponible", systemImage: "barcode.viewfinder") }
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
                } else if let fail { Text(fail).font(.headline).padding(16).background(.regularMaterial, in: Capsule()).padding(30) }
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } } }
        }
    }
    private func look(_ code: String) async {
        struct R: Decodable { struct P: Decodable { var product_name: String?; var product_name_es: String?; var brands: String?; var nutriments: [String: V]?; var quantity: String?; var product_quantity: V?; var product_quantity_unit: String?; var serving_size: String?; var serving_quantity: V?; var serving_quantity_unit: String? }; var product: P? }
        enum V: Decodable { case n(Double), s; init(from d: Decoder) throws { let c = try d.singleValueContainer(); if let x = try? c.decode(Double.self) { self = .n(x) } else if let t = try? c.decode(String.self), let x = Double(t) { self = .n(x) } else { self = .s } }; var v: Double { if case .n(let x) = self { x } else { 0 } } }
        let digits = code.filter(\.isNumber)
        var r = URLRequest(url: URL(string: "https://world.openfoodfacts.org/api/v2/product/\(digits).json?fields=product_name,product_name_es,brands,nutriments,quantity,product_quantity,product_quantity_unit,serving_size,serving_quantity,serving_quantity_unit")!); r.timeoutInterval = 15
        r.setValue("RecipePhotos/1.0", forHTTPHeaderField: "User-Agent")
        if let (d, _) = try? await URLSession.shared.data(for: r), let p = try? JSONDecoder().decode(R.self, from: d).product, let n = p.nutriments, let k = n["energy-kcal_100g"]?.v ?? n["energy_100g"].map({ $0.v / 4.184 }) {
            let name = [p.product_name_es, p.product_name].compactMap { $0 }.first { !$0.isEmpty } ?? p.brands ?? "Producto"
            fail = nil
            let pack = Envase.leer(texto: p.quantity, cantidad: p.product_quantity?.v, unidad: p.product_quantity_unit, racion: p.serving_quantity?.v, textoRacion: p.serving_size, unidadRacion: p.serving_quantity_unit)
            grams = pack.normal
            withAnimation(.spring) { found = (name, Macros(kcal: k, prot: n["proteins_100g"]?.v ?? 0, carb: n["carbohydrates_100g"]?.v ?? 0, fat: n["fat_100g"]?.v ?? 0, fiber: n["fiber_100g"]?.v ?? 0), pack) }
        } else {
            Haptic.warning(); fail = "No lo encuentro"
            try? await Task.sleep(nanoseconds: 1_800_000_000); fail = nil; key += 1
        }
    }
}

private struct BarcodeScanner: UIViewControllerRepresentable {
    var found: (String) -> Void
    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce, .code128])], qualityLevel: .balanced, recognizesMultipleItems: false, isHighFrameRateTrackingEnabled: false, isHighlightingEnabled: true)
        vc.delegate = context.coordinator
        try? vc.startScanning()
        return vc
    }
    func updateUIViewController(_ vc: DataScannerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(found: found) }
    @MainActor final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var found: (String) -> Void
        var done = false
        init(found: @escaping (String) -> Void) { self.found = found }
        func dataScanner(_ s: DataScannerViewController, didAdd items: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !done else { return }
            for i in items { if case .barcode(let b) = i, let code = b.payloadStringValue { done = true; Haptic.success(); found(code); return } }
        }
    }
}
