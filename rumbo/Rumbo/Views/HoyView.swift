import SwiftUI
import PhotosUI

/// anillo de progreso
struct Ring: View {
    var value: Double
    var size: CGFloat
    var line: CGFloat
    var color: Color
    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.1), lineWidth: line)
            if value > 0.001 { Circle().trim(from: 0, to: min(1, value)).stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round)).rotationEffect(.degrees(-90)) }
        }
        .padding(line / 2).frame(width: size, height: size)
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: value)
    }
}

/// la racha: apagada hasta que cumples hoy
struct Flame: View {
    var n: Int
    var on: Bool
    var color: Color = .orange
    var body: some View {
        Label("\(n)", systemImage: on ? "flame.fill" : "flame").font(.subheadline.weight(.bold)).monospacedDigit()
            .foregroundStyle(on ? AnyShapeStyle(color) : AnyShapeStyle(.secondary)).contentTransition(.numericText())
            .symbolEffect(.bounce, value: on)
            .accessibilityLabel(on ? "Racha de \(n)" : "Racha de \(n), falta hoy")
    }
}

/// Hoy: los propósitos del día, con un toque
struct HoyView: View {
    @Environment(Store.self) private var store
    @State private var party = false
    @State private var before = -1
    @State private var demoYear = false
    @State private var demoMeta = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14 * Look.shared.space) {
                    header.appear(0)
                    ForEach(Array(store.s.settings.hoy.enumerated()), id: \.element) { i, id in part(id).appear(0.05 * Double(i + 1)) }
                    Color.clear.frame(height: 24)
                }
                .frame(maxWidth: 700).frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .id(store.day)
            }
            .appBackground()
            .refreshable { await reload() }
            .navigationTitle(greeting)
            .navigationDestination(for: Meta.self) { MetaDetail(id: $0.id) }
            .toolbar { ToolbarItem(placement: .topBarTrailing) { SettingsButton() } }
            .overlay { if party { Confetti(colors: store.s.year.active.map { Color(hex: $0.color) }).allowsHitTesting(false).ignoresSafeArea() } }
            .navigationDestination(isPresented: $demoYear) { YearView() }
            .navigationDestination(isPresented: $demoMeta) { MetaDetail(id: "pills") }
            .task {
                let a = ProcessInfo.processInfo.arguments
                if a.contains("-ano") { demoYear = true }
                if a.contains("-meta") { demoMeta = true }
                if !a.contains("-demo") { await reload() }
            }
            .onAppear { before = store.todayScore.done }
            .onChange(of: store.todayScore.done) { _, n in
                if n == store.todayScore.total && n > before && n > 0 {
                    party = true
                    Task { try? await Task.sleep(nanoseconds: 3_500_000_000); withAnimation { party = false } }
                }
                before = n
            }
        }
    }

    @ViewBuilder private func part(_ id: String) -> some View {
        switch id {
        case "propositos":
            VStack(spacing: 14 * Look.shared.space) {
                if store.s.settings.hoyStyle == "cuadricula" { LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) { ForEach(today) { MetaTile(meta: $0) } } }
                else { ForEach(today) { MetaCard(meta: $0) } }
                if store.s.year.active.contains(where: { m in !today.contains { $0.id == m.id } }) { soon }
            }
        case "comida": FoodToday()
        case "salud": if !store.vital.isEmpty { vitals } else if !store.s.year.health { conectar }
        case "logros": WinsCard()
        case "ano": NavigationLink { YearView() } label: { YearCard() }.buttonStyle(PressableStyle(scale: 0.97))
        default: EmptyView()
        }
    }

    /// los de hoy; el de fumar está siempre, para poder dar al botón cuando toque
    private var today: [Meta] { store.s.year.active.filter { $0.started(Day.today) || ($0.source == .smoke && store.s.smoke.start == nil) } }

    /// los que aún no han empezado
    private var soon: some View {
        let l = store.s.year.active.filter { m in !today.contains { $0.id == m.id } }, first = l.compactMap(\.from).min() ?? Day.today
        let n = Day.cal.dateComponents([.day], from: Day.date(Day.today), to: Day.date(first)).day ?? 0
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(n == 1 ? "Empiezas mañana" : "Empiezas en \(n) días").font(.headline)
                Spacer()
                Text(Day.header(first)).font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(l) { m in
                NavigationLink(value: m) {
                    HStack(spacing: 12) {
                        Image(systemName: m.icon).font(.footnote.weight(.bold)).foregroundStyle(Color(hex: m.color)).frame(width: 32, height: 32).background(Color(hex: m.color).opacity(0.18), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        Text(m.name).font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(m.source == .money ? "Cada semana" : m.perWeek >= 7 ? "Todos los días" : "\(m.perWeek) días por semana").font(.caption).foregroundStyle(.secondary)
                    }
                    .foregroundStyle(Color.primary)
                }
            }
        }
        .card(18)
    }

    private func reload() async { await store.startHealth(); await store.syncYear() }
    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        return (h < 6 ? "Buenas noches" : h < 14 ? "Buenos días" : h < 21 ? "Buenas tardes" : "Buenas noches") + ", " + store.s.settings.name
    }

    private var header: some View {
        let sc = store.todayScore, mon = YearState.monday(Day.today)
        return VStack(spacing: 18) {
            HStack(spacing: 18) {
                ZStack {
                    Ring(value: Double(sc.done) / Double(max(sc.total, 1)), size: 92, line: 11, color: .accentColor)
                    Text("\(sc.done)/\(sc.total)").font(.system(size: 24, weight: .bold, design: .rounded)).monospacedDigit().contentTransition(.numericText())
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(sc.done == sc.total ? "Día completo" : "Hoy").font(.title2.weight(.bold))
                    Text(cheer(sc.done, sc.total)).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { k in
                    let d = Day.add(mon, days: k), v = d > Day.today ? 0 : store.level(d)
                    VStack(spacing: 6) {
                        Text(["L", "M", "X", "J", "V", "S", "D"][k]).font(.caption2.weight(d == Day.today ? .heavy : .medium)).foregroundStyle(d == Day.today ? Color.accentColor : Color.secondary)
                        Ring(value: v, size: 32, line: 5, color: .accentColor).opacity(d > Day.today ? 0.4 : 1)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .card(18)
    }

    private func cheer(_ n: Int, _ t: Int) -> String {
        if n == t && t > 0 { return "Lo has hecho todo. Mañana, más." }
        let top = store.s.year.active(on: Day.today).map { ($0, store.streak($0)) }.max { $0.1 < $1.1 }
        if let top, top.1 >= 2, !store.lit(top.0), top.0.perWeek >= 7, top.0.source != .money { return "\(top.0.name): te falta hoy para llegar a \(top.1 + 1) días." }
        if let top, top.1 >= 2 { return "\(top.0.name): \(top.1) \(top.0.perWeek >= 7 && top.0.source != .money ? "días seguidos" : "semanas seguidas"). No lo sueltes." }
        return n == 0 ? "Empieza por el más fácil." : "Te \(t - n == 1 ? "queda uno" : "quedan \(t - n)")."
    }

    @State private var healthFailed = false
    private var conectar: some View {
        Button {
            Haptic.tap()
            Task {
                let ok = await Health.connect(); store.s.year.health = ok; healthFailed = !ok
                if ok { await reload() }
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "heart.fill").font(.headline).foregroundStyle(.black).frame(width: 42, height: 42).background(Color(hex: "#f2afcb"), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                Text("Ver mis pasos y calorías").font(.headline)
                Spacer(); Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
            }
            .foregroundStyle(Color.primary).card(14)
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .alert("No se ha podido conectar con Salud", isPresented: $healthFailed) { Button("Vale") {} }
    }

    private var vitals: some View {
        HStack(spacing: 10) {
            ForEach(store.vital) { v in
                VStack(alignment: .leading, spacing: 4) {
                    Image(systemName: v.symbol).font(.footnote.weight(.bold)).foregroundStyle(Color(hex: v.color))
                    Text(v.value).font(.system(.headline, design: .rounded)).monospacedDigit().contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(v.at == nil ? Color.primary : Color.secondary)
                    Text(v.at.map { "\(v.title), \($0)" } ?? v.title).font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .card(14)
    }
}

/// un propósito: su semana, su racha y cómo se marca
struct MetaCard: View {
    @Environment(Store.self) private var store
    var meta: Meta
    @State private var open = false

    var body: some View {
        let c = Color(hex: meta.color), n = store.streak(meta), d = store.done(meta)
        VStack(alignment: .leading, spacing: 14) {
            NavigationLink(value: meta) {
                HStack(spacing: 12) {
                    Image(systemName: meta.icon).font(.system(size: 18, weight: .bold)).foregroundStyle(d == true ? Color.black : c)
                        .frame(width: 42, height: 42).background(d == true ? AnyShapeStyle(c) : AnyShapeStyle(c.opacity(0.18)), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(meta.name).font(.headline)
                        Text(subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    Spacer(minLength: 4)
                    if n > 0 { Flame(n: n, on: store.lit(meta)) }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            control(c, d)
        }
        .card(16)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: d)
    }

    private var subtitle: String {
        switch meta.source {
        case .money:
            let m = store.s.year.money
            guard let l = m.left, let w = m.weekly else { return "Lo lleva Caudal" }
            return l >= 0 ? "Quedan \(Money.eur(l)) de \(Money.eur(w))" : "Te has pasado \(Money.eur(-l))"
        case .smoke: return store.s.smoke.start == nil ? smokeSoon : SmokeText.duration(store.s.smoke.seconds(Date()))
        default: return meta.perWeek >= 7 ? "Todos los días" : "\(store.week(meta)) de \(meta.perWeek) esta semana"
        }
    }

    private var smokeSoon: String {
        guard let q = store.s.smoke.quitDay, let n = store.s.smoke.daysToQuit(Date()) else { return "Sin empezar" }
        return n > 1 ? "Lo dejas el \(Day.header(Day.str(q))), en \(n) días" : n == 1 ? "Lo dejas mañana" : n == 0 ? "Lo dejas hoy" : "Cuando estés listo"
    }

    /// « a las 22:14», si se marcó hoy
    private func at(_ ids: [String]) -> String { ids.compactMap { store.s.year.time($0, Day.today) }.max().map { " a las \($0)" } ?? "" }

    /// un botón y ya: se marca al tocar y se quita al volver a tocar
    private func one(_ d: Bool?, _ c: Color, _ ask: String, _ did: String, _ set: @escaping (Bool?) -> Void) -> some View {
        let on = d == true
        return Button { set(on ? nil : true) } label: {
            Label(on ? did : ask, systemImage: on ? "checkmark" : "circle").font(.headline).monospacedDigit()
                .foregroundStyle(on ? Color.black : c).contentTransition(.opacity)
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(on ? AnyShapeStyle(c) : AnyShapeStyle(c.opacity(0.18)), in: Capsule())
        }
        .buttonStyle(PressableStyle()).accessibilityAddTraits(on ? .isSelected : [])
    }

    @ViewBuilder private func control(_ c: Color, _ d: Bool?) -> some View {
        switch meta.source {
        case .hand:
            one(d, c, meta.id == "food" ? "He comido sano" : "Hecho", "Hecho\(at([meta.id]))") { store.mark(meta.id, Day.today, $0) }
        case .pills:
            let ids = store.s.year.pills.map { "pill:" + $0.id }
            one(d, c, ids.count == 1 ? "Me la he tomado" : "Me las he tomado", (ids.count == 1 ? "Tomada" : "Tomadas") + at(ids)) { v in for i in ids { store.mark(i, Day.today, v) } }
                .contextMenu {
                    // por si un día solo te tomas una
                    if ids.count > 1 { ForEach(store.s.year.pills) { p in Button("Solo \(p.name)") { for q in store.s.year.pills { store.mark("pill:" + q.id, Day.today, q.id == p.id) } } } }
                }
        case .gym:
            Button { Haptic.tap(); Router.shared.open("gimnasio") } label: {
                Label(d == true ? "Entreno apuntado" : "Apuntar entreno", systemImage: d == true ? "checkmark" : "plus").font(.headline).foregroundStyle(d == true ? Color.black : c)
                    .frame(maxWidth: .infinity).padding(.vertical, 14).background(d == true ? AnyShapeStyle(c) : AnyShapeStyle(c.opacity(0.18)), in: Capsule())
            }
            .buttonStyle(PressableStyle())
        case .smoke where store.s.smoke.start == nil:
            Button { Haptic.tap(); open = true } label: {
                Text("Este ha sido mi último cigarro").font(.headline).foregroundStyle(c).frame(maxWidth: .infinity).padding(.vertical, 14).background(c.opacity(0.18), in: Capsule())
            }
            .buttonStyle(PressableStyle())
            .sheet(isPresented: $open) { LastCigarette() }
        case .smoke:
            Button { Haptic.tap(); Router.shared.open("humo") } label: {
                Label(d == true ? "Hoy, sin fumar" : d == false ? "Hoy has fumado" : "Abrir Sin humo", systemImage: d == true ? "checkmark" : "wind").font(.headline).foregroundStyle(d == true ? Color.black : c)
                    .frame(maxWidth: .infinity).padding(.vertical, 14).background(d == true ? AnyShapeStyle(c) : AnyShapeStyle(c.opacity(0.18)), in: Capsule())
            }
            .buttonStyle(PressableStyle())
        case .money:
            if let l = store.s.year.money.left, let w = store.s.year.money.weekly, w > 0 {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.1))
                        Capsule().fill(l < 0 ? Color.negative : c).frame(width: max(10, g.size.width * min(1, max(0, l / w))))
                    }
                }
                .frame(height: 10)
            }
        }
    }
}

/// cuándo fue el último; por defecto, ahora
struct LastCigarette: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()
    var body: some View {
        let c = Color(hex: "#86ddb4")
        VStack(spacing: 22) {
            Text("¿Cuándo fue el último?").font(.title2.weight(.bold)).padding(.top, 30)
            DatePicker("", selection: $date, in: ...Date()).datePickerStyle(.wheel).labelsHidden()
            Button { store.quit(date); dismiss() } label: {
                Text("Empezar a contar").font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity).padding(.vertical, 16).background(c, in: Capsule())
            }
            .buttonStyle(PressableStyle())
        }
        .padding(.horizontal, 24).padding(.bottom, 12)
        .presentationDetents([.medium]).presentationDragIndicator(.visible)
    }
}

// MARK: - Pequeños logros

struct WinsCard: View {
    @Environment(Store.self) private var store
    @State private var text = ""
    @State private var pick: PhotosPickerItem? = nil
    @State private var photo: Data? = nil
    @FocusState private var typing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Pequeños logros").font(.headline)
                Spacer()
                if store.s.year.wins.count > 3 { NavigationLink("Ver todos") { WinsList() }.font(.subheadline.weight(.semibold)) }
            }
            HStack(spacing: 10) {
                TextField("Hoy he conseguido…", text: $text, axis: .vertical).lineLimit(1...4).focused($typing)
                PhotosPicker(selection: $pick, matching: .images) {
                    Image(systemName: photo == nil ? "photo.badge.plus" : "photo.fill").font(.title3)
                }
                Button { save() } label: { Image(systemName: "arrow.up.circle.fill").font(.title) }.disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(12).background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            ForEach(store.s.year.wins.prefix(3)) { WinRow(win: $0) }
        }
        .card()
        .onChange(of: pick) { _, p in Task { photo = try? await p?.loadTransferable(type: Data.self) } }
    }
    private func save() {
        var w = Win(date: Day.today, text: text.trimmingCharacters(in: .whitespacesAndNewlines))
        if let photo, let img = UIImage(data: photo) { w.photo = Extract.store(Extract.jpeg(img), ext: "jpg") }
        withAnimation(.spring) { store.s.year.wins.insert(w, at: 0) }
        Haptic.success(); text = ""; photo = nil; pick = nil; typing = false
    }
}

struct WinRow: View {
    var win: Win
    var body: some View {
        HStack(spacing: 12) {
            if let p = win.photo, let ui = UIImage(contentsOfFile: Extract.url(p).path) {
                Image(uiImage: ui).resizable().scaledToFill().frame(width: 46, height: 46).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Image(systemName: "sparkles").foregroundStyle(Color(hex: "#f2afcb")).frame(width: 46, height: 46).background(Color(hex: "#f2afcb").opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(win.text).font(.subheadline.weight(.medium))
                Text(Day.header(win.date)).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }
}

struct WinsList: View {
    @Environment(Store.self) private var store
    @State private var pending: Win? = nil
    var body: some View {
        List {
            ForEach(store.s.year.wins) { w in
                WinRow(win: w).swipeActions(allowsFullSwipe: false) { Button { Haptic.warning(); pending = w } label: { Label("Eliminar", systemImage: "trash") }.tint(.red) }
            }
        }
        .navigationTitle("Pequeños logros")
        .confirmationDialog("¿Seguro que quieres eliminar este logro?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible, presenting: pending) { w in
            Button("Eliminar", role: .destructive) {
                if let p = w.photo { try? FileManager.default.removeItem(at: Extract.url(p)) }
                withAnimation { store.s.year.wins.removeAll { $0.id == w.id } }
            }
        }
    }
}

// MARK: - El año

/// cada día, un cuadrito
struct YearGrid: View {
    @Environment(Store.self) private var store
    var year: String
    var color: Color = .accentColor
    /// de un propósito o de todos
    var meta: Meta? = nil

    var body: some View {
        let first = YearState.monday(year + "-01-01"), today = Day.today
        let days = (0..<371).map { Day.add(first, days: $0) }
        let vals: [Double?] = days.map { d in
            guard d.hasPrefix(year) else { return nil }
            if d > today { return 0 }
            if let meta { return store.done(meta, d) == true ? 1 : 0 }
            return store.level(d)
        }
        Canvas { ctx, size in
            let gap: CGFloat = 2, s = (size.width - gap * 52) / 53
            for (i, v) in vals.enumerated() {
                guard let v else { continue }
                let r = CGRect(x: CGFloat(i / 7) * (s + gap), y: CGFloat(i % 7) * (s + gap), width: s, height: s)
                let p = Path(roundedRect: r, cornerRadius: s * 0.28)
                ctx.fill(p, with: .color(v > 0 ? color.opacity(0.3 + 0.7 * v) : Color.primary.opacity(0.09)))
                if days[i] == today { ctx.stroke(p, with: .color(.primary), lineWidth: 1) }
            }
        }
        .aspectRatio(53.0 / 7.0, contentMode: .fit)
        .accessibilityLabel("Días hechos de \(year)")
    }
}

struct YearCard: View {
    @Environment(Store.self) private var store
    private var year: String { max(String(Day.today.prefix(4)), Day.today >= "2026-12-28" ? "2027" : "2026") }
    var body: some View {
        let got = store.medals.filter(\.got).count
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Mi \(year)").font(.headline)
                Spacer()
                Label("\(got)", systemImage: "medal.fill").font(.subheadline.weight(.bold)).foregroundStyle(Color(hex: "#f6c850"))
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
            }
            YearGrid(year: year)
        }
        .foregroundStyle(Color.primary)
        .card()
    }
}

struct YearView: View {
    @Environment(Store.self) private var store
    @State private var year = Day.today >= "2026-12-28" && Day.today < "2027-01-01" ? "2027" : String(Day.today.prefix(4))

    var body: some View {
        let medals = store.medals
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 12) { Text("Todo").font(.headline); YearGrid(year: year) }.card()
                ForEach(store.s.year.active.filter { $0.source != .money }) { m in
                    NavigationLink { MetaDetail(id: m.id) } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack { Label(m.name, systemImage: m.icon).font(.headline).foregroundStyle(Color(hex: m.color)); Spacer(); Text("\(count(m)) días").font(.subheadline).foregroundStyle(.secondary) }
                            YearGrid(year: year, color: Color(hex: m.color), meta: m)
                        }
                        .foregroundStyle(Color.primary).card()
                    }
                    .buttonStyle(PressableStyle(scale: 0.98))
                }
                VStack(alignment: .leading, spacing: 14) {
                    Text("Medallas · \(medals.filter(\.got).count) de \(medals.count)").font(.headline)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 12)], spacing: 16) { ForEach(medals) { medal($0) } }
                }
                .card()
            }
            .frame(maxWidth: 700).frame(maxWidth: .infinity)
            .padding(16)
        }
        .appBackground()
        .navigationTitle("Mi \(year)")
        .onAppear {
            // las que ya se han ganado se quedan aunque se rompa la racha
            let new = store.medals.filter { $0.got && !store.s.year.seen.contains($0.id) }.map(\.id)
            if !new.isEmpty { store.s.year.seen += new; Haptic.success() }
        }
    }
    private func count(_ m: Meta) -> Int { var n = 0, d = year + "-01-01"; while d <= min(Day.today, year + "-12-31") { if store.done(m, d) == true { n += 1 }; d = Day.add(d, days: 1) }; return n }
    private func medal(_ m: YearState.Medal) -> some View {
        let c = Color(hex: m.color)
        return VStack(spacing: 6) {
            ZStack {
                Ring(value: Double(m.value) / Double(m.goal), size: 62, line: 5, color: c)
                Image(systemName: m.icon).font(.title3.weight(.bold)).foregroundStyle(m.got ? Color.black : Color.secondary)
                    .frame(width: 46, height: 46).background(m.got ? AnyShapeStyle(c) : AnyShapeStyle(Color.primary.opacity(0.07)), in: Circle())
            }
            Text(m.name).font(.caption2.weight(.medium)).multilineTextAlignment(.center).lineLimit(2).foregroundStyle(m.got ? Color.primary : Color.secondary)
        }
    }
}

