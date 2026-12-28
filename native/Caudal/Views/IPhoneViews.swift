import SwiftUI
import WidgetKit

/// los widgets con tus datos, para elegir
struct WidgetsGallery: View {
    @Environment(Store.self) private var store
    @State private var fondo = WFondo.noche

    var body: some View {
        let d = store.widgetData(), t = WTema(fondo, d.accent)
        let args = ProcessInfo.processInfo.arguments, page = args.firstIndex(of: "-wpage").flatMap { $0 + 1 < args.count ? Int(args[$0 + 1]) : nil } ?? 0
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if page == 0 { steps }
                Picker("Fondo", selection: $fondo.animation()) { Text("Noche").tag(WFondo.noche); Text("Negro").tag(WFondo.negro); Text("Color").tag(WFondo.color); Text("Claro").tag(WFondo.claro) }.pickerStyle(.segmented)
                if page <= 1 {
                    title("Todo"); box(nil, 354, t) { WTodo(d: d, t: t) }
                    title("Semana"); HStack(spacing: 14) { box(164, 164, t) { WSemana(d: d, t: t, size: .s) }; box(164, 164, t) { WAhorro(d: d, t: t, size: .s) } }
                }
                if page == 0 || page == 2 {
                    box(nil, 164, t) { WSemana(d: d, t: t, size: .m) }; box(nil, 354, t) { WSemana(d: d, t: t, size: .l) }
                    title("Ahorro"); box(nil, 164, t) { WAhorro(d: d, t: t, size: .m) }
                }
                if page == 0 || page == 3 {
                    title("Cuentas"); HStack(spacing: 14) { box(164, 164, t) { WCuentas(d: d, t: t, size: .s) }; box(164, 164, t) { WGastos(d: d, t: t, size: .s) } }
                    box(nil, 164, t) { WCuentas(d: d, t: t, size: .m) }; box(nil, 354, t) { WCuentas(d: d, t: t, size: .l) }
                }
                if page == 0 || page == 4 {
                    title("Gastos"); box(nil, 164, t) { WGastos(d: d, t: t, size: .m) }; box(nil, 354, t) { WGastos(d: d, t: t, size: .l) }
                    title("Inversiones"); box(nil, 164, t) { WInversiones(d: d, t: t, size: .m) }
                }
            }
            .frame(maxWidth: 372).frame(maxWidth: .infinity)
            .padding(16)
        }
        .appBackground()
        .navigationTitle("Widgets")
        .onAppear { store.updateWidgets(); if args.contains("-wcolor") { fondo = .color } else if args.contains("-wclaro") { fondo = .claro } else if args.contains("-wnegro") { fondo = .negro } }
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
    private func title(_ t: String) -> some View { Text(t).font(.headline).padding(.top, 4) }
    private func box<C: View>(_ w: CGFloat?, _ h: CGFloat, _ t: WTema, @ViewBuilder _ c: () -> C) -> some View {
        c().padding(16).frame(width: w, height: h).frame(maxWidth: w == nil ? .infinity : nil)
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
