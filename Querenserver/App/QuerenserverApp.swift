import SwiftUI
import WidgetKit

@main struct QuerenserverApp: App {
    @State private var casa = Casa()
    @UIApplicationDelegateAdaptor(Delegado.self) private var delegado
    @Environment(\.scenePhase) private var fase
    init() {
        // titulos grandes con la letra redondeada, como el resto
        for (k, e) in [(true, UIFont.TextStyle.largeTitle), (false, .headline)] {
            let b = UIFont.systemFont(ofSize: k ? 32 : 17, weight: k ? .heavy : .bold)
            let f = b.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 0) } ?? b
            let g = UIFontMetrics(forTextStyle: e).scaledFont(for: f)
            if k { UINavigationBar.appearance().largeTitleTextAttributes = [.font: g] } else { UINavigationBar.appearance().titleTextAttributes = [.font: g] }
        }
    }
    var body: some Scene {
        WindowGroup {
            Group { if casa.token == nil { Entrada().transition(.opacity) } else { Raiz().transition(.opacity.combined(with: .scale(scale: 1.04))) } }.animation(.smooth(duration: 0.45), value: casa.token == nil)
                .environment(casa).fontDesign(.rounded).tint(Color.acento).preferredColorScheme(.dark)
                .onOpenURL { casa.abre($0) }
                .onChange(of: fase) { _, f in if f == .background { WidgetCenter.shared.reloadAllTimelines(); Avisador.programa() } }
                .task { if Casa.demo { casa.carga_demo() } else { await casa.recuerda() } }
        }
        .backgroundTask(.appRefresh(Avisador.tarea)) { Avisador.programa(); await Avisador.recoge() }
    }
}

