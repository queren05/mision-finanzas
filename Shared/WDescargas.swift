import SwiftUI
import WidgetKit
#if WIDGET
import AppIntents
#endif

// Traduccion de 3-descargas/widget.js. Medidas en puntos sobre 162x162, 342x162 y 342x358.

private func doble(_ c: UInt32, _ o: UInt32, _ ac: Double = 1, _ ao: Double = 1) -> Color {
    Color(UIColor { t in let d = t.userInterfaceStyle == .dark, x = d ? o : c
        return UIColor(red: CGFloat((x >> 16) & 255) / 255, green: CGFloat((x >> 8) & 255) / 255, blue: CGFloat(x & 255) / 255, alpha: d ? ao : ac) })
}
enum WC {
    static let fondo = doble(0xFFFFFF, 0x15171B), pozo = doble(0xF1F4F8, 0x24272D), tinta = doble(0x1A1A1A, 0xEFEFEF), gris = doble(0x1A1A1A, 0xEFEFEF, 0.7, 0.7)
    static let acento = doble(0x1F5FD0, 0x7DB4FF), rojo = doble(0xC4281C, 0xFF9C8A), ambar = doble(0x8F5200, 0xFFC36B)
}

enum OrdenD: String { case pause, resume, refresca, atras, adelante }

/// boton del widget. En la app (capturas) se dibuja igual, sin accion
struct BotonW<L: View>: View {
    var o: OrdenD; var apagado = false; var voz: String; @ViewBuilder var l: () -> L
    var body: some View {
        #if WIDGET
        if apagado { l().accessibilityLabel(voz) } else { Button(intent: TocaDescargas(o)) { l() }.buttonStyle(.plain).accessibilityLabel(voz) }
        #else
        l()
        #endif
    }
}

struct Lienzo {
    var ahora: Date; var d: Estado?; var m: Memoria
    static let viejo = 40 * 60.0, respuesta = 30.0, nota = 5 * 60.0
    private var hoy: Double { ahora.timeIntervalSince1970 }
    var edad: Double { hoy - (d?.t ?? hoy) }
    var pasado: Bool { d != nil && edad > Lienzo.viejo }
    var fresco: Bool { (d?.t ?? 0) > m.at - 5 }
    /// nil si no hay orden pendiente, ya se quito el aviso o un estado posterior la confirma
    var orden: (texto: String, busca: Bool)? {
        guard let a = m.a, hoy - m.at <= Lienzo.nota, !(fresco && d!.pausa == (a == "pause")) else { return nil }
        return hoy - m.at < Lienzo.respuesta ? (a == "pause" ? "Pausando" : "Reanudando", true) : (fresco ? "Sin cambios" : "Sin respuesta", false)
    }
    static func tramo(_ s: Double) -> String { let m = Int(max(1, (s / 60).rounded())); return m < 60 ? "\(m) min" : m < 2880 ? "\(m / 60) h" : "\(m / 1440) días" }
    static func gb(_ n: Double?) -> String {
        guard let n else { return "– GB" }
        var s = String(Int(n.rounded())), r = ""; while s.count > 3 { r = "." + s.suffix(3) + r; s.removeLast(3) }
        return s + r + " GB"
    }
    var lista: [Estado.Bajada] {
        let r = ["ayuda": 0, "baja": 1, "entrando": 2]
        return (d?.dl ?? []).sorted { (r[$0.st] ?? 3, $0.id) < (r[$1.st] ?? 3, $1.id) }
    }
    var n: Int { max(d?.dln ?? 0, lista.count) }
    var linea: (texto: String, mal: Bool) {
        if let o = orden { return (o.texto, !o.busca) }
        if pasado { return ("Dato de hace " + Lienzo.tramo(edad), true) }
        let v = (d?.baja ?? "").replacingOccurrences(of: ".", with: ",")
        return (d?.pausa == true ? "Todo en pausa" : v.isEmpty ? "Sin velocidad" : v, false)
    }
    var grande: String { d == nil ? "Sin datos" : d!.dl == nil ? "Sin noticias" : n > 0 ? "\(n) \(n == 1 ? "descarga" : "descargas")" : "Nada bajando" }
    static func falta(_ x: Estado.Bajada) -> String {
        x.st != "baja" ? ["turno": "En cola", "espera": "Esperando", "nadie": "Sin fuentes", "pausa": "En pausa", "entrando": "Entrando", "ayuda": "No ha entrado"][x.st] ?? "Esperando" : x.min >= 0 ? tramo(x.min * 60) : "Bajando"
    }
    static func mal(_ x: Estado.Bajada) -> Bool { x.st == "ayuda" || x.st == "nadie" }
    static func color(_ libre: Double?) -> Color { let n = libre ?? 999; return n < 75 ? WC.rojo : n < 150 ? WC.ambar : WC.tinta }
}

