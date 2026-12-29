import WidgetKit
import SwiftUI
import AppIntents

struct EntradaM: TimelineEntry { var date: Date; var d: Estado?; var m: Ordenes; var umbral = 95 }

struct TocaServidor: AppIntent {
    static var title: LocalizedStringResource = "Servidor de casa"
    static var isDiscoverable = false
    @Parameter(title: "Widget") var w: String
    @Parameter(title: "Qué") var a: String
    @Parameter(title: "Cuál") var n: String
    init() {}
    init(_ w: String, _ a: String, _ n: String) { self.w = w; self.a = a; self.n = n }
    func perform() async throws -> some IntentResult {
        var m = Ordenes.lee(w); let hoy = Date().timeIntervalSince1970
        m.toque = hoy
        switch a {
        case "refresca": await Enlace.lee(); m.toque = Date().timeIntervalSince1970; m.guarda(w)
        case "atras": m.pag = max(0, m.pag - 1); m.guarda(w)
        case "adelante": m.pag += 1; m.guarda(w)
        case "abre": m.abierta.toggle(); m.pag = 0; m.guarda(w)
        case "stop", "start", "restart", "approve", "decline":
            let peticion = a == "approve" || a == "decline", id = Int(n)
            if peticion && id == nil || a == "stop" && siempreEncendidos.contains(n) { return .result() }
            // parar pide un segundo toque en 20 segundos; el primero no envia nada
            if a == "stop", m.seguro != n || m.hasta <= hoy { m.seguro = n; m.hasta = hoy + Mesa.seguro; m.guarda(w); return .result() }
            m.seguro = nil
            m.pend = m.pend.filter { hoy - $0.value.at < Mesa.nota }
            m.pend[n] = Pendiente(a: a, at: hoy, era: Estado.guardado()?.s.first { $0.n == n }?.desde ?? 0); m.guarda(w)
            _ = peticion ? await Enlace.manda("@peticion", a, id: id) : await Enlace.manda(n, a)
            // hasta unos 15 s mirando si ha hecho efecto; mientras, el widget ya dice «Reiniciando»
            for i in 0..<5 {
                if i == 1 { WidgetCenter.shared.reloadTimelines(ofKind: w) }
                if i > 0 { try? await Task.sleep(for: .seconds(3.2)) }
                await Enlace.lee()
                let d = Estado.guardado()
                if peticion ? !(d?.pet ?? []).contains(where: { $0.id == id }) : Mesa(ahora: Date(), d: d, m: m).orden(n) == nil { break }
            }
        default: break
        }
        return .result()
    }
}

