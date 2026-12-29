import SwiftUI
import UserNotifications

/// el entreno en marcha; se guarda por si cierras la app a medias
@MainActor @Observable
final class Entreno {
    static let shared = Entreno()
    var now: EnCurso? { didSet { UserDefaults.standard.set(now.flatMap { try? JSONEncoder().encode($0) }, forKey: "entreno-en-curso") } }
    private init() { now = UserDefaults.standard.data(forKey: "entreno-en-curso").flatMap { try? JSONDecoder().decode(EnCurso.self, from: $0) } }

    func rest(_ s: Int) {
        guard s > 0 else { stopRest(); return }
        let end = Date().addingTimeInterval(Double(s)); now?.restEnd = end
        let c = UNMutableNotificationContent(); c.title = "Siguiente serie"; c.body = "Se acabó el descanso."; c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "descanso", content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: Double(s), repeats: false)))
    }
    func stopRest() { now?.restEnd = nil; UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["descanso"]) }
}

// MARK: - Elegir zonas

struct ZonasView: View {
    @Environment(Store.self) private var store
    @State var picked: Set<Musculo> = []
    @State private var back = false

    var body: some View {
        let sets = Ejercicios.series(store.s.year.workouts.filter { $0.date > Day.add(Day.today, days: -7) })
        ScrollView {
            VStack(spacing: 18) {
                Picker("", selection: $back.animation(.easeInOut(duration: 0.2))) { Text("Delante").tag(false); Text("Detrás").tag(true) }.pickerStyle(.segmented)
                CuerpoMapa(back: back, color: { picked.contains($0.zona) ? gymColor : Color.primary.opacity(0.18) }, tap: { toggle($0.zona) })
                    .frame(height: 400).animation(.easeOut(duration: 0.2), value: picked)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(Musculo.zonas) { z in
                        let on = picked.contains(z), n = sets[z] ?? 0
                        Button { toggle(z) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(z.name).font(.headline)
                                    Text("\(Int(n.rounded())) de \(Int(store.s.year.body.sets(z))) series").font(.caption).opacity(0.7)
                                }
                                Spacer(minLength: 0)
                                if on { Image(systemName: "checkmark").font(.subheadline.weight(.heavy)) }
                            }
                            .foregroundStyle(on ? Color.black : Color.primary).padding(14)
                            .background(on ? gymColor : Color.cardBG, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(PressableStyle(scale: 0.97)).accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
            }
            .frame(maxWidth: 700).frame(maxWidth: .infinity).padding(.horizontal, 16).padding(.bottom, 20)
        }
        .appBackground()
        .navigationTitle("¿Qué entrenas?").navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if !picked.isEmpty {
                NavigationLink(value: GymRuta.rutina(Musculo.zonas.filter { picked.contains($0) })) { GymBoton(text: "Ver la rutina") }.buttonStyle(PressableStyle())
                    .padding(.horizontal, 16).padding(.vertical, 8).transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
    private func toggle(_ z: Musculo) { Haptic.select(); withAnimation(.snappy) { if picked.contains(z) { picked.remove(z) } else { picked.insert(z) } } }
}

struct GymBoton: View {
    var text: String
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 8) { if let icon { Image(systemName: icon) }; Text(text) }
            .font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity).padding(.vertical, 16).background(gymColor, in: Capsule())
    }
}

enum GymRuta: Hashable { case zonas([Musculo]), rutina([Musculo]), dia(Int), ejercicio(String), biblioteca }

// MARK: - La rutina

struct RutinaView: View {
    @Environment(Store.self) private var store
    var zonas: [Musculo]
    var start: ([Tarea]) -> Void
    var title: String? = nil
    var first = 0
    @State private var minutes = 0
    @State private var place = ""
    @State private var tasks: [Tarea] = []
    @State private var seed = 0
    @State private var adding = false
    @State private var replacing = false

