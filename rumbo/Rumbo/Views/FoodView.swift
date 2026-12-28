import SwiftUI

/// Comer: descubrir recetas deslizando, el menú de la semana y la compra
struct FoodView: View {
    @Environment(Store.self) private var store
    @State private var tab = 0
    @State private var open: Recipe? = nil
    @State private var never = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $tab.animation(.easeOut(duration: 0.2))) { Text("Descubrir").tag(0); Text("Menú").tag(1); Text("Compra").tag(2); Text("Mis platos").tag(3) }
                    .pickerStyle(.segmented).padding(.horizontal, 16).padding(.vertical, 8)
                switch tab {
                case 0: Deck(open: $open)
                case 1: MenuWeek(open: $open)
                case 2: Shopping()
                default: Liked(open: $open)
                }
            }
            .frame(maxWidth: 700).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Comer").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button { never = true } label: { Image(systemName: "slider.horizontal.3") }.accessibilityLabel("Preferencias") }
                ToolbarItem(placement: .topBarTrailing) { SettingsButton() }
            }
            .sheet(item: $open) { RecipeSheet(r: $0) }
            .sheet(isPresented: $never) { FoodPrefs() }
            .onAppear {
                let a = ProcessInfo.processInfo.arguments
                if a.contains("-menu") { tab = 1 } else if a.contains("-compra") { tab = 2 }
            }
        }
    }
}

private struct Deck: View {
    @Environment(Store.self) private var store
    @Binding var open: Recipe?
    @State private var drag: CGSize = .zero
    @State private var last: String? = nil