struct WDescargasVista: View {
    enum Tam { case s, m, l }
    var c: Lienzo; var tam: Tam
    private var on: Bool { c.d?.pausa == true }
    private var busca: Bool { c.orden?.busca == true }

    /// dibuja a la medida del original y escala el conjunto hasta llenar el widget
    var body: some View {
        GeometryReader { g in
            let k: CGSize = tam == .s ? CGSize(width: 162, height: 162) : tam == .m ? CGSize(width: 342, height: 162) : CGSize(width: 342, height: 358)
            let e = min(g.size.width / k.width, g.size.height / k.height), W = g.size.width / e, H = g.size.height / e
            dibujo(W, H).frame(width: W, height: H).scaleEffect(e, anchor: .topLeading)
        }.lineSpacing(3).foregroundStyle(WC.tinta).environment(\.dynamicTypeSize, .large)
    }
    @ViewBuilder private func dibujo(_ W: CGFloat, _ H: CGFloat) -> some View {
        switch tam {
        case .s: chico(W - 40).padding(20)
        case .m: medio(W - 40, H - 36).padding(.horizontal, 20).padding(.top, 16).padding(.bottom, c.lista.isEmpty ? 16 : 20)
        case .l: largo(W - 40, H - 40).padding(.horizontal, 20).padding(.bottom, 20).padding(.top, c.lista.isEmpty ? 16 : 20)
        }
    }

