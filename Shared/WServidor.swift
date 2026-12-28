import SwiftUI
import WidgetKit
#if WIDGET
import AppIntents
#endif

// Traduccion de 1-panel-del-servidor y 2-estado-del-servidor. Medidas en puntos sobre 162x162, 342x162 y 342x358.

struct Paleta {
    var fondo, pozo, tinta, gris, acento: Color
    static let panel = Paleta(fondo: doble(0xF4F7F6, 0x0E1517), pozo: doble(0xF4F4F4, 0x2C2C2C), tinta: doble(0x0E1A1C, 0xF1F6F5), gris: doble(0x0E1A1C, 0xF1F6F5, 0.7, 0.7), acento: doble(0x12805C, 0x3DD9A0))
    static let estado = Paleta(fondo: WC.fondo, pozo: WC.pozo, tinta: WC.tinta, gris: WC.gris, acento: doble(0x12805C, 0x3DD9A0))
    static let cine = Paleta(fondo: doble(0x930660, 0x61073F), pozo: doble(0x79014E, 0x49022E), tinta: .white, gris: doble(0xFFFFFF, 0xFFFFFF, 0.78, 0.72), acento: Color(0xFED2A0))
}
enum TamW { case s, m, l }

struct Pendiente: Codable { var a: String; var at: Double; var era: Double }
/// lo que recuerda cada widget: ordenes sin comprobar, el «Sí, parar» y por donde va la lista
struct Ordenes: Codable {
    var pend: [String: Pendiente] = [:]; var seguro: String?; var hasta: Double = 0; var abierta = false; var pag = 0; var pagT: Double = 0; var toque: Double = 0
    static func lee(_ n: String) -> Ordenes { (try? Data(contentsOf: Enlace.fichero("o-" + n))).flatMap { try? JSONDecoder().decode(Ordenes.self, from: $0) } ?? Ordenes() }
    func guarda(_ n: String) { try? JSONEncoder().encode(self).write(to: Enlace.fichero("o-" + n), options: .atomic) }
}
/// se pueden reiniciar, pero no parar
let siempreEncendidos: Set<String> = ["adguard-home", "tailscale", "db-nextcloud", "redis-nextcloud", "immich-postgres", "immich-redis", "jellystat-db", "tgarr-db", "cloudflared-decogas", "n8n-decogas", "poster-decogas"]

struct Mesa {
    var ahora: Date; var d: Estado?; var m: Ordenes; var viejo = 40 * 60.0; var umbral = 95
    static let respuesta = 30.0, nota = 5 * 60.0, seguro = 20.0
    var hoy: Double { ahora.timeIntervalSince1970 }
    var edad: Double { hoy - (d?.t ?? hoy) }
    var pasado: Bool { d != nil && edad > viejo }
    private func dicho(_ p: Pendiente, _ haciendo: String) -> (texto: String, busca: Bool) {
        hoy - p.at < Mesa.respuesta ? (haciendo, true) : ((d?.t ?? 0) > p.at - 5 ? "Sin cambios" : "Sin respuesta", false)
    }
    /// solo se da por cumplida si la demuestra un estado posterior; nil = nada que contar
    func orden(_ n: String) -> (texto: String, busca: Bool)? {
        guard let p = m.pend[n], hoy - p.at <= Mesa.nota, let x = d?.s.first(where: { $0.n == n }) else { return nil }
        if d!.t > p.at - 5, p.a == "stop" ? x.on == 0 : p.a == "start" ? x.on != 0 : x.on != 0 && x.desde != p.era { return nil }
        return dicho(p, p.a == "stop" ? "Parando" : p.a == "start" ? "Iniciando" : "Reiniciando")
    }
    func peticion(_ id: Int) -> (texto: String, busca: Bool)? {
        guard let p = m.pend[String(id)], hoy - p.at <= Mesa.nota else { return nil }
        return dicho(p, p.a == "approve" ? "Aprobando" : "Rechazando")
    }
    func hace(_ t: Double) -> String { Lienzo.tramo(hoy - t) }
    var grados: String { d?.temp.map { Locale.current.measurementSystem == .us ? "\(Int(($0 * 1.8 + 32).rounded()))°F" : "\(Int($0.rounded()))°C" } ?? "–" }
    static func pct(_ v: Double?) -> String { v.map { "\(Estado.pct($0))%" } ?? "–" }
    func hoja<T>(_ l: [T], _ caben: Int) -> (filas: [T], pag: Int, pags: Int) {
        let k = max(1, caben), pags = max(1, (l.count + k - 1) / k), p = min(max(0, m.pag), pags - 1)
        return (Array(l.dropFirst(p * k).prefix(k)), p, pags)
    }
}