    var body: some View {
        let deck = store.s.year.food.deck()
        VStack(spacing: 20) {
            ZStack {
                if deck.isEmpty {
                    VStack(spacing: 16) {
                        EmptyCard(icon: "checkmark.seal.fill", title: "Ya las has visto todas", text: "")
                        Button("Volver a ver las que no") { withAnimation { store.s.year.food.disliked = [] } }.buttonStyle(.bordered).disabled(store.s.year.food.disliked.isEmpty)
                    }
                }
                ForEach(Array(deck.prefix(3).enumerated()).reversed(), id: \.element.id) { i, r in
                    RecipeCard(r: r)
                        .overlay(alignment: .top) { if i == 0 { stamp } }
                        .scaleEffect(1 - CGFloat(i) * 0.05).offset(y: CGFloat(i) * 16)
                        .offset(i == 0 ? drag : .zero).rotationEffect(.degrees(i == 0 ? Double(drag.width / 18) : 0), anchor: .bottom)
                        .allowsHitTesting(i == 0)
                        .onTapGesture { Haptic.tap(); open = r }
                        .gesture(DragGesture().onChanged { drag = $0.translation }.onEnded { g in
                            let x = g.predictedEndTranslation.width
                            if abs(x) > 180 { throwCard(r, x > 0) } else { withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { drag = .zero } }
                        })
                        .accessibilityAction(named: "Me gusta") { throwCard(r, true) }
                        .accessibilityAction(named: "No me gusta") { throwCard(r, false) }
                }
            }
            .frame(maxHeight: .infinity)
            if let top = deck.first {
                HStack(spacing: 28) {
                    round("xmark", .negative, 66, "No me gusta") { throwCard(top, false) }
                    round("arrow.uturn.backward", .secondary, 48, "Deshacer") {
                        guard let l = last else { return }
                        withAnimation(.spring) { store.s.year.food.liked.removeAll { $0 == l }; store.s.year.food.disliked.removeAll { $0 == l } }; last = nil
                    }
                    .disabled(last == nil).opacity(last == nil ? 0.35 : 1)
                    round("heart.fill", .income, 66, "Me gusta") { throwCard(top, true) }
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 82)
    }

    private var stamp: some View {
        HStack {
            Text("SÍ").foregroundStyle(Color.income).opacity(Double(drag.width / 90)).rotationEffect(.degrees(-12))
            Spacer()
            Text("NO").foregroundStyle(Color.negative).opacity(Double(-drag.width / 90)).rotationEffect(.degrees(12))
        }
        .font(.system(size: 40, weight: .black, design: .rounded)).padding(24)
    }
    private func round(_ icon: String, _ c: Color, _ s: CGFloat, _ label: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) { Image(systemName: icon).font(.system(size: s * 0.38, weight: .heavy)).foregroundStyle(c).frame(width: s, height: s).background(Color.cardBG, in: Circle()) }
            .buttonStyle(PressableStyle(scale: 0.86)).accessibilityLabel(label)
    }
    private func throwCard(_ r: Recipe, _ yes: Bool) {
        if yes { Haptic.success() } else { Haptic.soft() }
        withAnimation(.easeIn(duration: 0.22)) { drag = CGSize(width: yes ? 700 : -700, height: 40) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            store.s.year.food.vote(r, yes); last = r.id
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { drag = .zero }
        }
    }
}

let foodColors = ["legumbre": "#f6c850", "pollo": "#ffa983", "pescado": "#8cc2ff", "marisco": "#8cc2ff", "huevo": "#ffd98a", "verdura": "#86ddb4", "ternera": "#ff9a8f", "cerdo": "#f2afcb", "pasta": "#ffc38a", "patata": "#e8cf9a", "tofu": "#c9e8b0", "avena": "#dcc7a5", "lacteo": "#bfaeff"]

struct RecipeCard: View {
    var r: Recipe
    var body: some View {
        let c = Color(hex: foodColors[r.tags.first ?? ""] ?? "#86ddb4"), ink = Color(hex: "#1d1220")
        VStack(alignment: .leading, spacing: 14) {
            Text(r.emoji).font(.system(size: 130)).frame(maxWidth: .infinity, maxHeight: .infinity)
            Text(r.name).font(.system(.title, design: .rounded, weight: .bold)).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) { chip("\(r.minutes) min"); chip("≈ \(Money.eur(r.cost))"); chip("\(r.kcal) kcal"); chip("\(r.protein) g prot.") }
            HStack(spacing: 4) {
                Text("Sacia").font(.subheadline.weight(.semibold))
                ForEach(1...3, id: \.self) { Capsule().fill(ink.opacity($0 <= r.filling ? 1 : 0.18)).frame(width: 22, height: 6) }
            }
        }
        .foregroundStyle(ink)
        .padding(22).frame(maxWidth: .infinity, maxHeight: 520)
        .background(c, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
    }
    private func chip(_ t: String) -> some View { Text(t).font(.caption.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 10).padding(.vertical, 7).background(Color.black.opacity(0.1), in: Capsule()) }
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
    var body: some View {
        let n = store.s.year.food.people, liked = store.s.year.food.liked.contains(r.id)
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        Text(r.emoji).font(.system(size: 60))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(r.name).font(.title3.weight(.bold))
                            Text("\(r.minutes) min · ≈ \(Money.eur(r.cost)) por persona").font(.subheadline).foregroundStyle(.secondary)
                            Text("≈ \(r.kcal) kcal · \(r.protein) g de proteína").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                Section(n == 1 ? "Para una persona" : "Para \(n) personas") { ForEach(r.items, id: \.0) { i in LabeledContent(i.0, value: qty(i.1 * Double(n), i.2)) } }
                Section("Cómo se hace") {
                    ForEach(Array(r.steps.enumerated()), id: \.offset) { i, s in
                        HStack(alignment: .firstTextBaseline, spacing: 12) { Text("\(i + 1)").font(.headline).foregroundStyle(Color(hex: "#ffa983")); Text(s) }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button { Haptic.success(); withAnimation { if liked { store.s.year.food.liked.removeAll { $0 == r.id } } else { store.s.year.food.vote(r, true) } } } label: { Image(systemName: liked ? "heart.fill" : "heart").foregroundStyle(Color.income) }
                }
            }
        }
        .presentationDragIndicator(.visible)
    }
}