/// un propósito por dentro: racha, calendario para corregir días y ajustes
struct MetaDetail: View {
    @Environment(Store.self) private var store
    var id: String
    @State private var month = Day.monthStart(Day.today)
    @State private var day: String? = nil

    var body: some View {
        if let m = store.s.year.metas.first(where: { $0.id == id }) {
            let c = Color(hex: m.color), weekly = m.perWeek < 7 || m.source == .money
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        box("\(store.streak(m))", weekly ? "semanas seguidas" : "días seguidos", store.lit(m) ? "flame.fill" : "flame", store.lit(m) ? .orange : .secondary)
                        box(m.source == .money ? (store.s.year.money.done[YearState.monday(Day.today)] == false ? "No" : "En marcha") : "\(store.week(m))/\(m.perWeek)", "esta semana", "calendar", c)
                    }
                    if m.source != .money { calendar(m, c) }
                    if m.source == .pills { log; pills }
                    if m.source == .money { weeks(c) }
                }
                .frame(maxWidth: 700).frame(maxWidth: .infinity)
                .padding(16)
            }
            .appBackground()
            .navigationTitle(m.name).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if m.source == .smoke { ToolbarItem(placement: .topBarTrailing) { Button("Sin humo") { Router.shared.open("humo") } } }
                if m.source == .gym { ToolbarItem(placement: .topBarTrailing) { Button("Entrenos") { Router.shared.open("gimnasio") } } }
            }
            .confirmationDialog(day.map(Day.header) ?? "", isPresented: Binding(get: { day != nil }, set: { if !$0 { day = nil } }), titleVisibility: .visible, presenting: day) { d in
                Button("Sí") { put(m, d, true) }
                Button("No") { put(m, d, false) }
                Button("Dejarlo sin marcar") { put(m, d, nil) }
            }
        }
    }

    private func put(_ m: Meta, _ d: String, _ v: Bool?) {
        if m.source == .pills { for p in store.s.year.pills { store.mark("pill:" + p.id, d, v) } } else { store.mark(m.id, d, v) }
    }
    private func box(_ v: String, _ l: String, _ icon: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon).foregroundStyle(c)
            Text(v).font(.system(size: 28, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.5)
            Text(l).font(.caption).foregroundStyle(.secondary)
        }
        .card(14)
    }

    private func calendar(_ m: Meta, _ c: Color) -> some View {
        let first = YearState.monday(month), next = Day.add(month, months: 1)
        let rows = (0..<42).map { Day.add(first, days: $0) }.filter { $0 < next || YearState.monday($0) < next }
        return VStack(spacing: 14) {
            HStack {
                Button { Haptic.select(); withAnimation { month = Day.add(month, months: -1) } } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }
                Spacer(); Text(Day.monthYearLabel(month)).font(.headline); Spacer()
                Button { Haptic.select(); withAnimation { month = next } } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.disabled(next > Day.today)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(Array(["L", "M", "X", "J", "V", "S", "D"].enumerated()), id: \.offset) { _, l in Text(l).font(.caption2.weight(.semibold)).foregroundStyle(.secondary) }
                ForEach(rows, id: \.self) { d in
                    if d >= month && d < next {
                        let v = store.done(m, d), edit = m.source != .smoke && d <= Day.today && m.started(d)
                        Button { if edit { Haptic.tap(); day = d } } label: {
                            Text(String(Int(d.suffix(2)) ?? 0)).font(.subheadline.weight(d == Day.today ? .heavy : .medium)).monospacedDigit()
                                .foregroundStyle(v == true ? Color.black : d > Day.today ? Color.secondary.opacity(0.5) : Color.primary)
                                .frame(maxWidth: .infinity, minHeight: 40)
                                .background(v == true ? c : v == false ? Color.negative.opacity(0.35) : Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay { if d == Day.today { RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.primary.opacity(0.6), lineWidth: 1.5) } }
                        }
                        .buttonStyle(.plain)
                    } else { Color.clear.frame(height: 40) }
                }
            }
        }
        .card()
    }

    /// las últimas tomas con su hora
    private var log: some View {
        let days = (0..<14).map { Day.add(Day.today, days: -$0) }.filter { d in store.s.year.pills.contains { store.s.year.mark("pill:" + $0.id, d) != nil } }
        return VStack(alignment: .leading, spacing: 12) {
            Text("Últimas tomas").font(.headline)
            ForEach(days, id: \.self) { d in
                HStack(alignment: .top) {
                    Text(Day.header(d)).font(.subheadline.weight(.semibold))
                    Spacer()
                    VStack(alignment: .trailing, spacing: 3) {
                        ForEach(store.s.year.pills) { p in
                            if let v = store.s.year.mark("pill:" + p.id, d) {
                                HStack(spacing: 6) {
                                    Text(v ? "\(p.name)\(store.s.year.time("pill:" + p.id, d).map { ", \($0)" } ?? "")" : "\(p.name), no").font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                                    Image(systemName: v ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(v ? Color.income : Color.negative)
                                }
                            }
                        }
                    }
                }
            }
        }
        .card()
    }

    private var pills: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 16) {
            Text("Cajas").font(.headline)
            ForEach($store.s.year.pills) { $p in
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Nombre", text: $p.name).font(.body.weight(.semibold))
                    Stepper(p.count == 0 ? "Sin contar" : "\(p.count) pastillas", value: $p.count, in: 0...400, step: 10).font(.subheadline)
                    if p.count > 0 {
                        DatePicker("Empezada el", selection: Binding(get: { p.from.isEmpty ? Date() : Day.date(p.from) }, set: { p.from = Day.str($0) }), displayedComponents: .date).font(.subheadline)
                        if let e = p.ends { Label("Hasta el \(Day.header(e).lowercased())", systemImage: "shippingbox.fill").font(.subheadline.weight(.medium)).foregroundStyle(e <= Day.add(Day.today, days: 10) ? Color.orange : Color.secondary) }
                    }
                }
                .onChange(of: p.count) { _, n in if n > 0 && p.from.isEmpty { p.from = Day.today }; store.scheduleYear() }
            }
        }
        .card()
    }

    private func weeks(_ c: Color) -> some View {
        let l = store.s.year.money.done.sorted { $0.key > $1.key }
        return VStack(alignment: .leading, spacing: 12) {
            Text("Semanas").font(.headline)
            if l.isEmpty { Text("La primera se cierra el domingo").foregroundStyle(.secondary) }
            ForEach(l, id: \.key) { k, v in
                HStack { Text("\(Day.shortLabel(k)) – \(Day.shortLabel(Day.add(k, days: 6)))"); Spacer(); Image(systemName: v ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(v ? c : Color.negative) }
            }
        }
        .card()
    }
}