/// boton con orden. En la app (capturas) se dibuja igual, sin accion
struct BotonA<L: View>: View {
    var w: String; var a: String; var n = ""; var apagado = false; var voz: String; @ViewBuilder var l: () -> L
    var body: some View {
        #if WIDGET
        if apagado { l().accessibilityLabel(voz) } else { Button(intent: TocaServidor(w, a, n)) { l() }.buttonStyle(.plain).accessibilityLabel(voz) }
        #else
        l()
        #endif
    }
}
/// dibuja a la medida del original y escala el conjunto hasta llenar el widget
struct Escala<C: View>: View {
    var tam: TamW; var p: Paleta; @ViewBuilder var c: (CGFloat, CGFloat) -> C
    var body: some View {
        GeometryReader { g in
            let k = tam == .s ? CGSize(width: 162, height: 162) : tam == .m ? CGSize(width: 342, height: 162) : CGSize(width: 342, height: 358)
            let e = min(g.size.width / k.width, g.size.height / k.height), W = g.size.width / e, H = g.size.height / e
            c(W, H).frame(width: W, height: H).scaleEffect(e, anchor: .topLeading)
        }.lineSpacing(3).foregroundStyle(p.tinta).environment(\.dynamicTypeSize, .large)
    }
}

protocol Pintado { var p: Paleta { get }; var w: String { get }; var c: Mesa { get } }
extension Pintado {
    func t(_ s: String, _ f: CGFloat, _ g: Font.Weight, _ col: Color? = nil, min: CGFloat = 1) -> some View { Text(s).font(.system(size: f, weight: g)).foregroundStyle(col ?? p.tinta).lineLimit(1).minimumScaleFactor(min) }
    func icono(_ n: String, _ f: CGFloat = 17) -> some View { Image("ph-" + n).renderingMode(.template).resizable().frame(width: f * 20 / 17, height: f * 20 / 17) }
    func izq<V: View>(_ v: V) -> some View { v.frame(maxWidth: .infinity, alignment: .leading) }
    func abre<V: View>(_ a: String, @ViewBuilder _ v: () -> V) -> some View { Link(destination: URL(string: "querenserver://" + a)!, label: v) }
    /// relleno del color que se diga, o con linea fina
    func pildora(_ s: String, _ f: CGFloat = 13, alto: CGFloat = 32, ancho: CGFloat? = nil, lleno: Color? = nil, borde: Double = 0.25, apagado: Bool = false) -> some View {
        Text(s).font(.system(size: f, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(apagado ? p.tinta.opacity(0.6) : lleno != nil ? p.fondo : p.tinta)
            .frame(maxWidth: ancho ?? .infinity).frame(height: alto)
            .background { if let lleno { Capsule().fill(apagado ? p.tinta.opacity(0.135) : lleno) } else { Capsule().strokeBorder(p.tinta.opacity(borde), lineWidth: 1) } }.contentShape(Capsule())
    }
    func redondo(_ i: String, _ voz: String, _ a: String, _ n: String = "", color: Color? = nil, apagado: Bool = false, lado: Alignment = .trailing) -> some View {
        BotonA(w: w, a: a, n: n, apagado: apagado, voz: voz) { icono(i).foregroundStyle((color ?? p.gris).opacity(apagado ? 0.5 : 1)).frame(width: 32, height: 32, alignment: lado).contentShape(Rectangle()) }
    }
    var actualiza: some View { redondo("actualizar", "Actualizar", "refresca") }
    @ViewBuilder func flechas(_ pag: Int, _ pags: Int) -> some View {
        if pags > 1 { HStack(spacing: 1) { redondo("atras", "Página anterior", "atras", apagado: pag == 0, lado: .center); redondo("adelante", "Página siguiente", "adelante", apagado: pag == pags - 1, lado: .center) } }
    }
    /// uso de CPU de las ultimas 24 horas, una columna por hora
    func columnas(_ ancho: CGFloat, _ h: CGFloat, hueco: CGFloat = 4) -> some View {
        let got = c.d?.hist ?? [], v = Array(repeating: 0.0, count: max(0, 24 - got.count)) + got, top = max(20, v.max() ?? 0), bw = (ancho - 23 * hueco) / 24
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .bottom, spacing: hueco) {
                ForEach(0..<24, id: \.self) { i in Capsule().fill(i < 24 - got.count ? p.tinta.opacity(0.15) : i == 23 ? p.tinta : p.acento).frame(width: bw, height: max(bw, h * CGFloat(v[i] / top))) }
            }.frame(height: h, alignment: .bottom).accessibilityElement(children: .ignore).accessibilityLabel("Uso de CPU por horas")
            HStack(spacing: 8) { izq(t("Hace 24 h", 13, .regular, p.gris)); t("Ahora", 13, .regular, p.gris).fixedSize() }
        }.frame(width: ancho)
    }
}

