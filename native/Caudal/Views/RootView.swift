import SwiftUI

enum MainTab: String, Hashable, Identifiable {
    case home, txs, stats, more
    var id: String { rawValue }

    /// la pestaña de un id de Ajustes (settings.tabs)
    static func of(_ s: String) -> MainTab? {
        switch s {
        case "movimientos": .txs
        case "analisis": .stats
        default: nil
        }
    }
    static let names: [String: (name: String, icon: String)] = [
        "movimientos": ("Movimientos", "list.bullet.rectangle.portrait.fill"),
        "analisis": ("Análisis", "chart.pie.fill"),
    ]
}

/// la pantalla de una pestaña (también se abre en hoja si no está en la barra)
struct TabScreen: View {
    var tab: MainTab
    var body: some View {
        switch tab {
        case .txs: TransactionsView()
        case .stats: StatsView()
        default: EmptyView()
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @State private var tab: MainTab = .home
    @State private var newTx = false
    @State private var fabSpin = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: $tab) {
                HomeView(tab: $tab).tag(MainTab.home)
                    .tabItem { Label("Inicio", systemImage: "house.fill") }
                ForEach(store.state.settings.tabs, id: \.self) { id in
                    if let t = MainTab.of(id), let info = MainTab.names[id] {
                        TabScreen(tab: t).tag(t)
                            .tabItem { Label(info.name, systemImage: info.icon) }
                    }
                }
                MoreView().tag(MainTab.more)
                    .tabItem { Label("Más", systemImage: "ellipsis.circle.fill") }
            }
            .onChange(of: tab) { _, _ in Haptic.select() }
            .onChange(of: store.state.settings.tabs) { _, tabs in
                if tab != .home && tab != .more && !tabs.compactMap(MainTab.of).contains(tab) { tab = .home }
            }

            // botón de apuntar, siempre a mano
            ZStack(alignment: .bottomTrailing) {
            if (tab == .home || tab == .txs) && !store.hideFAB {
                Button {
                    Haptic.heavy()
                    fabSpin.toggle()
                    newTx = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 26, weight: .bold))
                        .rotationEffect(.degrees(fabSpin ? 90 : 0))
                        .foregroundStyle(.black)
                        .frame(width: 62, height: 62)
                        .background(Color.accentColor.gradient, in: Circle())
                        .shadow(color: Color.accentColor.opacity(0.45), radius: 14, y: 6)
                }
                .buttonStyle(PressableStyle(scale: 0.86))
                .padding(.trailing, 20)
                .padding(.bottom, 96)
                .transition(.scale.combined(with: .opacity))
                .animation(.spring(response: 0.4, dampingFraction: 0.6), value: fabSpin)
            }
            }
            // la animación se queda en el botón: si se pone en toda la pantalla, el contenido de la pestaña
            // nueva también se anima al cambiar y da tirones
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: (tab == .home || tab == .txs) && !store.hideFAB)

            // aviso para deshacer el último borrado
            ZStack(alignment: .bottom) {
            if let t = store.lastDeleted {
                UndoToast(text: "«\(t.title.isEmpty ? t.type.label : t.title)» eliminado") {
                    Haptic.success(); store.undoDelete()
                } dismiss: {
                    withAnimation { store.lastDeleted = nil }
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 170)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .id(t.id)
            }
            }
            .frame(maxWidth: .infinity)
            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: store.lastDeleted)
        }
        .sheet(isPresented: $newTx) { TxEditor(original: nil) }
        // caudal://nuevo · caudal://tab/txs|stats|home|more
        .onOpenURL { url in
            switch url.host {
            case "nuevo":
                newTx = true
            case "tab":
                let t = url.pathComponents.filter { $0 != "/" }.first ?? "home"
                switch t {
                case "txs": tab = .txs
                case "stats": tab = .stats
                case "more": tab = .more
                default: tab = .home
                }
            default: break
            }
        }
        .task {
            // (capturas automáticas: -tab txs|stats|more, -new abre el teclado de apuntar)
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-tab"), i + 1 < args.count {
                switch args[i + 1] {
                case "txs": tab = .txs
                case "stats": tab = .stats
                case "more": tab = .more
                default: break
                }
            }
            if args.contains("-new") { newTx = true }
        }
    }
}

struct UndoToast: View {
    var text: String
    var undo: () -> Void
    var dismiss: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "trash.fill").foregroundStyle(.red)
            Text(text).font(.subheadline.weight(.medium)).lineLimit(1)
            Spacer(minLength: 4)
            Button("Deshacer", action: undo).font(.subheadline.weight(.bold))
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(.regularMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.35), radius: 16, y: 8)
        .padding(.horizontal, 20)
        .task {
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            dismiss()
        }
    }
}