    // ---- piezas
    private func t(_ s: String, _ f: CGFloat, _ w: Font.Weight, _ col: Color = WC.tinta, min: CGFloat = 1) -> some View { Text(s).font(.system(size: f, weight: w)).foregroundStyle(col).lineLimit(1).minimumScaleFactor(min) }
    private func icono(_ n: String, _ f: CGFloat = 20) -> some View { Image("ph-" + n).renderingMode(.template).resizable().frame(width: f, height: f) }
    private func abre<V: View>(_ a: String = "descargas", @ViewBuilder _ v: () -> V) -> some View { Link(destination: URL(string: "querenserver://" + a)!, label: v) }
    private func barra(_ x: Estado.Bajada, _ w: CGFloat, _ h: CGFloat = 8) -> some View {
        ZStack(alignment: .leading) { Rectangle().fill(WC.tinta.opacity(0.15)); Rectangle().fill(Lienzo.mal(x) ? WC.rojo : WC.acento).frame(width: x.pct > 0 ? max(4, w * CGFloat(x.pct) / 100) : 0) }
            .frame(width: w, height: h).clipShape(Capsule()).accessibilityLabel("Al \(x.pct) por ciento")
    }
    private func pildora(_ s: String, _ f: CGFloat, alto: CGFloat, lleno: Bool, apagado: Bool = false, ancho: CGFloat? = nil) -> some View {
        Text(s).font(.system(size: f, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(lleno && !apagado ? WC.fondo : WC.tinta.opacity(apagado ? 0.63 : 1))
            .frame(maxWidth: ancho ?? .infinity).frame(height: alto)
            .background { if lleno { Capsule().fill(WC.tinta.opacity(apagado ? 0.135 : 1)) } else { Capsule().strokeBorder(WC.tinta.opacity(0.25), lineWidth: 1) } }.contentShape(Capsule())
    }
    private func llave(_ f: CGFloat, _ alto: CGFloat, _ ancho: CGFloat? = nil) -> some View {
        BotonW(o: on ? .resume : .pause, apagado: busca, voz: on ? "Seguir con todas las descargas" : "Pausar todas las descargas") { pildora(on ? "Seguir" : "Pausar", f, alto: alto, lleno: true, apagado: busca, ancho: ancho) }
    }
    private func va(_ s: String, _ a: String, _ f: CGFloat, _ alto: CGFloat, lleno: Bool = false) -> some View { abre(a) { pildora(s, f, alto: alto, lleno: lleno) } }
    private var actualiza: some View { BotonW(o: .refresca, voz: "Actualizar") { icono("actualizar").foregroundStyle(WC.gris).frame(width: 32, height: 32, alignment: .trailing).contentShape(Rectangle()) } }
    private func libres(_ f: CGFloat, min: CGFloat = 1) -> some View { t(Lienzo.gb(c.d?.libre) + " libres", f, .semibold, Lienzo.color(c.d?.libre), min: min) }
    private func izq<V: View>(_ v: V) -> some View { v.frame(maxWidth: .infinity, alignment: .leading) }

    // ---- pequeño
    private func chico(_ W: CGFloat) -> some View {
        let x = c.lista.first, ln = c.linea, o = c.orden
        let cab = x != nil && !ln.mal && o == nil ? c.grande : x != nil || ln.mal && c.d != nil || o != nil ? ln.texto.replacingOccurrences(of: "Dato de h", with: "H") : "Descargas"
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                izq(t(cab, x != nil ? 13 : 15, .regular, x != nil && ln.mal ? WC.rojo : WC.gris, min: 0.8))
                if let x {
                    izq(Text(x.nombre).font(.system(size: 13, weight: .semibold)).lineLimit(2).multilineTextAlignment(.leading))
                    barra(x, W)
                    izq(t((x.st == "ayuda" || x.st == "entrando" ? "" : "\(x.pct)% · ") + Lienzo.falta(x), 13, .regular, Lienzo.mal(x) ? WC.rojo : WC.gris, min: 0.85))
                } else {
                    izq(t(c.grande, 17, .bold, min: 0.85))
                    if c.d != nil { izq(libres(15, min: 0.85)) } else { t("Aún no llega", 15, .regular, WC.gris) }
                }
            }.frame(width: W, height: 78, alignment: .topLeading)
            Spacer(minLength: 0)
            Group { if c.d != nil && (x != nil || on) { llave(13, 36) } else { pildora("Pedir algo", 13, alto: 36, lleno: false) } }.padding(.horizontal, -4)
        }
    }

