import SwiftUI
import WidgetKit

/// cómo se ven los widgets con tus datos y cómo ponerlos
struct WidgetsGallery: View {
    @Environment(Store.self) private var store
    var body: some View {
        let d = store.widgetData()
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                steps
                title("A medida")
                HStack(spacing: 14) {
                    propio(.oscuro, "#F2AFCB") { WPropio(d: d, tema: $0) }
                    propio(.color, d.accent) { WPropio(d: d, como: .barras, tema: $0) }
                }
                HStack(spacing: 14) {
                    propio(.color, "#86DDB4") { WPropio(d: d, que: .ahorro, como: .numero, tema: $0) }
                    propio(.claro, "#EC5F97") { WPropio(d: d, que: .ahorro, tema: $0) }
                }
                propio(.oscuro, "#8CC2FF", ancho: true) { WPropio(d: d, que: .semana, tema: $0, ancho: true) }
                title("Disponible hoy")
                HStack(spacing: 14) { box(small: true, d) { WAllowanceSmall(d: d) }; Spacer() }
                box(d) { WAllowanceMedium(d: d) }
                title("Cuentas")
                HStack(spacing: 14) { box(small: true, d) { WBalanceSmall(d: d) }; box(small: true, d) { WSpentSmall(d: d) } }
                box(d) { WAccounts(d: d) }
                title("Gastos del mes")
                box(d) { WSpentMedium(d: d) }
                title("Inversiones")
                HStack(spacing: 14) { box(small: true, d) { WInvest(d: d, showList: false) }; Spacer() }
                box(d) { WInvest(d: d) }
                title("Grande")
                box(height: 360, d) { WLarge(d: d) }
            }
            .padding(16)
        }
        .appBackground()
        .navigationTitle("Widgets")
        .onAppear { store.updateWidgets() }
    }

    private var steps: some View {
        HStack(spacing: 12) {
            Image(systemName: store.widgetSyncFailed ? "xmark.icloud.fill" : store.widgetSync != nil ? "checkmark.icloud.fill" : "icloud.fill")
                .font(.title2).foregroundStyle(store.widgetSyncFailed ? Color.red : store.widgetSync != nil ? Color.green : Color.secondary)
                .contentTransition(.symbolEffect(.replace))
            VStack(alignment: .leading, spacing: 2) {
                Text("Servidor de casa").font(.subheadline.weight(.semibold))
                Text(store.widgetSyncFailed ? "No llega · ¿Tailscale encendido?" : store.widgetSync.map { "Enviado a las " + Day.time($0) } ?? "Enviando…")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Enviar") { Haptic.tap(); store.updateWidgets() }.buttonStyle(.bordered)
        }
        .card()
    }
    private func title(_ t: String) -> some View { Text(t).font(.headline).padding(.top, 4) }
    private func propio<C: View>(_ f: WFondo, _ hex: String, ancho: Bool = false, @ViewBuilder _ c: (WTema) -> C) -> some View {
        let t = WTema(f, hex)
        return c(t).padding(16)
            .frame(width: ancho ? nil : 158, height: 158).frame(maxWidth: ancho ? .infinity : nil)
            .background(t.bg, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
    private func box<C: View>(small: Bool = false, height: CGFloat = 158, _ d: WidgetData, @ViewBuilder _ c: () -> C) -> some View {
        c().padding(16)
            .foregroundStyle(.white)
            .fontDesign(.rounded)
            .frame(width: small ? 158 : nil, height: small ? 158 : height)
            .frame(maxWidth: small ? nil : .infinity)
            .background(WBackground(accent: d.accent))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(.white.opacity(0.08)))
            .environment(\.colorScheme, .dark)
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
