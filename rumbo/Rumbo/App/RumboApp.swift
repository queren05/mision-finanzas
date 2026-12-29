import SwiftUI
import LocalAuthentication

@main
struct RumboApp: App {
    @State private var store = Store.shared
    @State private var locked = false
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView().scrollIndicators(.hidden)
                if locked {
                    ZStack {
                        Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
                        VStack(spacing: 16) {
                            Image(systemName: "faceid").font(.system(size: 60, weight: .light)).symbolEffect(.pulse, options: .repeating)
                            Text("Rumbo está bloqueada").font(.title3.weight(.semibold))
                            Button("Desbloquear", action: unlock).buttonStyle(.borderedProminent).controlSize(.large)
                        }
                    }
                    .transition(.opacity).zIndex(10)
                }
            }
            .environment(store)
            .environment(\.locale, Locale(identifier: "es_ES"))
            .tint(Color(hex: store.s.settings.accent))
            .fontDesign(Look.shared.fontDesign)
            .transformEnvironment(\.dynamicTypeSize) { [size = Look.shared.typeSize] in if let size { $0 = size } }
            .preferredColorScheme(Look.shared.scheme)
            .onAppear {
                if !ProcessInfo.processInfo.arguments.contains("-demo") && !ProcessInfo.processInfo.arguments.contains("-testadd") && !ProcessInfo.processInfo.arguments.contains("-tab") { store.scheduleNotifications() }
                if store.s.settings.faceID { locked = true; unlock() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in store.newDay(); Task { await store.syncYear() } }
            .onChange(of: phase) { _, p in
                if p == .background {
                    store.saveNow()
                    Sync.shared.stopListening()
                    if !ProcessInfo.processInfo.arguments.contains("-demo") {
                        let id = UIApplication.shared.beginBackgroundTask()
                        Task { await store.backup(); UIApplication.shared.endBackgroundTask(id) }
                    }
                    if store.s.settings.faceID { locked = true }
                    if store.jellyfinLinked || !Deseos.shared.token.isEmpty { Jellyfin.scheduleRefresh() }
                }
                if p == .active {
                    store.newDay()
                    Task { await store.startHealth() }
                    Task { await store.syncYear(); _ = try? await store.syncJellyfin(); await Deseos.shared.vigilar() }
                    if !ProcessInfo.processInfo.arguments.contains("-demo") { Task { await store.checkBackup(); await store.recogerComidas(); await Sync.shared.pull(); Sync.shared.listen() } }
                    if locked { unlock() }
                }
            }
        }
        .backgroundTask(.appRefresh(Jellyfin.refreshTask)) {
            await MainActor.run { Jellyfin.scheduleRefresh() }
            _ = try? await Store.shared.syncJellyfin()
            await Deseos.shared.vigilar()
            await MainActor.run { Store.shared.saveNow() }
        }
    }

    private func unlock() {
        let ctx = LAContext(); var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: &err) else { locked = false; return }
        ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Desbloquea Rumbo") { ok, _ in
            DispatchQueue.main.async { if ok { withAnimation(.spring) { locked = false } } }
        }
    }
}

/// páginas de la app; Sin humo se abre por encima
enum Page: String, CaseIterable, Identifiable {
    case hoy, gimnasio, comida, cine, deseos, humo
    static let tabs: [Page] = [.hoy, .gimnasio, .comida, .cine, .deseos]
    var id: String { rawValue }
    var label: String {
        switch self {
        case .hoy: "Hoy"
        case .gimnasio: "Gimnasio"
        case .comida: "Comer"
        case .cine: "Cine"
        case .deseos: "Deseos"
        case .humo: "Sin humo"
        }
    }
    var icon: String {
        switch self {
        case .hoy: "checkmark.circle.fill"
        case .gimnasio: "dumbbell.fill"
        case .comida: "fork.knife"
        case .cine: "film.stack.fill"
        case .deseos: "gift.fill"
        case .humo: "wind"
        }
    }
    @MainActor @ViewBuilder var view: some View {
        switch self {
        case .hoy: HoyView()
        case .gimnasio: GymView()
        case .comida: FoodView()
        case .cine: CineView()
        case .deseos: DeseosView()
        case .humo: SmokeView()
        }
    }
}

