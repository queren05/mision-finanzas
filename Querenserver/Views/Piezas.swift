import SwiftUI

enum Toque { static func suave() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }; static func elige() { UISelectionFeedbackGenerator().selectionChanged() } }

struct Hunde: ButtonStyle {
    var escala: CGFloat = 0.96
    func makeBody(configuration c: Configuration) -> some View {
        c.label.scaleEffect(c.isPressed ? escala : 1).animation(.spring(response: 0.25, dampingFraction: 0.6), value: c.isPressed)
    }
}
/// filas y botones sueltos: se hunden un poco y se apagan al tocarlos
struct Toca: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View { c.label.scaleEffect(c.isPressed ? 0.975 : 1).opacity(c.isPressed ? 0.6 : 1).animation(.spring(response: 0.28, dampingFraction: 0.7), value: c.isPressed) }
}

/// cada bloque entra desde abajo, uno detras de otro
struct Entra: ViewModifier {
    var i: Int
    @State private var si = false
    @Environment(\.accessibilityReduceMotion) private var quieto
    func body(content: Content) -> some View {
        content.opacity(si ? 1 : 0).offset(y: si || quieto ? 0 : 26).scaleEffect(si || quieto ? 1 : 0.97, anchor: .top)
            .onAppear { guard !si else { return }; withAnimation(.spring(duration: 0.6, bounce: 0.2).delay(Double(min(i, 8)) * 0.055)) { si = true } }
    }
}

/// hueco gris con un brillo que pasa, mientras llegan los datos
struct Brillo: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var quieto
    func body(content: Content) -> some View {
        if quieto { content.opacity(0.6) }
        else { TimelineView(.animation(minimumInterval: 1 / 30)) { t in
            let x = t.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.5) / 1.5
            content.mask(LinearGradient(stops: [.init(color: .black.opacity(0.45), location: x * 1.6 - 0.6), .init(color: .black, location: x * 1.6 - 0.3), .init(color: .black.opacity(0.45), location: x * 1.6)], startPoint: .leading, endPoint: .trailing))
        } }
    }
}
struct Hueso: View {
    var n = 4
    var body: some View {
        VStack(spacing: 20) { ForEach(0..<n, id: \.self) { i in HStack(spacing: 14) { RoundedRectangle(cornerRadius: 9).frame(width: 44, height: 62); VStack(alignment: .leading, spacing: 9) { Capsule().frame(width: 150 - CGFloat(i % 3) * 28, height: 13); Capsule().frame(width: 100 + CGFloat(i % 2) * 34, height: 10) }; Spacer() } } }
            .foregroundStyle(Color.primary.opacity(0.13)).modifier(Brillo()).tarjeta(16).accessibilityLabel("Cargando")
    }
}
struct HuesoCarteles: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 12, alignment: .top)], spacing: 18) { ForEach(0..<9, id: \.self) { _ in VStack(alignment: .leading, spacing: 8) { RoundedRectangle(cornerRadius: 12, style: .continuous).aspectRatio(2 / 3, contentMode: .fit); Capsule().frame(width: 70, height: 10) } } }
            .foregroundStyle(Color.primary.opacity(0.13)).modifier(Brillo()).accessibilityLabel("Cargando")
    }
}

