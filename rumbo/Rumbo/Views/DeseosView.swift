import SwiftUI
import Charts

let deseoColor = Color(hex: "#f2afcb")

/// Deseos: la lista que compartís los dos
struct DeseosView: View {
    @State private var d = Deseos.shared
    @State private var quien = ""
    @State private var estado = "quiero"
    @State private var orden = "nuevo"
    @State private var nuevo = false
    @State private var salir = false
    @State private var path: [String] = []

    var body: some View {
        NavigationStack(path: $path) {
            Group { if d.token.isEmpty { DeseosLogin() } else { lista } }
                .background(Color(.systemGroupedBackground))
                .navigationTitle("Deseos")
                .toolbar {
                    if !d.token.isEmpty {
                        ToolbarItem(placement: .topBarTrailing) { Button { Haptic.tap(); nuevo = true } label: { Image(systemName: "plus") }.accessibilityLabel("Añadir deseo") }
                        ToolbarItem(placement: .topBarTrailing) {
                            Menu {
                                Picker("Ver", selection: $estado) { Text("Lo que queremos").tag("quiero"); Text("Conseguidos").tag("conseguido"); Text("Descartados").tag("descartado") }
                                Picker("Orden", selection: $orden) { Text("Lo más nuevo").tag("nuevo"); Text("Más ganas").tag("ganas"); Text("Más barato").tag("barato"); Text("Más caro").tag("caro"); Text("Cuándo").tag("cuando") }
                                Button(role: .destructive) { salir = true } label: { Label("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right") }
                            } label: { Image(systemName: "line.3.horizontal.decrease") }
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) { SettingsButton() }
                }
                .navigationDestination(for: String.self) { DeseoDetail(id: $0) }
        }
        .sheet(isPresented: $nuevo) { DeseoEditor(quien: quien.isEmpty ? d.yo : quien) }
        .confirmationDialog("¿Seguro que quieres cerrar la sesión?", isPresented: $salir, titleVisibility: .visible) { Button("Cerrar sesión", role: .destructive) { Task { await d.salir() } } }
        .alert("Deseos", isPresented: Binding(get: { d.error != nil && !d.token.isEmpty }, set: { if !$0 { d.error = nil } })) { Button("Vale") {} } message: { Text(d.error ?? "") }
        .task {
            if ProcessInfo.processInfo.arguments.contains("-demo") { d.demo() }
            await d.cargar(); await d.seguir()
            if ProcessInfo.processInfo.arguments.contains("-deseo"), let x = d.items.max(by: { $0.historial.count < $1.historial.count }) { path = [x.id] }
        }
    }

    private var visibles: [Deseo] {
        let q = quien.isEmpty ? d.yo : quien
        let l = d.items.filter { $0.dueno == q && $0.padre == nil && $0.estado == estado }
        switch orden {
        case "ganas": return l.sorted { $0.ganas != $1.ganas ? $0.ganas > $1.ganas : $0.creado > $1.creado }
        case "barato": return l.sorted { ($0.precio ?? .infinity) < ($1.precio ?? .infinity) }
        case "caro": return l.sorted { ($0.precio ?? -1) > ($1.precio ?? -1) }
        case "cuando": return l.sorted { $0.orden != $1.orden ? $0.orden < $1.orden : ($0.fecha ?? "9") < ($1.fecha ?? "9") }
        default: return l.sorted { $0.creado > $1.creado }
        }
    }

    private var lista: some View {
        let l = visibles, total = l.reduce(0) { $0 + ($1.precio ?? 0) }
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) { persona(d.yo); persona(d.otro) }
                if !l.isEmpty {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(l.count) \(l.count == 1 ? "deseo" : "deseos")").font(.headline)
                        Spacer()
                        Text(Money.eur(total)).font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 4)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 158), spacing: 12)], spacing: 12) {
                    ForEach(l) { x in NavigationLink(value: x.id) { DeseoCard(d: x, opciones: d.opciones(x)) }.buttonStyle(PressableStyle(scale: 0.96)) }
                }
                if l.isEmpty && !d.cargando { EmptyCard(icon: "gift.fill", title: estado == "quiero" ? "Aún no hay deseos" : "Nada por aquí", text: "") }
                if l.isEmpty && d.cargando { ProgressView().frame(maxWidth: .infinity).padding(40) }
            }
            .frame(maxWidth: 1000).frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
        }
        .refreshable { await d.cargar() }
    }

    private func persona(_ q: String) -> some View {
        let on = (quien.isEmpty ? d.yo : quien) == q
        return Button { Haptic.select(); withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { quien = q } } label: {
            Text(q == d.yo ? "Los míos" : "De \(d.nombre(q))").font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                .foregroundStyle(on ? Color.black : Color.primary)
                .frame(maxWidth: .infinity).padding(.vertical, 12).background(on ? deseoColor : Color.cardBG, in: Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}

private struct DeseosLogin: View {
    @State private var user = ""
    @State private var pass = ""
    @State private var busy = false
    @State private var fail: String? = nil
    @FocusState private var focus: Int?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "gift.fill").font(.system(size: 34, weight: .bold)).foregroundStyle(.black).frame(width: 84, height: 84).background(deseoColor, in: RoundedRectangle(cornerRadius: 26, style: .continuous)).padding(.vertical, 18)
                VStack(spacing: 0) {
                    TextField("Usuario", text: $user).textContentType(.username).textInputAutocapitalization(.never).autocorrectionDisabled().focused($focus, equals: 0).submitLabel(.next).onSubmit { focus = 1 }.padding(16)
                    Divider().padding(.leading, 16)
                    SecureField("Contraseña", text: $pass).textContentType(.password).focused($focus, equals: 1).submitLabel(.go).onSubmit(go).padding(16)
                }
                .background(Color.cardBG, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                if let fail { Text(fail).font(.subheadline).foregroundStyle(Color.negative).multilineTextAlignment(.center) }
                Button(action: go) {
                    ZStack { Text("Entrar").opacity(busy ? 0 : 1); if busy { ProgressView().tint(.black) } }
                        .font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity).padding(.vertical, 16).background(deseoColor, in: Capsule())
                }
                .buttonStyle(PressableStyle()).disabled(user.isEmpty || pass.isEmpty || busy).opacity(user.isEmpty || pass.isEmpty ? 0.45 : 1)
            }
            .frame(maxWidth: 420).frame(maxWidth: .infinity).padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
    }
    private func go() {
        guard !user.isEmpty, !pass.isEmpty, !busy else { return }
        busy = true; fail = nil; focus = nil
        Task {
            do { try await Deseos.shared.entrar(user, pass); pass = ""; Haptic.success() } catch { fail = error.localizedDescription; Haptic.warning() }
            busy = false
        }
    }
}