extension Router {
    /// va a la pestaña o, si no está en la barra, la abre por encima
    func open(_ page: String) {
        if Page.tabs.contains(where: { $0.rawValue == page }) { sheetPage = nil; tab = page } else { sheetPage = page }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @State private var router = Router.shared

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            ForEach(Page.tabs) { p in
                p.view.tag(p.rawValue).tabItem { Label(p.label, systemImage: p.icon) }
            }
        }
        .onChange(of: router.tab) { _, _ in Haptic.select() }
        .sheet(item: Binding(get: { router.sheetPage.flatMap(Page.init(rawValue:)) }, set: { router.sheetPage = $0?.rawValue })) { p in
            p.view.presentationDragIndicator(.visible)
        }
        .sheet(item: Binding(get: { router.rateFilm.map { RateID(id: $0) } }, set: { router.rateFilm = $0?.id })) { r in
            RateSheet(filmId: r.id)
        }
        .alert("Hay una copia de seguridad", isPresented: Binding(get: { store.pendingRestore != nil }, set: { if !$0 { store.pendingRestore = nil } })) {
            Button("Recuperarla") { if let st = store.pendingRestore { store.restore(st) } }
            Button("No", role: .cancel) { store.pendingRestore = nil; ServerCopy.ready = true }
        } message: {
            Text("En tu servidor hay \(store.pendingRestore?.backupSummary ?? ""). Si la recuperas, sustituye lo que hay ahora en Rumbo.")
        }
        .alert("Algo ha fallado", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("Vale") { store.error = nil }
        } message: { Text(store.error ?? "") }
        .task {
            // (capturas automáticas: -tab gimnasio|comida|cine|deseos|humo, -demo rellena datos de ejemplo)
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-demo") { Demo.fill(store) }
            if args.contains("-glass") { store.s.settings.glass = true; store.s.settings.background = "brillo" }
            if args.contains("-cuadricula") { store.s.settings.glass = false; store.s.settings.background = "liso"; store.s.settings.hoyStyle = "cuadricula" }
            if args.contains("-celebrar") { store.s.smoke.seen.removeAll { $0 == "time-604800" } }
            if args.contains("-medir") {
                // un par de días apuntando cigarros
                var log: [Date] = []
                let cal = Calendar.current
                for d in [-2, -1, 0] {
                    let day = cal.date(byAdding: .day, value: d, to: cal.startOfDay(for: Date()))!
                    var t = day.addingTimeInterval(8 * 3600 + 1200)
                    let end = d == 0 ? Date() : day.addingTimeInterval(23 * 3600 + 1800)
                    while t < end { log.append(t); t = t.addingTimeInterval(Double(Int.random(in: 40...75)) * 60) }
                }
                store.s.smoke.start = nil; store.s.smoke.measuring = true; store.s.smoke.log = log
            }
            if args.contains("-desliz") {
                // un cigarro anoche y unas caladas, sin volver a empezar
                let now = Date()
                store.s.smoke.start = now.addingTimeInterval(-796_980); store.s.smoke.measuring = false; store.s.smoke.quitDay = nil
                let d1 = Date(timeIntervalSinceReferenceDate: (now.addingTimeInterval(-5 * 3600).timeIntervalSinceReferenceDate).rounded(.down))
                let d2 = d1.addingTimeInterval(600)
                store.s.smoke.slips = [d1, d2]
                store.s.smoke.slipSize = [Smoke.tagKey(d1): 1, Smoke.tagKey(d2): 0.3]
                store.s.smoke.tags[Smoke.tagKey(d1)] = "estres"
            }
            if args.contains("-recaida") {
                // volvió a fumar y tiene un Día D dentro de 5 días
                let cal = Calendar.current
                var sm = store.s.smoke
                let now = Date()
                sm.attempts = [SmokeAttempt(start: now.addingTimeInterval(-40 * 86400), end: now.addingTimeInterval(-37 * 86400)),
                               SmokeAttempt(start: now.addingTimeInterval(-9 * 86400), end: now.addingTimeInterval(-4 * 86400 - 5 * 3600))]
                sm.start = nil; sm.measuring = true
                sm.quitDay = cal.date(byAdding: .day, value: 5, to: cal.startOfDay(for: now))
                sm.planSet = now.addingTimeInterval(-2 * 86400); sm.planFrom = 12
                sm.prep = ["contar", "razones"]
                let today = cal.startOfDay(for: now)
                var log: [Date] = []
                for d in [-2, -1] {
                    let day = cal.date(byAdding: .day, value: d, to: today)!
                    for h in [8.5, 10.2, 13.9, 15.1, 17.4, 19.8, 21.3, 23.0] { log.append(day.addingTimeInterval(h * 3600)) }
                }
                for h in [8.4, 10.6, 14.2] where today.addingTimeInterval(h * 3600) < now { log.append(today.addingTimeInterval(h * 3600)) }
                let kinds = ["cafe", "cafe", "comer", "estres", "cafe", "alcohol", "comer", "estres", "cafe", "aburrimiento"]
                for (i, d) in log.enumerated() where i < kinds.count { sm.tags[Smoke.tagKey(d)] = kinds[i] }
                sm.log = log
                store.s.smoke = sm
            }
            if let i = args.firstIndex(of: "-tab"), i + 1 < args.count {
                router.open(args[i + 1])
            }
            if args.contains("-rate"), let f = store.s.films.first { router.rateFilm = f.id }
        }
    }
}

