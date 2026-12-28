import SwiftUI
import Charts

/// Gimnasio: lo cuentas con tus palabras y se apunta solo
struct GymView: View {
    @Environment(Store.self) private var store
    @State private var text = ""
    @State private var date = Date()
    @State private var pending: Workout? = nil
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
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Gimnasio")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { SettingsButton() } }
            .confirmationDialog("¿Seguro que quieres eliminar este entreno?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible, presenting: pending) { w in
                Button("Eliminar", role: .destructive) { withAnimation { store.s.year.workouts.removeAll { $0.id == w.id } } }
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
                Button {
                    typing = false; store.add(w); text = ""; date = Date()
                } label: { Text("Guardar").font(.headline).foregroundStyle(.black).padding(.horizontal, 26).padding(.vertical, 12).background(Color(hex: "#8cc2ff"), in: Capsule()) }
                    .buttonStyle(PressableStyle()).disabled(empty).opacity(empty ? 0.4 : 1)
            }
        }
        .card()
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: text)
    }

    private func summary(_ l: [Workout]) -> some View {
        let mon = YearState.monday(Day.today), wk = l.filter { $0.date >= mon }, prev = l.filter { $0.date >= Day.add(mon, days: -7) && $0.date < mon }
        let v = wk.reduce(0) { $0 + $1.volume }, pv = prev.reduce(0) { $0 + $1.volume }
        return HStack(spacing: 12) {
            stat("\(Set(wk.map(\.date)).count)", "días", nil)
            stat("\(Int(wk.reduce(0) { $0 + $1.kcal }))", "kcal ≈", nil)
            stat(v >= 1000 ? String(format: "%.1f t", v / 1000).replacingOccurrences(of: ".", with: ",") : "\(Int(v)) kg", "levantados", pv > 0 && v > 0 ? (v / pv - 1) * 100 : nil)
        }
        .card(14)
    }
    private func stat(_ v: String, _ t: String, _ ch: Double?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(v).font(.system(.title3, design: .rounded, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            Text(t).font(.caption).foregroundStyle(.secondary)
            if let ch { Text("\(ch >= 0 ? "+" : "")\(Int(ch.rounded())) %").font(.caption.weight(.bold)).foregroundStyle(ch >= 0 ? Color.income : Color.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func progress(_ l: [Workout]) -> some View {
        let names = Dictionary(grouping: l.flatMap(\.items).filter { $0.best > 0 }, by: \.name).filter { $0.value.count >= 2 }.sorted { $0.value.count != $1.value.count ? $0.value.count > $1.value.count : $0.key < $1.key }.prefix(6).map(\.key)
        if !names.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Progreso").font(.headline)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(names, id: \.self) { n in
                            let h = l.history(n), first = h.first?.value ?? 0, last = h.last?.value ?? 0
                            VStack(alignment: .leading, spacing: 6) {
                                Text(n).font(.subheadline.weight(.semibold)).lineLimit(1)
                                Text("\(Int(last.rounded())) kg").font(.system(.title3, design: .rounded, weight: .bold))
                                Text(first > 0 ? "\(last >= first ? "+" : "")\(Int(((last / first - 1) * 100).rounded())) %" : "").font(.caption.weight(.bold)).foregroundStyle(last >= first ? Color.income : Color.secondary)
                                Chart(Array(h.enumerated()), id: \.offset) { i, p in
                                    LineMark(x: .value("n", i), y: .value("kg", p.value)).interpolationMethod(.monotone).foregroundStyle(Color(hex: "#8cc2ff")).lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                                    if i == h.count - 1 { PointMark(x: .value("n", i), y: .value("kg", p.value)).foregroundStyle(Color.primary) }
                                }
                                .chartXAxis(.hidden).chartYAxis(.hidden).chartYScale(domain: .automatic(includesZero: false)).frame(height: 50)
                            }
                            .padding(14).frame(width: 160, alignment: .leading)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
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
                    Button { text = w.text; date = Day.date(w.date); withAnimation { store.s.year.workouts.removeAll { $0.id == w.id } }; typing = true } label: { Label("Corregir", systemImage: "pencil") }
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
