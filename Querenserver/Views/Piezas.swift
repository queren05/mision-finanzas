import SwiftUI

enum Toque { static func suave() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }; static func elige() { UISelectionFeedbackGenerator().selectionChanged() } }

struct Hunde: ButtonStyle {
    var escala: CGFloat = 0.96
    func makeBody(configuration c: Configuration) -> some View {
        c.label.scaleEffect(c.isPressed ? escala : 1).animation(.spring(response: 0.25, dampingFraction: 0.6), value: c.isPressed)
    }
}
extension View {
    func tarjeta(_ p: CGFloat = 18) -> some View {
        padding(p).frame(maxWidth: .infinity, alignment: .leading)
            .background { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.primary.opacity(0.16), lineWidth: 1.2) }
    }
    @ViewBuilder func cristal<S: Shape>(_ s: S) -> some View {
        if #available(iOS 26.0, *) { glassEffect(.regular.interactive(), in: s) }
        else { background(.regularMaterial, in: s).overlay(s.stroke(Color.primary.opacity(0.1), lineWidth: 1)) }
    }
}

struct Cabecera: View {
    var t: String; var accion: String? = nil; var f: (() -> Void)? = nil
    init(_ t: String, _ accion: String? = nil, _ f: (() -> Void)? = nil) { self.t = t; self.accion = accion; self.f = f }
    var body: some View {
        HStack {
            Text(t).font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
            Spacer()
            if let accion, let f { Button(accion) { Toque.suave(); f() }.font(.subheadline.weight(.semibold)).frame(minHeight: 36) }
        }.padding(.horizontal, 4)
    }
}
/// titulo y tarjeta debajo
struct Bloque<C: View>: View {
    var cab: Cabecera; var pie: String? = nil; @ViewBuilder var c: () -> C
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            cab; c()
            if let pie { Text(pie).font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 16) }
        }
    }
}
/// filas con raya fina entre ellas
struct Filas<D: RandomAccessCollection, ID: Hashable, C: View>: View {
    var d: D; var id: KeyPath<D.Element, ID>; var sangria: CGFloat = 58; @ViewBuilder var fila: (D.Element) -> C
    init(_ d: D, id: KeyPath<D.Element, ID>, sangria: CGFloat = 58, @ViewBuilder fila: @escaping (D.Element) -> C) { self.d = d; self.id = id; self.sangria = sangria; self.fila = fila }
    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(d.enumerated()), id: \.offset) { i, x in
                if i > 0 { Rectangle().fill(Color.primary.opacity(0.13)).frame(height: 0.5).padding(.leading, sangria).padding(.trailing, -16) }
                fila(x).padding(.vertical, 10)
            }
        }.padding(.vertical, -10).tarjeta(16)
    }
}

struct Redondo: View {
    var icono: String; var color: Color = .primary
    var body: some View { Image(systemName: icono).font(.system(size: 18, weight: .semibold)).foregroundStyle(color).frame(width: 44, height: 44).background(Color.primary.opacity(0.08), in: Circle()) }
}
struct Logo: View {
    var n: String; var apagado = false
    static let ic = ["Jellyfin": "jellyfin", "Jellyseerr": "jellyseerr", "Homepage": "homepage", "Immich": "immich", "Nextcloud": "nextcloud", "Radarr": "radarr", "Sonarr": "sonarr", "Prowlarr": "prowlarr", "Bazarr": "bazarr",
                     "qBittorrent": "qbittorrent", "Jellystat": "jellystat", "AdGuard": "adguard-home", "Minepanel": "minecraft", "Netdata": "netdata", "Flood": "flood", "n8n": "n8n"]
    var body: some View {
        if let i = Logo.ic[n] { Image("ic-" + i).resizable().scaledToFit().frame(width: 24, height: 24).frame(width: 44, height: 44).background(Color.primary.opacity(0.08), in: Circle()).saturation(apagado ? 0 : 1).opacity(apagado ? 0.6 : 1) }
        else { Redondo(icono: "server.rack") }
    }
}

