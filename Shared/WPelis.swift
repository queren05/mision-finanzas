import SwiftUI
import WidgetKit

// Traduccion de 4-pedir-peli y 5-peticiones. Medidas en puntos sobre 162x162, 342x162 y 342x358.

/// la entrada de cine: un rectangulo con dos muescas, en un solo trazo
struct EntradaCine: Shape {
    func path(in q: CGRect) -> Path {
        let R: CGFloat = 18, N: CGFloat = 11, m = q.height * 0.62, w = q.width, h = q.height
        var p = Path()
        p.move(to: CGPoint(x: R, y: 0)); p.addLine(to: CGPoint(x: w - R, y: 0))
        p.addArc(center: CGPoint(x: w - R, y: R), radius: R, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: w, y: m - N)); p.addArc(center: CGPoint(x: w, y: m), radius: N, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
        p.addLine(to: CGPoint(x: w, y: h - R)); p.addArc(center: CGPoint(x: w - R, y: h - R), radius: R, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: R, y: h)); p.addArc(center: CGPoint(x: R, y: h - R), radius: R, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        p.addLine(to: CGPoint(x: 0, y: m + N)); p.addArc(center: CGPoint(x: 0, y: m), radius: N, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
        p.addLine(to: CGPoint(x: 0, y: R)); p.addArc(center: CGPoint(x: R, y: R), radius: R, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.closeSubpath(); return p
    }
}

struct WPedirVista: View, Pintado {
    var tam: TamW
    let p = Paleta.cine, w = "pedir", c = Mesa(ahora: .distantPast, d: nil, m: Ordenes())
    private static let mas = [("download-simple", "Descargas", "descargas"), ("film-strip", "Biblioteca", "biblioteca"), ("play", "Jellyfin", "jellyfin"), ("house", "Panel", "inicio")]
    var body: some View {
        Escala(tam: tam, p: p) { W0, H0 in
            let W = W0 - 32, H = H0 - 32
            Group {
                switch tam {
                case .s: entrada(W, H, "Pedir peli", 20, 34)
                case .m: HStack(spacing: 8) { entrada(W - 112, H, "Pedir peli", 28, 34); VStack(spacing: 8) { ForEach(0..<2, id: \.self) { losa($0, 104, (H - 8) / 2) } } }
                case .l: VStack(spacing: 8) {
                    entrada(W, H - 136, "Pedir una peli o una serie", 28, 40, "Se abre en Jellyseerr")
                    ForEach(0..<2, id: \.self) { r in HStack(spacing: 8) { ForEach(0..<2, id: \.self) { losa(r * 2 + $0, (W - 8) / 2, 60) } } }
                }
                }
            }.padding(16)
        }.fontDesign(.rounded)
    }
    private func entrada(_ w: CGFloat, _ h: CGFloat, _ s: String, _ f: CGFloat, _ i: CGFloat, _ l: String? = nil) -> some View {
        let oscuro = Color(0x4A0230)
        return abre("jellyseerr") {
            ZStack {
                EntradaCine().fill(p.acento)
                VStack(alignment: .leading, spacing: 4) {
                    icono("ticket-fill", i).foregroundStyle(oscuro); Spacer(minLength: 0)
                    izq(Text(s).font(.system(size: f, weight: .bold)).foregroundStyle(oscuro).lineLimit(2).multilineTextAlignment(.leading))
                    if let l { izq(t(l, 15, .regular, oscuro)) }
                }.frame(width: w - 40, height: h - 26, alignment: .leading)
            }.frame(width: w, height: h)
        }
    }
    private func losa(_ i: Int, _ w: CGFloat, _ h: CGFloat) -> some View {
        let x = Self.mas[i]
        return abre(x.2) { VStack(alignment: .leading, spacing: 4) { icono(x.0).foregroundStyle(p.acento); izq(t(x.1, 13, .semibold)) }.padding(.horizontal, 12).frame(width: w, height: h).background(p.pozo, in: RoundedRectangle(cornerRadius: 16, style: .continuous)) }
    }
}

struct WPeticionesVista: View, Pintado {
    var c: Mesa; var tam: TamW
    let p = Paleta.cine, w = "peticiones"
    private var todas: [Estado.Pedida] { c.d?.pet ?? [] }
    private var n: Int { max(c.d?.petn ?? 0, todas.count) }
    /// la que ya tiene una orden en marcha deja paso a la siguiente
    private var primera: Estado.Pedida? { todas.first { c.peticion($0.id)?.busca != true } ?? todas.first }
    static func titulo(_ c: Mesa) -> String {
        guard let d = c.d else { return "Sin datos" }
        let n = max(d.petn, d.pet?.count ?? 0)
        return d.pet == nil ? "Sin noticias" : n > 0 ? "\(n) por aprobar" : "Nada por aprobar"
    }
    private var titulo: String { Self.titulo(c) }
    private var viejo: String? { c.pasado ? (tam == .s ? "Hace " : "Dato de hace ") + Lienzo.tramo(c.edad) : nil }

    var body: some View {
        Escala(tam: tam, p: p) { W, H in
            Group {
                if todas.isEmpty { vacio(W - 40).padding(.horizontal, 20).padding(.top, 16).padding(.bottom, tam == .m ? 16 : 20) }
                else if tam == .s { chico(primera!).padding(20) }
                else if tam == .m && n == 1 { una(todas[0]).padding(.horizontal, 20).padding(.vertical, 16) }
                else { lista(W - 40, H - 32).padding(.horizontal, 20).padding(.vertical, 16) }
            }
        }.fontDesign(.rounded)
    }
    private func bajo(_ x: Estado.Pedida, _ f: CGFloat = 15) -> some View { let o = c.peticion(x.id); return izq(t(o?.texto ?? x.tipo, f, .regular, o != nil ? p.acento : p.gris, min: 0.85)) }
    private func boton(_ x: Estado.Pedida, _ si: Bool, _ f: CGFloat = 13, alto: CGFloat = 32, ancho: CGFloat? = nil) -> some View {
        let b = c.peticion(x.id)?.busca == true, s = si ? "Aprobar" : "Rechazar"
        return BotonA(w: w, a: si ? "approve" : "decline", n: String(x.id), apagado: b, voz: s + " " + x.nombre) { pildora(s, f, alto: alto, ancho: ancho, lleno: si ? p.acento : nil, apagado: b) }.frame(width: ancho)
    }
    private func dibujo(_ x: Estado.Pedida, _ si: Bool, _ i: String, _ alto: CGFloat, redondo: Bool = false) -> some View {
        let b = c.peticion(x.id)?.busca == true
        return BotonA(w: w, a: si ? "approve" : "decline", n: String(x.id), apagado: b, voz: (si ? "Aprobar " : "Rechazar ") + x.nombre) {
            icono(i).foregroundStyle(si && !b ? p.fondo : p.tinta.opacity(b ? 0.6 : 1)).frame(maxWidth: redondo ? alto : .infinity).frame(height: alto)
                .background { if si { Capsule().fill(b ? p.tinta.opacity(0.135) : p.acento) } else { Capsule().strokeBorder(p.tinta.opacity(0.25), lineWidth: 1) } }.contentShape(Capsule())
        }
    }
    private func va(_ s: String, _ a: String, _ f: CGFloat, _ alto: CGFloat, lleno: Bool = false) -> some View { abre(a) { pildora(s, f, alto: alto, lleno: lleno ? p.acento : nil) } }
    private func enlaces(_ alto: CGFloat, _ l: [(String, String)]) -> some View {
        VStack(spacing: 8) { ForEach(0..<(l.count / 2), id: \.self) { i in HStack(spacing: 8) { va(l[i * 2].0, l[i * 2].1, 15, alto); va(l[i * 2 + 1].0, l[i * 2 + 1].1, 15, alto) } } }.padding(.horizontal, -4)
    }

    private func vacio(_ W: CGFloat) -> some View {
        let nada = c.d?.pet != nil && n == 0, g: CGFloat = tam == .s ? 17 : tam == .m ? 28 : 34
        return VStack(alignment: .leading, spacing: tam == .l ? 12 : 0) {
            HStack(spacing: 4) { izq(t(viejo ?? "Peticiones", 15, .regular, p.gris, min: 0.85)); actualiza }.frame(height: 32)
            if tam == .l { icono(nada ? "check-circle-duotone" : "cloud-slash-duotone", 56).foregroundStyle(p.acento).accessibilityHidden(true) }
            izq(Text(titulo).font(.system(size: g, weight: .bold)).lineLimit(tam == .s ? 2 : 1).minimumScaleFactor(0.85).multilineTextAlignment(.leading))
            Spacer(minLength: 0)
            if tam == .l { enlaces(40, [("Descargas", "descargas"), ("Biblioteca", "biblioteca"), ("Jellyfin", "jellyfin"), ("Panel", "inicio")]) }
            HStack(spacing: 8) { va(tam == .s ? "Pedir algo" : "Pedir una peli", "jellyseerr", tam == .s ? 13 : 15, tam == .s ? 36 : 40, lleno: true); if tam == .m { va("Biblioteca", "biblioteca", 15, 40) } }.padding(.horizontal, -4)
        }.frame(width: W)
    }
    private func chico(_ x: Estado.Pedida) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                izq(t(viejo ?? titulo, 13, .regular, p.gris, min: 0.85))
                izq(Text(x.nombre).font(.system(size: 15, weight: .semibold)).lineLimit(2).minimumScaleFactor(0.85).multilineTextAlignment(.leading))
                bajo(x, 13)
            }.frame(height: 82, alignment: .topLeading)
            Spacer(minLength: 0)
            HStack(spacing: 8) { dibujo(x, false, "x-bold", 36); dibujo(x, true, "check-bold", 36) }.padding(.horizontal, -4)
        }
    }
    private func una(_ x: Estado.Pedida) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) { izq(t(viejo ?? titulo, 15, .regular, p.gris)); actualiza }.frame(height: 32)
            izq(t(x.nombre, 20, .bold, min: 0.7)); bajo(x); Spacer(minLength: 0)
            HStack(spacing: 8) { boton(x, false, 15, alto: 36); boton(x, true, 15, alto: 36) }.padding(.horizontal, -4)
        }
    }

    private enum Fila: Identifiable { case una(Estado.Pedida), mas; var id: Int { if case .una(let x) = self { return x.id }; return -1 } }
    private func lista(_ W: CGFloat, _ H: CGFloat) -> some View {
        let m = tam == .m, k = m ? 2 : 3, h = m ? 47 : min(200, ((H - 36) / CGFloat(min(3, n))).rounded(.down)), extra = n - todas.count
        let v = c.hoja(todas.map(Fila.una) + (extra > 0 ? [.mas] : []), k)
        return VStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) { izq(t(viejo ?? titulo, m ? 15 : 17, .semibold, min: 0.85)); flechas(v.pag, v.pags) }.frame(height: 32).padding(.trailing, 36)
                    ForEach(v.filas) { f in
                        switch f {
                        case .una(let x): if m { linea(x, h) } else { tarjeta(x, h) }
                        case .mas: abre("jellyseerr") { izq(t("Y \(extra) más en Jellyseerr", 13, .regular, p.gris)).frame(height: m ? h : 32) }
                        }
                    }
                    Spacer(minLength: 0)
                }
                actualiza
            }
            if !m && n == 1 { enlaces(44, [("Jellyseerr", "jellyseerr"), ("Biblioteca", "biblioteca")]) }
        }.frame(width: W)
    }
    private func linea(_ x: Estado.Pedida, _ h: CGFloat) -> some View {
        let o = c.peticion(x.id), larga = x.nombre.count > 24
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                izq(Text(x.nombre).font(.system(size: 13, weight: .semibold)).lineLimit(o != nil || !larga ? 1 : 2).minimumScaleFactor(o != nil ? 0.7 : 1).multilineTextAlignment(.leading))
                if o != nil || !larga { bajo(x, 13) }
            }
            HStack(spacing: 8) { dibujo(x, false, "x", 32, redondo: true).frame(width: 32); boton(x, true, ancho: 76) }.frame(width: 116).padding(.trailing, -4)
        }.frame(height: h)
    }
    private func tarjeta(_ x: Estado.Pedida, _ h: CGFloat) -> some View {
        let alta = h > 180
        return VStack(alignment: .leading, spacing: alta ? 6 : 4) {
            izq(Text(x.nombre).font(.system(size: alta ? 20 : 15, weight: .semibold)).lineLimit(alta ? 2 : 1).minimumScaleFactor(0.85).multilineTextAlignment(.leading))
            if alta { bajo(x) }
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                if alta { boton(x, false, 15, alto: 40); boton(x, true, 15, alto: 40) } else { bajo(x); boton(x, false, 15, ancho: 88); boton(x, true, 15, ancho: 84) }
            }
        }.padding(12).frame(height: h - 8).background(p.pozo, in: RoundedRectangle(cornerRadius: 16, style: .continuous)).padding(.horizontal, -4).frame(height: h, alignment: .top)
    }
}