/// un propósito en pequeño: al tocarlo se marca (o abre lo suyo)
struct MetaTile: View {
    @Environment(Store.self) private var store
    var meta: Meta
    @State private var last = false
    var body: some View {
        let c = Color(hex: meta.color), on = store.done(meta) == true, n = store.streak(meta)
        Button { tap(on) } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack { Image(systemName: on ? "checkmark" : meta.icon).font(.title3.weight(.bold)); Spacer(); if n > 0 { Flame(n: n, on: store.lit(meta), color: on ? .black : .orange) } }
                Spacer(minLength: 0)
                Text(meta.name).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                Text(meta.source == .money ? store.s.year.money.left.map { $0 >= 0 ? "Quedan \(Money.eur($0))" : "Te has pasado" } ?? "Caudal" : on ? "Hecho" : meta.perWeek >= 7 ? "Hoy" : "\(store.week(meta)) de \(meta.perWeek)").font(.caption.weight(.medium)).opacity(0.75).lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(on ? Color.black : c).padding(16).frame(height: 128).frame(maxWidth: .infinity, alignment: .leading)
            .background(on ? c : c.opacity(0.16), in: RoundedRectangle(cornerRadius: 22 * Look.shared.cornerScale, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .sheet(isPresented: $last) { LastCigarette() }
    }
    private func tap(_ on: Bool) {
        switch meta.source {
        case .hand: store.mark(meta.id, Day.today, on ? nil : true)
        case .pills: for p in store.s.year.pills { store.mark("pill:" + p.id, Day.today, on ? nil : true) }
        case .gym: Router.shared.open("gimnasio")
        case .smoke: if store.s.smoke.start == nil { last = true } else { Router.shared.open("humo") }
        case .money: break
        }
    }
}

/// lo comido hoy, en una línea; lleva al diario
struct FoodToday: View {
    @Environment(Store.self) private var store
    var body: some View {
        let m = store.eaten(Day.today), t = store.goal(Day.today)
        Button { Haptic.tap(); Router.shared.open("comida") } label: {
            HStack(spacing: 16) {
                ZStack { Ring(value: m.kcal / max(t.kcal, 1), size: 58, line: 7, color: foodColor); Image(systemName: "fork.knife").font(.footnote.weight(.bold)).foregroundStyle(foodColor) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(m.kcal > 0 ? "\(Int(m.kcal.rounded())) kcal" : "¿Qué has comido?").font(.headline).monospacedDigit()
                    Text(m.kcal > 0 ? "\(Int(m.prot.rounded())) g de proteína de \(Int(t.prot))" : "Escríbelo y te digo lo que lleva").font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                }
                Spacer(minLength: 0); Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
            }
            .foregroundStyle(Color.primary).card()
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
}