private struct RateID: Identifiable { var id: String }

/// botón del engranaje (Ajustes) que va arriba en todas las pestañas
struct SettingsButton: View {
    @State private var open = false
    var body: some View {
        Button { open = true } label: { Image(systemName: "gearshape.fill") }.accessibilityLabel("Ajustes").sheet(isPresented: $open) { SettingsView() }
    }
}

struct SettingsView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var perfil = false
    @State private var healthFailed = false

    var body: some View {
        @Bindable var store = store
        let st = store.s
        NavigationStack {
            Form {
                Section {
                    NavigationLink { PersonalizarView() } label: { Label("Personalizar", systemImage: "paintbrush.pointed.fill") }
                    NavigationLink { MetasEditor() } label: { Label("Propósitos", systemImage: "checklist") }
                    NavigationLink { AvisosView() } label: { Label("Avisos", systemImage: "bell.badge.fill") }
                    Toggle(isOn: $store.s.year.notify) { Label("Preguntarme cada noche", systemImage: "bell.fill") }
                    if st.year.notify {
                        DatePicker("Hora", selection: Binding(get: { Calendar.current.date(bySettingHour: st.year.hour / 60, minute: st.year.hour % 60, second: 0, of: Date()) ?? Date() },
                                                              set: { store.s.year.hour = Calendar.current.component(.hour, from: $0) * 60 + Calendar.current.component(.minute, from: $0) }), displayedComponents: .hourAndMinute)
                    }
                    Toggle(isOn: $store.s.settings.notifySmoke) { Label("Logros sin fumar", systemImage: "wind") }
                }
                Section("Conexiones") {
                    Toggle(isOn: Binding(get: { store.s.year.health }, set: { v in
                        if v { Task { let ok = await Health.connect(); store.s.year.health = ok; healthFailed = !ok; if ok { await store.startHealth(); await store.syncYear() } } } else { store.s.year.health = false }
                    })) { Label("Salud", systemImage: "heart.fill") }
                    LabeledContent { Text(st.year.money.updated == nil ? "Sin datos" : "Conectado").foregroundStyle(.secondary) } label: { Label("Caudal", systemImage: "eurosign.circle.fill") }
                    NavigationLink { JellyfinSettings() } label: {
                        LabeledContent { if store.jellyfinLinked { Text(st.settings.jellyfinUser) } } label: { Label("Jellyfin", systemImage: "play.tv.fill") }
                    }
                }
                Section("Tú") {
                    TextField("Tu nombre", text: $store.s.settings.name)
                    Button { perfil = true } label: { Label("Cuerpo, objetivo y entreno", systemImage: "figure.stand") }.sheet(isPresented: $perfil) { PerfilView() }
                    Toggle(isOn: $store.s.settings.faceID) { Label("Bloquear con Face ID", systemImage: "faceid") }
                }
                Section {
                    NavigationLink { ScrollView { RemindersCard().padding(16) }.appBackground().navigationTitle("Recordatorios") } label: { Label("Recordatorios", systemImage: "alarm.fill") }
                    if !(st.docs.isEmpty && st.tasks.isEmpty && st.wishes.isEmpty && st.library.isEmpty) { NavigationLink { OldData() } label: { Label("Lo de antes", systemImage: "archivebox.fill") } }
                }
                BackupSettings()
                Section { LabeledContent("Versión", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") }
            }
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { store.scheduleNotifications(); Haptic.success(); dismiss() }.bold() } }
            .alert("No se ha podido conectar con Salud", isPresented: $healthFailed) { Button("Vale") {} } message: { Text("La firma con la que está instalada la app no tiene permiso para Salud.") }
        }
    }
}

