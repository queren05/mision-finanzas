import SwiftUI
import PhotosUI
import AVFoundation

/// con qué se abre la hoja de apuntar
struct Apunte: Identifiable { var id = UUID(); var day: String; var time: String; var foto: UIImage? = nil; var camara = false; var texto = "" }

/// cuentas o enseñas lo que has comido; la IA lo entiende, pregunta lo que no sepa y tú lo apuntas
struct ComidaIA: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var a: Apunte
    @State private var turns: [VueltaIA] = []
    @State private var text = ""
    @State private var photos: [Data] = []
    @State private var items: [(b: Bocado, dia: Int)] = []
    @State private var answer: RespuestaIA? = nil
    @State private var picked: [Int: String] = [:]
    @State private var busy = false
    @State private var fail = false
    @State private var camera = false
    @State private var library = false
    @State private var fromLibrary: [PhotosPickerItem] = []
    @State private var task: Task<Void, Never>? = nil
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            ScrollViewReader { sc in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(turns.filter(\.mia)) { globo($0) }
                        if busy { pensando }
                        if fail && !busy { fallo }
                        if !busy, let x = answer { resultado(x) }
                        Color.clear.frame(height: 1).id("fin")
                    }
                    .frame(maxWidth: 700).frame(maxWidth: .infinity).padding(16)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: busy) { withAnimation { sc.scrollTo("fin", anchor: .bottom) } }
            }
            .appBackground()
            .safeAreaInset(edge: .bottom) { abajo }
            .navigationTitle(a.day == Day.today ? "Apuntar" : Day.header(a.day)).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { task?.cancel(); dismiss() } } }
            .fullScreenCover(isPresented: $camera) { Camara { i in if let i, let d = IACliente.foto(i) { photos.append(d) } }.ignoresSafeArea() }
            .photosPicker(isPresented: $library, selection: $fromLibrary, maxSelectionCount: 3, matching: .images)
            .onChange(of: fromLibrary) { _, l in
                guard !l.isEmpty else { return }
                fromLibrary = []
                Task { for x in l { if let d = try? await x.loadTransferable(type: Data.self), let i = UIImage(data: d), let j = IACliente.foto(i) { photos.append(j) } } }
            }
            .onAppear(perform: abrir)
        }
        .interactiveDismissDisabled(!items.isEmpty)
    }

    private func abrir() {
        guard turns.isEmpty else { return }
        if ProcessInfo.processInfo.arguments.contains("-ia") { return demo() }
        text = a.texto
        if let f = a.foto.flatMap(IACliente.foto) { photos = [f] }
        if a.camara { camera = true } else { typing = true }
    }

    // MARK: lo que se ve

    private func globo(_ v: VueltaIA) -> some View {
        VStack(alignment: .trailing, spacing: 8) {
            ForEach(v.fotos.indices, id: \.self) { i in if let ui = UIImage(data: v.fotos[i]) { Image(uiImage: ui).resizable().scaledToFill().frame(width: 200, height: 150).clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous)) } }
            if !v.text.isEmpty { Text(v.text).foregroundStyle(.black).padding(.horizontal, 16).padding(.vertical, 11).background(foodColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous)) }
        }
        .frame(maxWidth: .infinity, alignment: .trailing).padding(.leading, 50)
    }
    private var pensando: some View {
        HStack(spacing: 10) { Image(systemName: "sparkles").foregroundStyle(foodColor).symbolEffect(.variableColor.iterative, isActive: true); Text("Pensando…").foregroundStyle(.secondary) }.font(.headline).padding(.vertical, 8)
    }
    private var fallo: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("La IA no responde ahora mismo", systemImage: "wifi.slash").font(.headline)
            HStack(spacing: 10) {
                Button("Reintentar") { Haptic.tap(); pedir() }.buttonStyle(.borderedProminent).tint(foodColor).foregroundStyle(.black)
                let l = local
                if !l.isEmpty { Button("Calcular sin IA") { Haptic.tap(); withAnimation { fail = false; items = l.map { ($0, 0) }; answer = RespuestaIA(alimentos: [], preguntas: [], nota: "", hora: "") } }.buttonStyle(.bordered) }
            }
        }
        .card()
    }
    /// la tabla de la app, por si no hay conexión
    private var local: [Bocado] { Alimentos.read(turns.filter(\.mia).map(\.text).joined(separator: ", "), date: a.day, time: a.time).meal.items }

    @ViewBuilder private func resultado(_ x: RespuestaIA) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(items.indices, id: \.self) { i in
                    fila(i)
                    if i < items.count - 1 { Divider() }
                }
                if !x.nota.isEmpty { Text(x.nota).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                let t = items.reduce(Macros()) { $0 + $1.b.macros }
                HStack(alignment: .firstTextBaseline) {
                    Text("\(Int(t.kcal.rounded())) kcal").font(.system(.title2, design: .rounded, weight: .bold)).monospacedDigit().contentTransition(.numericText())
                    Spacer()
                    Text("\(Int(t.prot.rounded())) g prot. · \(Int(t.carb.rounded())) g hid. · \(Int(t.fat.rounded())) g grasa").font(.caption.weight(.medium)).foregroundStyle(.secondary).monospacedDigit()
                }
            }
            .card()
        }
        if !x.preguntas.isEmpty {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(Array(x.preguntas.enumerated()), id: \.offset) { i, p in
                    VStack(alignment: .leading, spacing: 10) {
                        Label { Text(p.texto).font(.headline).fixedSize(horizontal: false, vertical: true) } icon: { Image(systemName: "questionmark.circle.fill").foregroundStyle(foodColor) }
                        ForEach(p.opciones, id: \.self) { o in
                            let on = picked[i] == o
                            Button { elegir(i, o, x) } label: { Text(o).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading).foregroundStyle(on ? Color.black : Color.primary).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.vertical, 13).background(on ? foodColor : Color.primary.opacity(0.09), in: RoundedRectangle(cornerRadius: 15, style: .continuous)) }.buttonStyle(PressableStyle(scale: 0.98))
                        }
                    }
                }
            }
            .card()
        }
        if items.isEmpty && x.preguntas.isEmpty { Text(x.nota.isEmpty ? "No veo qué has comido. Cuéntamelo con otras palabras." : x.nota).foregroundStyle(.secondary) }
    }
    private func fila(_ i: Int) -> some View {
        let b = items[i].b
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(b.name).font(.headline).fixedSize(horizontal: false, vertical: true)
                Text("\(b.exact ? "" : "≈ ")\(Int(b.grams.rounded())) \(b.unidad) · \(Int(b.macros.kcal.rounded())) kcal\(items[i].dia < 0 ? " · día anterior" : "")").font(.subheadline).foregroundStyle(.secondary).monospacedDigit().contentTransition(.numericText())
            }
            Spacer(minLength: 0)
            boton("minus", "Menos") { cantidad(i, -1) }
            boton("plus", "Más") { cantidad(i, 1) }
        }
        .contextMenu { Button(role: .destructive) { withAnimation { _ = items.remove(at: i) } } label: { Label("Quitar", systemImage: "trash") } }
    }
    private func boton(_ s: String, _ l: String, _ f: @escaping () -> Void) -> some View { Button(action: f) { Image(systemName: s).font(.subheadline.weight(.bold)).frame(width: 38, height: 38).background(Color.primary.opacity(0.09), in: Circle()) }.buttonStyle(PressableStyle()).foregroundStyle(Color.primary).accessibilityLabel(l) }
    private func cantidad(_ i: Int, _ s: Double) {
        let g = items[i].b.grams, step: Double = g >= 300 ? 50 : g >= 100 ? 20 : g >= 30 ? 10 : 5, n = max(step, g + s * step)
        Haptic.select()
        withAnimation(.snappy) { items[i].b.macros = items[i].b.macros * (n / max(g, 1)); items[i].b.grams = n; items[i].b.exact = true }
    }

    private var abajo: some View {
        VStack(spacing: 10) {
            if !photos.isEmpty {
                HStack(spacing: 10) {
                    ForEach(photos.indices, id: \.self) { i in
                        if let ui = UIImage(data: photos[i]) {
                            Image(uiImage: ui).resizable().scaledToFill().frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(alignment: .topTrailing) { Button { withAnimation { _ = photos.remove(at: i) } } label: { Image(systemName: "xmark.circle.fill").font(.title3).symbolRenderingMode(.palette).foregroundStyle(.white, .black.opacity(0.7)) }.offset(x: 7, y: -7).accessibilityLabel("Quitar foto") }
                        }
                    }
                    Spacer()
                }
            }
            HStack(alignment: .bottom, spacing: 10) {
                Menu {
                    if UIImagePickerController.isSourceTypeAvailable(.camera) { Button { camera = true } label: { Label("Hacer foto", systemImage: "camera") } }
                    Button { library = true } label: { Label("Elegir foto", systemImage: "photo.on.rectangle") }
                } label: { Image(systemName: "camera.fill").font(.title3).foregroundStyle(foodColor).frame(width: 40, height: 44) }.accessibilityLabel("Foto").disabled(photos.count >= 3)
                TextField(turns.isEmpty ? "Media lata pequeña de Pringles" : "Corrige o añade algo", text: $text, axis: .vertical).lineLimit(1...5).focused($typing).padding(.vertical, 11)
                Button(action: enviar) { Image(systemName: "arrow.up").font(.headline.weight(.heavy)).foregroundStyle(.black).frame(width: 40, height: 40).background(foodColor, in: Circle()) }
                    .buttonStyle(PressableStyle()).disabled(vacio || busy).opacity(vacio || busy ? 0.35 : 1).padding(.bottom, 2).accessibilityLabel("Enviar")
            }
            .padding(.horizontal, 10).padding(.vertical, 3).glassy(RoundedRectangle(cornerRadius: 26, style: .continuous))
            if !items.isEmpty && !busy {
                Button(action: apuntar) { Text("Apuntar").font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity).padding(.vertical, 16).background(foodColor, in: Capsule()) }.buttonStyle(PressableStyle())
            }
        }
        .frame(maxWidth: 700).padding(.horizontal, 14).padding(.vertical, 8)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: items.isEmpty)
    }

    // MARK: hablar con la IA

    private var vacio: Bool { photos.isEmpty && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private func enviar() {
        guard !vacio, !busy else { return }
        typing = false; Haptic.tap()
        decir(text.trimmingCharacters(in: .whitespacesAndNewlines), photos); text = ""; photos = []
    }
    /// con dos preguntas, espera a que contestes las dos
    private func elegir(_ i: Int, _ o: String, _ x: RespuestaIA) {
        Haptic.select(); picked[i] = o
        guard picked.count == x.preguntas.count else { return }
        decir(x.preguntas.count == 1 ? o : x.preguntas.enumerated().map { "\($1.texto) \(picked[$0] ?? "")" }.joined(separator: "\n"), [])
    }
    private func decir(_ t: String, _ f: [Data]) {
        // lo que has cambiado con los botones también cuenta
        if var r = answer {
            let hoy = items
            r.alimentos = hoy.map { .init(nombre: $0.b.name, cantidad: $0.b.grams, unidad: $0.b.unidad, exacto: $0.b.exact, kcal: $0.b.macros.kcal, proteina: $0.b.macros.prot, hidratos: $0.b.macros.carb, grasa: $0.b.macros.fat, fibra: $0.b.macros.fiber, dia: $0.dia) }
            turns.append(VueltaIA(mia: false, text: r.resumen))
        }
        withAnimation { turns.append(VueltaIA(mia: true, text: t, fotos: f)) }
        pedir()
    }
    private func pedir() {
        withAnimation { busy = true; fail = false }
        task = Task { @MainActor in
            do {
                let r = try await IACliente.pedir(turns, dia: a.day, hora: a.time)
                guard !Task.isCancelled else { return }
                withAnimation(.spring) { answer = r; items = r.alimentos.map { ($0.bocado, $0.dia) }; picked = [:]; busy = false }
                Haptic.success()
            } catch { guard !Task.isCancelled else { return }; withAnimation { busy = false; fail = true; answer = nil }; Haptic.warning() }
        }
    }
    private func apuntar() {
        let t = turns.filter(\.mia).map(\.text).filter { !$0.isEmpty }.joined(separator: ". ")
        for c in IAComida.comidas(items, texto: t.isEmpty ? items.map(\.b.name).joined(separator: ", ") : t, dia: a.day, hora: answer.flatMap { IAComida.horaValida($0.hora) } ?? a.time) { store.add(c) }
        dismiss()
    }
    private func demo() {
        turns = [VueltaIA(mia: true, text: "media lata de Pringles pequeñas de sour crean y una monster")]
        let r = RespuestaIA(alimentos: [.init(nombre: "Pringles Sour Cream", cantidad: 20, unidad: "g", exacto: true, kcal: 106, proteina: 1.2, hidratos: 10.4, grasa: 6.8, fibra: 0.7, dia: 0), .init(nombre: "Monster Energy", cantidad: 500, unidad: "ml", exacto: true, kcal: 230, proteina: 0, hidratos: 55, grasa: 0, fibra: 0, dia: 0)],
                            preguntas: [.init(texto: "¿La Monster era normal o sin azúcar?", opciones: ["Normal", "Sin azúcar"])], nota: "Lata pequeña de 40 g, la mitad.", hora: "")
        answer = r; items = r.alimentos.map { ($0.bocado, $0.dia) }
    }
}

