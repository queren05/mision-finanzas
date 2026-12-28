import WidgetKit
import SwiftUI

// Sin «Editar widget»: con la firma de KSign, los widgets configurables no llegan ni a pedir los datos.
// El aspecto se elige en la app (Más → Widgets) y llega con los datos.

struct Entrada: TimelineEntry { var date: Date; var data: WidgetData? }

struct Proveedor: TimelineProvider {
    func placeholder(in context: Context) -> Entrada { Entrada(date: Date(), data: .sample) }
    func getSnapshot(in context: Context, completion: @escaping (Entrada) -> Void) {
        if context.isPreview { completion(Entrada(date: Date(), data: WidgetData.cached() ?? .sample)); return }
        Task { completion(Entrada(date: Date(), data: await WidgetData.fetch() ?? .sample)) }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entrada>) -> Void) {
        Task {
            let d = await WidgetData.fetch()
            // sin datos se vuelve a probar enseguida
            completion(Timeline(entries: [Entrada(date: Date(), data: d)], policy: .after(Date().addingTimeInterval(d == nil ? 120 : 900))))
        }
    }
}

/// elige el tamaño, pone el fondo y el enlace; sin datos lo dice
struct Marco<C: View>: View {
    @Environment(\.widgetFamily) private var family
    var e: Entrada
    var kind: String
    var url: URL
    @ViewBuilder var content: (WidgetData, WTema, WTam) -> C
    var body: some View {
        let t = WTema(kind, e.data)
        Group {
            if let d = e.data { content(d, t, family == .systemSmall ? .s : family == .systemMedium ? .m : .l).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) }
            else { VStack(spacing: 8) { Marca(size: 40, ink: t.main, coin: t.ink); Text("Sin conexión").font(.caption.weight(.semibold)).foregroundStyle(t.ink) } }
        }
        .widgetURL(url)
        .containerBackground(for: .widget) { t.bg }
    }
}

struct SemanaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "w.semana", provider: Proveedor()) { SemanaVista(e: $0) }
            .configurationDisplayName("Semana").description("Lo que te queda y lo que has gastado cada día.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}
struct SemanaVista: View {
    @Environment(\.widgetFamily) private var family
    var e: Entrada
    var body: some View {
        let d = e.data ?? WidgetData(), b = d.weekBudget ?? 0, left = b - (d.weekSpent ?? 0), v = b > 0 ? max(0, min(1, left / b)) : 0
        let hide = WTema("semana", e.data).hide
        let eur: (Double) -> String = { hide ? "•••" : WMoney.whole($0) }
        switch family {
        case .accessoryInline:
            Text(left < 0 ? "Te has pasado \(eur(-left))" : "Quedan \(eur(left)) · \(eur(d.perDay ?? 0)) al día").containerBackground(for: .widget) { Color.clear }
        case .accessoryCircular:
            Gauge(value: v) { Text("€") } currentValueLabel: { Text(hide ? "•" : "\(Int(left.rounded()))") }.gaugeStyle(.accessoryCircularCapacity).containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 3) {
                Text(left < 0 ? "Te has pasado \(eur(-left))" : "Quedan \(eur(left))").font(.headline).widgetAccentable().lineLimit(1).minimumScaleFactor(0.7)
                ProgressView(value: v)
                Text("Hoy \(eur(d.today ?? 0)) · \(eur(d.perDay ?? 0)) al día").font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
            }
            .containerBackground(for: .widget) { Color.clear }
        default: Marco(e: e, kind: "semana", url: WLink.tab("plan")) { WSemana(d: $0, t: $1, size: $2) }
        }
    }
}

struct TodoWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "w.todo", provider: Proveedor()) { e in Marco(e: e, kind: "todo", url: WLink.tab("home")) { d, t, _ in WTodo(d: d, t: t) } }
            .configurationDisplayName("Todo").description("Semana, ahorro, gastos del mes, últimos movimientos y próximo cargo.").supportedFamilies([.systemLarge])
    }
}
struct AhorroWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "w.ahorro", provider: Proveedor()) { e in Marco(e: e, kind: "ahorro", url: WLink.tab("plan")) { WAhorro(d: $0, t: $1, size: $2) } }
            .configurationDisplayName("Ahorro").description("Lo guardado este mes y en el año.").supportedFamilies([.systemSmall, .systemMedium])
    }
}
struct CuentasWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "w.cuentas", provider: Proveedor()) { e in Marco(e: e, kind: "cuentas", url: WLink.tab("home")) { WCuentas(d: $0, t: $1, size: $2) } }
            .configurationDisplayName("Cuentas").description("Todo tu dinero, cuenta a cuenta, y cómo va.").supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
struct GastosWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "w.gastos", provider: Proveedor()) { e in Marco(e: e, kind: "gastos", url: WLink.tab("txs")) { WGastos(d: $0, t: $1, size: $2) } }
            .configurationDisplayName("Gastos").description("En qué se va el mes y los próximos cargos.").supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
struct InversionesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "w.inversiones", provider: Proveedor()) { e in Marco(e: e, kind: "inversiones", url: WLink.tab("invest")) { WInversiones(d: $0, t: $1, size: $2) } }
            .configurationDisplayName("Inversiones").description("Lo que valen y cómo van hoy.").supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct CaudalWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodoWidget()
        SemanaWidget()
        AhorroWidget()
        CuentasWidget()
        GastosWidget()
        InversionesWidget()
    }
}