private struct MenuWeek: View {
    @Environment(Store.self) private var store
    @Binding var open: Recipe?
    @State private var next = false
    @State private var ask = false
    private var monday: String { Day.add(YearState.monday(Day.today), days: next ? 7 : 0) }

    var body: some View {
        let f = store.s.year.food, has = f.menu[monday] != nil
        ScrollView {
            VStack(spacing: 14) {
                Picker("", selection: $next) { Text("Esta semana").tag(false); Text("La que viene").tag(true) }.pickerStyle(.menu)
                if has {
                    Text("≈ \(Money.eur(f.cost(from: monday))) en total").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    ForEach(0..<7, id: \.self) { k in day(Day.add(monday, days: k), f) }
                } else { EmptyCard(icon: "calendar", title: "Sin menú todavía", text: "") }
                Button { if has { ask = true } else { make() } } label: {
                    Label(has ? "Hacer otro menú" : "Hacer el menú", systemImage: "wand.and.stars").font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity).padding(.vertical, 15).background(Color(hex: "#ffa983"), in: Capsule())
                }
                .buttonStyle(PressableStyle())
                Color.clear.frame(height: 20)
            }
            .padding(.horizontal, 16)
        }
        .confirmationDialog("¿Cambiar el menú de esta semana?", isPresented: $ask, titleVisibility: .visible) { Button("Hacer otro", role: .destructive) { make() } }
    }
    private func make() { Haptic.success(); withAnimation(.spring) { store.s.year.food.makeMenu(from: monday, seed: Int.random(in: 0...99999)) } }
    private func day(_ d: String, _ f: FoodState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Day.weekdayName(d).capitalized).font(.subheadline.weight(.bold)).foregroundStyle(d == Day.today ? Color(hex: "#ffa983") : Color.secondary)
            ForEach(Array((f.menu[d] ?? []).enumerated()), id: \.offset) { i, id in
                if let r = Recipes.by(id) {
                    Button { Haptic.tap(); open = r } label: {
                        HStack(spacing: 12) {
                            Text(r.emoji).font(.title2)
                            VStack(alignment: .leading, spacing: 1) { Text(r.name).font(.body.weight(.semibold)).lineLimit(1); Text("\(i == 0 ? "Comida" : "Cena") · \(r.minutes) min").font(.caption).foregroundStyle(.secondary) }
                            Spacer(minLength: 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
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
        let monday = f.menu[now] == nil && f.menu[Day.add(now, days: 7)] != nil ? Day.add(now, days: 7) : now
        let l = f.shopping(from: monday)
        List {
            if l.isEmpty { ContentUnavailableView("Haz antes el menú", systemImage: "cart") }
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

private struct Liked: View {
    @Environment(Store.self) private var store
    @Binding var open: Recipe?
    var body: some View {
        let l = store.s.year.food.liked.reversed().compactMap(Recipes.by)
        ScrollView {
            if l.isEmpty { EmptyCard(icon: "heart", title: "Aún no has guardado ninguno", text: "").padding(16) }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                ForEach(l) { r in
                    Button { Haptic.tap(); open = r } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(r.emoji).font(.system(size: 44))
                            Text(r.name).font(.subheadline.weight(.bold)).lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                            Text("\(r.minutes) min · ≈ \(Money.eur(r.cost))").font(.caption.weight(.medium)).opacity(0.75)
                        }
                        .foregroundStyle(Color(hex: "#1d1220")).padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(hex: foodColors[r.tags.first ?? ""] ?? "#86ddb4"), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(16)
        }
    }
}

private struct FoodPrefs: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("No como") {
                    ForEach(Recipes.never, id: \.tag) { t in
                        Toggle(t.name, isOn: Binding(get: { store.s.year.food.never.contains(t.tag) }, set: { on in if on { store.s.year.food.never.append(t.tag) } else { store.s.year.food.never.removeAll { $0 == t.tag } } }))
                    }
                }
            }
            .navigationTitle("Preferencias").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { dismiss() }.bold() } }
        }
    }
}
