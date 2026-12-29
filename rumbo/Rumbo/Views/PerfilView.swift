import SwiftUI

extension Store {
    var perfilYear: Int { Int(Day.today.prefix(4)) ?? 2027 }
}

/// todo lo que cambia tus calorías, tus rutinas y los consejos
struct PerfilView: View {
    enum Parte { case todo, comer, entrenar }
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var parte: Parte = .todo
    @State private var weight = 0.0

    var body: some View {
        @Bindable var store = store
        let b = store.s.year.body, w = weight > 0 ? weight : store.s.year.weight
        NavigationStack {
            Form {
                Section("Tú") {
                    Picker("Sexo", selection: $store.s.year.body.sex) { Text("Hombre").tag("h"); Text("Mujer").tag("m") }
                    Picker("Año en que naciste", selection: $store.s.year.body.born) { ForEach((1935...2013).reversed(), id: \.self) { Text(String($0)).tag($0) } }
                    Stepper(value: $store.s.year.body.height, in: 130...220, step: 1) { LabeledContent("Altura", value: "\(Int(b.height)) cm") }
                    Stepper(value: Binding(get: { w }, set: { weight = $0 }), in: 35...220, step: 0.5) { LabeledContent("Peso", value: "\(kilos(w)) kg") }
                    Picker("Grasa corporal", selection: $store.s.year.body.fat) { Text("No lo sé").tag(Double?.none); ForEach(Array(stride(from: 6.0, through: 50, by: 1)), id: \.self) { Text("\(Int($0)) %").tag(Double?.some($0)) } }
                    if b.sex == "m" { Toggle("Embarazo o lactancia", isOn: $store.s.year.body.pregnant) }
                }
                Section("Objetivo") {
                    Picker("Quiero", selection: $store.s.year.body.aim) { ForEach(Cuerpo.aims, id: \.id) { Text($0.name).tag($0.id) } }
                    if b.aim == "perder" || b.aim == "ganar" {
                        Picker("Ritmo", selection: $store.s.year.body.pace) { Text("Suave").tag("suave"); Text("Normal").tag("normal"); Text("Rápido").tag("rapido") }
                        meta(w)
                    }
                    Picker("Día a día", selection: $store.s.year.body.activity) { ForEach(Cuerpo.activities, id: \.id) { Text($0.name).tag($0.id) } }
                }
                if parte != .entrenar { comer(w) }
                if parte != .comer { entrenar }
            }
            .navigationTitle("Sobre ti").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo", action: save).bold() } }
        }
    }

    private func save() {
        if weight > 0, weight != store.s.year.weight { store.s.year.weigh(weight, Day.today) }
        store.s.year.body.ready = true
        if parte != .comer { store.s.year.body.gym = true }
        Haptic.success(); dismiss()
    }

    private func meta(_ w: Double) -> some View {
        let b = store.s.year.body, m = b.height / 100 * b.height / 100
        // el límite de abajo es un peso sano para esa altura
        let lo = (18.5 * m).rounded(.up), l = b.aim == "perder" ? Array(stride(from: w.rounded(.down) - 1, through: max(lo, 35), by: -1)) : Array(stride(from: w.rounded(.up) + 1, through: w.rounded(.up) + 25, by: 1))
        return Picker("Hasta", selection: Binding(get: { b.goalWeight.flatMap { l.contains($0) ? $0 : nil } }, set: { store.s.year.body.goalWeight = $0 })) { Text("Sin meta").tag(Double?.none); ForEach(l, id: \.self) { Text("\(Int($0)) kg").tag(Double?.some($0)) } }
    }