    var body: some View {
        let work = trabajo
        List {
            Section {
                VStack(spacing: 14) {
                    CuerpoDoble(color: { Calor.color(work[$0] ?? 0, full: 6) }, height: 210)
                    HStack(spacing: 0) {
                        dato("\(tasks.count)", "ejercicios"); dato("\(tasks.reduce(0) { $0 + $1.sets })", "series"); dato("≈ \(minutos)", "minutos")
                    }
                }
                .padding(.vertical, 6)
            }
            Section {
                Picker(selection: $minutes) { Text("30 min").tag(30); Text("45 min").tag(45); Text("1 hora").tag(60); Text("Hora y media").tag(90) } label: { Label("Tiempo", systemImage: "clock.fill") }
                Picker(selection: $place) { ForEach(Rutina.sitios, id: \.id) { Text($0.name).tag($0.id) } } label: { Label("Con qué", systemImage: "dumbbell.fill") }
            }
            Section {
                ForEach($tasks) { $t in if let e = t.ejercicio { fila($t, e) } }
                    .onMove { tasks.move(fromOffsets: $0, toOffset: $1) }
                    .onDelete { tasks.remove(atOffsets: $0) }
                Button { adding = true } label: { Label("Añadir ejercicio", systemImage: "plus") }
                Button { Haptic.tap(); seed += 1; make() } label: { Label("Proponer otra", systemImage: "arrow.triangle.2.circlepath") }
            }
        }
        .appList()
        .navigationTitle(title ?? lista(zonas.map(\.name).enumerated().map { $0.offset == 0 ? $0.element : $0.element.lowercased() })).navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button { if Entreno.shared.now != nil { replacing = true } else { start(tasks) } } label: { GymBoton(text: "Empezar", icon: "play.fill") }
                .buttonStyle(PressableStyle()).disabled(tasks.isEmpty).opacity(tasks.isEmpty ? 0.4 : 1).padding(.horizontal, 16).padding(.vertical, 8)
        }
        .confirmationDialog("Tienes otro entreno a medias. ¿Lo descartas y empiezas este?", isPresented: $replacing, titleVisibility: .visible) { Button("Empezar este", role: .destructive) { start(tasks) } }
        .sheet(isPresented: $adding) { NavigationStack { Biblioteca { e in withAnimation { tasks.append(Rutina.tarea(e, store.s.year.workouts, mine)) }; adding = false } } }
        .onAppear { if place.isEmpty { minutes = store.s.year.body.minutes; place = store.s.year.body.place; make() } }
        .onChange(of: minutes) { a, _ in if a > 0 { make() } }.onChange(of: place) { a, _ in if !a.isEmpty { make() } }
    }

    private func make() { withAnimation { tasks = Rutina.hacer(zonas, minutos: minutes, sitio: place, antes: store.s.year.workouts, semilla: seed == 0 ? 0 : seed + first, cuerpo: mine) } }
    private var mine: Cuerpo { var b = store.s.year.body; b.place = place; return b }
    private var trabajo: [Musculo: Double] {
        var out: [Musculo: Double] = [:]
        for t in tasks { guard let e = t.ejercicio else { continue }; for m in e.main { out[m, default: 0] += Double(t.sets) }; for m in e.also { out[m, default: 0] += Double(t.sets) / 2 } }
        return out
    }
    private var minutos: Int { Rutina.minutosDe(tasks) }
    private func dato(_ v: String, _ t: String) -> some View { VStack(spacing: 1) { Text(v).font(.system(.title3, design: .rounded, weight: .bold)).contentTransition(.numericText()); Text(t).font(.caption).foregroundStyle(.secondary) }.frame(maxWidth: .infinity) }

    private func fila(_ t: Binding<Tarea>, _ e: Ejercicio) -> some View {
        NavigationLink(value: GymRuta.ejercicio(e.name)) {
            HStack(spacing: 12) {
                EjercicioMini(e: e, size: 64)
                VStack(alignment: .leading, spacing: 3) {
                    Text(e.name).font(.headline).lineLimit(2)
                    Text(series(t.wrappedValue, e)).font(.subheadline.weight(.semibold)).foregroundStyle(gymColor).monospacedDigit()
                    Text(lista(e.main.map(\.name))).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .contextMenu { opciones(t, e) }
        .swipeActions(edge: .leading) { if let o = Rutina.otros(t.wrappedValue, sitio: place, menos: tasks, cuerpo: mine).first { Button { cambiar(t, o) } label: { Label("Cambiar", systemImage: "arrow.left.arrow.right") }.tint(.blue) } }
        .swipeActions(edge: .trailing) { Button(role: .destructive) { withAnimation { tasks.removeAll { $0.id == t.wrappedValue.id } } } label: { Label("Quitar", systemImage: "trash") } }
    }
    @ViewBuilder private func opciones(_ t: Binding<Tarea>, _ e: Ejercicio) -> some View {
        Menu { ForEach(Rutina.otros(t.wrappedValue, sitio: place, menos: tasks, cuerpo: mine).prefix(8)) { o in Button(o.name) { cambiar(t, o) } } } label: { Label("Cambiar por otro", systemImage: "arrow.left.arrow.right") }
        Button { t.wrappedValue.sets = min(t.wrappedValue.sets + 1, 8) } label: { Label("Una serie más", systemImage: "plus") }
        if t.wrappedValue.sets > 1 { Button { t.wrappedValue.sets -= 1 } label: { Label("Una serie menos", systemImage: "minus") } }
        Button(role: .destructive) { withAnimation { tasks.removeAll { $0.id == t.wrappedValue.id } } } label: { Label("Quitar", systemImage: "trash") }
    }
    private func cambiar(_ t: Binding<Tarea>, _ o: Ejercicio) { Haptic.select(); withAnimation { t.wrappedValue = Rutina.tarea(o, store.s.year.workouts, mine) } }
    private func series(_ t: Tarea, _ e: Ejercicio) -> String { "\(t.sets) × \(t.lo)-\(t.hi)\(e.timed ? " s" : "")" + (t.kg > 0 ? " · \(kilos(t.kg)) kg" : "") }
}

// MARK: - Un ejercicio

struct EjercicioView: View {
    @Environment(Store.self) private var store
    var e: Ejercicio
    var body: some View {
        let h = store.s.year.workouts.history(e.name)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !e.pic.isEmpty { EjercicioDibujo(e: e, moves: true).frame(height: 260).frame(maxWidth: .infinity).card() }
                VStack(alignment: .leading, spacing: 14) {
                    Text("Lo que trabajas").font(.headline)
                    CuerpoDoble(color: { Calor.color($0, e) }, height: 220)
                    grupo("Sobre todo", e.main, gymColor)
                    if !e.also.isEmpty { grupo("También", e.also, gymColor.opacity(0.38)) }
                }
                .card()
                VStack(alignment: .leading, spacing: 14) {
                    Text("Cómo se hace").font(.headline)
                    ForEach(Array(e.steps.enumerated()), id: \.offset) { i, s in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)").font(.subheadline.weight(.heavy)).foregroundStyle(.black).frame(width: 26, height: 26).background(gymColor, in: Circle())
                            Text(s).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    HStack(alignment: .top, spacing: 12) { Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color(hex: "#f6c850")).frame(width: 26); Text(e.tip).fixedSize(horizontal: false, vertical: true) }.padding(.top, 2)
                }
                .card()
                HStack(spacing: 0) { dato("\(e.sets) × \(e.reps.lowerBound)-\(e.reps.upperBound)\(e.timed ? " s" : "")", "series"); dato(e.rest >= 60 ? "\(e.rest / 60) min\(e.rest % 60 > 0 ? " \(e.rest % 60)" : "")" : "\(e.rest) s", "descanso"); dato(e.gear.capitalized, "con") }.card()
                if h.count >= 2 { LiftCard(name: "Tu progreso", values: h.map(\.value), wide: true) }
                if !e.pic.isEmpty { Text("Dibujo: Everkinetic, CC BY-SA 4.0").font(.caption2).foregroundStyle(.tertiary).frame(maxWidth: .infinity) }
            }
            .frame(maxWidth: 700).frame(maxWidth: .infinity).padding(16)
        }
        .appBackground()
        .navigationTitle(e.name).navigationBarTitleDisplayMode(.inline)
    }
    private func dato(_ v: String, _ t: String) -> some View { VStack(spacing: 2) { Text(v).font(.headline).lineLimit(1).minimumScaleFactor(0.7); Text(t).font(.caption).foregroundStyle(.secondary) }.frame(maxWidth: .infinity) }
    private func grupo(_ t: String, _ l: [Musculo], _ c: Color) -> some View {
        HStack(spacing: 10) { Circle().fill(c).frame(width: 12, height: 12); Text(t).foregroundStyle(.secondary); Text(lista(l.enumerated().map { $0.offset == 0 ? $0.element.name : $0.element.name.lowercased() })).fontWeight(.semibold) }.font(.subheadline)
    }
}

