import SwiftUI
import WidgetKit

@main struct QuerenserverApp: App {
    @StateObject private var casa = Casa()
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
            Group { if casa.token == nil { Entrada() } else { Raiz() } }
                .environmentObject(casa).fontDesign(.rounded).tint(Color.acento).preferredColorScheme(.dark)
                .onOpenURL { casa.abre($0) }
                .onChange(of: fase) { _, f in if f == .background { WidgetCenter.shared.reloadAllTimelines() } }
                .task { if Casa.demo { casa.carga_demo() } }
        }
    }
}

struct Raiz: View {
    @EnvironmentObject private var casa: Casa
    @Environment(\.scenePhase) private var fase
    @Namespace private var ns
    @State private var muestra = false
    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch casa.tab {
                case .inicio: Inicio()
                case .pedir: Pedir()
                case .descargas: Bajando()
                case .biblioteca: Biblioteca()
                case .servidor: Sala()
                }
            }
            if muestra, let a = casa.aviso {
                Text(a).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center).padding(.horizontal, 20).padding(.vertical, 13).cristal(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 24).padding(.bottom, 82).transition(.move(edge: .bottom).combined(with: .opacity)).onTapGesture { withAnimation { muestra = false } }
            }
            barra
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .task(id: "\(casa.tab.rawValue)-\(fase == .active)") {
            guard fase == .active else { return }
            while !Task.isCancelled { await casa.refresca(); try? await Task.sleep(for: .seconds(1)) }
        }
        .onChange(of: casa.aviso) { _, a in
            guard let a else { return }
            withAnimation(.spring(duration: 0.4)) { muestra = true }; UIAccessibility.post(notification: .announcement, argument: a)
            Task { try? await Task.sleep(for: .seconds(max(3, Double(a.count) * 0.065))); if casa.aviso == a { withAnimation { muestra = false }; casa.aviso = nil } }
        }
        .sheet(item: $casa.subida) { EligeTitulo(t: $0) }
    }
    private var barra: some View {
        HStack(spacing: 0) {
            ForEach(Pestana.allCases) { t in
                let si = t == casa.tab
                Button { if !si { Toque.elige(); casa.tab = t } } label: {
                    VStack(spacing: 3) { Image(systemName: t.icono).font(.system(size: 19, weight: .semibold)).frame(height: 24); Text(t.nombre).font(.system(size: 10, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7) }
                        .foregroundStyle(si ? Color.acento : Color.primary).frame(maxWidth: .infinity).frame(height: 54)
                        .background { if si { Capsule().fill(Color.primary.opacity(0.13)).matchedGeometryEffect(id: "t", in: ns) } }.contentShape(Capsule())
                }.buttonStyle(.plain).accessibilityAddTraits(si ? [.isSelected] : [])
            }
        }.padding(4).cristal(Capsule()).frame(maxWidth: 520).padding(.horizontal, 18).animation(.spring(response: 0.32, dampingFraction: 0.82), value: casa.tab).dynamicTypeSize(.large)
    }
}

struct Entrada: View {
    @EnvironmentObject private var casa: Casa
    @State private var u = ""; @State private var c = ""; @State private var e: String?; @State private var va = false
    var body: some View {
        VStack(spacing: 18) {
            Spacer(); Marca(size: 84)
            Text("Querenserver").font(.largeTitle.weight(.heavy))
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