    @ViewBuilder private func comer(_ w: Double) -> some View {
        @Bindable var store = store
        let b = store.s.year.body, y = store.perfilYear, real = store.s.year.realSpend(Day.today), t = b.target(weight: w, year: y, real: real), k = b.weekly(weight: w, year: y, real: real), a = b.realAim(w, year: y)
        Section("Al día") {
            LabeledContent("Energía", value: "\(Int(t.kcal)) kcal")
            LabeledContent("Proteína", value: "\(Int(t.prot)) g"); LabeledContent("Hidratos", value: "\(Int(t.carb)) g"); LabeledContent("Grasa", value: "\(Int(t.fat)) g"); LabeledContent("Fibra", value: "\(Int(t.fiber)) g")
            LabeledContent(real == nil ? "Gasto calculado" : "Gasto medido con tu peso", value: "\(Int(((real ?? b.spend(w, year: y)) / 10).rounded() * 10)) kcal")
            if abs(k) > 0.03 { LabeledContent("Cada semana", value: "≈ \(k > 0 ? "+" : "−")\(kilos((abs(k) * 100).rounded() / 100)) kg") }
            if let n = b.weeks(weight: w, year: y, real: real) { LabeledContent("Llegarías en", value: n > 8 ? "≈ \(Int((Double(n) / 4.35).rounded())) meses" : "≈ \(n) semanas") }
            if a != b.aim { Label(motivo(w), systemImage: "exclamationmark.circle.fill").font(.subheadline) }
        }
        Section("Cómo comes") {
            Picker("Dieta", selection: $store.s.year.food.diet) { Text("De todo").tag(""); Text("Sin carne, con pescado").tag("pescetariana"); Text("Vegetariana").tag("vegetariana"); Text("Vegana").tag("vegana") }
            Picker("Hidratos", selection: $store.s.year.body.carbs) { Text("Menos").tag("menos"); Text("Equilibrado").tag("equilibrado"); Text("Más").tag("mas") }
            NavigationLink { FoodPrefs() } label: { LabeledContent("Alergias y lo que no como", value: store.s.year.food.never.isEmpty ? "" : "\(store.s.year.food.never.count)") }
            Picker("Calorías", selection: $store.s.year.body.kcal) { Text("Calculadas").tag(Double?.none); ForEach(Array(stride(from: 1200.0, through: 5000, by: 50)), id: \.self) { Text("\(Int($0))").tag(Double?.some($0)) } }
            Picker("Proteína", selection: $store.s.year.body.protein) { Text("Calculada").tag(Double?.none); ForEach(Array(stride(from: 50.0, through: 280, by: 5)), id: \.self) { Text("\(Int($0)) g").tag(Double?.some($0)) } }
        }
    }
    private func motivo(_ w: Double) -> String {
        let b = store.s.year.body, y = store.perfilYear
        if b.age(y) < 18 { return "Hasta los 18 no te pongo menos comida de la que gastas." }
        if b.pregnant { return "En el embarazo y la lactancia no toca comer menos. Consúltalo con tu médico." }
        if b.bmi(w) < 18.5 { return "Tu peso ya es bajo para tu altura: no te pongo menos comida." }
        return "Ya estás en el peso que querías: ahora toca mantenerlo."
    }

    @ViewBuilder private var entrenar: some View {
        @Bindable var store = store
        let b = store.s.year.body
        Section("Entrenar") {
            Picker("Experiencia", selection: $store.s.year.body.level) { Text("Empiezo ahora").tag("nuevo"); Text("Más de seis meses").tag("medio"); Text("Más de dos años").tag("avanzado") }
            Picker("Busco", selection: $store.s.year.body.style) { Text("Músculo").tag("musculo"); Text("Fuerza").tag("fuerza"); Text("Salud y forma").tag("salud") }
            Picker("Días por semana", selection: $store.s.year.body.days) { ForEach(1...6, id: \.self) { Text("\($0)").tag($0) } }
            Picker("Tiempo", selection: $store.s.year.body.minutes) { Text("30 min").tag(30); Text("45 min").tag(45); Text("1 hora").tag(60); Text("Hora y media").tag(90) }
            Picker("Con qué", selection: $store.s.year.body.place) { ForEach(Rutina.sitios, id: \.id) { Text($0.name).tag($0.id) } }
        }
        Section("Quiero mejorar sobre todo") {
            CuerpoDoble(color: { b.focus.contains($0.zona) ? gymColor : Color.primary.opacity(0.18) }, height: 250) { foco($0.zona) }.padding(.vertical, 6)
            if !b.focus.isEmpty { Text(lista(b.focus.enumerated().map { $0.offset == 0 ? $0.element.name : $0.element.name.lowercased() })).font(.headline) }
        }
        Section("Molestias") {
            ForEach([("hombro", "Hombro"), ("espalda", "Espalda baja"), ("rodilla", "Rodilla"), ("codo", "Codo")], id: \.0) { id, n in
                Toggle(n, isOn: Binding(get: { b.avoid.contains(id) }, set: { on in if on { store.s.year.body.avoid.append(id) } else { store.s.year.body.avoid.removeAll { $0 == id } } }))
            }
        }
    }
    /// con más de tres, nada es prioridad
    private func foco(_ z: Musculo) {
        Haptic.select()
        withAnimation(.snappy) { if let i = store.s.year.body.focus.firstIndex(of: z) { store.s.year.body.focus.remove(at: i) } else { store.s.year.body.focus = Array((store.s.year.body.focus + [z]).suffix(3)) } }
    }
}

// MARK: - Peso

