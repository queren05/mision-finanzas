import WidgetKit
import SwiftUI
import AppIntents

struct Foto1: TimelineEntry { var date: Date; var r: Resumen?; var viejo = false }

struct Reparte: TimelineProvider {
    func placeholder(in c: Context) -> Foto1 { Foto1(date: Date(), r: .muestra) }
    func getSnapshot(in c: Context, completion: @escaping (Foto1) -> Void) {
        if c.isPreview { completion(Foto1(date: Date(), r: Resumen.guardado() ?? .muestra)); return }
        Task { let r = await Resumen.pide(); completion(Foto1(date: Date(), r: r ?? Resumen.guardado(), viejo: r == nil)) }
    }
    func getTimeline(in c: Context, completion: @escaping (Timeline<Foto1>) -> Void) {
        Task {
            await Avisador.recoge()  // el widget se despierta mas a menudo que la app
            let r = await Resumen.pide(), v = r ?? Resumen.guardado()
            // con algo bajando se mira mas a menudo; iOS decide al final
            completion(Timeline(entries: [Foto1(date: Date(), r: v, viejo: r == nil)], policy: .after(Date().addingTimeInterval((v?.bajando ?? 0) > 0 ? 420 : 900))))
        }
    }
}

struct Pausa: AppIntent {
    static var title: LocalizedStringResource = "Pausar o seguir las descargas"
    static var isDiscoverable = false
    @Parameter(title: "Pausar") var pausar: Bool
    init() {}
    init(_ p: Bool) { pausar = p }
    func perform() async throws -> some IntentResult { _ = await Resumen.orden(pausar ? "pausar" : "reanudar"); return .result() }
}
struct Aprueba: AppIntent {
    static var title: LocalizedStringResource = "Aprobar una petición"
    static var isDiscoverable = false
    @Parameter(title: "Petición") var cual: Int
    init() {}
    init(_ i: Int) { cual = i }
    func perform() async throws -> some IntentResult { _ = await Resumen.orden("aprobar", id: cual); return .result() }
}

struct Fondo<C: View>: View {
    var url: String; @ViewBuilder var c: () -> C
    var body: some View { c().fontDesign(.rounded).containerBackground(.black, for: .widget).widgetURL(URL(string: "querenserver://" + url)).environment(\.colorScheme, .dark) }
}
struct SinDatos: View { var body: some View { VStack(spacing: 6) { Marca(size: 30); Text("Sin conexión").font(.footnote.weight(.bold)); Text("Enciende Tailscale").font(.caption2).foregroundStyle(.secondary) }.frame(maxWidth: .infinity, maxHeight: .infinity) } }
struct Titular: View {
    var t: String; var e: Foto1
    var body: some View { HStack(spacing: 6) { Marca(size: 15); Text(t).font(.footnote.weight(.bold)).foregroundStyle(.secondary).lineLimit(1); Spacer(minLength: 0); if e.viejo { Image(systemName: "wifi.slash").font(.caption2).foregroundStyle(Color.ojo) } } }
}
struct Anillo: View {
    var v: Double; var t: String; var n: String; var c: Color = .acento
    var body: some View {
        VStack(spacing: 4) {
            ZStack { Circle().stroke(Color.white.opacity(0.14), lineWidth: 5); Circle().trim(from: 0, to: min(1, max(0.01, v))).stroke(c, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90)).widgetAccentable(); Text(t).font(.system(size: 13, weight: .heavy, design: .rounded)).minimumScaleFactor(0.6).padding(6) }.frame(width: 46, height: 46)
            Text(n).font(.system(size: 10, weight: .semibold, design: .rounded)).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity)
    }
}

// MARK: Servidor

