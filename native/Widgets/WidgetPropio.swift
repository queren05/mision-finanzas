import WidgetKit
import SwiftUI
import AppIntents

enum OpQue: String, AppEnum {
    case semana, ahorro, cuentas, gastos, inversiones
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Contenido"
    static var caseDisplayRepresentations: [OpQue: DisplayRepresentation] = [
        .semana: "Esta semana", .ahorro: "Ahorro", .cuentas: "Cuentas", .gastos: "Gastos del mes", .inversiones: "Inversiones"]
}
enum OpComo: String, AppEnum {
    case anillo, barras, numero
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Estilo"
    static var caseDisplayRepresentations: [OpComo: DisplayRepresentation] = [.anillo: "Anillo", .barras: "Barras", .numero: "Número"]
}
enum OpFondo: String, AppEnum {
    case oscuro, color, claro
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Fondo"
    static var caseDisplayRepresentations: [OpFondo: DisplayRepresentation] = [.oscuro: "Oscuro", .color: "De color", .claro: "Claro"]
}
enum OpColor: String, AppEnum {
    case app, rosa, menta, cielo, lavanda, melocoton, oro
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Color"
    static var caseDisplayRepresentations: [OpColor: DisplayRepresentation] = [
        .app: "El de la app", .rosa: "Rosa", .menta: "Menta", .cielo: "Cielo", .lavanda: "Lavanda", .melocoton: "Melocotón", .oro: "Oro"]
    var hex: String? {
        switch self {
        case .app: nil
        case .rosa: "#F2AFCB"
        case .menta: "#86DDB4"
        case .cielo: "#8CC2FF"
        case .lavanda: "#BFAEFF"
        case .melocoton: "#FFA983"
        case .oro: "#F6C850"
        }
    }
}

struct OpcionesWidget: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Caudal a medida"
    static var description = IntentDescription("Elige qué enseña el widget y cómo se ve.")
    @Parameter(title: "Contenido", default: .semana) var que: OpQue
    @Parameter(title: "Estilo", default: .anillo) var como: OpComo
    @Parameter(title: "Fondo", default: .oscuro) var fondo: OpFondo
    @Parameter(title: "Color", default: .app) var color: OpColor
    @Parameter(title: "Ocultar importes", default: false) var ocultar: Bool
}

struct EntradaPropia: TimelineEntry { var date: Date; var data: WidgetData?; var op: OpcionesWidget }

struct ProveedorPropio: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> EntradaPropia { EntradaPropia(date: Date(), data: .sample, op: OpcionesWidget()) }
    func snapshot(for op: OpcionesWidget, in context: Context) async -> EntradaPropia {
        if context.isPreview { return EntradaPropia(date: Date(), data: WidgetData.cached() ?? .sample, op: op) }
        return EntradaPropia(date: Date(), data: await WidgetData.fetch() ?? .sample, op: op)
    }
    func timeline(for op: OpcionesWidget, in context: Context) async -> Timeline<EntradaPropia> {
        Timeline(entries: [EntradaPropia(date: Date(), data: await WidgetData.fetch(), op: op)], policy: .after(Date().addingTimeInterval(900)))
    }
}

struct CustomWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "propio", intent: OpcionesWidget.self, provider: ProveedorPropio()) { VistaPropia(e: $0) }
            .configurationDisplayName("A medida")
            .description("Tú eliges qué enseña, el estilo y los colores.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct VistaPropia: View {
    @Environment(\.widgetFamily) private var family
    var e: EntradaPropia
    var body: some View {
        let tema = WTema(WFondo(rawValue: e.op.fondo.rawValue) ?? .oscuro, e.op.color.hex ?? e.data?.accent ?? "#F2AFCB")
        let que = WQue(rawValue: e.op.que.rawValue) ?? .semana
        Group {
            if let d = e.data {
                WPropio(d: d, que: que, como: WComo(rawValue: e.op.como.rawValue) ?? .anillo, tema: tema, ocultar: e.op.ocultar, ancho: family == .systemMedium)
            } else {
                VStack(spacing: 8) { Marca(size: 40, ink: tema.fuerte, coin: tema.moneda); Text("Abre Caudal").font(.caption.weight(.semibold)).foregroundStyle(tema.ink) }
            }
        }
        .widgetURL(enlace(que))
        .containerBackground(for: .widget) { tema.bg }
    }
    private func enlace(_ q: WQue) -> URL {
        switch q {
        case .gastos: WLink.tab("txs")
        case .inversiones: WLink.tab("invest")
        case .semana, .ahorro: WLink.tab("plan")
        case .cuentas: WLink.tab("home")
        }
    }
}