/// todos los ejercicios por zonas; con `pick` sirve para elegir uno
struct Biblioteca: View {
    var pick: ((Ejercicio) -> Void)? = nil
    @State private var text = ""
    var body: some View {
        List {
            ForEach(Musculo.zonas) { z in
                let l = Ejercicios.all.filter { $0.main.first?.zona == z && (text.isEmpty || GymParser.plain($0.name + " " + $0.gear).contains(GymParser.plain(text))) }
                if !l.isEmpty {
                    Section(z.name) {
                        ForEach(l) { e in
                            if let pick { Button { Haptic.tap(); pick(e) } label: { fila(e) }.foregroundStyle(Color.primary) }
                            else { NavigationLink(value: GymRuta.ejercicio(e.name)) { fila(e) } }
                        }
                    }
                }
            }
        }
        .appList().searchable(text: $text, prompt: "Buscar")
        .navigationTitle("Ejercicios").navigationBarTitleDisplayMode(.inline)
    }
    private func fila(_ e: Ejercicio) -> some View {
        HStack(spacing: 12) { EjercicioMini(e: e, size: 54); VStack(alignment: .leading, spacing: 2) { Text(e.name).font(.body.weight(.semibold)); Text(e.gear == "cuerpo" ? "Sin peso" : e.gear.capitalized).font(.caption).foregroundStyle(.secondary) } }
    }
}