/// la cámara del iPhone
struct Camara: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    var done: (UIImage?) -> Void
    func makeUIViewController(context: Context) -> UIImagePickerController { let c = UIImagePickerController(); c.sourceType = .camera; c.delegate = context.coordinator; return c }
    func updateUIViewController(_ c: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator { i in done(i); dismiss() } }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var end: (UIImage?) -> Void
        init(_ e: @escaping (UIImage?) -> Void) { end = e }
        func imagePickerController(_ p: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) { end(info[.originalImage] as? UIImage) }
        func imagePickerControllerDidCancel(_ p: UIImagePickerController) { end(nil) }
    }
}

// MARK: - Código de barras, con linterna

struct LectorBarras: UIViewControllerRepresentable {
    var torch: Bool
    var paused: Bool
    var ready: (Bool) -> Void
    var found: (String) -> Void
    func makeUIViewController(context: Context) -> Lector { let v = Lector(); v.found = found; v.ready = ready; return v }
    func updateUIViewController(_ v: Lector, context: Context) { v.found = found; v.paused = paused; v.torch(torch) }
    static func dismantleUIViewController(_ v: Lector, coordinator: ()) { v.stop() }

    final class Lector: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
        var found: ((String) -> Void)?
        /// si se puede usar la cámara
        var ready: ((Bool) -> Void)?
        var paused = false
        private let session = AVCaptureSession()
        private let queue = DispatchQueue(label: "lector")
        private var device: AVCaptureDevice?
        private var layer: AVCaptureVideoPreviewLayer?
        private var wanted = false, lit = false

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black
            let l = AVCaptureVideoPreviewLayer(session: session); l.videoGravity = .resizeAspectFill; view.layer.addSublayer(l); layer = l
            AVCaptureDevice.requestAccess(for: .video) { [weak self] ok in
                guard let self else { return }
                self.queue.async { let r = ok && self.start(); DispatchQueue.main.async { self.ready?(r); self.apply() } }
            }
        }
        override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); layer?.frame = view.bounds }

        private func start() -> Bool {
            // con varias cámaras, el iPhone cambia sola a la que enfoca de cerca
            let kinds: [AVCaptureDevice.DeviceType] = [.builtInTripleCamera, .builtInDualWideCamera, .builtInWideAngleCamera]
            guard let d = AVCaptureDevice.DiscoverySession(deviceTypes: kinds, mediaType: .video, position: .back).devices.first, let i = try? AVCaptureDeviceInput(device: d) else { return false }
            let o = AVCaptureMetadataOutput()
            session.beginConfiguration()
            guard session.canAddInput(i), session.canAddOutput(o) else { session.commitConfiguration(); return false }
            session.addInput(i); session.addOutput(o)
            o.setMetadataObjectsDelegate(self, queue: .main)
            o.metadataObjectTypes = [.ean13, .ean8, .upce, .code128].filter { o.availableMetadataObjectTypes.contains($0) }
            session.commitConfiguration()
            if (try? d.lockForConfiguration()) != nil {
                if let z = d.virtualDeviceSwitchOverVideoZoomFactors.first { d.videoZoomFactor = CGFloat(truncating: z) }
                if d.isFocusModeSupported(.continuousAutoFocus) { d.focusMode = .continuousAutoFocus }
                d.unlockForConfiguration()
            }
            session.startRunning()
            DispatchQueue.main.async { self.device = d; self.apply() }
            return true
        }
        func torch(_ on: Bool) { wanted = on; apply() }
        private func apply() {
            guard let d = device, d.hasTorch, wanted != lit, (try? d.lockForConfiguration()) != nil else { return }
            if wanted { if d.isTorchAvailable { try? d.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel) } } else { d.torchMode = .off }
            lit = wanted; d.unlockForConfiguration()
        }
        func stop() { torch(false); queue.async { [session] in session.stopRunning() } }
        func metadataOutput(_ o: AVCaptureMetadataOutput, didOutput l: [AVMetadataObject], from c: AVCaptureConnection) {
            guard !paused, let code = l.compactMap({ ($0 as? AVMetadataMachineReadableCodeObject)?.stringValue }).first else { return }
            paused = true; Haptic.success(); found?(code)
        }
    }
}
