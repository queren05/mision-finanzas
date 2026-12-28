import SwiftUI
import WidgetKit
import SafariServices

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

/// la barra es la del sistema: Liquid Glass de verdad en iOS 26, y se encoge al bajar
struct Raiz: View {
    @Environment(Casa.self) private var casa
    @Environment(\.scenePhase) private var fase
    @State private var muestra = false
    private func globo(_ p: Pestana) -> Int { p == .descargas ? casa.descargas?.lista.count ?? 0 : p == .inicio ? casa.peticiones.count : 0 }
    var body: some View {
        TabView(selection: Binding(get: { casa.tab }, set: { casa.tab = $0 })) {
            Inicio().tabItem { Label("Inicio", systemImage: "house") }.badge(globo(.inicio)).tag(Pestana.inicio)
            Pedir().tabItem { Label("Pedir", systemImage: "plus.circle") }.tag(Pestana.pedir)
            Bajando().tabItem { Label("Descargas", systemImage: "arrow.down.circle") }.badge(globo(.descargas)).tag(Pestana.descargas)
            Biblioteca().tabItem { Label("Biblioteca", systemImage: "film.stack") }.tag(Pestana.biblioteca)
            Sala().tabItem { Label("Servidor", systemImage: "server.rack") }.tag(Pestana.servidor)
        }
        .modifier(Encoge())
        .sensoryFeedback(.selection, trigger: casa.tab)
        .overlay(alignment: .bottom) {
            if muestra, let a = casa.aviso {
                HStack(spacing: 10) { Image(systemName: casa.avisoMal ? "exclamationmark.triangle.fill" : "checkmark.circle.fill").foregroundStyle(casa.avisoMal ? Color.ojo : Color.bien).symbolEffect(.bounce, value: a); Text(a).font(.subheadline.weight(.semibold)).contentTransition(.opacity) }
                    .padding(.horizontal, 20).padding(.vertical, 13).cristal(RoundedRectangle(cornerRadius: 24, style: .continuous)).padding(.horizontal, 24).padding(.bottom, 64)
                    .transition(.move(edge: .bottom).combined(with: .opacity).combined(with: .scale(scale: 0.9))).onTapGesture { withAnimation { muestra = false } }
            }
        }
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
        .sheet(item: Binding(get: { casa.subida }, set: { casa.subida = $0 })) { EligeTitulo(t: $0) }
        .fullScreenCover(item: Binding(get: { casa.web }, set: { casa.web = $0 })) { Navegador(url: $0.url).ignoresSafeArea() }
    }
}
struct Navegador: UIViewControllerRepresentable {
    var url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { let v = SFSafariViewController(url: url); v.preferredControlTintColor = UIColor(Color.acento); v.dismissButtonStyle = .close; return v }
    func updateUIViewController(_ v: SFSafariViewController, context: Context) {}
}
private struct Encoge: ViewModifier {
    func body(content: Content) -> some View { if #available(iOS 26.0, *) { content.tabBarMinimizeBehavior(.onScrollDown) } else { content } }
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