/// foto de la tienda sobre blanco, o el icono de la categoría
private struct DeseoPhoto: View {
    var d: Deseo
    var body: some View {
        ZStack {
            if let u = d.imagen.flatMap(URL.init(string:)) {
                Color.white
                AsyncImage(url: u, transaction: Transaction(animation: .easeOut(duration: 0.25))) { p in
                    if let i = p.image { i.resizable().scaledToFit().padding(10) } else if p.error != nil { icon.frame(maxWidth: .infinity, maxHeight: .infinity).background(deseoColor.opacity(0.22)) } else { ProgressView().tint(.gray) }
                }
            } else { deseoColor.opacity(0.16); icon }
        }
        .clipped()
    }
    private var icon: some View { Image(systemName: d.pendiente ? "ellipsis" : d.icono).font(.system(size: 38, weight: .semibold)).foregroundStyle(deseoColor).symbolEffect(.variableColor, isActive: d.pendiente) }
}

private struct SenalTag: View {
    var s: Deseo.Senal
    var body: some View {
        let x: (String, String, Color) = switch s {
        case .objetivo: ("target", "A tu precio", .income)
        case .minimo(let n): ("arrow.down", "Mínimo, −\(n) %", .income)
        case .baja(let n): ("arrow.down", "−\(n) %", .income)
        case .sube(let n): ("arrow.up", "+\(n) %", .orange)
        }
        Label(x.1, systemImage: x.0).font(.caption2.weight(.bold)).foregroundStyle(x.2).lineLimit(1).minimumScaleFactor(0.8)
    }
}

private struct Ganas: View {
    var n: Int
    var size: CGFloat = 9
    var set: ((Int) -> Void)? = nil
    var body: some View {
        HStack(spacing: size * 0.3) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= n ? "heart.fill" : "heart").font(.system(size: size, weight: .bold)).foregroundStyle(i <= n ? deseoColor : Color.secondary.opacity(0.5))
                    .onTapGesture { if let set { Haptic.select(); set(i) } }
            }
        }
        .allowsHitTesting(set != nil)
        .accessibilityElement(children: .ignore).accessibilityLabel(Deseo.ganasTxt[max(0, min(5, n))])
    }
}

