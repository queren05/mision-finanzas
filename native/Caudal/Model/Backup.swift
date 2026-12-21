import SwiftUI
import UniformTypeIdentifiers

/// copia de seguridad en un archivo (Archivos, iCloud Drive…): nada sale del iPhone salvo que tú guardes el archivo
struct CaudalFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let d = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = d
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

extension Store {
    @MainActor
    func restore(_ st: AppState) {
        withAnimation { state = st }
        runRecurring()
        saveNow()
        pendingRestore = nil
        Haptic.success()
    }
}

extension AppState {
    var backupSummary: String {
        var p: [String] = []
        func add(_ n: Int, _ one: String, _ many: String) { if n > 0 { p.append(n == 1 ? "1 \(one)" : "\(n) \(many)") } }
        add(accounts.count, "cuenta", "cuentas"); add(txs.count, "movimiento", "movimientos"); add(recurring.count, "recurrente", "recurrentes")
        return p.isEmpty ? "una copia vacía" : p.joined(separator: ", ")
    }
}

/// apartado de Más
struct BackupSection: View {
    @Environment(Store.self) private var store
    @Binding var message: String?
    @State private var exporting = false
    @State private var importing = false
    @State private var doc: CaudalFile? = nil

    var body: some View {
        Section("Copia de seguridad") {
            LabeledContent("Última copia") {
                if let l = UserDefaults.standard.object(forKey: "ultima-copia") as? Date { Text(l, format: .relative(presentation: .named)) } else { Text("Ninguna") }
            }
            Button {
                doc = CaudalFile(data: store.exportData()); exporting = true
            } label: { Label("Guardar copia", systemImage: "square.and.arrow.up") }
            Button { importing = true } label: { Label("Recuperar copia", systemImage: "square.and.arrow.down") }
        }
        .fileExporter(isPresented: $exporting, document: doc, contentType: .json, defaultFilename: "Caudal \(Day.today)") { r in
            if case .success = r { UserDefaults.standard.set(Date(), forKey: "ultima-copia"); Haptic.success() }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in
            guard case .success(let url) = r else { return }
            let ok = url.startAccessingSecurityScopedResource()
            defer { if ok { url.stopAccessingSecurityScopedResource() } }
            if let d = try? Data(contentsOf: url), let st = try? JSONDecoder().decode(AppState.self, from: d), !st.accounts.isEmpty || !st.categories.isEmpty {
                store.pendingRestore = st
            } else {
                message = "Ese archivo no es una copia de Caudal."
            }
        }
    }
}
