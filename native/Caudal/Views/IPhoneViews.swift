import SwiftUI
import WidgetKit

/// los widgets con tus datos; el fondo y el color de cada uno se eligen aquí
struct WidgetsGallery: View {
    @Environment(Store.self) private var store
    static let colors: [(name: String, hex: String)] = [("El de la app", ""), ("Rosa", "#F2AFCB"), ("Menta", "#86DDB4"), ("Cielo", "#8CC2FF"), ("Lavanda", "#BFAEFF"), ("Melocotón", "#FFA983"), ("Oro", "#F6C850"), ("Rojo", "#FF8A80"), ("Blanco", "#F2F2F4")]
    static let fondos: [(name: String, id: String)] = [("Noche", "noche"), ("Negro", "negro"), ("De color", "color"), ("Claro", "claro")]

    var body: some View {
        let d = store.widgetData()
        let args = ProcessInfo.processInfo.arguments, page = args.firstIndex(of: "-wpage").flatMap { $0 + 1 < args.count ? Int(args[$0 + 1]) : nil } ?? 0
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if page == 0 { steps }
                if page <= 1 {
                    title("Todo", "todo"); box("todo", nil, 354, d) { WTodo(d: d, t: $0) }
                    title("Semana", "semana"); box("semana", 164, 164, d) { WSemana(d: d, t: $0, size: .s) }
                }
                if page == 0 || page == 2 {
                    box("semana", nil, 164, d) { WSemana(d: d, t: $0, size: .m) }; box("semana", nil, 354, d) { WSemana(d: d, t: $0, size: .l) }
                    title("Ahorro", "ahorro"); box("ahorro", 164, 164, d) { WAhorro(d: d, t: $0, size: .s) }; box("ahorro", nil, 164, d) { WAhorro(d: d, t: $0, size: .m) }
                }
                if page == 0 || page == 3 {
                    title("Cuentas", "cuentas"); box("cuentas", 164, 164, d) { WCuentas(d: d, t: $0, size: .s) }
                    box("cuentas", nil, 164, d) { WCuentas(d: d, t: $0, size: .m) }; box("cuentas", nil, 354, d) { WCuentas(d: d, t: $0, size: .l) }
                }
                if page == 0 || page == 4 {
                    title("Gastos", "gastos"); box("gastos", 164, 164, d) { WGastos(d: d, t: $0, size: .s) }
                    box("gastos", nil, 164, d) { WGastos(d: d, t: $0, size: .m) }; box("gastos", nil, 354, d) { WGastos(d: d, t: $0, size: .l) }
                    title("Inversiones", "inversiones"); box("inversiones", nil, 164, d) { WInversiones(d: d, t: $0, size: .m) }
                }
            }
            .frame(maxWidth: 372).frame(maxWidth: .infinity)
            .padding(16)
        }
        .appBackground()
        .navigationTitle("Widgets")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(Self.fondos, id: \.id) { f in Button(f.name) { all { $0.fondo = f.id } } }
                    Menu("Color") { ForEach(Self.colors, id: \.hex) { c in Button(c.name) { all { $0.color = c.hex } } } }
                } label: { Text("Todos") }
            }
        }
        .onAppear {
            store.updateWidgets()
            if args.contains("-wcolor") { all { $0.fondo = "color" } } else if args.contains("-wclaro") { all { $0.fondo = "claro" } } else if args.contains("-wpage") { store.state.settings.widgets = [:] }
        }
    }

    private static let kinds = ["todo", "semana", "ahorro", "cuentas", "gastos", "inversiones"]
    private func all(_ f: (inout WLook) -> Void) { Haptic.select(); withAnimation(Motion.layout) { for k in Self.kinds { set(k, f) } } }
    private func set(_ k: String, _ f: (inout WLook) -> Void) { var l = store.state.settings.widgets[k] ?? WLook(); f(&l); store.state.settings.widgets[k] = l }
    private func look<V: Hashable>(_ k: String, _ p: WritableKeyPath<WLook, V>) -> Binding<V> {
        Binding(get: { (store.state.settings.widgets[k] ?? WLook())[keyPath: p] }, set: { v in Haptic.select(); withAnimation(Motion.layout) { set(k) { $0[keyPath: p] = v } } })
    }

    private var steps: some View {
        HStack(spacing: 12) {
            Image(systemName: store.widgetSyncFailed ? "xmark.icloud.fill" : store.widgetSync != nil ? "checkmark.icloud.fill" : "icloud.fill")
                .font(.title2).foregroundStyle(store.widgetSyncFailed ? Color.red : store.widgetSync != nil ? Color.green : Color.secondary)
                .contentTransition(.symbolEffect(.replace))
            VStack(alignment: .leading, spacing: 2) {
                Text("Servidor de casa").font(.subheadline.weight(.semibold))
                Text(store.widgetSyncFailed ? "No llega · ¿Tailscale encendido?" : store.widgetSync.map { "Enviado a las " + Day.time($0) } ?? "Enviando…").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Enviar") { Haptic.tap(); store.updateWidgets() }.buttonStyle(.bordered)
        }
        .card()
    }
    private func title(_ t: String, _ k: String) -> some View {
        HStack {
            Text(t).font(.title3.weight(.bold))
            Spacer()
            Menu {
                Picker("Fondo", selection: look(k, \.fondo)) { ForEach(Self.fondos, id: \.id) { Text($0.name).tag($0.id) } }
                Menu("Color") { Picker("Color", selection: look(k, \.color)) { ForEach(Self.colors, id: \.hex) { Text($0.name).tag($0.hex) } } }
                Toggle("Ocultar importes", isOn: look(k, \.hide))
            } label: { Image(systemName: "paintbrush.fill").font(.subheadline.weight(.bold)).frame(width: 40, height: 40).contentShape(Rectangle()) }
                .accessibilityLabel("Aspecto de \(t)")
        }
        .padding(.top, 6)
    }
    private func box<C: View>(_ k: String, _ w: CGFloat?, _ h: CGFloat, _ d: WidgetData, @ViewBuilder _ c: (WTema) -> C) -> some View {
        let t = WTema(k, d)
        return c(t).padding(16).frame(width: w, height: h).frame(maxWidth: w == nil ? .infinity : nil)
            .background(t.bg).clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Color.primary.opacity(0.1)))
    }
}