// MARK: - Panel

private struct Hechos {
    var n = 0, corto = "Aún no llega", grande = "Sin datos"; var mal: [Estado.Caja] = [], bien: [Estado.Caja] = []; var discos: [(n: String, usado: Int, rojo: Bool)] = []
    init(_ c: Mesa) {
        guard let d = c.d else { return }
        let l = d.s.sorted { $0.n.localizedStandardCompare($1.n) == .orderedAscending }, malos = l.filter { $0.on != 0 && $0.on != 1 }, paran = l.filter { $0.on == 0 }
        mal = malos + paran; bien = l.filter { $0.on == 1 }; n = mal.count; grande = "\(bien.count)/\(l.count)"
        corto = n == 0 ? "Todo en marcha" : !malos.isEmpty && !paran.isEmpty ? "\(n) con problemas" : !malos.isEmpty ? "\(n) con fallos" : "\(n) \(n == 1 ? "parado" : "parados")"
        discos = d.disk.map { ($0.n, $0.usado, $0.usado >= c.umbral) }
    }
}

struct WPanelVista: View, Pintado {
    var c: Mesa; var tam: TamW
    let p = Paleta.panel, w = "panel"
    private var f: Hechos { Hechos(c) }

    var body: some View {
        Escala(tam: tam, p: p) { W, H in
            switch tam {
            case .s: chico(W - 40).padding(20)
            case .m: medio(W - 40).padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 20)
            case .l: largo(W - 40, H - 40).padding(20)
            }
        }
    }
    private func bandeja(_ n: String, _ v: Int?, _ ancho: CGFloat, _ wn: CGFloat, _ wv: CGFloat, rojo: Bool = false, dice: String? = nil) -> some View {
        let r = ancho - wn - wv
        return HStack(spacing: 0) {
            t(n, 13, .regular, p.gris, min: 0.85).frame(width: wn, alignment: .leading)
            ZStack(alignment: .leading) { Rectangle().fill(p.tinta.opacity(0.15)); Rectangle().fill(rojo ? WC.rojo : p.acento).frame(width: (v ?? 0) > 0 ? max(3, r * CGFloat(v!) / 100) : 0) }.frame(width: r, height: 10).clipShape(Capsule()).accessibilityLabel(n + (v == nil ? " sin datos" : " al \(v!) por ciento"))
            t(v == nil ? "–" : dice ?? "\(v!)%", 13, .semibold, rojo ? WC.rojo : p.tinta, min: 0.9).frame(width: wv, alignment: .trailing)
        }.frame(width: ancho, height: 16)
    }
    private var heroe: some View {
        VStack(alignment: .leading, spacing: 2) { t(c.d == nil ? "Servidor" : "Activos", 15, .regular, p.gris); t(f.grande, 28, .bold, f.n > 0 ? WC.rojo : p.tinta, min: 0.7).contentTransition(.numericText()).widgetAccentable().frame(height: 34) }.frame(height: 54, alignment: .topLeading)
    }
    private func visto(largo: Bool = false) -> some View {
        let h = Lienzo.tramo(c.edad), hora = Date(timeIntervalSince1970: c.d?.t ?? 0).formatted(Date.FormatStyle(locale: Locale(identifier: "es_ES")).hour().minute())
        return izq(t(largo ? (c.pasado ? "Dato antiguo, hace " + h : "Último dato: " + hora) : c.pasado ? "Antiguo: " + h : "Dato " + hora, 13, c.pasado ? .semibold : .regular, c.pasado ? WC.rojo : p.gris, min: 0.85)).frame(height: 16)
    }
    private func comprobar(_ alto: CGFloat) -> some View { BotonA(w: w, a: "refresca", voz: "Comprobar") { pildora("Comprobar", 15, alto: alto, lleno: p.tinta) } }
    private func repaso(_ h: CGFloat) -> some View {
        ForEach(["Agente activo", "Servidor en red", "Tailscale encendido"], id: \.self) { x in HStack(spacing: 12) { icono("caret-right").foregroundStyle(p.acento).frame(width: 18, alignment: .leading); izq(t(x, 15, .semibold, min: 0.8)) }.frame(height: h) }
    }

    // ---- lista
    private enum Fila: Identifiable { case caja(Estado.Caja), resumen; var id: String { if case .caja(let x) = self { return x.n }; return "@resumen" } }
    private func fila(_ x: Estado.Caja, _ h: CGFloat, _ ancha: Bool) -> some View {
        let o = c.orden(x.n), hace = x.desde > 0 ? " " + c.hace(x.desde) : "", seguro = c.m.seguro == x.n && c.m.hasta > c.hoy, busca = o?.busca == true
        let dice = seguro ? "Se va a parar" : o?.texto ?? (x.on == 1 ? "Activo" + hace : x.on == 0 ? "Parado" + hace : "Con fallos")
        let rojo = seguro || (o != nil ? !busca : x.on != 1)
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) { izq(t(x.n, 13, .semibold, min: 0.8)); izq(t(dice, 13, .regular, rojo ? WC.rojo : p.gris, min: 0.85)) }
            if !ancha {
                if x.on == 0 { redondo("play-fill", "Iniciar " + x.n, "start", x.n, color: p.tinta, apagado: busca) } else { redondo("arrows-clockwise", "Reiniciar " + x.n, "restart", x.n, apagado: busca) }
            } else {
                if x.on != 0 { redondo("arrows-clockwise", "Reiniciar " + x.n, "restart", x.n, apagado: busca, lado: .center) }
                Group {
                    if x.on == 0 { BotonA(w: w, a: "start", n: x.n, apagado: busca, voz: "Iniciar " + x.n) { pildora("Iniciar", ancho: 76, lleno: p.tinta, apagado: busca) } }
                    else if siempreEncendidos.contains(x.n) { Color.clear }
                    else { BotonA(w: w, a: "stop", n: x.n, apagado: busca, voz: (seguro ? "Sí, parar " : "Parar ") + x.n) { pildora(seguro ? "Sí, parar" : "Parar", ancho: 76, lleno: seguro ? WC.rojo : nil, borde: 0.2, apagado: busca) } }
                }.frame(width: 76, height: 32).padding(.trailing, -4)
            }
        }.frame(height: h)
    }
    private func resumen(_ h: CGFloat, _ ancha: Bool) -> some View {
        let si = c.m.abierta, voz = si ? "Ocultar los que van bien" : "Ver los que van bien"
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) { izq(t("\(f.bien.count) en marcha", 13, .semibold, p.acento)); izq(t(c.d?.boot.map { (ancha ? "Servidor encendido " : "Encendido ") + c.hace($0) } ?? "Sin problemas", 13, .regular, p.gris, min: 0.85)) }
            if ancha { BotonA(w: w, a: "abre", voz: voz) { pildora(si ? "Ocultar" : "Ver", ancho: 76, borde: 0.2) }.frame(width: 76).padding(.trailing, -4) } else { redondo(si ? "caret-up" : "caret-down", voz, "abre") }
        }.frame(height: h)
    }
    private func lista(_ titulo: String, _ h: CGFloat, _ caben: Int, _ ancha: Bool) -> some View {
        let todas = f.mal.map(Fila.caja) + [.resumen] + (c.m.abierta ? f.bien.map(Fila.caja) : []), v = c.hoja(todas, caben), a = ancha ? aviso : nil
        return ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    if let a { izq(Text(a.n + "\n" + a.texto).font(.system(size: 13, weight: .semibold)).lineSpacing(0).foregroundStyle(a.busca ? p.tinta : WC.rojo).lineLimit(2).minimumScaleFactor(0.8)) } else { izq(t(titulo, ancha ? 17 : 13, .semibold, min: 0.85)) }
                    flechas(v.pag, v.pags)
                }.frame(height: 32).padding(.trailing, ancha ? 36 : 32)
                ForEach(v.filas) { x in if case .caja(let k) = x { fila(k, h, ancha) } else { resumen(h, ancha) } }
                Spacer(minLength: 0)
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            actualiza
        }
    }
    /// la ultima orden sin cumplir, a la vista aunque su fila este en otra pagina
    private var aviso: (n: String, texto: String, busca: Bool)? {
        for (n, _) in c.m.pend.sorted(by: { $0.value.at > $1.value.at }) { if let o = c.orden(n) { return (n, o.texto, o.busca) } }
        return nil
    }

    // ---- tamaños
    private func chico(_ W: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            heroe; Spacer(minLength: 0)
            if c.d != nil {
                VStack(alignment: .leading, spacing: 5) {
                    izq(t(f.corto, 13, .semibold, f.n > 0 ? WC.rojo : p.tinta, min: 0.8))
                    if let x = f.discos.first { izq(t("\(x.n) \(100 - x.usado)% libre", 13, .semibold, x.rojo ? WC.rojo : p.tinta, min: 0.85)) }
                    visto()
                }
            } else { izq(t(f.corto, 13, .regular, p.gris)); Spacer(minLength: 8); comprobar(36).padding(.horizontal, -4) }
        }.frame(width: W, alignment: .topLeading)
    }
    private func medio(_ W: CGFloat) -> some View {
        let k: CGFloat = 114
        return HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Group { if let a = aviso { VStack(alignment: .leading, spacing: 4) { izq(t(a.n, 13, .semibold, min: 0.75)); izq(t(a.texto, 15, .bold, a.busca ? p.tinta : WC.rojo, min: 0.85)) }.frame(height: 54) } else { heroe } }.padding(.top, 4)
                Spacer(minLength: 0)
                if let d = c.d {
                    VStack(alignment: .leading, spacing: 4) { if let x = f.discos.first { bandeja(x.n, x.usado, k, 52, 36, rojo: x.rojo) }; bandeja("RAM", d.mem.map(Estado.pct), k, 52, 36); visto() }
                } else { izq(t(f.corto, 15, .regular, p.gris, min: 0.9)); Spacer(minLength: 8); comprobar(36).padding(.leading, -4) }
            }.frame(width: k).contentShape(Rectangle())
            if c.d != nil { lista("Apps", 47, 2, false) } else { VStack(alignment: .leading, spacing: 12) { repaso(24) }.padding(.top, 4).padding(.leading, 8).frame(maxHeight: .infinity) }
        }.frame(width: W)
    }
    private func largo(_ W: CGFloat, _ H: CGFloat) -> some View {
        let sitio = H - 144, tranquilo = c.d != nil && !c.m.abierta && f.n == 0, uno = f.n == 1 ? f.mal.first : nil
        return VStack(alignment: .leading, spacing: 8) {
            abre("servidor") { VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) { heroe; izq(t(uno.map { $0.n + ($0.on == 0 ? " parado" : " falla") } ?? f.corto, 15, .semibold, f.n > 0 ? WC.rojo : p.tinta, min: 0.8)) }.frame(height: 80, alignment: .topLeading)
                    VStack(alignment: .leading, spacing: 5) {
                        if f.discos.isEmpty { bandeja("Disco", nil, 170, 55, 67) }
                        ForEach(f.discos.prefix(2), id: \.n) { x in bandeja(x.n, x.usado, 170, 55, 67, rojo: x.rojo, dice: "\(100 - x.usado)% libre") }
                        bandeja("RAM", c.d?.mem.map(Estado.pct), 170, 55, 67); bandeja("CPU", c.d?.cpu.map(Estado.pct), 170, 55, 67)
                    }
                }.frame(width: W, height: 80)
                if c.d != nil { HStack(spacing: 8) { visto(largo: true); if c.d?.temp != nil { t("CPU a " + c.grados, 13, .regular, p.gris).fixedSize() } }.frame(height: 16) }
            }.frame(width: W, height: 104, alignment: .topLeading) }
            if c.d != nil { lista("Contenedores", sitio / 3, 3, true) }
            else { VStack(alignment: .leading, spacing: 8) { t("Qué revisar", 17, .semibold); repaso(32); Spacer(minLength: 0); comprobar(40).padding(.horizontal, -4) }.frame(maxHeight: .infinity, alignment: .topLeading) }
            if tranquilo {
                abre("servidor") { VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) { izq(t("CPU por horas", 15, .semibold)); t((c.d?.hist.max()).map { "Pico \(Int($0.rounded()))%" } ?? "Sin datos", 15, .regular, p.gris).fixedSize() }
                    columnas(W, sitio * 2 / 3 - 54)
                }.frame(width: W) }
            }
        }
    }
}

