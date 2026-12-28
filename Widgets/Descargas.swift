import WidgetKit
import SwiftUI
import AppIntents

struct EntradaD: TimelineEntry { var date: Date; var d: Estado?; var m: Memoria }

struct TocaDescargas: AppIntent {
    static var title: LocalizedStringResource = "Descargas del servidor"
    static var isDiscoverable = false
    @Parameter(title: "Qué") var que: String
    init() {}
    init(_ o: OrdenD) { que = o.rawValue }
    func perform() async throws -> some IntentResult {
        var m = Memoria.lee("descargas")
        switch OrdenD(rawValue: que) {
        case .atras: m.pag = max(0, m.pag - 1); m.guarda("descargas")
        case .adelante: m.pag += 1; m.guarda("descargas")
        case .refresca: await Enlace.lee()
        case .pause, .resume:
            m.a = que; m.at = Date().timeIntervalSince1970; m.guarda("descargas")
            _ = await Enlace.manda("@descargas", que)
            // hasta unos 15 s mirando si ha hecho efecto; mientras, el widget ya dice «Pausando»
            for i in 0..<5 {
                if i == 1 { WidgetCenter.shared.reloadTimelines(ofKind: "descargas") }
                if i > 0 { try? await Task.sleep(for: .seconds(3.2)) }
                await Enlace.lee()
                if Lienzo(ahora: Date(), d: Estado.guardado(), m: m).orden == nil { break }
            }
        case nil: break
        }
        return .result()
    }
}

struct LineaD: TimelineProvider {
    private static let ejemplo = Estado(Data(#"{"t":4102444800,"dl":[["Dune",64,"baja",4,"Peli · 2021"],["Metrópolis",30,"turno",-1,"Peli · 1927"]],"dln":2,"baja":"11.7 MB/s","pausa":0,"libre":343,"limpiar":1100}"#.utf8))
    func placeholder(in c: Context) -> EntradaD { EntradaD(date: Date(), d: LineaD.ejemplo, m: Memoria()) }
    func getSnapshot(in c: Context, completion: @escaping (EntradaD) -> Void) {
        if c.isPreview { completion(EntradaD(date: Date(), d: Estado.guardado() ?? LineaD.ejemplo, m: Memoria())); return }
        Task { await Enlace.lee(); completion(EntradaD(date: Date(), d: Estado.guardado(), m: Memoria.lee("descargas"))) }
    }
    func getTimeline(in c: Context, completion: @escaping (Timeline<EntradaD>) -> Void) {
        Task {
            var m = Memoria.lee("descargas"); let hoy = Date().timeIntervalSince1970
            // justo tras una orden ya lee el propio boton: aqui solo se redibuja
            if m.a == nil || hoy - m.at > 16 { await Avisador.recoge(); await Enlace.lee() }
            let d = Estado.guardado()
            // con datos nuevos se vuelve a la primera pagina
            if let t = d?.t, t != m.pagT { if m.pagT != 0 && t - m.pagT > 60 { m.pag = 0 }; m.pagT = t; m.guarda("descargas") }
            var f = [hoy]
            if m.a != nil { f += [m.at + Lienzo.respuesta + 0.5, m.at + Lienzo.nota + 1] }
            if let t = d?.t { f.append(t + Lienzo.viejo + 1); f.append(t + 3600); f.append(t + 7200) }
            completion(Timeline(entries: f.filter { $0 >= hoy }.sorted().map { EntradaD(date: Date(timeIntervalSince1970: $0), d: d, m: m) }, policy: .after(Date().addingTimeInterval(15 * 60))))
        }
    }
}

struct VistaD: View {
    @Environment(\.widgetFamily) private var f
    var e: EntradaD
    var body: some View {
        let c = Lienzo(ahora: e.date, d: e.d, m: e.m)
        Group {
            switch f {
            case .accessoryCircular: WDescargasBloqueo(c: c, tam: .redondo)
            case .accessoryRectangular: WDescargasBloqueo(c: c, tam: .ancho)
            case .accessoryInline: WDescargasBloqueo(c: c, tam: .linea)
            case .systemSmall: WDescargasVista(c: c, tam: .s)
            case .systemMedium: WDescargasVista(c: c, tam: .m)
            default: WDescargasVista(c: c, tam: .l)
            }
        }
        .containerBackground(WC.fondo, for: .widget)
        // en el pequeño no hay enlaces: si lo que enseña es «Pedir algo», eso es lo que abre
        .widgetURL(URL(string: f == .systemSmall && c.lista.isEmpty && c.d?.pausa != true ? "querenserver://pedir" : "querenserver://descargas"))
    }
}

struct WDescargas: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "descargas", provider: LineaD()) { VistaD(e: $0) }
            .configurationDisplayName("Descargas del servidor").description("Lo que se está bajando, por peli o serie, con botón de pausar.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline]).contentMarginsDisabled()
    }
}