struct VistaServidor: View {
    @Environment(\.widgetFamily) private var f
    var e: Foto1
    var body: some View {
        Fondo(url: "inicio") {
            if let r = e.r {
                switch f {
                case .accessoryCircular: Gauge(value: r.usado) { Image(systemName: "externaldrive") } currentValueLabel: { Text("\(Int(r.usado * 100))") }.gaugeStyle(.accessoryCircular)
                case .accessoryInline: Text(r.problema ?? "Servidor bien · \(Txt.gb(r.libre_gb)) libres")
                case .accessoryRectangular: VStack(alignment: .leading) { Text(r.problema ?? "Todo bien").font(.headline).widgetAccentable(); Text("\(Txt.gb(r.libre_gb)) libres"); Text("CPU \(r.vivo.cpu ?? 0) % · \(r.vivo.cpu_c ?? 0) °C").foregroundStyle(.secondary) }.frame(maxWidth: .infinity, alignment: .leading)
                case .systemSmall:
                    VStack(alignment: .leading, spacing: 0) { Titular(t: "Servidor", e: e); Text(r.problema ?? "Todo bien").font(.title3.weight(.heavy)).foregroundStyle(r.problema == nil ? Color.primary : Color.ojo).lineLimit(2).minimumScaleFactor(0.7).padding(.top, 5)
                        Grafica(v: r.dia ?? [], grosor: 2).padding(.vertical, 4); HStack { Text(Txt.gb(r.libre_gb)).font(.subheadline.weight(.heavy)); Spacer(); Text("\(r.vivo.cpu_c ?? 0)°").font(.subheadline.weight(.bold)).foregroundStyle(.secondary) } }
                default:
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top, spacing: 14) { VStack(alignment: .leading, spacing: 3) { Titular(t: "Servidor", e: e); Text(r.problema ?? "Todo bien").font(.title2.weight(.heavy)).foregroundStyle(r.problema == nil ? Color.primary : Color.ojo).lineLimit(1).minimumScaleFactor(0.7); Text(Txt.gb(r.libre_gb) + " libres").font(.footnote).foregroundStyle(.secondary) }
                            Grafica(v: r.dia ?? [], grosor: 2).frame(height: 52) }
                        HStack { Anillo(v: r.usado, t: "\(Int(r.usado * 100))", n: "Disco", c: r.poco ? .ojo : .azul); Anillo(v: Double(r.vivo.cpu ?? 0) / 100, t: "\(r.vivo.cpu ?? 0)", n: "CPU", c: .rosa); Anillo(v: Double(r.vivo.ram ?? 0) / 100, t: "\(r.vivo.ram ?? 0)", n: "RAM", c: .verde); Anillo(v: Double(r.vivo.cpu_c ?? 0) / 100, t: "\(r.vivo.cpu_c ?? 0)°", n: "Temp.", c: .arena) }
                        if f == .systemLarge { Divider(); Lista(r: r, n: 3); Spacer(minLength: 0) }
                    }
                }
            } else { SinDatos() }
        }
    }
}

// MARK: Descargas

