import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Lo que se puede elegir en «Editar widget»

enum OpFondo: String, AppEnum {
    case noche, negro, color, claro
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Fondo"
    static var caseDisplayRepresentations: [OpFondo: DisplayRepresentation] = [.noche: "Noche", .negro: "Negro", .color: "De color", .claro: "Claro"]
}
enum OpColor: String, AppEnum {
    case app, rosa, menta, cielo, lavanda, melocoton, oro, rojo, blanco
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Color"
    static var caseDisplayRepresentations: [OpColor: DisplayRepresentation] = [
        .app: "El de la app", .rosa: "Rosa", .menta: "Menta", .cielo: "Cielo", .lavanda: "Lavanda", .melocoton: "Melocotón", .oro: "Oro", .rojo: "Rojo", .blanco: "Blanco"]
    var hex: String? {
        switch self {
        case .app: nil
        case .rosa: "#F2AFCB"
        case .menta: "#86DDB4"
        case .cielo: "#8CC2FF"
        case .lavanda: "#BFAEFF"
        case .melocoton: "#FFA983"
        case .oro: "#F6C850"
        case .rojo: "#FF8A80"
        case .blanco: "#F2F2F4"
        }
    }
}

struct OpcionesWidget: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Aspecto"
    static var description = IntentDescription("Colores del widget.")
    @Parameter(title: "Fondo", default: .noche) var fondo: OpFondo
    @Parameter(title: "Color", default: .app) var color: OpColor
    @Parameter(title: "Ocultar importes", default: false) var ocultar: Bool
}

// MARK: - Datos

struct Entrada: TimelineEntry { var date: Date; var data: WidgetData?; var op: OpcionesWidget }

struct Proveedor: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Entrada { Entrada(date: Date(), data: .sample, op: OpcionesWidget()) }
    func snapshot(for op: OpcionesWidget, in context: Context) async -> Entrada {
        if context.isPreview { return Entrada(date: Date(), data: WidgetData.cached() ?? .sample, op: op) }
        return Entrada(date: Date(), data: await WidgetData.fetch() ?? .sample, op: op)
    }
    func timeline(for op: OpcionesWidget, in context: Context) async -> Timeline<Entrada> {
        Timeline(entries: [Entrada(date: Date(), data: await WidgetData.fetch(), op: op)], policy: .after(Date().addingTimeInterval(900)))
    }
}

/// elige el tamaño, pone el fondo y el enlace; sin datos lo dice
struct Marco<C: View>: View {
    @Environment(\.widgetFamily) private var family
    var e: Entrada
    var url: URL
    @ViewBuilder var content: (WidgetData, WTema, WTam) -> C
    var body: some View {
        let t = WTema(WFondo(rawValue: e.op.fondo.rawValue) ?? .noche, e.op.color.hex ?? e.data?.accent ?? "#F2AFCB", hide: e.op.ocultar)
        Group {
            if let d = e.data { content(d, t, family == .systemSmall ? .s : family == .systemMedium ? .m : .l).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) }
            else { VStack(spacing: 8) { Marca(size: 40, ink: t.main, coin: t.ink); Text("Abre Caudal").font(.caption.weight(.semibold)).foregroundStyle(t.ink) } }
        }
        .widgetURL(url)
        .containerBackground(for: .widget) { t.bg }
    }
}

// MARK: - Widgets

struct SemanaWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "disponible", intent: OpcionesWidget.self, provider: Proveedor()) { SemanaVista(e: $0) }
            .configurationDisplayName("Semana").description("Lo que te queda y lo que has gastado cada día.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}
struct SemanaVista: View {
    @Environment(\.widgetFamily) private var family
    var e: Entrada
    var body: some View {
        let d = e.data ?? WidgetData(), b = d.weekBudget ?? 0, left = b - (d.weekSpent ?? 0), v = b > 0 ? max(0, min(1, left / b)) : 0
        let eur: (Double) -> String = { e.op.ocultar ? "•••" : WMoney.whole($0) }
        switch family {
        case .accessoryInline:
            Text(left < 0 ? "Te has pasado \(eur(-left))" : "Quedan \(eur(left)) · \(eur(d.perDay ?? 0)) al día").containerBackground(for: .widget) { Color.clear }
        case .accessoryCircular:
            Gauge(value: v) { Text("€") } currentValueLabel: { Text(e.op.ocultar ? "•" : "\(Int(left.rounded()))") }.gaugeStyle(.accessoryCircularCapacity).containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 3) {
                Text(left < 0 ? "Te has pasado \(eur(-left))" : "Quedan \(eur(left))").font(.headline).widgetAccentable().lineLimit(1).minimumScaleFactor(0.7)
                ProgressView(value: v)
                Text("Hoy \(eur(d.today ?? 0)) · \(eur(d.perDay ?? 0)) al día").font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
            }
            .containerBackground(for: .widget) { Color.clear }
        default: Marco(e: e, url: WLink.tab("plan")) { WSemana(d: $0, t: $1, size: $2) }
        }
    }
}

struct TodoWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "todo", intent: OpcionesWidget.self, provider: Proveedor()) { e in Marco(e: e, url: WLink.tab("home")) { d, t, _ in WTodo(d: d, t: t) } }
            .configurationDisplayName("Todo").description("Semana, ahorro, gastos del mes, últimos movimientos y próximo cargo.").supportedFamilies([.systemLarge])
    }
}
struct AhorroWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ahorro", intent: OpcionesWidget.self, provider: Proveedor()) { e in Marco(e: e, url: WLink.tab("plan")) { WAhorro(d: $0, t: $1, size: $2) } }
            .configurationDisplayName("Ahorro").description("Lo guardado este mes y en el año.").supportedFamilies([.systemSmall, .systemMedium])
    }
}
struct CuentasWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "saldo", intent: OpcionesWidget.self, provider: Proveedor()) { e in Marco(e: e, url: WLink.tab("home")) { WCuentas(d: $0, t: $1, size: $2) } }
            .configurationDisplayName("Cuentas").description("Todo tu dinero, cuenta a cuenta, y cómo va.").supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
struct GastosWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "gastos", intent: OpcionesWidget.self, provider: Proveedor()) { e in Marco(e: e, url: WLink.tab("txs")) { WGastos(d: $0, t: $1, size: $2) } }
            .configurationDisplayName("Gastos").description("En qué se va el mes y los próximos cargos.").supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
struct InversionesWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "inversiones", intent: OpcionesWidget.self, provider: Proveedor()) { e in Marco(e: e, url: WLink.tab("invest")) { WInversiones(d: $0, t: $1, size: $2) } }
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