    // ---- lista con paginas
    private struct Hoja { var filas: [Estado.Bajada]; var mas: Bool; var pag: Int; var pags: Int }
    private func hoja(_ caben: Int) -> Hoja {
        let l = c.lista, extra = c.n > l.count, total = l.count + (extra ? 1 : 0), k = max(1, caben), pags = (total + k - 1) / k, p = min(c.m.pag, max(0, pags - 1))
        let i = p * k, f = min(total, i + k)
        return Hoja(filas: i < l.count ? Array(l[i..<min(f, l.count)]) : [], mas: extra && f == total, pag: p, pags: pags)
    }
    @ViewBuilder private func flechas(_ h: Hoja) -> some View {
        if h.pags > 1 {
            HStack(spacing: 1) {
                BotonW(o: .atras, apagado: h.pag == 0, voz: "Página anterior") { icono("atras").foregroundStyle(WC.gris.opacity(h.pag == 0 ? 0.6 : 1)).frame(width: 32, height: 32).contentShape(Rectangle()) }
                BotonW(o: .adelante, apagado: h.pag == h.pags - 1, voz: "Página siguiente") { icono("adelante").foregroundStyle(WC.gris.opacity(h.pag == h.pags - 1 ? 0.6 : 1)).frame(width: 32, height: 32).contentShape(Rectangle()) }
            }
        }
    }
    private func otras(_ h: CGFloat) -> some View { abre { izq(t("Y \(c.n - c.lista.count) más", 13, .regular, WC.gris)).frame(height: h) } }
    private func corta(_ x: Estado.Bajada, _ w: CGFloat, _ h: CGFloat) -> some View {
        abre { VStack(alignment: .leading, spacing: 6) {
            izq(t(x.nombre, 13, .semibold))
            HStack(spacing: 8) { barra(x, w - 128); t((x.st == "ayuda" || x.st == "entrando" ? "" : "\(x.pct)% · ") + Lienzo.falta(x), 13, .regular, Lienzo.mal(x) ? WC.rojo : WC.gris).frame(width: 120, alignment: .trailing) }.frame(width: w)
        }.frame(width: w, height: h) }
    }
    private func entera(_ x: Estado.Bajada, _ w: CGFloat, _ h: CGFloat) -> some View {
        abre { VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) { izq(t(x.nombre, 13, .semibold)); t("\(x.pct)%", 13, .semibold).fixedSize() }
            barra(x, w, 6)
            HStack(spacing: 8) { izq(t(x.mas, 13, .regular, WC.gris)); t((x.st == "baja" && x.min >= 0 ? "Faltan " : "") + Lienzo.falta(x), 13, .regular, Lienzo.mal(x) ? WC.rojo : WC.gris).fixedSize() }
        }.frame(width: w, height: h) }
    }

    // ---- sin nada bajando
    private func quieto(_ g: CGFloat, _ w: CGFloat) -> some View {
        let raro = c.pasado || c.orden != nil, e: CGFloat = g > 28 ? 4 : 0
        return VStack(alignment: .leading, spacing: e) {
            HStack(spacing: 8) { izq(t(raro ? c.linea.texto : "Descargas", 15, .regular, raro ? WC.rojo : WC.gris)); actualiza }.frame(width: w, height: 32)
            abre { VStack(alignment: .leading, spacing: e) {
                izq(t(c.grande, g, .bold)).frame(height: g + 6)
                if c.d == nil { izq(t("Aún no ha llegado nada", 15, .regular, WC.gris)) } else if g <= 28 { izq(libres(15)) }
            } }
        }.frame(width: w)
    }
    @ViewBuilder private var primero: some View { if on { llave(15, 36) } else { va("Pedir algo", "pedir", 15, 36, lleno: true) } }

    // ---- mediano
    @ViewBuilder private func medio(_ W: CGFloat, _ H: CGFloat) -> some View {
        let ln = c.linea, avisa = c.orden != nil || ln.mal
        if c.lista.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                quieto(28, W); Spacer(minLength: 0)
                HStack(spacing: 8) { primero; va(c.d?.limpiar != nil ? "Limpiar " + Lienzo.gb(c.d?.limpiar) : "Biblioteca", "biblioteca", 15, 36) }.padding(.horizontal, -4)
            }
        } else {
            let h = hoja(Int((H - 32) / 47)), titulo = t(avisa ? ln.texto : c.grande, avisa ? 15 : 20, .bold, ln.mal ? WC.rojo : WC.tinta, min: 0.75)
            ZStack(alignment: .topTrailing) {
                VStack(alignment: .leading, spacing: 0) {
                    if c.n == 1 {
                        izq(titulo).frame(height: 32).padding(.trailing, 72).frame(height: 40, alignment: .top)
                        entera(c.lista[0], W, 50); Spacer(minLength: 0)
                        HStack(spacing: 8) { izq(libres(13)); if !avisa { t(ln.texto, 13, .regular, WC.gris).fixedSize() } }.frame(width: W)
                    } else {
                        HStack(spacing: 8) { izq(titulo); flechas(h) }.frame(height: 32).padding(.trailing, 72)
                        ForEach(h.filas) { corta($0, W, 47) }
                        if h.mas { otras(47) }
                        Spacer(minLength: 0)
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                HStack(spacing: 8) {
                    BotonW(o: on ? .resume : .pause, apagado: busca, voz: on ? "Seguir con todas las descargas" : "Pausar todas las descargas") { icono(on ? "sigue" : "pausa").foregroundStyle(WC.tinta.opacity(busca ? 0.4 : 1)).frame(width: 32, height: 32).contentShape(Rectangle()) }
                    actualiza
                }.frame(height: 32)
            }
        }
    }

    // ---- grande
    private func caja(_ g: String, _ s: String, _ col: Color = WC.tinta) -> some View {
        abre("biblioteca") { VStack(alignment: .leading, spacing: 6) { izq(t(g, 20, .bold, col, min: 0.7)); izq(t(s, 15, .regular, WC.gris, min: 0.85)) }.padding(12).frame(height: 72).background(WC.pozo, in: RoundedRectangle(cornerRadius: 16, style: .continuous)) }
    }
    private var disco: some View { HStack(spacing: 8) { caja(Lienzo.gb(c.d?.libre), "libres", Lienzo.color(c.d?.libre)); caja(Lienzo.gb(c.d?.limpiar), "sin ver 3 meses") }.padding(.horizontal, -4) }
    @ViewBuilder private func largo(_ W: CGFloat, _ H: CGFloat) -> some View {
        if c.lista.isEmpty {
            VStack(alignment: .leading, spacing: 16) {
                quieto(34, W); if c.d != nil { disco }
                Spacer(minLength: 0)
                HStack(spacing: 8) { va("Jellyseerr", "jellyseerr", 15, 40); va("Jellyfin", "jellyfin", 15, 40) }.padding(.horizontal, -4)
                primero.padding(.horizontal, -4)
            }
        } else {
            let ln = c.linea, sitio = H - 62 - (c.n < 3 ? 78 : 0), k = max(1, Int((sitio - 32) / 56)), alto = min(92, (sitio - 32) / CGFloat(min(k, max(c.lista.count, 1)))), h = hoja(Int((sitio - 32) / alto + 0.01))
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 8) {
                    abre { VStack(alignment: .leading, spacing: 4) { izq(t(c.grande, 28, .bold, min: 0.8).contentTransition(.numericText()).widgetAccentable()).frame(height: 34); izq(t(ln.texto, 15, ln.mal ? .semibold : .regular, ln.mal ? WC.rojo : WC.gris, min: 0.85)).frame(height: 18) }.frame(height: 56, alignment: .topLeading) }
                    llave(15, 40, 84).frame(width: 84).padding(.trailing, -4)
                }.frame(width: W, height: 56)
                ZStack(alignment: .topTrailing) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 8) { if c.n < 3 { izq(t("Pelis y series", 17, .semibold)) } else { izq(libres(17, min: 0.85)) }; flechas(h) }.frame(height: 32).padding(.trailing, 36)
                        ForEach(h.filas) { entera($0, W, alto) }
                        if h.mas { otras(alto) }
                        Spacer(minLength: 0)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    actualiza
                }
                if c.n < 3 { disco.padding(.bottom, -4) }
            }
        }
    }
}