// MARK: - Entrenando

struct SesionView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var run = Entreno.shared
    @State private var ending = false
    @State private var dropping = false
    @State private var result: Workout? = nil
    @State private var detail: Ejercicio? = nil

    var body: some View {
        NavigationStack {
            Group {
                if let w = result { fin(w) } else if run.now != nil { entrenando }
            }
            .appBackground()
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .interactiveDismissDisabled()
    }

    private var entrenando: some View {
        let s = run.now!
        return ScrollView {
            LazyVStack(spacing: 14) { ForEach(s.blocks) { b in bloque(b) } }
                .frame(maxWidth: 700).frame(maxWidth: .infinity).padding(.horizontal, 16).padding(.vertical, 8)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) { if let end = s.restEnd { Descanso(end: end) } }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: s.restEnd)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Menu {
                    Button { dismiss() } label: { Label("Dejarlo en marcha", systemImage: "chevron.down") }
                    Button(role: .destructive) { Haptic.warning(); dropping = true } label: { Label("Descartar", systemImage: "trash") }
                } label: { Image(systemName: "xmark") }.accessibilityLabel("Cerrar")
            }
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) { Text(s.start, style: .timer).font(.headline).monospacedDigit(); Text("\(s.done) de \(s.total) series").font(.caption2).foregroundStyle(.secondary) }
            }
            ToolbarItem(placement: .confirmationAction) { Button("Terminar") { if s.done < s.total { ending = true } else { finish() } }.bold().disabled(s.done == 0) }
            ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Listo") { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }.bold() }
        }
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Te quedan \(s.total - s.done) series. ¿Terminar ya?", isPresented: $ending, titleVisibility: .visible) { Button("Terminar") { finish() } }
        .confirmationDialog("¿Seguro que quieres descartar este entreno?", isPresented: $dropping, titleVisibility: .visible) { Button("Descartar", role: .destructive) { run.stopRest(); run.now = nil; dismiss() } }
        .sheet(item: $detail) { e in NavigationStack { EjercicioView(e: e).toolbar { ToolbarItem(placement: .confirmationAction) { Button("Cerrar") { detail = nil } } } }.presentationDragIndicator(.visible) }
    }

    @ViewBuilder private func bloque(_ b: EnCurso.Bloque) -> some View {
        if let e = b.tarea.ejercicio {
            let all = b.filas.allSatisfy(\.done), kg = e.gear != "cuerpo"
            VStack(spacing: 12) {
                Button { Haptic.tap(); detail = e } label: {
                    HStack(spacing: 12) {
                        EjercicioMini(e: e, size: 66)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(e.name).font(.headline).multilineTextAlignment(.leading)
                            Text("\(b.tarea.lo)-\(b.tarea.hi) \(e.timed ? "segundos" : "repeticiones")\(e.each ? ", peso por mano" : "")").font(.caption).foregroundStyle(.secondary)
                            if let l = ultima(e) { Text("La última vez: \(l)").font(.caption).foregroundStyle(.secondary) }
                        }
                        Spacer(minLength: 0)
                        Image(systemName: all ? "checkmark.circle.fill" : "info.circle").font(.title3).foregroundStyle(all ? Color.income : Color.secondary)
                    }
                    .foregroundStyle(Color.primary).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                ForEach(Array(b.filas.enumerated()), id: \.element.id) { i, f in
                    HStack(spacing: 10) {
                        Text("\(i + 1)").font(.subheadline.weight(.bold)).foregroundStyle(.secondary).frame(width: 22)
                        if kg { Campo(value: f.kg, unit: "kg") { v in peso(b.id, i, v) } }
                        Campo(value: Double(f.reps), unit: e.timed ? "s" : "rep.") { v in fila(b.id, i) { $0.reps = Int(v) } }
                        Button { hecha(b, i) } label: {
                            Image(systemName: "checkmark").font(.headline.weight(.heavy)).foregroundStyle(f.done ? Color.black : Color.secondary).frame(width: 52, height: 44).background(f.done ? Color.income : Color.primary.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(PressableStyle()).accessibilityLabel(f.done ? "Serie \(i + 1) hecha" : "Marcar la serie \(i + 1)")
                    }
                }
                HStack {
                    Button { Haptic.tap(); withAnimation { cambia(b.id) { x in var n = x.filas.last ?? .init(kg: 0, reps: b.tarea.hi); n.id = UUID().uuidString; n.done = false; x.filas.append(n) } } } label: { Label("Serie", systemImage: "plus") }
                    Spacer()
                    if b.filas.count > 1 && b.filas.last?.done == false { Button { Haptic.tap(); withAnimation { cambia(b.id) { $0.filas.removeLast() } } } label: { Label("Quitar la última", systemImage: "minus") } }
                }
                .font(.subheadline.weight(.semibold)).foregroundStyle(gymColor).buttonStyle(.plain).padding(.top, 2)
            }
            .card()
        }
    }

    private func cambia(_ id: String, _ f: (inout EnCurso.Bloque) -> Void) { if let i = run.now?.blocks.firstIndex(where: { $0.id == id }) { f(&run.now!.blocks[i]) } }
    private func fila(_ id: String, _ n: Int, _ f: (inout EnCurso.Fila) -> Void) { cambia(id) { if $0.filas.indices.contains(n) { f(&$0.filas[n]) } } }
    /// el peso nuevo vale también para las que faltan
    private func peso(_ id: String, _ n: Int, _ v: Double) { cambia(id) { b in for i in b.filas.indices where i == n || (i > n && !b.filas[i].done) { b.filas[i].kg = v } } }
    private func hecha(_ b: EnCurso.Bloque, _ n: Int) {
        let on = !b.filas[n].done
        withAnimation(.snappy) { fila(b.id, n) { $0.done = on } }
        if on { Haptic.success(); if let s = run.now, s.done < s.total { run.rest(b.tarea.rest) } else { run.stopRest() } } else { Haptic.tap(); run.stopRest() }
    }
    private func ultima(_ e: Ejercicio) -> String? {
        guard let x = store.s.year.workouts.sorted(by: { $0.date > $1.date }).lazy.compactMap({ w in w.items.first { $0.name == e.name } }).first, x.reps > 0 else { return nil }
        return "\(max(x.sets, 1)) × \(x.reps)" + (x.kg > 0 ? " con \(kilos(x.kg)) kg" : "")
    }
    private func finish() {
        run.stopRest()
        guard let w = run.now?.workout(weight: store.s.year.weight, end: Date()) else { return }
        store.add(w); run.now = nil
        withAnimation(.spring) { result = w }
    }

    private func fin(_ w: Workout) -> some View {
        let work = Ejercicios.series([w]), l = store.s.year.workouts
        return ScrollView {
            VStack(spacing: 16) {
                Text("Entreno hecho").font(.system(.largeTitle, design: .rounded, weight: .heavy)).padding(.top, 20)
                CuerpoDoble(color: { Calor.color(work[$0] ?? 0, full: 6) }, height: 290)
                HStack(spacing: 0) {
                    dato("\(Int(w.minutes))", "minutos"); dato("\(w.items.reduce(0) { $0 + $1.sets })", "series")
                    if w.volume > 0 { dato("\(Int(w.volume))", "kg levantados") }
                    dato("≈ \(Int(w.kcal))", "kcal")
                }
                .card()
                VStack(spacing: 14) { ForEach(w.items) { ExerciseRow(e: $0, change: l.change($0, before: w)) } }.card()
                Button { dismiss() } label: { GymBoton(text: "Listo") }.buttonStyle(PressableStyle())
            }
            .frame(maxWidth: 700).frame(maxWidth: .infinity).padding(16)
        }
        .toolbar(.hidden, for: .navigationBar)
    }
    private func dato(_ v: String, _ t: String) -> some View { VStack(spacing: 2) { Text(v).font(.system(.title3, design: .rounded, weight: .bold)); Text(t).font(.caption).foregroundStyle(.secondary) }.lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity) }
}