struct Raiz: View {
    @Environment(Casa.self) private var casa
    @Environment(\.scenePhase) private var fase
    @Namespace private var ns
    @State private var muestra = false; @State private var vistas: Set<Pestana> = [.inicio]
    @Environment(\.accessibilityReduceMotion) private var quieto
    private func sitio(_ p: Pestana) -> Int { Pestana.allCases.firstIndex(of: p) ?? 0 }
    @ViewBuilder private func pantalla(_ p: Pestana) -> some View {
        switch p {
        case .inicio: Inicio()
        case .pedir: Pedir()
        case .descargas: Bajando()
        case .biblioteca: Biblioteca()
        case .servidor: Sala()
        }
    }
    private func globo(_ p: Pestana) -> Int { p == .descargas ? casa.descargas?.lista.count ?? 0 : p == .inicio ? casa.peticiones.count : 0 }
    var body: some View {
        ZStack(alignment: .bottom) {
            ForEach(Pestana.allCases) { p in
                if vistas.contains(p) || p == casa.tab {
                    let si = p == casa.tab
                    pantalla(p).opacity(si ? 1 : 0).offset(x: si || quieto ? 0 : (sitio(p) < sitio(casa.tab) ? -34 : 34)).scaleEffect(si || quieto ? 1 : 0.985)
                        .allowsHitTesting(si).accessibilityHidden(!si).zIndex(si ? 1 : 0).transition(.opacity)
                }
            }.animation(.smooth(duration: 0.3), value: casa.tab)
            if muestra, let a = casa.aviso {
                HStack(spacing: 10) { Image(systemName: casa.avisoMal ? "exclamationmark.triangle.fill" : "checkmark.circle.fill").foregroundStyle(casa.avisoMal ? Color.ojo : Color.bien).symbolEffect(.bounce, value: a); Text(a).font(.subheadline.weight(.semibold)).contentTransition(.opacity) }.padding(.horizontal, 20).padding(.vertical, 13).cristal(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 24).padding(.bottom, 82).transition(.move(edge: .bottom).combined(with: .opacity).combined(with: .scale(scale: 0.9))).zIndex(5).onTapGesture { withAnimation { muestra = false } }
            }
            barra.zIndex(6)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .task(id: "\(casa.tab.rawValue)-\(fase == .active)") {
            guard fase == .active else { return }
            var n = 0
            while !Task.isCancelled { if n % 45 == 0 { Task { await Avisador.recoge() } }; n += 1; await casa.refresca(); try? await Task.sleep(for: .seconds(1)) }
        }
        .onChange(of: casa.aviso) { _, a in
            guard let a else { return }
            withAnimation(.spring(duration: 0.4)) { muestra = true }; UIAccessibility.post(notification: .announcement, argument: a)
            Task { try? await Task.sleep(for: .seconds(max(3, Double(a.count) * 0.065))); if casa.aviso == a { withAnimation { muestra = false }; casa.aviso = nil } }
        }
        .onChange(of: casa.tab) { a, b in vistas.formUnion([a, b]) }
        .sheet(item: Binding(get: { casa.subida }, set: { casa.subida = $0 })) { EligeTitulo(t: $0) }
    }
    private var barra: some View {
        HStack(spacing: 0) {
            ForEach(Pestana.allCases) { t in
                let si = t == casa.tab
                Button { if !si { Toque.elige(); casa.tab = t } } label: {
                    VStack(spacing: 3) { Image(systemName: t.icono).font(.system(size: 19, weight: .semibold)).symbolVariant(si ? .fill : .none).symbolEffect(.bounce, value: si).frame(height: 24).overlay(alignment: .topTrailing) { if globo(t) > 0 { Text("\(globo(t))").font(.system(size: 10, weight: .heavy, design: .rounded)).monospacedDigit().contentTransition(.numericText()).foregroundStyle(.black).padding(.horizontal, 5).frame(minWidth: 16, minHeight: 16).background(t == .inicio ? Color.rosa : Color.acento, in: Capsule()).offset(x: 11, y: -5).transition(.scale) } }.animation(.spring(duration: 0.4, bounce: 0.4), value: globo(t)); Text(t.nombre).font(.system(size: 10, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7) }
                        .foregroundStyle(si ? Color.acento : Color.primary).frame(maxWidth: .infinity).frame(height: 54)
                        .background { if si { Capsule().fill(Color.primary.opacity(0.13)).matchedGeometryEffect(id: "t", in: ns) } }.contentShape(Capsule())
                }.buttonStyle(.plain).accessibilityAddTraits(si ? [.isSelected] : [])
            }
        }.padding(4).cristal(Capsule()).frame(maxWidth: 520).padding(.horizontal, 18).animation(.spring(response: 0.32, dampingFraction: 0.82), value: casa.tab).dynamicTypeSize(.large)
    }
}

struct Entrada: View {
    @Environment(Casa.self) private var casa
    @State private var u = ""; @State private var c = ""; @State private var e: String?; @State private var va = false
    var body: some View {
        VStack(spacing: 18) {
            Spacer(); Marca(size: 84).entra(0)
            Text("Querenserver").font(.largeTitle.weight(.heavy)).entra(1)
            Text("Entra con tu usuario de Jellyfin.").foregroundStyle(.secondary)
            VStack(spacing: 0) {
                TextField("Usuario", text: $u).textContentType(.username).textInputAutocapitalization(.never).autocorrectionDisabled().frame(height: 54)
                Rectangle().fill(Color.primary.opacity(0.14)).frame(height: 0.5)
                SecureField("Contraseña", text: $c).textContentType(.password).frame(height: 54).onSubmit { entra() }
            }.padding(.vertical, -18).tarjeta()
            Button(va ? "Entrando…" : "Entrar") { entra() }.buttonStyle(Grande()).disabled(va || u.isEmpty || c.isEmpty)
            if let e { Text(e).font(.subheadline).foregroundStyle(Color.mal).multilineTextAlignment(.center) }
            Spacer(); Spacer()
        }.padding(.horizontal, 26).frame(maxWidth: 420).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.black)
    }
    private func entra() { guard !va, !u.isEmpty, !c.isEmpty else { return }; va = true; e = nil; Task { e = await casa.entra(u.trimmingCharacters(in: .whitespaces), c); va = false } }
}