private struct DeseoCard: View {
    var d: Deseo
    var opciones: [Deseo]
    var body: some View {
        let precios = ([d] + opciones).compactMap(\.precio), lo = precios.min(), hi = precios.max()
        VStack(alignment: .leading, spacing: 0) {
            DeseoPhoto(d: d).frame(height: 150).frame(maxWidth: .infinity)
                .overlay(alignment: .topLeading) { if d.reservado != nil { tag(d.reservado == Deseos.shared.yo ? "Lo regalo yo" : "Reservado") } }
            VStack(alignment: .leading, spacing: 5) {
                Text(d.nombre).font(.subheadline.weight(.semibold)).lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(lo.map { l in hi != nil && hi! > l ? "desde \(Money.eur(l))" : Money.eur(l) } ?? "Sin precio").font(.system(.headline, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                }
                HStack { Ganas(n: d.ganas); Spacer(minLength: 4); if let s = d.senal { SenalTag(s: s) } }.frame(height: 14)
            }
            .padding(12)
        }
        .foregroundStyle(Color.primary)
        .background(Color.cardBG).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
    private func tag(_ t: String) -> some View { Text(t).font(.caption2.weight(.bold)).foregroundStyle(.black).padding(.horizontal, 9).padding(.vertical, 5).background(deseoColor, in: Capsule()).padding(8) }
}

// MARK: - Ficha

private struct DeseoDetail: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var s = Deseos.shared
    var id: String
    @State private var editing = false
    @State private var adding = false
    @State private var deleting = false
    @State private var target = false
    @State private var text = ""

    var body: some View {
        if let d = s.item(id) {
            let mine = d.dueno == s.yo, alts = s.opciones(d)
            ScrollView {
                VStack(spacing: 14) {
                    DeseoPhoto(d: d).frame(height: 290).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    VStack(alignment: .leading, spacing: 10) {
                        Text(d.nombre).font(.title2.weight(.bold)).fixedSize(horizontal: false, vertical: true)
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(d.precio.map(Money.eur) ?? "Sin precio").font(.system(size: 34, weight: .bold, design: .rounded)).monospacedDigit().contentTransition(.numericText())
                            if let a = d.antes, let p = d.precio, a > p { Text(Money.eur(a)).strikethrough().foregroundStyle(.secondary) }
                            Spacer(minLength: 0)
                            if let x = d.senal { SenalTag(s: x) }
                        }
                        if let u = d.url.flatMap(URL.init(string:)) {
                            Button { Haptic.tap(); openURL(u) } label: {
                                Label("Ver en \(d.tienda?.isEmpty == false ? d.tienda! : d.dominio)", systemImage: "arrow.up.right").font(.headline).foregroundStyle(.black).lineLimit(1).frame(maxWidth: .infinity).padding(.vertical, 14).background(deseoColor, in: Capsule())
                            }
                            .buttonStyle(PressableStyle())
                        }
                        if !mine && d.estado == "quiero" { regalo(d) }
                    }
                    .card(18)
                    if d.historial.count > 1 { chart(d) }
                    datos(d)
                    if !alts.isEmpty || d.padre == nil { otras(d, alts) }
                }
                .frame(maxWidth: 700).frame(maxWidth: .infinity)
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { editing = true } label: { Label("Editar", systemImage: "pencil") }
                        if d.url != nil { Button { Task { await s.revisar(d) } } label: { Label("Mirar el precio ahora", systemImage: "arrow.clockwise") } }
                        if d.estado != "conseguido" { Button { put(d, ["estado": "conseguido"]) } label: { Label("Conseguido", systemImage: "checkmark.seal") } }
                        if d.estado != "quiero" { Button { put(d, ["estado": "quiero"]) } label: { Label("Volver a quererlo", systemImage: "heart") } }
                        if d.estado != "descartado" { Button { put(d, ["estado": "descartado"]) } label: { Label("Descartar", systemImage: "archivebox") } }
                        Button(role: .destructive) { Haptic.warning(); deleting = true } label: { Label("Eliminar", systemImage: "trash") }
                    } label: { Image(systemName: "ellipsis") }
                }
            }
            .sheet(isPresented: $editing) { DeseoEditor(quien: d.dueno, original: d) }
            .sheet(isPresented: $adding) { DeseoEditor(quien: d.dueno, padre: d.id) }
            .alert("Avisar si baja de", isPresented: $target) {
                TextField("€", text: $text).keyboardType(.decimalPad)
                Button("Guardar") { put(d, ["precio_objetivo": Money.parse(text).map { $0 as Any } ?? NSNull()]) }
                Button("Cancelar", role: .cancel) {}
            }
            .confirmationDialog("¿Seguro que quieres eliminar «\(d.nombre)»?", isPresented: $deleting, titleVisibility: .visible) { Button("Eliminar", role: .destructive) { Task { await s.borrar(d); dismiss() } } } message: { Text("Se borra para los dos.") }
        } else { ContentUnavailableView("Este deseo ya no está", systemImage: "gift") }
    }

    private func put(_ d: Deseo, _ c: [String: Any]) { var x = c; x["id"] = d.id; Task { await s.guardar(x) } }

    @ViewBuilder private func regalo(_ d: Deseo) -> some View {
        if d.reservado == s.yo {
            Button { put(d, ["reservado_por": NSNull()]) } label: { Label("Lo regalas tú", systemImage: "checkmark").font(.headline).foregroundStyle(Color.income).frame(maxWidth: .infinity).padding(.vertical, 14).background(Color.income.opacity(0.16), in: Capsule()) }.buttonStyle(PressableStyle())
        } else if d.reservado == nil {
            Button { put(d, ["reservado_por": s.yo]) } label: { Label("Se lo regalo yo", systemImage: "gift.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14).background(Color.primary.opacity(0.09), in: Capsule()) }.buttonStyle(PressableStyle())
        }
    }

    private func chart(_ d: Deseo) -> some View {
        let pts = d.historial.compactMap { p -> (Date, Double)? in let f = String(p.fecha.prefix(10)); return (Day.date(f), p.precio) }
        let lo = pts.map(\.1).min() ?? 0, hi = pts.map(\.1).max() ?? 0
        return VStack(alignment: .leading, spacing: 12) {
            Text("Precio").font(.headline)
            Chart {
                ForEach(pts.indices, id: \.self) { i in
                    LineMark(x: .value("Día", pts[i].0), y: .value("€", pts[i].1)).interpolationMethod(.stepEnd).foregroundStyle(deseoColor).lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                }
                if let l = pts.last { PointMark(x: .value("Día", l.0), y: .value("€", l.1)).symbolSize(70).foregroundStyle(Color.primary) }
                if let o = d.objetivo { RuleMark(y: .value("Objetivo", o)).foregroundStyle(Color.income).lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4])) }
            }
            .chartYScale(domain: .automatic(includesZero: false)).frame(height: 150)
            HStack { mini("Mínimo", lo); mini("Máximo", hi); if let p = d.precio { mini("Ahora", p) } }
        }
        .card(18)
    }
    private func mini(_ t: String, _ v: Double) -> some View { VStack(alignment: .leading, spacing: 1) { Text(t).font(.caption).foregroundStyle(.secondary); Text(Money.eur(v)).font(.subheadline.weight(.bold)).monospacedDigit() }.frame(maxWidth: .infinity, alignment: .leading) }

    private func datos(_ d: Deseo) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { Text("Ganas").foregroundStyle(.secondary); Spacer(); Ganas(n: d.ganas, size: 19) { put(d, ["ganas": $0]) } }
            Divider()
            LabeledContent("Cuándo", value: d.cuandoTxt)
            Divider()
            Button { text = d.objetivo.map(Money.num) ?? ""; target = true } label: { LabeledContent("Avisar si baja de") { Text(d.objetivo.map(Money.eur) ?? "Poner precio").foregroundStyle(deseoColor) } }.foregroundStyle(Color.primary)
            if !d.opciones.isEmpty { Divider(); LabeledContent("Talla, color…", value: d.opciones) }
            if !d.porque.isEmpty { Divider(); Text(d.porque) }
            if !d.descripcion.isEmpty { Divider(); Text(d.descripcion).font(.subheadline).foregroundStyle(.secondary) }
        }
        .card(18)
    }

    private func otras(_ d: Deseo, _ l: [Deseo]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Otras opciones").font(.headline)
            ForEach(l) { o in
                NavigationLink(value: o.id) {
                    HStack(spacing: 12) {
                        DeseoPhoto(d: o).frame(width: 54, height: 54).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) { Text(o.nombre).font(.subheadline.weight(.semibold)).lineLimit(1); Text(o.tienda ?? o.dominio).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                        Spacer(minLength: 4)
                        Text(o.precio.map(Money.eur) ?? "—").font(.subheadline.weight(.bold)).monospacedDigit()
                    }
                    .foregroundStyle(Color.primary)
                }
            }
            Button { Haptic.tap(); adding = true } label: { Label("Añadir otra opción", systemImage: "plus").font(.subheadline.weight(.semibold)) }.tint(deseoColor)
        }
        .card(18)
    }
}