struct WPanelBloqueo: View {
    var c: Mesa; var tam: WDescargasBloqueo.Tam
    var body: some View {
        let f = Hechos(c), tot = c.d?.s.count ?? 0, x = f.discos.first
        switch tam {
        case .redondo:
            if tot == 0 { VStack(spacing: 2) { Image("ph-cloud-slash").renderingMode(.template).resizable().frame(width: 23.5, height: 23.5).accessibilityLabel("Sin datos"); Text("Servidor").font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.6) } }
            else { Gauge(value: Double(f.bien.count), in: 0...Double(tot)) { Text("Activos") } currentValueLabel: { Text(f.grande) }.gaugeStyle(.accessoryCircularCapacity) }
        case .ancho:
            VStack(alignment: .leading, spacing: 0) {
                Text(c.d == nil ? "Servidor" : f.corto).font(.system(size: 15, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6)
                Text(c.d == nil ? "Sin datos" : f.grande + " activos").font(.system(size: 15)).lineLimit(1)
                Text(c.pasado ? "Dato hace " + Lienzo.tramo(c.edad) : x.map { "\($0.n) \(100 - $0.usado)% libre" } ?? f.corto).font(.system(size: 15)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.6)
            }.frame(maxWidth: .infinity, alignment: .leading)
        case .linea: Text(c.pasado ? "Servidor: dato antiguo" : c.d == nil ? "Servidor: sin datos" : "Servidor: \(f.grande) activos")
        }
    }
}