/// gastos que se apuntan solos: con las notificaciones de Revolut o al pagar con Apple Pay (automatizaciones de Atajos)
struct AutoExpensesView: View {
    @Environment(Store.self) private var store
    @State private var vistos = AvisosVistos.lista
    @State private var askClear = false
    @State private var applePay = false

    var body: some View {
        let auto = store.state.txs.filter { $0.note.hasPrefix("Apuntado solo") }.sorted { $0.sortKey > $1.sortKey }
        List {
            Section("Con los avisos de Revolut") {
                step(1, "Atajos → «+» → añade la automatización «Notificación» y elige Revolut")
                step(2, "Añade la acción «Apuntar aviso de Revolut»")
                step(3, "En Mensaje pon la variable «Mensaje» de la notificación, y en Título, «Título»")
                step(4, "Activa «Ejecutar inmediatamente» y guarda")
            }
            Section {
                DisclosureGroup("Solo con Apple Pay", isExpanded: $applePay) {
                    step(1, "Atajos → «+» → automatización «Transacción» y marca tus tarjetas")
                    step(2, "Añade la acción «Apuntar gasto en Caudal»")
                    step(3, "Pon Importe, Comercio y Tarjeta en su campo")
                }
            }
            if !vistos.isEmpty {
                Section("Avisos recibidos") {
                    ForEach(vistos.prefix(15)) { v in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(v.resultado).font(.subheadline.weight(.semibold))
                                .foregroundStyle(v.resultado == "Sin entender" ? Color.orange : Color.primary)
                            Text(v.texto).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                            Text(Day.header(Day.str(v.fecha)) + " · " + Day.time(v.fecha)).font(.caption2).foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 2)
                    }
                    Button("Vaciar avisos", role: .destructive) { Haptic.warning(); askClear = true }
                }
            }
            Section("Apuntados solos") {
                if auto.isEmpty { Text("Ninguno todavía").foregroundStyle(.secondary) }
                ForEach(auto.prefix(30)) { t in TxRow(tx: t, showDate: true) }
            }
        }
        .navigationTitle("Gastos automáticos")
        .onAppear { vistos = AvisosVistos.lista }
        .onChange(of: store.state.txs.count) { _, _ in vistos = AvisosVistos.lista }
        .confirmationDialog("¿Seguro que quieres vaciar los avisos?", isPresented: $askClear, titleVisibility: .visible) {
            Button("Vaciar", role: .destructive) { AvisosVistos.lista = []; withAnimation { vistos = [] } }
        } message: { Text("Los movimientos apuntados se quedan.") }
    }
    private func step(_ n: Int, _ t: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(n)").font(.headline).foregroundStyle(.black).frame(width: 28, height: 28).background(Color.appAccent, in: Circle())
            Text(t).font(.subheadline)
        }
        .padding(.vertical, 2)
    }
}