/// número que se escribe a mano
private struct Campo: View {
    var value: Double
    var unit: String
    var set: (Double) -> Void
    @State private var text = ""
    @FocusState private var on: Bool
    var body: some View {
        HStack(spacing: 4) {
            TextField("0", text: $text).keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($on).font(.system(.title3, design: .rounded, weight: .bold)).monospacedDigit()
            Text(unit).font(.caption).foregroundStyle(.secondary).fixedSize()
        }
        .padding(.horizontal, 10).frame(maxWidth: .infinity).frame(height: 44)
        .background(Color.primary.opacity(on ? 0.14 : 0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contentShape(Rectangle()).onTapGesture { on = true }
        .onAppear { text = show(value) }
        .onChange(of: value) { _, v in if !on { text = show(v) } }
        .onChange(of: text) { _, t in if on { set(min(Double(t.replacingOccurrences(of: ",", with: ".")) ?? 0, 999)) } }
        .onChange(of: on) { _, o in text = o && value == 0 ? "" : show(value) }
    }
    private func show(_ v: Double) -> String { v == 0 ? "" : kilos(v) }
}

private struct Descanso: View {
    var end: Date
    @State private var total = 1.0
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { t in
            let left = max(0, end.timeIntervalSince(t.date))
            HStack(spacing: 14) {
                Ring(value: left / max(total, 1), size: 46, line: 6, color: gymColor)
                VStack(alignment: .leading, spacing: 0) { Text("Descanso").font(.caption).foregroundStyle(.secondary); Text(String(format: "%d:%02d", Int(left.rounded(.up)) / 60, Int(left.rounded(.up)) % 60)).font(.system(.title2, design: .rounded, weight: .bold)).monospacedDigit() }
                Spacer()
                Button("+15 s") { Haptic.tap(); Entreno.shared.rest(Int(left) + 15) }.font(.headline)
                Button("Saltar") { Haptic.tap(); Entreno.shared.stopRest() }.font(.headline).foregroundStyle(.black).padding(.horizontal, 16).padding(.vertical, 10).background(gymColor, in: Capsule())
            }
            .buttonStyle(.plain)
            .onChange(of: left <= 0) { _, z in if z { Haptic.heavy(); Entreno.shared.now?.restEnd = nil } }
        }
        .padding(14).glassy(RoundedRectangle(cornerRadius: 26, style: .continuous)).padding(.horizontal, 12).padding(.bottom, 6)
        .onAppear { total = max(end.timeIntervalSinceNow, 1); if end <= Date() { Entreno.shared.now?.restEnd = nil } }
        .onChange(of: end) { _, e in total = max(e.timeIntervalSinceNow, 1) }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}