// MARK: - Estado

private struct Juicio {
    var lista: [Estado.Caja] = [], caidos: [Estado.Caja] = []; var calor = false, mal = false; var grande = "Sin datos", linea = "Aún no llega"
    init(_ c: Mesa) {
        guard let d = c.d else { return }
        let r = { (x: Estado.Caja) in x.on == 1 ? 2 : x.on == 0 ? 1 : 0 }
        lista = d.s.sorted { r($0) != r($1) ? r($0) < r($1) : $0.n.localizedStandardCompare($1.n) == .orderedAscending }; caidos = lista.filter { $0.on != 1 }
        calor = (d.temp ?? 0) > 85; let lleno = (d.libre ?? 999) < 75
        let n = caidos.count + (calor ? 1 : 0) + (lleno ? 1 : 0)
        mal = c.pasado || n > 0; grande = c.pasado && n == 0 ? "Dato viejo" : n == 0 ? "Todo bien" : n == 1 ? "1 fallo" : "\(n) fallos"
        let que = n == 1 ? (caidos.first?.n ?? (calor ? "Demasiado calor" : "Disco casi lleno"))
            : [caidos.isEmpty ? nil : "\(caidos.count) \(caidos.count == 1 ? "contenedor" : "contenedores")", calor ? "calor" : nil, lleno ? "disco" : nil].compactMap { $0 }.joined(separator: " y ")
        linea = c.pasado ? "Hace " + Lienzo.tramo(c.edad) : que.isEmpty ? "\(d.s.count) activos" : que
    }
}