// ---- pantalla bloqueada
struct WDescargasBloqueo: View {
    enum Tam { case redondo, ancho, linea }
    var c: Lienzo; var tam: Tam
    var body: some View {
        let x = c.lista.first
        switch tam {
        case .redondo:
            if let x { Gauge(value: Double(x.pct), in: 0...100) { Text("Bajando") } currentValueLabel: { Text("\(x.pct)%") }.gaugeStyle(.accessoryCircularCapacity) }
            else { VStack(spacing: 2) { Image("ph-hecho").renderingMode(.template).resizable().frame(width: 23.5, height: 23.5).accessibilityLabel("Nada bajando"); Text("Bajadas").font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.6) } }
        case .ancho:
            VStack(alignment: .leading, spacing: x != nil ? 3 : 0) {
                Text(x?.nombre ?? c.grande).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                Text(c.pasado ? "Dato hace " + Lienzo.tramo(c.edad) : x.map { "\($0.pct)% · " + Lienzo.falta($0) } ?? Lienzo.gb(c.d?.libre) + " libres").font(.system(size: 15)).lineLimit(1).minimumScaleFactor(0.6)
                if let x { ProgressView(value: Double(x.pct), total: 100) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        case .linea: Text(c.pasado ? "Descargas: dato viejo" : c.grande)
        }
    }
}