enum Linea {
    static let ejemplo = Estado(Data(#"{"t":4102444800,"boot":4101000000,"cpu":9,"mem":48,"temp":47,"disk":[["Sistema",41],["Storage",88]],"hist":[4,3,3,2,2,2,3,5,8,11,9,8,12,20,16,10,8,7,14,35,41,28,11,9],"s":[["jellyfin",1,4102000000],["radarr",1,4102000000],["sonarr",1,4102000000],["nextcloud",1,4102000000]],"pet":[[1,"Braveheart","peli"],[2,"Los anillos de poder","serie"]],"petn":2,"libre":343}"#.utf8))
    static func entradas(_ w: String, viejo: Double, umbral: Int = 95) async -> Timeline<EntradaM> {
        var m = Ordenes.lee(w); let hoy = Date().timeIntervalSince1970, ultima = m.pend.values.map(\.at).max() ?? 0  // la mas reciente
        // justo tras un toque ya ha leido el propio boton: aqui solo se redibuja
        if hoy - m.toque > 4 && hoy - ultima > 16 { await Avisador.recoge(); await Enlace.lee(); m = Ordenes.lee(w) }
        let d = Estado.guardado()
        if let t = d?.t, t != m.pagT { if m.pagT != 0 && t - m.pagT > 60 { m.pag = 0 }; m.pagT = t; m.guarda(w) }
        var f = [hoy, ultima + Mesa.respuesta + 0.5, ultima + Mesa.nota + 1, m.hasta + 0.1]
        if let t = d?.t { f += [t + viejo + 1, t + 3600, t + 7200] }
        return Timeline(entries: f.filter { $0 >= hoy }.sorted().map { EntradaM(date: Date(timeIntervalSince1970: $0), d: d, m: m, umbral: umbral) }, policy: .after(Date().addingTimeInterval(15 * 60)))
    }
    static func foto(_ w: String, _ previa: Bool, umbral: Int = 95) async -> EntradaM {
        if previa { return EntradaM(date: Date(), d: Estado.guardado() ?? ejemplo, m: Ordenes(), umbral: umbral) }
        await Enlace.lee(); return EntradaM(date: Date(), d: Estado.guardado(), m: Ordenes.lee(w), umbral: umbral)
    }
}
struct LineaM: TimelineProvider {
    var w: String
    func placeholder(in c: Context) -> EntradaM { EntradaM(date: Date(), d: Linea.ejemplo, m: Ordenes()) }
    func getSnapshot(in c: Context, completion: @escaping (EntradaM) -> Void) { let p = c.isPreview; Task { completion(await Linea.foto(w, p)) } }
    func getTimeline(in c: Context, completion: @escaping (Timeline<EntradaM>) -> Void) { Task { completion(await Linea.entradas(w, viejo: 40 * 60)) } }
}
struct AjustePanel: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Panel del servidor"
    @Parameter(title: "Disco en rojo desde el (%)", default: 95, inclusiveRange: (50, 99)) var umbral: Int
}
struct LineaPanel: AppIntentTimelineProvider {
    func placeholder(in c: Context) -> EntradaM { EntradaM(date: Date(), d: Linea.ejemplo, m: Ordenes()) }
    func snapshot(for a: AjustePanel, in c: Context) async -> EntradaM { await Linea.foto("panel", c.isPreview, umbral: a.umbral) }
    func timeline(for a: AjustePanel, in c: Context) async -> Timeline<EntradaM> { await Linea.entradas("panel", viejo: 35 * 60, umbral: a.umbral) }
}

extension WidgetFamily {
    var tam: TamW { self == .systemSmall ? .s : self == .systemMedium ? .m : .l }
    var bloqueo: WDescargasBloqueo.Tam? { self == .accessoryCircular ? .redondo : self == .accessoryRectangular ? .ancho : self == .accessoryInline ? .linea : nil }
}
struct VistaPanel: View {
    @Environment(\.widgetFamily) private var f
    var e: EntradaM
    var body: some View {
        let c = Mesa(ahora: e.date, d: e.d, m: e.m, viejo: 35 * 60, umbral: e.umbral)
        Group { if let b = f.bloqueo { WPanelBloqueo(c: c, tam: b) } else { WPanelVista(c: c, tam: f.tam) } }.containerBackground(Paleta.panel.fondo, for: .widget).widgetURL(URL(string: "querenserver://servidor"))
    }
}
struct VistaEstado: View {
    @Environment(\.widgetFamily) private var f
    var e: EntradaM
    var body: some View {
        let c = Mesa(ahora: e.date, d: e.d, m: e.m)
        Group { if let b = f.bloqueo { WEstadoBloqueo(c: c, tam: b) } else { WEstadoVista(c: c, tam: f.tam) } }.containerBackground(Paleta.estado.fondo, for: .widget).widgetURL(URL(string: "querenserver://servidor"))
    }
}
struct VistaPeticionesB: View {
    @Environment(\.widgetFamily) private var f
    var e: EntradaM
    var body: some View {
        let c = Mesa(ahora: e.date, d: e.d, m: e.m)
        Group { if let b = f.bloqueo { WPeticionesBloqueo(c: c, tam: b) } else { WPeticionesVista(c: c, tam: f.tam) } }.containerBackground(Paleta.cine.fondo, for: .widget).widgetURL(URL(string: "querenserver://jellyseerr"))
    }
}
struct Fija: TimelineProvider {
    struct E: TimelineEntry { var date: Date }
    func placeholder(in c: Context) -> E { E(date: Date()) }
    func getSnapshot(in c: Context, completion: @escaping (E) -> Void) { completion(E(date: Date())) }
    func getTimeline(in c: Context, completion: @escaping (Timeline<E>) -> Void) { completion(Timeline(entries: [E(date: Date())], policy: .never)) }
}
struct VistaPedirB: View {
    @Environment(\.widgetFamily) private var f
    var body: some View { WPedirVista(tam: f.tam).containerBackground(Paleta.cine.fondo, for: .widget).widgetURL(URL(string: "querenserver://jellyseerr")) }
}

private let conBloqueo: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline]
struct WPanel: Widget { var body: some WidgetConfiguration { AppIntentConfiguration(kind: "panel", intent: AjustePanel.self, provider: LineaPanel()) { VistaPanel(e: $0) }.configurationDisplayName("Panel del servidor").description("Los contenedores, con botones para reiniciar, iniciar y parar.").supportedFamilies(conBloqueo).contentMarginsDisabled() } }
// los de siempre («servidor», «pedir», «peticiones») estan en Clasicos.swift; estos llevan nombre propio
struct WEstado: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "estado", provider: LineaM(w: "estado")) { VistaEstado(e: $0) }.configurationDisplayName("Estado del servidor").description("Si todo va bien, espacio libre, CPU y temperatura.").supportedFamilies(conBloqueo).contentMarginsDisabled() } }
struct WPedirB: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "jellyseerr", provider: Fija()) { _ in VistaPedirB() }.configurationDisplayName("Pedir peli").description("Abre Jellyseerr para pedir una peli o una serie.").supportedFamilies([.systemSmall, .systemMedium, .systemLarge]).contentMarginsDisabled() } }
struct WPeticionesB: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "aprobar", provider: LineaM(w: "aprobar")) { VistaPeticionesB(e: $0) }.configurationDisplayName("Aprobar peticiones").description("Lo que está por aprobar, con botones.").supportedFamilies(conBloqueo).contentMarginsDisabled() } }

@main struct Todos: WidgetBundle { var body: some Widget { WServidor(); WDescargas(); WPedir(); WPeticiones(); WPanel(); WEstado(); WPedirB(); WPeticionesB() } }