struct Lista: View {
    var r: Resumen; var n: Int
    var body: some View {
        if r.titulos.isEmpty { Text("No se está bajando nada.").font(.subheadline).foregroundStyle(.secondary) }
        ForEach(r.titulos.prefix(n), id: \.k) { t in
            VStack(alignment: .leading, spacing: 4) {
                HStack { Text(t.n).font(.subheadline.weight(.bold)).lineLimit(1); Spacer(minLength: 6); Text(t.e == "baja" ? (Txt.eta(t.eta) ?? "\(Int(t.p * 100)) %") : Txt.estado(t.e) ?? "").font(.caption.weight(.semibold)).foregroundStyle(.secondary).lineLimit(1) }
                GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(Color.white.opacity(0.14)); Capsule().fill(Color.acento).frame(width: max(4, g.size.width * min(1, t.p))).widgetAccentable() } }.frame(height: 5)
            }
        }
    }
}
struct VistaDescargas: View {
    @Environment(\.widgetFamily) private var f
    var e: Foto1
    var body: some View {
        Fondo(url: "descargas") {
            if let r = e.r {
                switch f {
                case .accessoryRectangular: if let t = r.titulos.first { VStack(alignment: .leading, spacing: 3) { Text(t.n).font(.headline).lineLimit(1); ProgressView(value: min(1, t.p)); Text(t.e == "baja" ? Txt.junta("\(Int(t.p * 100)) %", Txt.eta(t.eta)) : Txt.estado(t.e) ?? "").foregroundStyle(.secondary) } } else { Text("Nada bajando").frame(maxWidth: .infinity, alignment: .leading) }
                case .systemSmall:
                    VStack(alignment: .leading, spacing: 4) { Titular(t: "Descargas", e: e)
                        if let t = r.titulos.first { Spacer(minLength: 0); Text(t.n).font(.headline.weight(.heavy)).lineLimit(2).minimumScaleFactor(0.8); Text("\(Int(t.p * 100)) %").font(.system(size: 30, weight: .heavy, design: .rounded)).contentTransition(.numericText()); Text(t.e == "baja" ? "faltan " + (Txt.eta(t.eta) ?? "…") : Txt.estado(t.e) ?? "").font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                        else { Spacer(); Image(systemName: "checkmark.circle").font(.title2).foregroundStyle(Color.bien); Text("Nada bajando").font(.headline.weight(.heavy)); Text(Txt.gb(r.libre_gb) + " libres").font(.caption).foregroundStyle(.secondary) } }.frame(maxWidth: .infinity, alignment: .leading)
                default:
                    VStack(alignment: .leading, spacing: f == .systemLarge ? 14 : 9) {
                        HStack { Titular(t: r.bajando == 0 ? "Descargas" : "Bajando \(r.bajando)", e: e); if r.bajando > 0 { Button(intent: Pausa(!r.pausado)) { Label(r.pausado ? "Seguir" : "Pausar", systemImage: r.pausado ? "play.fill" : "pause.fill").font(.caption.weight(.bold)).padding(.horizontal, 11).padding(.vertical, 7).background(Color.acento, in: Capsule()).foregroundStyle(.black) }.buttonStyle(.plain) } }
                        Lista(r: r, n: f == .systemLarge ? 6 : 2); Spacer(minLength: 0)
                        if f == .systemLarge { HStack { Text(r.baja); Spacer(); Text(Txt.gb(r.libre_gb) + " libres") }.font(.footnote.weight(.semibold)).foregroundStyle(.secondary) }
                    }
                }
            } else { SinDatos() }
        }
    }
}

// MARK: Pedir

struct VistaPedir: View {
    @Environment(\.widgetFamily) private var f
    var e: Foto1
    var body: some View {
        Group {
            if f == .accessoryCircular { ZStack { AccessoryWidgetBackground(); Image(systemName: "plus.circle").font(.title2.weight(.semibold)) }.containerBackground(.clear, for: .widget) }
            else {
                VStack(alignment: .leading, spacing: 1) { HStack { Image(systemName: "plus.circle").font(.system(size: 32, weight: .semibold)); Spacer() }; Spacer(); Text("Pedir").font(.title2.weight(.heavy)); Text("Pelis y series").font(.subheadline.weight(.semibold)).opacity(0.75) }
                    .foregroundStyle(Color.black.opacity(0.82)).fontDesign(.rounded).containerBackground(Color.azul, for: .widget)
            }
        }.widgetURL(URL(string: "querenserver://pedir"))
    }
}

// MARK: Peticiones

struct VistaPeticiones: View {
    @Environment(\.widgetFamily) private var f
    var e: Foto1
    var body: some View {
        Fondo(url: "inicio") {
            if let r = e.r {
                if f == .systemSmall { VStack(alignment: .leading, spacing: 2) { Titular(t: "Peticiones", e: e); Spacer(); Text("\(r.por_aprobar)").font(.system(size: 46, weight: .heavy, design: .rounded)).foregroundStyle(r.por_aprobar > 0 ? Color.rosa : Color.primary); Text(r.pedidas.first?.n ?? "Nada por aprobar").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).lineLimit(2) }.frame(maxWidth: .infinity, alignment: .leading) }
                else { VStack(alignment: .leading, spacing: 8) { Titular(t: r.por_aprobar == 0 ? "Peticiones" : "\(r.por_aprobar) por aprobar", e: e)
                    if r.pedidas.isEmpty { Spacer(); Text("Nada por aprobar").font(.title3.weight(.heavy)) }
                    ForEach(r.pedidas.prefix(f == .systemLarge ? 6 : 2), id: \.id) { p in HStack { VStack(alignment: .leading, spacing: 1) { Text(p.n ?? "Sin título").font(.subheadline.weight(.bold)).lineLimit(1); Text(Txt.junta(p.quien, p.tipo == "tv" ? "serie" : "peli")).font(.caption).foregroundStyle(.secondary).lineLimit(1) }; Spacer(minLength: 6); Button(intent: Aprueba(p.id)) { Text("Aprobar").font(.caption.weight(.bold)).padding(.horizontal, 12).padding(.vertical, 8).background(Color.acento, in: Capsule()).foregroundStyle(.black) }.buttonStyle(.plain) } }
                    Spacer(minLength: 0) } }
            } else { SinDatos() }
        }
    }
}

struct WServidor: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "servidor", provider: Reparte()) { VistaServidor(e: $0) }.configurationDisplayName("Servidor").description("Cómo va todo: espacio, procesador y temperatura.").supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline]) } }
struct WDescargas: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "descargas", provider: Reparte()) { VistaDescargas(e: $0) }.configurationDisplayName("Descargas").description("Lo que se está bajando, por peli o serie.").supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular]) } }
struct WPedir: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "pedir", provider: Reparte()) { VistaPedir(e: $0) }.configurationDisplayName("Pedir").description("Abre directamente el buscador.").supportedFamilies([.systemSmall, .accessoryCircular]) } }
struct WPeticiones: Widget { var body: some WidgetConfiguration { StaticConfiguration(kind: "peticiones", provider: Reparte()) { VistaPeticiones(e: $0) }.configurationDisplayName("Peticiones").description("Lo que está por aprobar, con botón.").supportedFamilies([.systemSmall, .systemMedium, .systemLarge]) } }

@main struct Todos: WidgetBundle { var body: some Widget { WServidor(); WDescargas(); WPedir(); WPeticiones() } }
