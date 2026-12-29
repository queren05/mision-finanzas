import SwiftUI
import Charts

/// Gimnasio: qué has trabajado, qué toca hoy y la rutina; también se puede apuntar escribiendo
struct GymView: View {
    @Environment(Store.self) private var store
    @State private var text = ""
    @State private var date = Date()
    @State private var pending: Workout? = nil
    /// el que se está corrigiendo: no se toca hasta guardar
    @State private var fixing: Workout? = nil
    @FocusState private var typing: Bool
    @State private var path: [GymRuta] = []
    @State private var training = false
    @State private var writing = false
    @State private var perfil = false
    @State private var run = Entreno.shared

    var body: some View {
        let list = store.s.year.workouts.sorted { $0.date > $1.date }
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 16) {
                    if let s = run.now { enMarcha(s) }
                    if !store.s.year.body.gym { personalizar }
                    toca(list)
                    cuerpo(list)
                    let tips = store.s.year.gymTips(Day.today)
                    if !tips.isEmpty { ConsejosDia(l: tips, color: gymColor) }
                    PreguntaBoton(ideas: ["¿Estoy progresando?", "Revísame la semana", "¿Cómo subo más en press banca?", "¿Qué como antes y después de entrenar?"], color: gymColor)
                    HStack(spacing: 12) {
                        NavigationLink(value: GymRuta.biblioteca) { acceso("Ejercicios", "books.vertical.fill") }
                        Button { Haptic.tap(); withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { writing.toggle() }; if writing { typing = true } } label: { acceso("Apuntar", "square.and.pencil") }
                    }
                    .buttonStyle(PressableStyle(scale: 0.97))
                    if writing || fixing != nil { writer }
                    if !list.isEmpty { summary(list); progress(list) }
                    ForEach(list.prefix(30)) { w in card(w, list) }
                    Color.clear.frame(height: 24)
                }
                .frame(maxWidth: 700).frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
            }
            .scrollDismissesKeyboard(.interactively)
            .appBackground()
            .navigationTitle("Gimnasio")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button { Haptic.tap(); perfil = true } label: { Image(systemName: "slider.horizontal.3") }.accessibilityLabel("Mi plan") }
                ToolbarItem(placement: .topBarTrailing) { SettingsButton() }
            }
            .sheet(isPresented: $perfil) { PerfilView(parte: .entrenar) }
            .navigationDestination(for: GymRuta.self) { r in
                switch r {
                case .zonas(let z): ZonasView(picked: Set(z))
                case .rutina(let z): RutinaView(zonas: z, start: empezar)
                case .dia(let i): let w = store.s.year.body.week; if w.indices.contains(i) { RutinaView(zonas: w[i].zones, start: empezar, title: w[i].name, first: i) }
                case .ejercicio(let n): if let e = Ejercicios.by(n) { EjercicioView(e: e) }
                case .biblioteca: Biblioteca()
                }
            }
            .fullScreenCover(isPresented: $training) { SesionView() }
            .confirmationDialog("¿Seguro que quieres eliminar este entreno?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible, presenting: pending) { w in
                Button("Eliminar", role: .destructive) { if fixing?.id == w.id { fixing = nil; text = "" }; withAnimation { store.s.year.workouts.removeAll { $0.id == w.id } } }
            }
            .onAppear {
                let a = ProcessInfo.processInfo.arguments
                if a.contains("-entreno") { writing = true; text = "Press banca 4x10 con 45 kg, jalón al pecho 3x12 con 50 y 20 min de cinta" }
                if a.contains("-zonas") { path = [.zonas([.pecho, .triceps])] }
                if a.contains("-rutina") { path = [.rutina([.pecho, .triceps])] }
                if a.contains("-perfil") { perfil = true }
                if a.contains("-ejercicio") { path = [.ejercicio("Press banca")] }
                if a.contains("-sesion") {
                    var s = EnCurso(Rutina.hacer([.pecho, .triceps], minutos: 45, sitio: "gimnasio", antes: store.s.year.workouts), start: Date().addingTimeInterval(-750))
                    s.blocks[0].filas[0].done = true; s.blocks[0].filas[1].done = true; s.restEnd = Date().addingTimeInterval(75); run.now = s; training = true
                }
            }
        }
    }

    private func empezar(_ l: [Tarea]) { run.stopRest(); run.now = EnCurso(l, start: Date()); Haptic.success(); path = []; training = true }

    private func enMarcha(_ s: EnCurso) -> some View {
        Button { Haptic.tap(); training = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "figure.strengthtraining.traditional").font(.title2.weight(.bold))
                VStack(alignment: .leading, spacing: 1) { Text("Entreno en marcha").font(.headline); Text("\(s.done) de \(s.total) series").font(.subheadline).opacity(0.7) }
                Spacer(); Text("Seguir").font(.headline); Image(systemName: "chevron.right").font(.subheadline.weight(.bold))
            }
            .foregroundStyle(.black).padding(16).background(gymColor, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }

    /// el cuerpo con lo trabajado en los últimos siete días, frente a lo que te conviene
    private func cuerpo(_ l: [Workout]) -> some View {
        let sets = Ejercicios.series(l.filter { $0.date > Day.add(Day.today, days: -7) && $0.date <= Day.today }), b = store.s.year.body
        return VStack(alignment: .leading, spacing: 16) {
            Text("Últimos 7 días").font(.headline)
            CuerpoDoble(color: { Calor.color(sets[$0] ?? 0, full: b.sets($0.zona)) }, height: 270) { m in Haptic.select(); path = [.zonas([m.zona])] }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 18), GridItem(.flexible(), spacing: 18)], spacing: 12) {
                ForEach(Musculo.zonas) { z in
                    let n = sets[z] ?? 0, t = b.sets(z)
                    VStack(spacing: 5) {
                        HStack(spacing: 4) { Text(z.name).fontWeight(.semibold); if b.focus.contains(z) { Image(systemName: "star.fill").font(.caption2).foregroundStyle(gymColor) }; Spacer(minLength: 0); Text("\(Int(n.rounded())) / \(Int(t))").foregroundStyle(.secondary).monospacedDigit() }.font(.caption).lineLimit(1)
                        GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(Color.primary.opacity(0.1)); if n > 0 { Capsule().fill(gymColor).frame(width: max(6, g.size.width * min(1, n / t))) } } }.frame(height: 6)
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("\(z.name), \(Int(n.rounded())) de \(Int(t)) series")
                }
            }
        }
        .card()
    }

    /// tu semana y lo que toca hoy
    private func toca(_ l: [Workout]) -> some View {
        let b = store.s.year.body, plan = b.week, g = store.s.year.gymWeek(Day.today)
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 6) {
                ForEach(plan.indices, id: \.self) { i in
                    let on = i == g.next
                    NavigationLink(value: GymRuta.dia(i)) {
                        VStack(spacing: 6) {
                            Image(systemName: g.done[i] ? "checkmark.circle.fill" : on ? "play.circle.fill" : "circle").font(.title2).foregroundStyle(g.done[i] ? Color.income : on ? gymColor : Color.secondary.opacity(0.5))
                            Text(plan[i].name == "Cuerpo entero" ? "Entero" : plan[i].name).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(on ? Color.primary : Color.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PressableStyle()).accessibilityLabel("Día \(i + 1), \(plan[i].name)\(g.done[i] ? ", hecho" : "")")
                }
            }
            if let i = g.next {
                VStack(alignment: .leading, spacing: 2) {
                    Text(l.contains { $0.date == Day.today } ? "Lo siguiente" : "Hoy te toca").font(.subheadline).foregroundStyle(.secondary)
                    Text(plan[i].name).font(.system(.title2, design: .rounded, weight: .bold))
                    Text(lista(plan[i].zones.enumerated().map { $0.offset == 0 ? $0.element.name : $0.element.name.lowercased() })).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                NavigationLink(value: GymRuta.dia(i)) { GymBoton(text: "Ver la rutina") }.buttonStyle(PressableStyle())
            } else { Text("Semana completa").font(.system(.title2, design: .rounded, weight: .bold)) }
            NavigationLink(value: GymRuta.zonas([])) { Text("Elegir otras zonas").font(.headline).foregroundStyle(gymColor).frame(maxWidth: .infinity).padding(.vertical, 4) }
        }
        .card()
    }
    private var personalizar: some View {
        Button { Haptic.tap(); perfil = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "figure.stand").font(.title2.weight(.bold)).foregroundStyle(.black).frame(width: 48, height: 48).background(gymColor, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                VStack(alignment: .leading, spacing: 2) { Text("Hacer mi plan").font(.headline); Text("Objetivo, experiencia, días y material").font(.subheadline).foregroundStyle(.secondary) }
                Spacer(); Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .foregroundStyle(Color.primary).card()
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
    private func acceso(_ t: String, _ i: String) -> some View {
        HStack(spacing: 10) { Image(systemName: i).foregroundStyle(gymColor); Text(t).font(.headline).foregroundStyle(Color.primary); Spacer(minLength: 0) }.card()
    }

    private var parsed: Workout { GymParser.parse(text, date: Day.str(date), weight: store.s.year.weight) }

    private var writer: some View {
        let w = parsed, empty = text.trimmingCharacters(in: .whitespaces).isEmpty
        return VStack(alignment: .leading, spacing: 14) {
            TextField("Press banca 4x10 con 40 kg, sentadilla 3x12 con 60 y 20 min de cinta", text: $text, axis: .vertical)
                .lineLimit(3...8).focused($typing)
                .padding(14).background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            if !empty {
                // lo que se ha entendido, antes de guardarlo
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(w.items) { ExerciseRow(e: $0, change: nil) }
                    if w.items.isEmpty { Text("Se guardará solo el texto").font(.subheadline).foregroundStyle(.secondary) }
                    if w.kcal > 0 { Text("≈ \(Int(w.kcal)) kcal · \(Int(w.minutes.rounded())) min").font(.subheadline.weight(.semibold)).foregroundStyle(Color(hex: "#ffa983")) }
                }
                .transition(.opacity)
            }
            HStack {
                DatePicker("", selection: $date, in: ...Date(), displayedComponents: .date).labelsHidden()
                Spacer()
                if fixing != nil { Button("Cancelar") { Haptic.tap(); typing = false; fixing = nil; text = ""; date = Date() }.font(.headline).padding(.trailing, 6) }
                Button {
                    typing = false
                    if let f = fixing { var x = w; x.id = f.id; store.replace(x); fixing = nil } else { store.add(w) }
                    text = ""; date = Date(); withAnimation { writing = false }
                } label: { Text("Guardar").font(.headline).foregroundStyle(.black).padding(.horizontal, 26).padding(.vertical, 12).background(Color(hex: "#8cc2ff"), in: Capsule()) }
                    .buttonStyle(PressableStyle()).disabled(empty).opacity(empty ? 0.4 : 1)
            }
        }
        .card()
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: text)
    }

    private func summary(_ l: [Workout]) -> some View {
        let mon = YearState.monday(Day.today), before = Day.add(mon, days: -7)
        let wk = l.filter { $0.date >= mon }
        let prev = l.filter { $0.date >= before && $0.date < mon }
        let v: Double = wk.map(\.volume).reduce(0, +), pv: Double = prev.map(\.volume).reduce(0, +)
        let kcal: Double = wk.map(\.kcal).reduce(0, +)
        return HStack(spacing: 12) {
            stat("\(Set(wk.map(\.date)).count)", "días", nil)
            stat("\(Int(kcal))", "kcal ≈", nil)
            stat(weight(v), "levantados", pv > 0 && v > pv ? (v / pv - 1) * 100 : nil)
        }
        .card(14)
    }
    private func weight(_ v: Double) -> String {
        v >= 1000 ? String(format: "%.1f t", v / 1000).replacingOccurrences(of: ".", with: ",") : "\(Int(v)) kg"
    }
    private func stat(_ v: String, _ t: String, _ ch: Double?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(v).font(.system(.title3, design: .rounded, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            Text(t).font(.caption).foregroundStyle(.secondary)
            if let ch { Text("\(ch >= 0 ? "+" : "")\(Int(ch.rounded())) %").font(.caption.weight(.bold)).foregroundStyle(ch >= 0 ? Color.income : Color.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// los que más repites y ya se pueden comparar
    private func names(_ l: [Workout]) -> [String] {
        var n: [String: Int] = [:]
        for w in l { for e in w.items where e.best > 0 { n[e.name, default: 0] += 1 } }
        let many = n.filter { $0.value >= 2 }.sorted { a, b in a.value != b.value ? a.value > b.value : a.key < b.key }
        return many.prefix(6).map { $0.key }
    }

    @ViewBuilder private func progress(_ l: [Workout]) -> some View {
        let list = names(l)
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Progreso").font(.headline)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) { ForEach(list, id: \.self) { n in LiftCard(name: n, values: l.history(n).map { $0.value }) } }
                }
            }
            .card()
        }
    }

    private func card(_ w: Workout, _ l: [Workout]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(Day.header(w.date)).font(.headline)
                Spacer()
                if w.kcal > 0 { Text("≈ \(Int(w.kcal)) kcal").font(.subheadline.weight(.semibold)).foregroundStyle(Color(hex: "#ffa983")) }
                Menu {
                    Button { text = w.text; date = Day.date(w.date); fixing = w; typing = true } label: { Label("Corregir", systemImage: "pencil") }
                    Button(role: .destructive) { Haptic.warning(); pending = w } label: { Label("Eliminar", systemImage: "trash") }
                } label: { Image(systemName: "ellipsis").frame(width: 32, height: 32).contentShape(Rectangle()) }
            }
            if w.items.isEmpty { Text(w.text).font(.subheadline).foregroundStyle(.secondary) }
            ForEach(w.items) { e in ExerciseRow(e: e, change: l.change(e, before: w)) }
            let work = Ejercicios.series([w])
            if !work.isEmpty { CuerpoDoble(color: { Calor.color(work[$0] ?? 0, full: 6) }, height: 120) }
        }
        .card()
    }
}