/// grafica viva: se dibuja al entrar, late en el ultimo punto y se recorre dejando el dedo
struct GraficaViva: View {
    var v: [Double]; @Binding var toca: Int?
    @State private var hasta = 0.0
    @Environment(\.accessibilityReduceMotion) private var quieto
    var body: some View {
        GeometryReader { g in
            let r = CGRect(origin: .zero, size: g.size), p = Onda.puntos(v, r)
            ZStack {
                Onda(v: v, cerrada: true).fill(LinearGradient(colors: [Color.acento.opacity(0.42), Color.acento.opacity(0)], startPoint: .top, endPoint: .bottom)).opacity(hasta)
                Onda(v: v).trim(from: 0, to: hasta).stroke(Color.acento, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                if let i = toca, p.indices.contains(i) {
                    Rectangle().fill(Color.primary.opacity(0.3)).frame(width: 1, height: g.size.height).position(x: p[i].x, y: g.size.height / 2)
                    Circle().fill(Color.primary).frame(width: 11, height: 11).position(p[i])
                } else if let u = p.last, hasta > 0.99 {
                    if !quieto { Circle().fill(Color.acento).frame(width: 9, height: 9).phaseAnimator([0.0, 1.0]) { c, f in c.scaleEffect(1 + f * 2.6).opacity(0.5 * (1 - f)) } animation: { $0 == 0 ? nil : .easeOut(duration: 1.7) }.position(u) }
                    Circle().fill(Color.acento).frame(width: 9, height: 9).position(u).transition(.scale)
                }
            }
            .contentShape(Rectangle())
            .gesture(LongPressGesture(minimumDuration: 0.16).sequenced(before: DragGesture(minimumDistance: 0)).onChanged { x in
                guard case .second(true, let d) = x, v.count > 1 else { return }
                let i = min(v.count - 1, max(0, Int(((d?.location.x ?? g.size.width) / max(1, g.size.width) * CGFloat(v.count - 1)).rounded())))
                if toca != i { toca = i; Toque.elige() }
            }.onEnded { _ in withAnimation(.easeOut(duration: 0.2)) { toca = nil } })
        }
        .animation(.smooth(duration: 0.7), value: v)
        .onChange(of: v.isEmpty, initial: true) { _, no in if !no { withAnimation(quieto ? nil : .easeInOut(duration: 1.15).delay(0.15)) { hasta = 1 } } }
    }
}

extension View {
    func entra(_ i: Int = 0) -> some View { modifier(Entra(i: i)) }
    /// el cartel crece hasta convertirse en la ficha (iOS 18)
    @ViewBuilder func origen(_ id: String, _ ns: Namespace.ID, _ radio: CGFloat = 16) -> some View { if #available(iOS 18.0, *) { matchedTransitionSource(id: id, in: ns) { $0.clipShape(RoundedRectangle(cornerRadius: radio, style: .continuous)) } } else { self } }
    @ViewBuilder func crece(_ id: String, _ ns: Namespace.ID) -> some View { if #available(iOS 18.0, *) { navigationTransition(.zoom(sourceID: id, in: ns)) } else { self } }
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
/// filas con raya fina entre ellas; al cambiar la lista, se mueven en vez de saltar
struct Filas<D: RandomAccessCollection, ID: Hashable, C: View>: View {
    private struct Una: Identifiable { var i: Int; var x: D.Element; var id: ID }
    var d: D; var id: KeyPath<D.Element, ID>; var sangria: CGFloat = 58; @ViewBuilder var fila: (D.Element) -> C
    init(_ d: D, id: KeyPath<D.Element, ID>, sangria: CGFloat = 58, @ViewBuilder fila: @escaping (D.Element) -> C) { self.d = d; self.id = id; self.sangria = sangria; self.fila = fila }
    var body: some View {
        let l = d.enumerated().map { Una(i: $0.offset, x: $0.element, id: $0.element[keyPath: id]) }
        LazyVStack(spacing: 0) {
            ForEach(l) { u in
                VStack(spacing: 0) {
                    Rectangle().fill(Color.primary.opacity(u.i > 0 ? 0.13 : 0)).frame(height: 0.5).padding(.leading, sangria).padding(.trailing, -16)
                    fila(u.x).padding(.vertical, 10)
                }.transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }.padding(.vertical, -10).tarjeta(16).animation(.smooth(duration: 0.35), value: l.map(\.id))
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

struct Foto: View {
    var ruta: String?; var letra = ""
    @Environment(Casa.self) private var casa
    @State private var img: UIImage?
    static func tmdb(_ p: String?, _ w: String) -> String? { p.map { "/img/\(w.dropFirst())\($0)" } }
    init(ruta: String?, letra: String = "") { self.ruta = ruta; self.letra = letra; _img = State(initialValue: ruta.flatMap { Almacen.uno.enMemoria($0) }) }
    var body: some View {
        ZStack {
            Color.primary.opacity(0.1)
            if let img { Image(uiImage: img).resizable().scaledToFill().transition(.opacity) }
            else { Text(letra).font(.footnote.weight(.bold)).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(6) }
        }
        .task(id: ruta) {
            guard let ruta, !Casa.demo else { return }
            if let m = Almacen.uno.enMemoria(ruta) { img = m; return }
            let pase = casa.pase, t = Date()
            guard let i = await Task.detached(priority: .userInitiated, operation: { await Almacen.uno.trae(ruta, pase) }).value, !Task.isCancelled else { return }
            // si ha sido inmediato, sin fundido
            if Date().timeIntervalSince(t) < 0.06 { img = i } else { withAnimation(.easeOut(duration: 0.2)) { img = i } }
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
    var x: Titulo; var sub: String; var ns: Namespace.ID
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Color.clear.aspectRatio(2 / 3, contentMode: .fit).overlay { Foto(ruta: Foto.tmdb(x.cartel, "w342"), letra: x.titulo) }.clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous)).origen(x.clave, ns, 12)  // solo la imagen: si no, la esquina redonda se come la fecha
            Text(x.titulo).font(.footnote.weight(.semibold)).lineLimit(2).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true).padding(.top, 5)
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
    var body: some View { VStack(alignment: .leading, spacing: 1) { Text(t).font(.footnote).foregroundStyle(.secondary); Text(v).font(.headline).monospacedDigit().foregroundStyle(c).lineLimit(1).minimumScaleFactor(0.7).contentTransition(.numericText()).animation(.smooth, value: v) }.frame(maxWidth: .infinity, alignment: .leading) }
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
/// calidad con la que se pide
struct Calidad: View {
    @Environment(Casa.self) private var casa
    var tipo: String; @Binding var v: Int
    var body: some View {
        let l = casa.perfiles.filter { $0.tipos.contains(tipo) }
        if l.count > 1 {
            VStack(alignment: .leading, spacing: 8) {
                Text("Calidad").font(.subheadline.weight(.bold)).foregroundStyle(.secondary)
                Fichas(l: l.map { (String($0.id), $0.n) }, v: Binding(get: { String(v) }, set: { v = Int($0) ?? 4 }))
                Text(l.first { $0.id == v }?.q ?? "").font(.footnote).foregroundStyle(.secondary).contentTransition(.opacity)
            }
        }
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
    @Environment(Casa.self) private var casa
    var titulo: String; @ViewBuilder var c: () -> C
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    if let s = casa.sinRed { Label(s, systemImage: "wifi.slash").symbolEffect(.pulse).font(.subheadline.weight(.semibold)).foregroundStyle(Color.ojo).transition(.move(edge: .top).combined(with: .opacity)) }
                    c()
                }.animation(.smooth, value: casa.sinRed).padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 28).frame(maxWidth: 700).frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden).background(Color.black).refreshable { await casa.refresca(todo: true); Toque.suave() }.navigationTitle(titulo).scrollDismissesKeyboard(.immediately)
            .modifier(BordeSuave())
        }
    }
}

/// en iOS 26 el contenido se difumina bajo el titulo en vez de cortarse con una franja
private struct BordeSuave: ViewModifier {
    func body(content: Content) -> some View { if #available(iOS 26.0, *) { content.scrollEdgeEffectStyle(.soft, for: .top) } else { content } }
}