struct PesoCard: View {
    @Environment(Store.self) private var store
    @State private var kg = 0.0
    @State private var open = false
    var body: some View {
        let y = store.s.year, l = y.weights.sorted { $0.key < $1.key }.suffix(30), today = y.weights[Day.today] != nil
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 1) { Text("Peso").font(.subheadline).foregroundStyle(.secondary); Text("\(kilos(y.weight)) kg").font(.system(.title2, design: .rounded, weight: .bold)).monospacedDigit().contentTransition(.numericText()) }
                Spacer()
                Button { Haptic.tap(); kg = y.weight; withAnimation(.snappy) { open.toggle() } } label: { Text(open ? "Cerrar" : today ? "Cambiar" : "Pesarme").font(.headline).foregroundStyle(foodColor).padding(.horizontal, 16).padding(.vertical, 10).background(foodColor.opacity(0.18), in: Capsule()) }.buttonStyle(PressableStyle())
            }
            if open {
                HStack(spacing: 12) {
                    Stepper(value: $kg, in: 35...220, step: 0.1) { Text("\(kilos((kg * 10).rounded() / 10)) kg").font(.title3.weight(.bold)).monospacedDigit() }
                    Button { withAnimation(.snappy) { store.s.year.weigh((kg * 10).rounded() / 10, Day.today); open = false }; Haptic.success() } label: { Image(systemName: "checkmark").font(.headline.weight(.heavy)).foregroundStyle(.black).frame(width: 44, height: 44).background(foodColor, in: Circle()) }.buttonStyle(PressableStyle()).accessibilityLabel("Guardar")
                }
            }
            if l.count > 1 { linea(Array(l)) }
        }
        .card()
    }
    private func linea(_ l: [(key: String, value: Double)]) -> some View {
        let v = l.map(\.value), a = Day.date(l[0].key), span = max(Day.date(l.last!.key).timeIntervalSince(a), 1), lo = v.min()! - 0.4, hi = v.max()! + 0.4
        // media de los últimos días: el peso baila de un día a otro
        let soft = v.indices.map { i in let s = v[max(0, i - 3)...i]; return s.reduce(0, +) / Double(s.count) }
        return VStack(spacing: 6) {
            GeometryReader { g in
                let pt: (Int, Double) -> CGPoint = { i, x in CGPoint(x: Day.date(l[i].key).timeIntervalSince(a) / span * (g.size.width - 8) + 4, y: (1 - (x - lo) / (hi - lo)) * g.size.height) }
                ForEach(v.indices, id: \.self) { i in Circle().fill(Color.primary.opacity(0.28)).frame(width: 5, height: 5).position(pt(i, v[i])) }
                Path { p in for i in soft.indices { if i == 0 { p.move(to: pt(i, soft[i])) } else { p.addLine(to: pt(i, soft[i])) } } }.stroke(foodColor, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            }
            .frame(height: 90)
            HStack { Text(Day.shortLabel(l[0].key)); Spacer(); let d = soft.last! - soft[0]; Text("\(d > 0 ? "+" : d < 0 ? "−" : "")\(kilos((abs(d) * 10).rounded() / 10)) kg").fontWeight(.semibold); Spacer(); Text(Day.shortLabel(l.last!.key)) }.font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Preguntar

struct ConsultaIA: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var ideas: [String]
    var color: Color
    @State private var turns: [Vuelta] = []
    @State private var text = ""
    @State private var busy = false
    @State private var fail = false
    @State private var task: Task<Void, Never>? = nil
    @FocusState private var typing: Bool
    struct Vuelta: Identifiable { var id = UUID(); var mia: Bool; var r: ConsejoIA }

    var body: some View {
        NavigationStack {
            ScrollViewReader { sc in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if turns.isEmpty {
                            ForEach(ideas, id: \.self) { i in
                                Button { ask(i) } label: { HStack { Text(i).font(.headline).multilineTextAlignment(.leading); Spacer(); Image(systemName: "arrow.up.right").font(.subheadline.weight(.bold)).foregroundStyle(color) }.foregroundStyle(Color.primary).card() }.buttonStyle(PressableStyle(scale: 0.98))
                            }
                        }
                        ForEach(turns) { t in if t.mia { mia(t.r.respuesta) } else { suya(t.r) } }
                        if busy { HStack(spacing: 10) { Image(systemName: "sparkles").foregroundStyle(color).symbolEffect(.variableColor.iterative, isActive: true); Text("Pensando…").foregroundStyle(.secondary) }.font(.headline).padding(.vertical, 8) }
                        if fail { HStack { Label("La IA no responde ahora mismo", systemImage: "wifi.slash").font(.headline); Spacer(); Button("Reintentar") { Haptic.tap(); send() }.font(.headline).foregroundStyle(color) }.card() }
                        Color.clear.frame(height: 1).id("fin")
                    }
                    .frame(maxWidth: 700).frame(maxWidth: .infinity).padding(16)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: busy) { withAnimation { sc.scrollTo("fin", anchor: .bottom) } }
            }
            .appBackground()
            .safeAreaInset(edge: .bottom) {
                HStack(alignment: .bottom, spacing: 10) {
                    TextField("Pregunta lo que quieras", text: $text, axis: .vertical).lineLimit(1...5).focused($typing).padding(.vertical, 11).padding(.leading, 8)
                    let off = busy || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    Button { let t = text.trimmingCharacters(in: .whitespacesAndNewlines); text = ""; typing = false; ask(t) } label: { Image(systemName: "arrow.up").font(.headline.weight(.heavy)).foregroundStyle(.black).frame(width: 40, height: 40).background(color, in: Circle()) }
                        .buttonStyle(PressableStyle()).disabled(off).opacity(off ? 0.35 : 1).padding(.bottom, 2).accessibilityLabel("Enviar")
                }
                .padding(.horizontal, 10).padding(.vertical, 3).glassy(RoundedRectangle(cornerRadius: 26, style: .continuous)).frame(maxWidth: 700).padding(.horizontal, 14).padding(.vertical, 8)
            }
            .navigationTitle("Pregúntame").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { task?.cancel(); dismiss() } } }
            .onAppear {
                guard ProcessInfo.processInfo.arguments.contains("-consulta"), turns.isEmpty else { return }
                turns = [Vuelta(mia: true, r: ConsejoIA(respuesta: "¿Qué ceno hoy?", puntos: [])), Vuelta(mia: false, r: ConsejoIA(respuesta: "Llevas 1.050 kcal y 48 g de proteína. Te quedan unas 900 kcal y 90 g, así que la cena va cargada de proteína.", puntos: [.init(titulo: "Pollo con patata", texto: "200 g de pechuga a la plancha y 250 g de patata: unos 62 g de proteína."), .init(titulo: "De postre", texto: "Un yogur de proteínas y una pieza de fruta: 20 g más.")]))]
            }
        }
    }
    private func mia(_ t: String) -> some View { Text(t).foregroundStyle(.black).padding(.horizontal, 16).padding(.vertical, 11).background(color, in: RoundedRectangle(cornerRadius: 20, style: .continuous)).frame(maxWidth: .infinity, alignment: .trailing).padding(.leading, 50) }
    private func suya(_ r: ConsejoIA) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(r.respuesta).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(r.puntos.enumerated()), id: \.offset) { i, p in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(i + 1)").font(.subheadline.weight(.heavy)).foregroundStyle(.black).frame(width: 26, height: 26).background(color, in: Circle())
                    VStack(alignment: .leading, spacing: 2) { Text(p.titulo).font(.headline); Text(p.texto).font(.subheadline).foregroundStyle(.secondary) }.fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .textSelection(.enabled).card()
    }
    private func ask(_ t: String) { guard !busy, !t.isEmpty else { return }; Haptic.tap(); withAnimation { turns.append(Vuelta(mia: true, r: ConsejoIA(respuesta: t, puntos: []))) }; send() }
    private func send() {
        withAnimation { busy = true; fail = false }
        let datos = store.s.year.resumenIA(Day.today), l = turns.map { (mia: $0.mia, text: $0.r.texto) }
        task = Task { @MainActor in
            do { let r = try await IACliente.consejo(l, datos: datos); guard !Task.isCancelled else { return }; withAnimation(.spring) { turns.append(Vuelta(mia: false, r: r)); busy = false }; Haptic.success() }
            catch { guard !Task.isCancelled else { return }; withAnimation { busy = false; fail = true }; Haptic.warning() }
        }
    }
}

/// botón para preguntar
struct PreguntaBoton: View {
    var ideas: [String]
    var color: Color
    @State private var open = false
    var body: some View {
        Button { Haptic.tap(); open = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "sparkles").font(.title3.weight(.bold)).foregroundStyle(.black).frame(width: 44, height: 44).background(color, in: Circle())
                VStack(alignment: .leading, spacing: 2) { Text("Pregúntame").font(.headline); Text(ideas.first ?? "").font(.subheadline).foregroundStyle(.secondary) }
                Spacer(); Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
            }
            .foregroundStyle(Color.primary).card()
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .sheet(isPresented: $open) { ConsultaIA(ideas: ideas, color: color) }
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-consulta") { open = true } }
    }
}