/// conectar con Jellyfin para que lo que ves se apunte solo
struct JellyfinSettings: View {
    @Environment(Store.self) private var store
    @State private var url = ""
    @State private var user = ""
    @State private var pass = ""
    @State private var working = false
    @State private var result: String? = nil

    var body: some View {
        @Bindable var store = store
        Form {
            if store.jellyfinLinked {
                Section {
                    LabeledContent("Servidor", value: store.s.settings.jellyfinURL)
                    LabeledContent("Usuario", value: store.s.settings.jellyfinUser)
                    if let d = store.s.settings.jellyfinLastSync { LabeledContent("Visto por última vez", value: Day.header(Day.str(d)) + ", " + Day.time(d)) }
                }
                Section {
                    Toggle("Preguntarme qué me ha parecido", isOn: $store.s.settings.askRating)
                    Button {
                        Task {
                            working = true
                            do { let n = try await store.syncJellyfin(); result = n == 0 ? "Todo al día" : "\(n) novedades" } catch { result = error.localizedDescription }
                            working = false
                        }
                    } label: { HStack { Label("Comprobar ahora", systemImage: "arrow.triangle.2.circlepath"); if working { Spacer(); ProgressView() } } }
                    if let result { Text(result).foregroundStyle(.secondary) }
                }
                Section { Button("Desconectar", role: .destructive) { store.unlinkJellyfin(); Haptic.tap() } }
            } else {
                Section {
                    TextField("http://servidor:8096", text: $url).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    TextField("Usuario", text: $user).textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("Contraseña", text: $pass)
                }
                Section {
                    Button {
                        Task {
                            working = true; result = nil
                            do { try await store.linkJellyfin(url: url, user: user, password: pass); pass = ""; Haptic.success() }
                            catch { result = error.localizedDescription; Haptic.warning() }
                            working = false
                        }
                    } label: { HStack { Text("Conectar").bold(); if working { Spacer(); ProgressView() } } }
                    .disabled(url.isEmpty || user.isEmpty || working)
                    if let result { Text(result).foregroundStyle(Color.negative) }
                }
            }
        }
        .navigationTitle("Jellyfin")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { url = store.s.settings.jellyfinURL; user = store.s.settings.jellyfinUser }
    }
}