struct WPeticionesBloqueo: View {
    var c: Mesa; var tam: WDescargasBloqueo.Tam
    var body: some View {
        let l = c.d?.pet ?? [], n = max(c.d?.petn ?? 0, l.count), s = WPeticionesVista.titulo(c), x = l.first { c.peticion($0.id)?.busca != true } ?? l.first
        switch tam {
        case .redondo:
            VStack(spacing: 0) {
                if n > 0 { Text("\(n)").font(.system(size: 22, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6) } else { Image("ph-" + (c.d?.pet != nil ? "check" : "cloud-slash")).renderingMode(.template).resizable().frame(width: 23.5, height: 23.5).accessibilityLabel(s) }
                Text(n == 1 ? "pedida" : n > 0 ? "pedidas" : "pelis").font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.6)
            }
        case .ancho:
            VStack(alignment: .leading, spacing: 0) {
                Text(s).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                Text(c.pasado ? "Dato de hace " + Lienzo.tramo(c.edad) : x?.nombre ?? "Pelis y series").font(.system(size: 15)).lineLimit(1).minimumScaleFactor(0.6)
                if let x { Text(x.tipo).font(.system(size: 15)).foregroundStyle(.secondary) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        case .linea: Text(n > 0 ? "Peticiones: \(n)" : s)
        }
    }
}