// MARK: - Añadir y editar

private struct DeseoEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var s = Deseos.shared
    @State var quien: String
    var original: Deseo? = nil
    var padre: String? = nil
    @State private var url = ""
    @State private var titulo = ""
    @State private var precio = ""
    @State private var ganas = 3
    @State private var cuando = "algun-dia"
    @State private var fecha = Date()
    @State private var categoria = ""
    @State private var opciones = ""
    @State private var porque = ""
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("Enlace de la tienda", text: $url).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                        PasteButton(payloadType: String.self) { l in Task { @MainActor in if let t = l.first { url = Deseo.enlace(t) ?? t } } }.labelStyle(.iconOnly).buttonBorderShape(.capsule).tint(deseoColor)
                    }
                    TextField(url.isEmpty ? "Nombre" : "Nombre (se rellena solo)", text: $titulo, axis: .vertical).lineLimit(1...3)
                    LabeledContent("Precio") { TextField(url.isEmpty ? "0,00" : "Automático", text: $precio).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                }
                if padre == nil {
                    Section {
                        if original == nil { Picker("Para", selection: $quien) { Text("Mí").tag(s.yo); Text(s.nombre(s.otro)).tag(s.otro) } }
                        HStack { Text("Ganas"); Spacer(); Ganas(n: ganas, size: 20) { ganas = $0 } }
                        Picker("Cuándo", selection: $cuando) { ForEach(Deseo.cuandos, id: \.id) { Text($0.name).tag($0.id) } }
                        if cuando == "fecha" { DatePicker("Fecha", selection: $fecha, displayedComponents: .date) }
                        Picker("Categoría", selection: $categoria) { Text("Sin categoría").tag(""); ForEach(Deseo.categorias, id: \.id) { Label($0.id, systemImage: $0.icon).tag($0.id) } }
                    }
                }
                Section {
                    TextField("Talla, color, modelo…", text: $opciones)
                    if padre == nil { TextField("Por qué lo quieres", text: $porque, axis: .vertical).lineLimit(2...5) }
                }
            }
            .navigationTitle(original != nil ? "Editar" : padre != nil ? "Otra opción" : "Nuevo deseo").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { if busy { ProgressView() } else { Button("Guardar") { save() }.bold().disabled(url.trimmingCharacters(in: .whitespaces).isEmpty && titulo.trimmingCharacters(in: .whitespaces).isEmpty) } }
            }
            .onAppear(perform: load)
        }
        .interactiveDismissDisabled(busy)
    }

    private func load() {
        guard let o = original else { return }
        url = o.url ?? ""; titulo = o.titulo; precio = o.precio.map(Money.num) ?? ""; ganas = o.ganas; cuando = o.cuando
        if let f = o.fecha { fecha = Day.date(String(f.prefix(10))) }
        categoria = o.categoria; opciones = o.opciones; porque = o.porque
    }

    private func save() {
        let link = Deseo.enlace(url) ?? ""
        var c: [String: Any] = ["url": link, "titulo": titulo.trimmingCharacters(in: .whitespacesAndNewlines), "opciones": opciones]
        if let o = original { c["id"] = o.id } else { c["dueno"] = quien }
        if let padre { c["padre"] = padre }
        else {
            c["ganas"] = ganas; c["cuando"] = cuando; c["categoria"] = categoria; c["porque"] = porque
            c["fecha"] = cuando == "fecha" ? Day.str(fecha) as Any : NSNull()
        }
        // el precio solo se manda si lo has cambiado: así el de la tienda se sigue actualizando
        let p = Money.parse(precio)
        if p != original?.precio && (p != nil || original != nil) { c["precio"] = p.map { $0 as Any } ?? NSNull() }
        busy = true
        Task {
            let ok = await s.guardar(c)
            busy = false
            if ok != nil { dismiss(); await s.seguir() }
        }
    }
}