struct WEstadoVista: View, Pintado {
    var c: Mesa; var tam: TamW
    let p = Paleta.estado, w = "servidor"
    private var f: Juicio { Juicio(c) }
    var body: some View {
        Escala(tam: tam, p: p) { W, H in
            switch tam {
            case .s: chico.padding(20)
            case .m: medio(W - 40, H - 36).padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 20)
            case .l: largo(W - 40, H - 36).padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 16)
            }
        }
    }
    private func veredicto(_ g: CGFloat, grados: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) { izq(t("Servidor", 15, .regular, p.gris)); if grados { t(c.grados, 15, .semibold, f.calor ? WC.rojo : p.tinta).fixedSize() } }
            izq(t(f.grande, g, .bold, f.mal ? WC.rojo : p.tinta, min: 0.85).widgetAccentable()).frame(height: g > 20 ? 34 : 24)
            izq(Text(f.linea).font(.system(size: 15, weight: f.mal ? .semibold : .regular)).foregroundStyle(f.mal ? WC.rojo : p.gris).lineLimit(f.linea.contains(" y ") ? 2 : 1).minimumScaleFactor(0.75).multilineTextAlignment(.leading)).padding(.top, 4)
        }
    }
    private var libres: some View { izq(t(Lienzo.gb(c.d?.libre) + " libres", 13, .semibold, Lienzo.color(c.d?.libre))) }
    private var chico: some View {
        VStack(alignment: .leading, spacing: 0) { veredicto(20, grados: true); Spacer(minLength: 0); VStack(alignment: .leading, spacing: 4) { libres; izq(t("CPU \(Mesa.pct(c.d?.cpu)) · RAM \(Mesa.pct(c.d?.mem))", 13, .regular, min: 0.85)) } }
    }
    private func medio(_ W: CGFloat, _ H: CGFloat) -> some View {
        let R = W - 140
        return HStack(alignment: .top, spacing: 16) {
            abre("servidor") { VStack(alignment: .leading, spacing: 0) { veredicto(28); Spacer(minLength: 0); VStack(alignment: .leading, spacing: 4) { libres; izq(t("RAM " + Mesa.pct(c.d?.mem), 13, .semibold)) } }.padding(.top, 4).frame(width: 124).contentShape(Rectangle()) }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) { izq(t("CPU \(Mesa.pct(c.d?.cpu)) · \(c.grados)", 15, .semibold, f.calor ? WC.rojo : p.tinta, min: 0.85)); actualiza }.frame(height: 32)
                abre("servidor") { columnas(R, H - 58, hueco: 2) }
            }.frame(width: R, alignment: .topLeading)
        }
    }
    private func largo(_ W: CGFloat, _ H: CGFloat) -> some View {
        let h = ((H - 122) / 4).rounded(.down), v = c.hoja(f.lista, 4)
        let datos: [(String, String, Color)] = [("Libres", Lienzo.gb(c.d?.libre), Lienzo.color(c.d?.libre)), ("CPU", Mesa.pct(c.d?.cpu), p.tinta), ("RAM", Mesa.pct(c.d?.mem), p.tinta), ("Procesador", c.grados, f.calor ? WC.rojo : p.tinta)]
        return VStack(alignment: .leading, spacing: 12) {
            abre("servidor") { HStack(alignment: .top, spacing: 12) {
                veredicto(28)
                VStack(spacing: 4) { ForEach(datos, id: \.0) { x in HStack(spacing: 8) { izq(t(x.0, 13, .regular, p.gris)); t(x.1, 13, .semibold, x.2).fixedSize() } } }.frame(width: 152)
            }.frame(width: W, height: 78, alignment: .top) }
            if c.d != nil {
                ZStack(alignment: .topTrailing) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 8) { izq(t("\(f.lista.count) contenedores", 17, .semibold, min: 0.85)); flechas(v.pag, v.pags) }.frame(height: 32).padding(.trailing, 36)
                        ForEach(v.filas) { fila($0, h) }
                        Spacer(minLength: 0)
                    }
                    actualiza
                }
            } else {
                Spacer(minLength: 0)
                izq(Text("Comprueba que Tailscale está encendido.").font(.system(size: 15)).foregroundStyle(p.gris).lineLimit(2))
                BotonA(w: w, a: "refresca", voz: "Comprobar") { pildora("Comprobar", 15, alto: 40, ancho: 108, lleno: p.tinta) }.frame(width: 108).padding(.leading, -4)
            }
        }
    }
    private func fila(_ x: Estado.Caja, _ h: CGFloat) -> some View {
        let o = c.orden(x.n), hace = x.desde > 0 ? c.hace(x.desde) : "", busca = o?.busca == true
        return HStack(spacing: 8) {
            abre("servidor") { VStack(alignment: .leading, spacing: 4) {
                izq(t(x.n, 13, .semibold, min: 0.85))
                izq(t(o?.texto ?? (x.on == 1 ? "Activo" : (x.on == 0 ? "Parado " : "Con fallos ") + hace), 13, .regular, o != nil ? (busca ? p.tinta : WC.rojo) : x.on == 1 ? p.gris : WC.rojo, min: 0.85))
            }.frame(height: h) }
            if x.on == 1 { t(hace, 13, .regular, p.gris).fixedSize() }
            else { BotonA(w: w, a: "restart", n: x.n, apagado: busca, voz: "Reiniciar " + x.n) { pildora("Reiniciar", alto: 34, ancho: 92, lleno: p.tinta, apagado: busca) }.frame(width: 92).padding(.trailing, -4) }
        }.frame(height: h)
    }
}

struct WEstadoBloqueo: View {
    var c: Mesa; var tam: WDescargasBloqueo.Tam
    var body: some View {
        let f = Juicio(c), n = f.caidos.count
        switch tam {
        case .redondo: VStack(spacing: 2) { Image("ph-" + (c.d == nil ? "cloud-slash" : f.mal ? "warning" : "check")).renderingMode(.template).resizable().frame(width: 23.5, height: 23.5).accessibilityLabel(f.grande); Text(n > 0 ? "\(n) mal" : "Servidor").font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.6) }
        case .ancho:
            VStack(alignment: .leading, spacing: 0) {
                Text("Servidor: " + f.grande.lowercased()).font(.system(size: 15, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6)
                Text(Lienzo.gb(c.d?.libre) + " libres").font(.system(size: 15)).lineLimit(1)
                Text("CPU \(Mesa.pct(c.d?.cpu)) · \(c.grados)").font(.system(size: 15)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.6)
            }.frame(maxWidth: .infinity, alignment: .leading)
        case .linea: Text("Servidor: " + f.grande.lowercased())
        }
    }
}
