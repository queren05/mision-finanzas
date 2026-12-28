import SwiftUI
import Charts

/// Gimnasio: lo cuentas con tus palabras y se apunta solo
struct GymView: View {
    @Environment(Store.self) private var store
    @State private var text = ""
    @State private var date = Date()
    @State private var pending: Workout? = nil
    /// el que se está corrigiendo: no se toca hasta guardar
    @State private var fixing: Workout? = nil
    @FocusState private var typing: Bool

    var body: some View {
        let list = store.s.year.workouts.sorted { $0.date > $1.date }
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    writer
                    if !list.isEmpty { summary(list); progress(list) }
                    ForEach(list.prefix(30)) { w in card(w, list) }
                    if list.isEmpty { EmptyCard(icon: "dumbbell.fill", title: "Cuéntame tu primer entreno", text: "") }
                    Color.clear.frame(height: 24)
                }
                .frame(maxWidth: 700).frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
            }
            .scrollDismissesKeyboard(.interactively)
            .appBackground()
            .navigationTitle("Gimnasio")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { SettingsButton() } }
            .confirmationDialog("¿Seguro que quieres eliminar este entreno?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible, presenting: pending) { w in
                Button("Eliminar", role: .destructive) { if fixing?.id == w.id { fixing = nil; text = "" }; withAnimation { store.s.year.workouts.removeAll { $0.id == w.id } } }
            }
            .onAppear { if ProcessInfo.processInfo.arguments.contains("-entreno") { text = "Press banca 4x10 con 45 kg, jalón al pecho 3x12 con 50 y 20 min de cinta" } }
        }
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
                    text = ""; date = Date()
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
private struct LiftCard: View {
    var name: String
    var values: [Double]
    var body: some View {
        let first = values.first ?? 0, last = values.last ?? 0
        let pct = first > 0 ? Int(((last / first - 1) * 100).rounded()) : 0
        VStack(alignment: .leading, spacing: 6) {
            Text(name).font(.subheadline.weight(.semibold)).lineLimit(1)
            Text("\(Int(last.rounded())) kg").font(.system(.title3, design: .rounded, weight: .bold))
            Text("\(pct >= 0 ? "+" : "")\(pct) %").font(.caption.weight(.bold)).foregroundStyle(pct >= 0 ? Color.income : Color.secondary)
            chart
        }
        .padding(14).frame(width: 160, alignment: .leading)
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