/// imagen con memoria, para que los carteles no parpadeen al desplazarse
struct Foto: View {
    var ruta: String?; var letra = ""
    @EnvironmentObject private var casa: Casa
    @State private var img: UIImage?
    private static let memoria: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.countLimit = 300; return c }()
    static func tmdb(_ p: String?, _ w: String) -> String? { p.map { "https://image.tmdb.org/t/p/\(w)\($0)" } }
    var body: some View {
        ZStack {
            Color.primary.opacity(0.1)
            if let img { Image(uiImage: img).resizable().scaledToFill().transition(.opacity) }
            else { Text(letra).font(.footnote.weight(.bold)).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(6) }
        }
        .task(id: ruta) {
            guard let ruta else { img = nil; return }
            if let m = Foto.memoria.object(forKey: ruta as NSString) { img = m; return }
            img = nil
            if let d = await casa.imagen(ruta), let i = UIImage(data: d) { Foto.memoria.setObject(i, forKey: ruta as NSString); withAnimation(.easeOut(duration: 0.25)) { img = i } }
        }.accessibilityHidden(true)
    }
}
struct Mini: View {
    var ruta: String?; var t: String
    var body: some View {
        Foto(ruta: ruta, letra: t.split(separator: " ").prefix(2).compactMap { $0.first.map(String.init) }.joined()).frame(width: 44, height: 62).clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}
struct Cartel: View {
    var x: Titulo; var sub: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Color.clear.aspectRatio(2 / 3, contentMode: .fit).overlay { Foto(ruta: Foto.tmdb(x.cartel, "w342"), letra: x.titulo) }.clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            Text(x.titulo).font(.footnote.weight(.semibold)).lineLimit(1).padding(.top, 5)
            Text(sub).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }.contentShape(Rectangle()).accessibilityElement(children: .combine)
    }
}
struct Barra: View {
    var p: Double
    var body: some View { GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(Color.primary.opacity(0.13)); Capsule().fill(Color.acento).frame(width: max(p > 0 ? 5 : 0, g.size.width * min(1, p))) } }.frame(height: 5).animation(.spring(duration: 0.8), value: p) }
}
struct Chevron: View { var body: some View { Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(.tertiary) } }
struct Dato: View {
    var t: String; var v: String; var c: Color = .primary
    var body: some View { VStack(alignment: .leading, spacing: 1) { Text(t).font(.footnote).foregroundStyle(.secondary); Text(v).font(.headline).monospacedDigit().foregroundStyle(c).lineLimit(1).minimumScaleFactor(0.7) }.frame(maxWidth: .infinity, alignment: .leading) }
}
struct Datos: View {
    var l: [Dato]
    var body: some View { HStack(spacing: 14) { ForEach(l.indices, id: \.self) { i in if i > 0 { Rectangle().fill(Color.primary.opacity(0.16)).frame(width: 0.5, height: 38) }; l[i] } } }
}
struct Grande: ButtonStyle {
    var tipo = 0  // 0 principal, 1 secundario, 2 peligro
    @Environment(\.isEnabled) private var vale
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.headline).frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(tipo == 0 ? Color.black : tipo == 1 ? Color.primary : Color.mal)
            .background(tipo == 0 ? Color.acento : tipo == 1 ? Color.primary.opacity(0.12) : Color.mal.opacity(0.16), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .opacity(vale ? 1 : 0.45).scaleEffect(c.isPressed ? 0.97 : 1).animation(.spring(response: 0.25, dampingFraction: 0.6), value: c.isPressed)
    }
}
struct Pildora: ButtonStyle {
    var llena = true
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.subheadline.weight(.bold)).padding(.horizontal, 15).frame(minHeight: 38).foregroundStyle(llena ? Color.black : Color.primary)
            .background(llena ? Color.acento : Color.primary.opacity(0.12), in: Capsule()).scaleEffect(c.isPressed ? 0.94 : 1).animation(.spring(response: 0.25, dampingFraction: 0.6), value: c.isPressed)
    }
}
struct Fichas: View {
    var l: [(String, String)]; @Binding var v: String
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(l, id: \.0) { k, t in
                    Button { Toque.elige(); withAnimation(.spring(duration: 0.3)) { v = k } } label: {
                        Text(t).font(.subheadline.weight(.bold)).padding(.horizontal, 15).frame(height: 38).foregroundStyle(v == k ? Color.black : Color.primary).background(v == k ? Color.acento : Color.primary.opacity(0.12), in: Capsule())
                    }.buttonStyle(Hunde()).accessibilityAddTraits(v == k ? .isSelected : [])
                }
            }.padding(.horizontal, 16)
        }.padding(.horizontal, -16)
    }
}
struct Buscador: View {
    var pista: String; @Binding var t: String; var envia: () -> Void = {}
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(pista, text: $t).submitLabel(.search).autocorrectionDisabled().onSubmit(envia)
            if !t.isEmpty { Button { t = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.accessibilityLabel("Borrar") }
        }.padding(.horizontal, 14).frame(height: 46).background(Color.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
/// boton que espera a su orden
struct Espera<L: View>: View {
    var f: () async -> Void; @ViewBuilder var label: () -> L
    @State private var va = false
    var body: some View { Button { Toque.suave(); va = true; Task { await f(); va = false } } label: { label().opacity(va ? 0.4 : 1).overlay { if va { ProgressView() } } }.disabled(va) }
}
struct Vacio: View { var t: String; init(_ t: String) { self.t = t }; var body: some View { Text(t).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading).tarjeta() } }

/// la pantalla de cada pestaña: titulo grande y columna
struct Pantalla<C: View>: View {
    @EnvironmentObject private var casa: Casa
    var titulo: String; @ViewBuilder var c: () -> C
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    if let s = casa.sinRed { Label(s, systemImage: "wifi.slash").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ojo) }
                    c()
                }.padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 96).frame(maxWidth: 700).frame(maxWidth: .infinity)
            }
            .background(Color.black).refreshable { await casa.refresca(todo: true) }.navigationTitle(titulo).scrollDismissesKeyboard(.immediately)
        }
    }
}