struct ExerciseRow: View {
    var e: Exercise
    var change: (text: String, up: Bool)?
    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(e.name).font(.subheadline.weight(.semibold))
                if !e.muscle.isEmpty { Text(e.muscle).font(.caption).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 6)
            if let change { Text(change.text).font(.caption.weight(.bold)).foregroundStyle(change.up ? Color.income : Color.secondary) }
            Text(detail).font(.subheadline.weight(.medium)).monospacedDigit().foregroundStyle(.secondary)
        }
    }
    private var detail: String {
        func n(_ v: Double) -> String { v == v.rounded() ? "\(Int(v))" : String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",") }
        var p: [String] = []
        if e.reps > 0 { p.append("\(max(e.sets, 1))×\(e.reps)") } else if e.sets > 0 { p.append("\(e.sets) series") }
        if e.kg > 0 { p.append("\(n(e.kg)) kg") }
        if e.km > 0 { p.append("\(n(e.km)) km") }
        if e.minutes > 0 { p.append("\(n(e.minutes)) min") }
        return p.joined(separator: " · ")
    }
}

/// cómo sube un ejercicio (kilos estimados a una repetición)
struct LiftCard: View {
    var name: String
    var values: [Double]
    var wide = false
    var body: some View {
        let first = values.first ?? 0, last = values.last ?? 0
        let pct = first > 0 ? Int(((last / first - 1) * 100).rounded()) : 0
        VStack(alignment: .leading, spacing: 6) {
            Text(name).font(.subheadline.weight(.semibold)).lineLimit(1)
            Text("\(Int(last.rounded())) kg").font(.system(.title3, design: .rounded, weight: .bold))
            Text("\(pct >= 0 ? "+" : "")\(pct) %").font(.caption.weight(.bold)).foregroundStyle(pct >= 0 ? Color.income : Color.secondary)
            chart
        }
        .padding(14).frame(width: wide ? nil : 160, alignment: .leading).frame(maxWidth: wide ? .infinity : nil, alignment: .leading)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
    private var chart: some View {
        Chart {
            ForEach(values.indices, id: \.self) { i in
                LineMark(x: .value("n", i), y: .value("kg", values[i]))
                    .interpolationMethod(.monotone).foregroundStyle(Color(hex: "#8cc2ff")).lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
            }
            if let last = values.last { PointMark(x: .value("n", values.count - 1), y: .value("kg", last)).foregroundStyle(Color.primary) }
        }
        .chartXAxis(.hidden).chartYAxis(.hidden).chartYScale(domain: .automatic(includesZero: false)).frame(height: 50)
    }
}
