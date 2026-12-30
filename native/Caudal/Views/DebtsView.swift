import SwiftUI
import PhotosUI

/// Pestaña «Cuentas»: Cuentas Claras dentro de Caudal (quién te debe y a quién debes)
struct DebtsView: View {
    @Environment(Store.self) private var store
    @Environment(\.openURL) private var openURL
    @State private var adding: DebtKind? = nil
    @State private var newPerson = false
    @State private var settling: Person? = nil
    @State private var askSettle = false
    @State private var pendingDelete: DebtMove? = nil
    @State private var askDelete = false
    @State private var toast: String? = nil
    @State private var importing = false
    @State private var importText = ""
    @State private var showSettled = false

    /// dentro de otra navegación (desde Inicio) no lleva su propia barra
    var embedded = false

    var body: some View {
        if embedded { content } else { NavigationStack { content } }
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 18) {
                if store.state.people.isEmpty { empty.appear(0) } else {
                    hero.appear(0)
                    actions.appear(0.04)
                    if !pending.isEmpty {
                        VStack(spacing: 10) {
                            ForEach(Array(pending.enumerated()), id: \.element.id) { i, p in personRow(p).appear(0.08 + Double(i) * 0.04) }
                        }
                    }
                    if !settled.isEmpty { peace.appear(0.12) }
                    if !recent.isEmpty { history.appear(0.16) }
                }
                Color.clear.frame(height: 60)
            }
            .padding(.horizontal, 16)
        }
        .appBackground()
        .navigationTitle("Cuentas")
        .navigationDestination(for: Person.self) { PersonDetail(personId: $0.id) }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { newPerson = true } label: { Label("Añadir persona", systemImage: "person.badge.plus") }
                    Button { importing = true } label: { Label("Importar de Cuentas Claras", systemImage: "square.and.arrow.down") }
                } label: { Image(systemName: "plus") }
            }
        }
        .sheet(item: $adding) { k in DebtEditor(kind: k) }
        .sheet(isPresented: $newPerson) { PersonEditor(original: nil) }
        .confirmationDialog(settleTitle, isPresented: $askSettle, titleVisibility: .visible, presenting: settling) { p in
            Button(store.debtBalance(p.id) > 0 ? "Sí, me lo ha pagado todo" : "Sí, ya le he pagado todo") {
                Haptic.success(); store.settle(p.id); show("Cuentas saldadas con \(p.name)")
            }
            Button("Cancelar", role: .cancel) {}
        } message: { p in Text("Se apuntará un pago de \(Money.eur(abs(store.debtBalance(p.id)))) y la cuenta quedará a cero.") }
        .confirmationDialog("¿Seguro que quieres borrar este movimiento?", isPresented: $askDelete, titleVisibility: .visible, presenting: pendingDelete) { m in
            Button("Borrar", role: .destructive) { Haptic.heavy(); store.deleteDebt(m) }
            Button("Cancelar", role: .cancel) {}
        } message: { m in Text("\(m.concept.isEmpty ? m.kind.label : m.concept) · \(Money.eur(abs(m.amount))) · \(store.person(m.personId)?.name ?? "")") }
        .alert("Importar de Cuentas Claras", isPresented: $importing) {
            TextField("Pega aquí la copia", text: $importText)
            Button("Importar") {
                do { show(try store.importCuentasClaras(importText)); Haptic.success() } catch { show("La copia no es válida"); Haptic.warning() }
                importText = ""
            }
            Button("Cancelar", role: .cancel) { importText = "" }
        } message: { Text("En la app Cuentas Claras: Más → Copiar copia. Luego pégala aquí.") }
        .overlay(alignment: .bottom) {
            if let toast {
                Text(toast).font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.bottom, 110)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private var settleTitle: String {
        guard let p = settling else { return "" }
        return store.debtBalance(p.id) > 0 ? "¿\(p.name) te lo ha pagado todo?" : "¿Ya le has pagado todo a \(p.name)?"
    }

    private func show(_ t: String) {
        withAnimation(.spring) { toast = t }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { withAnimation(.spring) { if toast == t { toast = nil } } }
    }

    private var pending: [Person] { store.peopleSorted.filter { abs(store.debtBalance($0.id)) > 0.004 } }
    private var settled: [Person] { store.peopleSorted.filter { abs(store.debtBalance($0.id)) <= 0.004 } }
    private var recent: [DebtMove] { Array(store.state.debts.sorted { ($0.date, $0.created) > ($1.date, $1.created) }.prefix(6)) }

    private var empty: some View {
        ContentUnavailableView {
            Label("Sin cuentas", systemImage: "person.2")
        } actions: {
            Button("Añadir a alguien") { newPerson = true }.buttonStyle(.borderedProminent)
            Button("Importar de Cuentas Claras") { importing = true }
        }
    }

    private var hero: some View {
        let them = store.owedToMe, me = store.iOwe, net = them - me
        return VStack(alignment: .leading, spacing: 8) {
            Text("Cuentas claras").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            if them + me < 0.005 {
                Text("Todo saldado").font(.system(size: 34, weight: .bold, design: .rounded))
            } else {
                AmountText(value: net, signed: true, font: .system(size: 42, weight: .bold, design: .rounded))
                HStack {
                    VStack(alignment: .leading) {
                        Text("Te deben").font(.caption).foregroundStyle(.secondary)
                        AmountText(value: them, font: .headline, color: them > 0 ? .income : nil)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Debes").font(.caption).foregroundStyle(.secondary)
                        AmountText(value: me, font: .headline, color: me > 0 ? .negative : nil)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(20)
    }

    private var actions: some View {
        HStack(spacing: 0) {
            action("Me debe", "arrow.down.left", .owe)
            action("Le debo", "arrow.up.right", .debt)
            action("A medias", "person.2.fill", .split)
            action("Pagó otro", "creditcard.fill", .theypaid)
        }
        .card(14)
    }
    private func action(_ t: String, _ icon: String, _ k: DebtKind) -> some View {
        Button { Haptic.tap(); adding = k } label: {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.body.weight(.semibold)).foregroundStyle(Color.appAccent)
                    .frame(width: 44, height: 44).background(Color.appAccent.opacity(0.14), in: Circle())
                Text(t).font(.caption.weight(.semibold)).foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.92))
    }

    private func personRow(_ p: Person) -> some View {
        let b = store.debtBalance(p.id)
        return NavigationLink(value: p) {
            HStack(spacing: 14) {
                Avatar(person: p, size: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(p.name).font(.body.weight(.semibold)).foregroundStyle(.primary).lineLimit(1)
                    if let m = store.lastDebt(p.id) { Text(Day.header(m.date)).font(.caption).foregroundStyle(.secondary) }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    AmountText(value: abs(b), font: .body.weight(.bold), color: b > 0 ? .income : .negative)
                    Text(b > 0 ? "te debe" : "le debes").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .background(Color.cardBG, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97))
        .contextMenu {
            Button { settling = p; askSettle = true } label: { Label(b > 0 ? "Me ha pagado" : "Ya le he pagado", systemImage: "checkmark.circle") }
            if b > 0 { Button { remind(p) } label: { Label("Recordar", systemImage: "message") } }
        }
    }

    /// los que no tienen nada pendiente, plegados
    private var peace: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { Haptic.tap(); withAnimation(Motion.layout) { showSettled.toggle() } } label: {
                HStack {
                    Text("En paz").font(.headline)
                    Spacer()
                    Text("\(settled.count)").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).monospacedDigit()
                    Image(systemName: "chevron.down").font(.footnote.weight(.bold)).foregroundStyle(.tertiary).rotationEffect(.degrees(showSettled ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if showSettled {
                ForEach(settled) { p in
                    NavigationLink(value: p) {
                        HStack(spacing: 12) {
                            Avatar(person: p, size: 36)
                            Text(p.name).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
                        }
                        .padding(.top, 12).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Últimos movimientos").font(.headline)
            ForEach(recent) { m in
                DebtRow(move: m).contentShape(Rectangle())
                    .contextMenu { Button(role: .destructive) { Haptic.warning(); pendingDelete = m; askDelete = true } label: { Label("Borrar", systemImage: "trash") } }
            }
        }
        .card()
    }

    private func remind(_ p: Person) {
        Haptic.tap()
        if let url = store.whatsappURL(for: p) { openURL(url) } else {
            UIPasteboard.general.string = store.reminder(for: p)
            show("Mensaje copiado: pégalo donde quieras")
        }
    }
}

/// foto de la persona o sus iniciales, con la misma forma que las fichas de Inversiones
struct Avatar: View {
    var person: Person
    var size: CGFloat = 44
    private var initials: String {
        let w = person.name.split(separator: " ").prefix(2).compactMap(\.first)
        return w.isEmpty ? "?" : String(w).uppercased()
    }
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.29, style: .continuous)
        Group {
            if let d = person.photo, let img = UIImage(data: d) { Image(uiImage: img).resizable().scaledToFill() }
            else {
                Text(initials).font(.system(size: size * 0.36, weight: .bold, design: .rounded)).foregroundStyle(Color(hex: person.color))
                    .frame(width: size, height: size).background(Color(hex: person.color).opacity(0.22))
            }
        }
        .frame(width: size, height: size).clipShape(shape)
    }
}

struct DebtRow: View {
    @Environment(Store.self) private var store
    var move: DebtMove
    var showName = true
    var body: some View {
        let p = store.person(move.personId)
        HStack(spacing: 12) {
            if let p, showName { Avatar(person: p, size: 40) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title(p)).font(.body.weight(.semibold)).lineLimit(1)
                Text([showName && !isPay ? p?.name : nil, move.kind.label, Day.shortLabel(move.date)].compactMap { $0 }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if isPay {
                Label(Money.eur(abs(move.amount)), systemImage: "checkmark").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            } else {
                AmountText(value: move.amount, signed: true, font: .body.weight(.bold), color: move.amount > 0 ? .income : .negative)
            }
        }
    }
    private var isPay: Bool { move.kind == .pay || move.kind == .ipay }
    private func title(_ p: Person?) -> String {
        switch move.kind {
        case .pay: return "\(p?.name ?? "") te ha pagado"
        case .ipay: return "Le has pagado a \(p?.name ?? "")"
        default: return move.concept.isEmpty ? move.kind.label : move.concept
        }
    }
}

// MARK: - Detalle de una persona

struct PersonDetail: View {
    @Environment(Store.self) private var store
    @Environment(\.openURL) private var openURL
    let personId: String
    @State private var adding: DebtKind? = nil
    @State private var editing = false
    @State private var askSettle = false
    @State private var partial = false
    @State private var partialText = ""
    @State private var pendingDelete: DebtMove? = nil
    @State private var askDelete = false
    @State private var copied = false

    var body: some View {
        if let p = store.person(personId) {
            let b = store.debtBalance(p.id)
            let moves = store.state.debts.filter { $0.personId == p.id }.sorted { ($0.date, $0.created) > ($1.date, $1.created) }
            List {
                Section {
                    VStack(spacing: 8) {
                        Avatar(person: p, size: 92)
                        Text(p.name).font(.title2.weight(.bold))
                        if !p.nick.isEmpty { Text(p.nick).foregroundStyle(.secondary) }
                        if abs(b) < 0.005 { Text("En paz").font(.system(size: 34, weight: .bold, design: .rounded)) }
                        else {
                            AmountText(value: abs(b), font: .system(size: 42, weight: .bold, design: .rounded), color: b > 0 ? .income : .negative)
                            Text(b > 0 ? "te debe" : "le debes").foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .listRowBackground(Color.clear)
                }
                if abs(b) > 0.004 {
                    Section {
                        Button { Haptic.tap(); askSettle = true } label: {
                            Label(b > 0 ? "Me lo ha pagado todo" : "Ya le he pagado todo", systemImage: "checkmark.circle.fill")
                                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent).tint(Color.appAccent)
                        .listRowBackground(Color.clear).listRowInsets(EdgeInsets())
                        HStack(spacing: 10) {
                            Button { partialText = ""; partial = true } label: { Label("Pago parcial", systemImage: "circle.lefthalf.filled").frame(maxWidth: .infinity) }
                            if b > 0 {
                                Button { remind(p) } label: { Label("Recordar", systemImage: "message.fill").frame(maxWidth: .infinity) }
                            }
                        }
                        .buttonStyle(.bordered).controlSize(.large)
                        .listRowBackground(Color.clear).listRowInsets(EdgeInsets())
                    }
                }
                Section {
                    HStack(spacing: 10) {
                        small("Me debe", .owe)
                        small("Le debo", .debt)
                        small("A medias", .split)
                    }
                    .listRowBackground(Color.clear).listRowInsets(EdgeInsets())
                }
                Section("Historial") {
                    ForEach(moves) { m in
                        DebtRow(move: m, showName: false)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button { Haptic.warning(); pendingDelete = m; askDelete = true } label: { Label("Borrar", systemImage: "trash.fill") }.tint(.red)
                            }
                    }
                    if moves.isEmpty { Text("Sin movimientos").foregroundStyle(.secondary) }
                }
            }
            .appList()
            .navigationTitle(p.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Editar") { editing = true } } }
            .sheet(item: $adding) { k in DebtEditor(kind: k, personId: p.id) }
            .sheet(isPresented: $editing) { PersonEditor(original: p) }
            .confirmationDialog(b > 0 ? "¿\(p.name) te lo ha pagado todo?" : "¿Ya le has pagado todo a \(p.name)?", isPresented: $askSettle, titleVisibility: .visible) {
                Button("Sí, dejar la cuenta a cero") { Haptic.success(); store.settle(p.id) }
                Button("Cancelar", role: .cancel) {}
            } message: { Text("Se apuntará un pago de \(Money.eur(abs(b))).") }
            .alert("Pago parcial", isPresented: $partial) {
                TextField("Importe", text: $partialText).keyboardType(.decimalPad)
                Button("Apuntar") { if let v = Money.parse(partialText), v > 0 { Haptic.success(); store.settle(p.id, amount: v) } }
                Button("Cancelar", role: .cancel) {}
            } message: { Text(b > 0 ? "¿Cuánto te ha pagado \(p.name)?" : "¿Cuánto le has pagado a \(p.name)?") }
            .confirmationDialog("¿Seguro que quieres borrar este movimiento?", isPresented: $askDelete, titleVisibility: .visible, presenting: pendingDelete) { m in
                Button("Borrar", role: .destructive) { Haptic.heavy(); store.deleteDebt(m) }
                Button("Cancelar", role: .cancel) {}
            } message: { m in Text("\(m.concept.isEmpty ? m.kind.label : m.concept) · \(Money.eur(abs(m.amount)))") }
            .alert("Mensaje copiado", isPresented: $copied) { Button("Vale") {} } message: { Text("No tiene móvil guardado: pégalo en WhatsApp o donde quieras.") }
        } else {
            ContentUnavailableView("Persona eliminada", systemImage: "person.slash")
        }
    }

    private func small(_ t: String, _ k: DebtKind) -> some View {
        Button { Haptic.tap(); adding = k } label: {
            Text(t).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 12)
                .background(Color.cardBG, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(Color.primary)
        }
        .buttonStyle(PressableStyle())
    }

    private func remind(_ p: Person) {
        Haptic.tap()
        if let url = store.whatsappURL(for: p) { openURL(url) } else { UIPasteboard.general.string = store.reminder(for: p); copied = true }
    }
}

// MARK: - Apuntar

struct DebtEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var kind: DebtKind
    var personId: String? = nil

    @State private var digits = ""
    @State private var concept = ""
    @State private var selected: Set<String> = []
    @State private var includeMe = true
    @State private var between = 2
    @State private var date = Date()
    @State private var alsoTx = false
    @State private var accountId = ""
    @State private var newPerson = false
    @State private var saved = false
    @FocusState private var amountFocused: Bool
    @Namespace private var ns

    private var amount: Double { Money.parse(digits) ?? 0 }
    private let kinds: [(DebtKind, String)] = [(.owe, "Me debe"), (.debt, "Le debo"), (.split, "A medias"), (.theypaid, "Pagó otro")]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    picker
                    BigAmount(digits: $digits, focused: $amountFocused, color: color)
                    if !shareText.isEmpty { Text(shareText).font(.subheadline.weight(.semibold)).foregroundStyle(color).contentTransition(.numericText()) }
                    VStack(alignment: .leading, spacing: 10) {
                        Text(kind == .split ? "Entre quiénes" : kind == .theypaid ? "¿Quién pagó?" : "Con quién")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(store.peopleSorted) { p in chip(p) }
                                Button { newPerson = true } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: "plus").font(.title2.weight(.semibold)).frame(width: 52, height: 52).background(Color.primary.opacity(0.08), in: Circle())
                                        Text("Nuevo").font(.caption)
                                    }
                                }
                                .buttonStyle(PressableStyle())
                            }
                            .padding(.vertical, 4)
                        }
                        if kind == .split {
                            Toggle("Yo también participo", isOn: $includeMe.animation(.spring))
                        }
                        if kind == .theypaid {
                            Stepper("Entre \(between) contándote a ti", value: $between, in: 2...20)
                        }
                    }
                    .card(14)
                    VStack(spacing: 12) {
                        HStack {
                            Image(systemName: "text.cursor").foregroundStyle(.secondary).frame(width: 22)
                            TextField(placeholder, text: $concept)
                        }
                        Divider()
                        DatePicker(selection: $date, displayedComponents: .date) { Label("Fecha", systemImage: "calendar").foregroundStyle(.secondary) }
                        if kind == .split || kind == .owe {
                            Divider()
                            Toggle(isOn: $alsoTx.animation(.spring)) { Label("Apuntar lo que pagué en Movimientos", systemImage: "arrow.triangle.branch").foregroundStyle(.secondary) }
                            if alsoTx {
                                Picker("Cuenta", selection: $accountId) { ForEach(store.accounts) { Text($0.name).tag($0.id) } }
                            }
                        }
                    }
                    .card(14)
                    Button(action: save) {
                        Label("Guardar", systemImage: "checkmark").font(.headline)
                            .frame(maxWidth: .infinity).frame(height: 56)
                            .foregroundStyle(.black)
                            .background(color.gradient, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(PressableStyle())
                    .opacity(valid ? 1 : 0.5)
                }
                .padding(16)
                .animation(.spring(response: 0.4, dampingFraction: 0.82), value: kind)
            }
            .scrollDismissesKeyboard(.interactively)
            .appBackground()
            .navigationTitle("Apuntar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Guardar", action: save).bold() }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Listo") { amountFocused = false } }
            }
            .sheet(isPresented: $newPerson) { PersonEditor(original: nil) { p in pick(p.id) } }
            .overlay { if saved { SavedBadge().transition(.scale(scale: 0.6).combined(with: .opacity)) } }
            .onAppear {
                if let personId { selected = [personId] }
                accountId = store.accounts.first?.id ?? ""
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { amountFocused = true }
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var color: Color {
        switch kind {
        case .owe: return .income
        case .debt: return .negative
        case .split: return .appAccent
        default: return .orange
        }
    }
    private var placeholder: String {
        switch kind {
        case .owe: return "Ej.: entradas del cine"
        case .debt: return "Ej.: gasolina"
        case .split: return "Ej.: cena del viernes"
        default: return "Ej.: pizzas"
        }
    }
    private var valid: Bool { amount > 0 && !selected.isEmpty }
    private var shareText: String {
        guard amount > 0 else { return "" }
        if kind == .split {
            let n = selected.count + (includeMe ? 1 : 0)
            return selected.isEmpty || n == 0 ? "Elige a las personas" : "Cada uno: \(Money.eur(amount / Double(n))) · te deben \(Money.eur(amount / Double(n) * Double(selected.count)))"
        }
        if kind == .theypaid { return "Te toca pagar \(Money.eur(amount / Double(between)))" }
        return ""
    }

    private var picker: some View {
        HStack(spacing: 4) {
            ForEach(kinds, id: \.0) { k, label in
                Button {
                    Haptic.select()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        kind = k
                        if k != .split, selected.count > 1 { selected = [selected.first!] }
                    }
                } label: {
                    Text(label).font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .foregroundStyle(kind == k ? Color.black : Color.primary)
                        .background { if kind == k { Capsule().fill(color).matchedGeometryEffect(id: "k", in: ns) } }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.cardBG, in: Capsule())
    }

    private func chip(_ p: Person) -> some View {
        let on = selected.contains(p.id)
        return Button { pick(p.id) } label: {
            VStack(spacing: 6) {
                Avatar(person: p, size: 52)
                    .scaleEffect(on ? 1.08 : 1)
                    .overlay(alignment: .bottomTrailing) {
                        if on { Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(.white, color).transition(.scale) }
                    }
                Text(p.name).font(.caption.weight(on ? .bold : .regular)).lineLimit(1).frame(width: 64)
            }
            .opacity(selected.isEmpty || on ? 1 : 0.55)
        }
        .buttonStyle(PressableStyle())
    }

    private func pick(_ id: String) {
        Haptic.select()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
            if kind == .split { if selected.contains(id) { selected.remove(id) } else { selected.insert(id) } }
            else { selected = [id] }
        }
    }

    private func save() {
        guard valid else { Haptic.warning(); return }
        let d = Day.str(date)
        let c = concept.trimmingCharacters(in: .whitespaces)
        var moves: [DebtMove] = []
        switch kind {
        case .split:
            let n = Double(selected.count + (includeMe ? 1 : 0))
            let each = (amount / n * 100).rounded() / 100
            let g = UUID().uuidString
            for pid in selected { moves.append(DebtMove(personId: pid, amount: each, kind: .split, concept: c.isEmpty ? "Gasto a medias" : c, date: d, group: g, total: amount)) }
        case .theypaid:
            moves.append(DebtMove(personId: selected.first!, amount: -((amount / Double(between) * 100).rounded() / 100), kind: .theypaid, concept: c.isEmpty ? "Pagó por ti" : c, date: d, total: amount))
        default:
            moves.append(DebtMove(personId: selected.first!, amount: kind == .owe ? amount : -amount, kind: kind, concept: c, date: d))
        }
        if alsoTx && (kind == .split || kind == .owe) && !accountId.isEmpty {
            let names = selected.compactMap { store.person($0)?.name }.joined(separator: ", ")
            let t = Tx(type: .expense, amount: amount, accountId: accountId, date: d, time: Day.time(Date()),
                       title: c.isEmpty ? (kind == .split ? "Gasto a medias" : "Para \(names)") : c, note: "Con \(names) (Cuentas)")
            store.save(t)
            // en Movimientos solo cuenta tu parte
            if !store.state.repartir(t.id, moves.map { ($0.personId, $0.amount) }, kind: kind) { store.add(moves) }
        } else { store.add(moves) }
        Haptic.success()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { saved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { dismiss() }
    }
}

/// importe grande con el teclado numérico del iPhone (siempre al mismo tamaño)
struct BigAmount: View {
    @Binding var digits: String
    var focused: FocusState<Bool>.Binding
    var color: Color
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(digits.isEmpty ? "0" : digits)
                .foregroundStyle(digits.isEmpty ? Color.secondary : Color.primary)
                .contentTransition(.numericText())
            Text("€").foregroundStyle(.secondary)
        }
        .font(.system(size: digits.count > 8 ? 44 : (digits.count > 6 ? 52 : 60), weight: .bold, design: .rounded))
        .monospacedDigit()
        .lineLimit(1)
        .background {
            TextField("", text: $digits)
                .keyboardType(.decimalPad)
                .focused(focused)
                .opacity(0.01)
                .allowsHitTesting(false)
                .onChange(of: digits) { _, v in let c = BigAmount.clean(v); if c != v { digits = c } }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture { focused.wrappedValue = true }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: digits)
    }

    static func clean(_ v: String) -> String {
        var out = ""; var comma = false; var dec = 0
        for ch in v.replacingOccurrences(of: ".", with: ",") {
            if ch == "," { if !comma { comma = true; out += out.isEmpty ? "0," : "," }; continue }
            guard ch.isNumber else { continue }
            if comma { if dec >= 2 { continue }; dec += 1 }
            if !comma && out == "0" { out = "" }
            if !comma && out.count >= 9 { continue }
            out.append(ch)
        }
        return out
    }
}

// MARK: - Persona

struct PersonEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let original: Person?
    var onSave: ((Person) -> Void)? = nil
    @State private var p = Person(name: "")
    @State private var photoItem: PhotosPickerItem? = nil
    @State private var askDelete = false

    private let colors = ["#b9a4ff", "#8f7bff", "#5fe0a0", "#2ecc9a", "#ff8a7a", "#ff5f6d", "#ffcc66", "#ffa94d", "#7cc8ff", "#4d9dff", "#ff9ecf", "#ff6fb5", "#8fe3e0", "#c9d36a", "#e0c3a0", "#f4f2fa", "#9aa3b5", "#c792ea"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        Avatar(person: p, size: 96).animation(.spring, value: p)
                        HStack {
                            PhotosPicker(selection: $photoItem, matching: .images) { Label(p.photo == nil ? "Poner foto" : "Cambiar foto", systemImage: "photo") }
                            if p.photo != nil { Button("Quitar foto", role: .destructive) { withAnimation { p.photo = nil } } }
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
                Section {
                    TextField("Nombre (ej.: Álex)", text: $p.name)
                    TextField("Apodo o nota (opcional)", text: $p.nick)
                    TextField("Móvil para WhatsApp (opcional)", text: $p.phone).keyboardType(.phonePad)
                }
                Section("Color") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(colors, id: \.self) { c in
                                Circle().fill(Color(hex: c)).frame(width: 32, height: 32)
                                    .overlay(Circle().strokeBorder(.white, lineWidth: p.color == c ? 3 : 0))
                                    .scaleEffect(p.color == c ? 1.15 : 1)
                                    .onTapGesture { Haptic.select(); withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { p.color = c } }
                            }
                        }
                        .padding(4)
                    }
                }
                if original != nil {
                    Section { Button("Borrar persona y sus movimientos", role: .destructive) { askDelete = true } }
                }
            }
            .navigationTitle(original == nil ? "Nueva persona" : "Editar persona")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        var n = p; n.name = n.name.trimmingCharacters(in: .whitespaces)
                        store.save(n); Haptic.success(); onSave?(n); dismiss()
                    }.bold().disabled(p.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("¿Seguro que quieres borrar a \(p.name)?", isPresented: $askDelete, titleVisibility: .visible) {
                Button("Borrar persona y sus movimientos", role: .destructive) { store.deletePerson(p); Haptic.heavy(); dismiss() }
            } message: { Text("Se borrarán también todas sus cuentas.") }
            .onChange(of: photoItem) { _, item in
                Task {
                    guard let item, let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) else { return }
                    let side: CGFloat = 256
                    let r = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
                    let small = r.jpegData(withCompressionQuality: 0.8) { _ in
                        let s = max(side / img.size.width, side / img.size.height)
                        let w = img.size.width * s, h = img.size.height * s
                        img.draw(in: CGRect(x: (side - w) / 2, y: (side - h) / 2, width: w, height: h))
                    }
                    withAnimation { p.photo = small }
                }
            }
            .onAppear {
                if let original { p = original } else { p.color = colors[store.state.people.count % colors.count] }
            }
        }
    }
}
