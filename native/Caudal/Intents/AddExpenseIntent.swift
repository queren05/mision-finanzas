import AppIntents

/// «Apuntar gasto»: para una automatización de Atajos (Transacción de Cartera) que apunta cada pago con Apple Pay
struct AddExpenseIntent: AppIntent {
    static var title: LocalizedStringResource = "Apuntar gasto en Caudal"
    static var description = IntentDescription("Apunta un gasto en Caudal sin abrir la app.")
    static var openAppWhenRun = false

    @Parameter(title: "Importe") var importe: String
    @Parameter(title: "Comercio") var comercio: String?
    @Parameter(title: "Tarjeta") var tarjeta: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Apuntar \(\.$importe) en \(\.$comercio)") { \.$tarjeta }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let amount = AutoInbox.parse(importe), amount > 0 else {
            return .result(dialog: "No entiendo el importe «\(importe)»")
        }
        AutoInbox.add(PendingTx(amount: amount, merchant: comercio ?? "", card: tarjeta ?? "", date: Date()))
        let store = Store.live ?? Store()
        store.mergeInbox()
        let shop = (comercio ?? "").isEmpty ? "" : " en \(comercio!)"
        return .result(dialog: "Apuntado: \(Money.eur(amount))\(shop)")
    }
}

/// «Apuntar aviso de Revolut»: para la automatización de Atajos con las notificaciones de otra app (iOS 27).
/// Recibe el texto entero y se encarga de saber si es un gasto, un ingreso, un traspaso tuyo o nada.
struct AddNoticeIntent: AppIntent {
    static var title: LocalizedStringResource = "Apuntar aviso de Revolut"
    static var description = IntentDescription("Lee la notificación y apunta el gasto o el ingreso en Caudal.")
    static var openAppWhenRun = false

    @Parameter(title: "Mensaje") var mensaje: String
    @Parameter(title: "Título") var titulo: String?
    @Parameter(title: "Cuenta") var cuenta: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Apuntar el aviso \(\.$mensaje)") { \.$titulo; \.$cuenta }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let store = Store.live ?? Store()
        let frase = store.apuntarAviso(titulo: titulo, mensaje: mensaje, cuenta: cuenta)
        // se manda ya al servidor, sin esperar más de unos segundos si no hay conexión
        let envio = Task { @MainActor in await Sync.shared.flush() }
        let tope = Task { try? await Task.sleep(nanoseconds: 6_000_000_000); envio.cancel() }
        await envio.value
        tope.cancel()
        return withExtendedLifetime(store) { .result(value: frase) }
    }
}

struct CaudalShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: AddExpenseIntent(), phrases: ["Apunta un gasto en \(.applicationName)", "Nuevo gasto en \(.applicationName)"],
                    shortTitle: "Apuntar gasto", systemImageName: "eurosign.circle.fill")
    }
}
