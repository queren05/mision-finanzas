import SwiftUI

/// Apuntar o editar un movimiento: importe grande con teclado propio, tipo, categoría, cuenta, fecha y concepto.
struct TxEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let original: Tx?

    @State private var type: TxType = .expense
    @State private var digits = ""          // lo tecleado, p. ej. "12,5"
    @State private var title = ""
    @State private var note = ""
    @State private var categoryId: String? = nil
    @State private var accountId = ""
    @State private var toAccountId = ""
    @State private var date = Date()
    @State private var excluded = false
    @State private var userPickedCategory = false
    @State private var shake = 0
    @State private var saved = false
    @State private var askDelete = false
    @State private var askSaving: String? = nil
    /// lo que hay de otros en este gasto: persona → importe tecleado
    @State private var repartir = false
    @State private var partes: [String: String] = [:]
    @State private var newPerson = false
    @State private var askJoin = false
    @FocusState private var parteFocus: String?
    @FocusState private var titleFocused: Bool
    @FocusState private var amountFocused: Bool
    @Namespace private var ns

    private var amount: Double { Money.parse(digits) ?? 0 }
    private var types: [TxType] { original?.type == .adjust ? [.adjust] : [.expense, .income, .transfer] }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    typePicker
                    amountDisplay
                    if type == .transfer { transferAccounts } else { categoryGrid; accountPicker }
                    if type == .expense { reparto }
                    details
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .animation(.spring(response: 0.4, dampingFraction: 0.82), value: type)
            }
            .scrollDismissesKeyboard(.interactively)
            .appBackground()
            .navigationTitle(original == nil ? "Nuevo movimiento" : "Editar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button { save() } label: { Text("Guardar").bold() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button { amountFocused = false; titleFocused = false; parteFocus = nil } label: { Text("Listo").bold() }
                }
                if original != nil {
                    ToolbarItem(placement: .bottomBar) {
                        Button(role: .destructive) { Haptic.warning(); askDelete = true } label: {
                            Label("Eliminar movimiento", systemImage: "trash").foregroundStyle(.red)
                        }
                    }
                }
            }
            .confirmationDialog("¿Seguro que quieres eliminar este \(type == .income ? "ingreso" : type == .transfer ? "movimiento" : "gasto")?",
                                isPresented: $askDelete, titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    if let o = original { Haptic.heavy(); store.delete(o) }
                    dismiss()
                }
                Button("Cancelar", role: .cancel) {}
            } message: { Text("Podrás deshacerlo justo después.") }
            .confirmationDialog("Esto sale de tu ahorro", isPresented: Binding(get: { askSaving != nil }, set: { if !$0 { askSaving = nil } }), titleVisibility: .visible) {
                Button("Sacarlo igualmente", role: .destructive) { save(sure: true) }
                Button("Dejarlo guardado", role: .cancel) {}
            } message: { Text(askSaving ?? "") }
            .confirmationDialog("¿Quitar el reparto?", isPresented: $askJoin, titleVisibility: .visible) {
                Button("Quitar", role: .destructive) {
                    guard let o = original else { return }
                    Haptic.heavy()
                    withAnimation { store.state.juntar(o.id) }
                    dismiss()
                }
                Button("Cancelar", role: .cancel) {}
            } message: { Text("El gasto volverá a ser entero tuyo y se borrará de Cuentas claras lo que te debían por él.") }
            .sheet(isPresented: $newPerson) { PersonEditor(original: nil) { p in partes[p.id] = "" } }
            .overlay { if saved { SavedBadge().transition(.scale(scale: 0.6).combined(with: .opacity)) } }
        }
        .presentationDragIndicator(.visible)
        .onAppear {
            load()
            if original == nil { DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { amountFocused = true } }
        }
    }

    // MARK: piezas

    private var typePicker: some View {
        HStack(spacing: 4) {
            ForEach(types) { t in
                Button {
                    Haptic.select()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        type = t
                        if !userPickedCategory { categoryId = nil; autoCategory() }
                    }
                } label: {
                    Text(t.label)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .foregroundStyle(type == t ? Color.black : Color.primary)
                        .background {
                            if type == t { Capsule().fill(color(t)).matchedGeometryEffect(id: "type", in: ns) }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.cardBG, in: Capsule())
        .padding(.top, 6)
    }

    private func color(_ t: TxType) -> Color {
        switch t {
        case .expense: return Color(hex: "#ff9f7a")
        case .income: return .income
        case .transfer: return Color(hex: "#8fb4ff")
        case .adjust: return .gray
        }
    }

    private var amountDisplay: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(type == .expense ? "−" : type == .income ? "+" : "")
                    .foregroundStyle(color(type))
                // se ve siempre al mismo tamaño; lo que se teclea va a un campo invisible con el teclado del iPhone
                Text(digits.isEmpty ? "0" : digits)
                    .foregroundStyle(digits.isEmpty ? Color.secondary : Color.primary)
                    .contentTransition(.numericText())
                    .overlay(alignment: .trailing) {
                        if amountFocused {
                            Capsule().fill(color(type)).frame(width: 3, height: 52).offset(x: 6)
                                .modifier(Blink())
                        }
                    }
                Text("€").foregroundStyle(.secondary)
            }
            // el mismo tamaño para todo (solo baja un punto, a la vez, si el número es muy largo)
            .font(.system(size: digits.count > 8 ? 44 : (digits.count > 6 ? 52 : 60), weight: .bold, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .background {
                TextField("", text: $digits)
                    .keyboardType(.decimalPad)
                    .focused($amountFocused)
                    .opacity(0.01)
                    .allowsHitTesting(false)
                    .onChange(of: digits) { _, v in let c = clean(v); if c != v { digits = c } }
            }
            .modifier(Shake(animatable: CGFloat(shake)))
            .contentShape(Rectangle())
            .onTapGesture { amountFocused = true }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: digits)
            if let a = store.account(accountId), type != .transfer {
                Text("Saldo de \(a.name): \(Money.eur(store.balance(a)))").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }

    private var categoryGrid: some View {
        let cats = store.categories(type == .income ? .income : .expense)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Categoría").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).padding(.leading, 4)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHGrid(rows: [GridItem(.fixed(78)), GridItem(.fixed(78))], spacing: 10) {
                    ForEach(cats) { c in
                        let on = categoryId == c.id
                        Button {
                            Haptic.select()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) { categoryId = c.id; userPickedCategory = true }
                        } label: {
                            VStack(spacing: 4) {
                                Text(c.icon).font(.system(size: 26))
                                    .scaleEffect(on ? 1.18 : 1)
                                Text(c.name).font(.caption2.weight(.medium)).lineLimit(1).frame(width: 70)
                            }
                            .frame(width: 78, height: 78)
                            .background(on ? Color(hex: c.color).opacity(0.35) : Color.cardBG, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(on ? Color(hex: c.color) : .clear, lineWidth: 2))
                        }
                        .buttonStyle(PressableStyle(scale: 0.9))
                    }
                }
                .padding(.horizontal, 2)
            }
        }
    }

    private var accountPicker: some View {
        HStack {
            Label("Cuenta", systemImage: "creditcard").foregroundStyle(.secondary)
            Spacer()
            Picker("Cuenta", selection: $accountId) {
                ForEach(store.accounts) { Text("\($0.icon) \($0.name)").tag($0.id) }
            }
            .pickerStyle(.menu)
        }
        .card(14)
    }

    private var transferAccounts: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Desde").foregroundStyle(.secondary)
                Spacer()
                Picker("Desde", selection: $accountId) { ForEach(store.accounts) { Text("\($0.icon) \($0.name)").tag($0.id) } }.pickerStyle(.menu)
            }
            Button {
                Haptic.tap()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { swap(&accountId, &toAccountId) }
            } label: {
                Image(systemName: "arrow.up.arrow.down.circle.fill").font(.title).symbolRenderingMode(.hierarchical)
            }
            .padding(.vertical, 2)
            HStack {
                Text("Hacia").foregroundStyle(.secondary)
                Spacer()
                Picker("Hacia", selection: $toAccountId) { ForEach(store.accounts) { Text("\($0.icon) \($0.name)").tag($0.id) } }.pickerStyle(.menu)
            }
        }
        .card(14)
    }

    // MARK: cosas de otros

    private var deOtros: Double { repartir ? partes.values.reduce(0) { $0 + (Money.parse($1) ?? 0) } : 0 }
    private var elegidos: [Person] { store.peopleSorted.filter { partes[$0.id] != nil } }

    private var reparto: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let o = original, store.state.repartido(o.id) {
                HStack {
                    Label("\(Money.eur(store.state.deOtros(o.id))) de otros", systemImage: "person.2.fill").foregroundStyle(.secondary)
                    Spacer()
                    Button("Quitar") { Haptic.warning(); askJoin = true }
                }
            } else {
                Toggle(isOn: $repartir.animation(.spring(response: 0.4, dampingFraction: 0.82))) { Label("Hay cosas de otros", systemImage: "person.2.fill").foregroundStyle(.secondary) }
                if repartir {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(store.peopleSorted) { p in persona(p) }
                            Button { newPerson = true } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: "plus").font(.title3.weight(.semibold)).frame(width: 46, height: 46).background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                                    Text("Nuevo").font(.caption)
                                }
                            }
                            .buttonStyle(PressableStyle())
                        }
                        .padding(.vertical, 4)
                    }
                    ForEach(elegidos) { p in
                        HStack {
                            Text(p.name).font(.body.weight(.semibold)).lineLimit(1)
                            Spacer()
                            TextField("0", text: Binding(get: { partes[p.id] ?? "" }, set: { partes[p.id] = clean($0) }))
                                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($parteFocus, equals: p.id)
                                .font(.body.weight(.semibold)).monospacedDigit().frame(width: 100)
                            Text("€").foregroundStyle(.secondary)
                        }
                    }
                    if deOtros > 0 {
                        Divider()
                        HStack {
                            Text("Tu parte").foregroundStyle(.secondary)
                            Spacer()
                            Text(Money.eur(amount - deOtros)).font(.headline).monospacedDigit().foregroundStyle(deOtros > amount + 0.005 ? Color.negative : Color.primary)
                        }
                    }
                }
            }
        }
        .card(14)
    }
    private func persona(_ p: Person) -> some View {
        let on = partes[p.id] != nil
        return Button {
            Haptic.select()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) { partes[p.id] = on ? nil : "" }
            if !on { DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { parteFocus = p.id } }
        } label: {
            VStack(spacing: 6) {
                Avatar(person: p, size: 46)
                    .overlay(alignment: .bottomTrailing) { if on { Image(systemName: "checkmark.circle.fill").font(.body).foregroundStyle(.black, Color.appAccent) } }
                Text(p.name).font(.caption.weight(on ? .bold : .regular)).lineLimit(1).frame(width: 60)
            }
            .opacity(partes.isEmpty || on ? 1 : 0.55)
        }
        .buttonStyle(PressableStyle())
    }

    private var details: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "text.cursor").foregroundStyle(.secondary).frame(width: 22)
                TextField("Concepto (p. ej. Mercadona)", text: $title)
                    .focused($titleFocused)
                    .submitLabel(.done)
                    .onChange(of: title) { _, _ in if !userPickedCategory { withAnimation(.spring) { autoCategory() } } }
            }
            if titleFocused && !suggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(suggestions, id: \.self) { s in
                            Button(s) { title = s; titleFocused = false; Haptic.tap() }
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(Color.primary.opacity(0.08), in: Capsule())
                                .buttonStyle(.plain)
                        }
                    }
                }
            }
            Divider()
            HStack {
                Image(systemName: "note.text").foregroundStyle(.secondary).frame(width: 22)
                TextField("Nota", text: $note)
            }
            Divider()
            DatePicker(selection: $date) {
                Label("Fecha", systemImage: "calendar").foregroundStyle(.secondary)
            }
            if type == .expense || type == .income {
                Divider()
                Toggle(isOn: $excluded) { Label("Excluir de las estadísticas", systemImage: "eye.slash").foregroundStyle(.secondary) }
            }
        }
        .card(14)
    }

    private var suggestions: [String] {
        let q = title.lowercased()
        return Array(store.knownTitles.filter { q.isEmpty || ($0.lowercased().hasPrefix(q) && $0.lowercased() != q) }.prefix(8))
    }

    // MARK: lógica

    /// deja solo números y una coma con dos decimales como mucho
    private func clean(_ v: String) -> String {
        var out = ""; var comma = false; var dec = 0
        for ch in v.replacingOccurrences(of: ".", with: ",") {
            if ch == "," { if !comma { comma = true; out += out.isEmpty ? "0," : "," } ; continue }
            guard ch.isNumber else { continue }
            if comma { if dec >= 2 { continue }; dec += 1 }
            if !comma && out == "0" { out = "" }
            if !comma && out.count >= 9 { continue }
            out.append(ch)
        }
        return out
    }

    private func shakeIt() {
        Haptic.warning()
        withAnimation(.linear(duration: 0.35)) { shake += 1 }
    }

    private func autoCategory() {
        guard type != .transfer else { return }
        if let c = store.guessCategory(title, kind: type == .income ? .income : .expense) { categoryId = c.id }
    }

    private func load() {
        accountId = store.accounts.first?.id ?? ""
        toAccountId = store.accounts.dropFirst().first?.id ?? accountId
        guard let o = original else {
            let args = ProcessInfo.processInfo.arguments   // (capturas automáticas: -amount 123,45)
            if let i = args.firstIndex(of: "-amount"), i + 1 < args.count { digits = args[i + 1] }
            return
        }
        type = o.type
        digits = Money.num(abs(o.amount)).replacingOccurrences(of: ".", with: "")
        if digits.hasSuffix(",00") { digits.removeLast(3) }
        title = o.title; note = o.note; categoryId = o.categoryId; userPickedCategory = o.categoryId != nil
        accountId = o.accountId; toAccountId = o.toAccountId ?? toAccountId; excluded = o.excluded
        var comps = Day.cal.dateComponents([.year, .month, .day], from: Day.date(o.date))
        let hm = o.time.split(separator: ":")
        comps.hour = Int(hm.first ?? "12"); comps.minute = Int(hm.last ?? "0")
        date = Day.cal.date(from: comps) ?? Date()
    }

    private func save(sure: Bool = false) {
        guard amount > 0 else { shakeIt(); return }
        if type == .transfer && accountId == toAccountId { shakeIt(); return }
        if type == .expense && deOtros > amount + 0.005 { shakeIt(); return }
        var t = original ?? Tx(amount: 0, accountId: accountId, date: Day.today)
        t.type = type
        t.amount = type == .adjust ? (original.map { $0.amount < 0 ? -amount : amount } ?? amount) : amount
        t.accountId = accountId
        t.toAccountId = type == .transfer ? toAccountId : nil
        t.categoryId = type == .transfer ? nil : categoryId
        t.title = title.trimmingCharacters(in: .whitespaces)
        t.note = note
        t.date = Day.str(date)
        t.time = Day.time(date)
        t.excluded = excluded
        if !sure, let b = store.state.breaksSaving(t) {
            Haptic.warning()
            askSaving = "Te quedarían \(Money.eur(b.kept)) guardados de los \(Money.eur(b.target)) de este mes."
            return
        }
        store.save(t)
        if t.type == .expense && deOtros > 0 { withAnimation { _ = store.state.repartir(t.id, elegidos.map { ($0.id, Money.parse(partes[$0.id] ?? "") ?? 0) }) } }
        Sound.play("plop")
        Haptic.success()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { saved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { dismiss() }
    }
}

/// cursor que parpadea
struct Blink: ViewModifier {
    @State private var on = true
    func body(content: Content) -> some View {
        content.opacity(on ? 1 : 0)
            .onAppear { withAnimation(.easeInOut(duration: 0.55).repeatForever()) { on = false } }
    }
}

/// sacudida del importe cuando algo no vale
struct Shake: GeometryEffect {
    var animatable: CGFloat
    var animatableData: CGFloat {
        get { animatable }
        set { animatable = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(animatable * .pi * 6), y: 0))
    }
}

/// marca de "guardado" que aparece al guardar
struct SavedBadge: View {
    @State private var draw = false
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72, weight: .bold))
                .foregroundStyle(Color.income)
                .symbolEffect(.bounce, value: draw)
            Text("Guardado").font(.headline)
        }
        .padding(32)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .onAppear { draw.toggle() }
    }
}
