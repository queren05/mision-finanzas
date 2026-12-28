import SwiftUI
import LocalAuthentication
import UserNotifications
import BackgroundTasks

@main
struct CaudalApp: App {
    @State private var store = Store()
    @State private var locked = false
    @Environment(\.scenePhase) private var phase

    init() { UNUserNotificationCenter.current().delegate = AvisosDelegado.shared }

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView().scrollIndicators(.hidden)
                if locked {
                    LockView(unlock: unlock)
                        .transition(.opacity.combined(with: .scale(scale: 1.08)))
                        .zIndex(10)
                }
            }
            .environment(store)
            .environment(\.locale, Locale(identifier: "es_ES"))
            .tint(Color(hex: store.state.settings.accent))
            .fontDesign(Look.shared.fontDesign)
            .transformEnvironment(\.dynamicTypeSize) { [size = Look.shared.typeSize] in if let size { $0 = size } }
            .preferredColorScheme(Look.shared.scheme)
            .onAppear { if store.state.settings.faceID { locked = true; unlock() }; store.updateWidgets(now: true); Task { await store.checkBackup() } }
            .alert("Hay una copia de seguridad", isPresented: Binding(get: { store.pendingRestore != nil }, set: { if !$0 { store.pendingRestore = nil } })) {
                Button("Recuperarla") { if let st = store.pendingRestore { store.restore(st) } }
                Button("No", role: .cancel) { store.pendingRestore = nil; ServerCopy.ready = true }
            } message: {
                Text("En tu servidor hay \(store.pendingRestore?.backupSummary ?? ""). Si la recuperas, sustituye lo que hay ahora en Caudal.")
            }
            .onChange(of: phase) { _, p in
                switch p {
                case .background:
                    store.saveNow()
                    Self.proximoRepaso()
                    Sync.shared.stopListening()
                    let id = UIApplication.shared.beginBackgroundTask()
                    Task { _ = await store.backup(); UIApplication.shared.endBackgroundTask(id) }
                    if store.state.settings.faceID { locked = true }
                case .active:
                    store.runRecurring()
                    store.updateWidgets()
                    Task { await store.checkBackup() }
                    Task { await PlanAvisos.pedir(store.state) }
                    if locked { unlock() }
                default: break
                }
            }
        }
        // con la app cerrada: trae lo que haya apuntado el atajo y rehace los avisos con esos números
        .backgroundTask(.appRefresh(Self.repaso)) {
            await Self.proximoRepaso()
            await Self.repasar()
        }
    }

    static let repaso = "es.david.caudal.datos"
    @MainActor static func proximoRepaso() {
        let r = BGAppRefreshTaskRequest(identifier: repaso)
        r.earliestBeginDate = Date().addingTimeInterval(30 * 60)
        try? BGTaskScheduler.shared.submit(r)
    }
    @MainActor static func repasar() async {
        await Sync.shared.pull()
        Store.live?.saveNow()
    }

    private func unlock() {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: &err) else { withAnimation { locked = false }; return }
        ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Desbloquea Caudal") { ok, _ in
            DispatchQueue.main.async {
                if ok { withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { locked = false }; Haptic.success() }
            }
        }
    }
}

/// enseña los avisos aunque la app esté abierta; al tocarlos lleva al plan
final class AvisosDelegado: NSObject, UNUserNotificationCenterDelegate {
    static let shared = AvisosDelegado()
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .sound, .list] }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let id = response.notification.request.identifier
        let repaso = ["plan-dia", "aviso-duda", "aviso-gasto"].contains { id.hasPrefix($0) }
        guard let u = URL(string: repaso ? "caudal://repaso" : "caudal://tab/plan") else { return }
        _ = await MainActor.run { UIApplication.shared.open(u) }
    }
}

struct LockView: View {
    var unlock: () -> Void
    @State private var pulse = false
    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
            VStack(spacing: 18) {
                Marca(size: 92, ink: .appAccent, coin: .primary)
                Text("Caudal está bloqueada").font(.title3.weight(.semibold))
                Button("Desbloquear", action: unlock)
                    .buttonStyle(.borderedProminent).controlSize(.large)
            }
        }
        .onAppear { pulse.toggle() }
    }
}
