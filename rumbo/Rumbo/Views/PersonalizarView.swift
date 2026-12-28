import SwiftUI

/// el aspecto de la app, con las mismas opciones que Caudal
struct PersonalizarView: View {
    @Environment(Store.self) private var store
    @State private var ask = false
    static let blocks: [(id: String, name: String, icon: String)] = [("propositos", "Propósitos", "checklist"), ("comida", "Lo que he comido", "fork.knife"), ("salud", "Pasos y calorías", "heart.fill"), ("logros", "Pequeños logros", "sparkles"), ("ano", "Mi año", "square.grid.3x3.fill")]

    var body: some View {
        let s = store.s.settings
        List {
            Section {
                Toggle(isOn: Binding(get: { s.glass }, set: { v in
                    Haptic.select()
                    withAnimation(.smooth) { store.s.settings.glass = v; if v && s.background == "liso" { store.s.settings.background = "brillo" } }
                })) { Label("Todo Liquid Glass", systemImage: "square.on.square.intersection.dashed") }
            }
            Section("Tema") {
                seg([("dark", "Oscuro"), ("light", "Claro"), ("system", "Automático")], \.theme)
                Toggle(isOn: bind(\.amoled)) { Label("Negro puro", systemImage: "moon.stars.fill") }.disabled(s.theme == "light")
            }
            Section("Color") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(Set(palette + ["#f2afcb", "#86ddb4", "#8cc2ff", "#ffffff"])).sorted(), id: \.self) { c in
                            Button { Haptic.select(); withAnimation(.spring) { store.s.settings.accent = c } } label: { Circle().fill(Color(hex: c)).frame(width: 32, height: 32).overlay(Circle().strokeBorder(Color.primary, lineWidth: s.accent == c ? 3 : 0)) }.buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4).padding(.horizontal, 2)
                }
                ColorPicker(selection: Binding(get: { Color(hex: s.accent) }, set: { store.s.settings.accent = $0.hexString }), supportsOpacity: false) { Label("Color libre", systemImage: "eyedropper.halffull") }
            }
            Section("Letra") {
                seg([("sencilla", "Normal"), ("burbuja", "Redonda"), ("elegante", "Elegante"), ("maquina", "Máquina")], \.font)
                seg([("pequena", "Pequeña"), ("normal", "Normal"), ("grande", "Grande")], \.textSize)
            }
            Section("Tarjetas") {
                if !s.glass { seg([("solida", "Sólidas"), ("cristal", "Cristal"), ("contorno", "Contorno")], \.cardStyle) }
                menu("Esquinas", [("suaves", "Suaves"), ("redondas", "Redondas"), ("muy", "Muy redondas")], \.corners)
                menu("Espacio", [("comoda", "Cómodo"), ("compacta", "Compacto")], \.density)
            }
            Section("Fondo") { seg([("liso", "Liso"), ("agua", "Olas"), ("brillo", "Brillo"), ("puntos", "Puntos")], \.background) }
            Section("Hoy") {
                seg([("grande", "Grandes"), ("cuadricula", "Cuadrícula")], \.hoyStyle)
                ForEach(s.hoy, id: \.self) { id in block(id, on: true) }.onMove { store.s.settings.hoy.move(fromOffsets: $0, toOffset: $1); Haptic.select() }
                ForEach(Settings.allHoy.filter { !s.hoy.contains($0) }, id: \.self) { id in block(id, on: false) }
            }
            Section("Icono") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 12)], spacing: 14) {
                    ForEach(AppIcons.all, id: \.id) { i in
                        let on = s.appIcon == i.id
                        Button { guard !on else { return }; Haptic.select(); store.s.settings.appIcon = i.id; AppIcons.set(i.id) } label: {
                            VStack(spacing: 5) {
                                Image(uiImage: UIImage(named: "icono-" + (i.id.isEmpty ? "Negro" : i.id)) ?? UIImage()).resizable().scaledToFit().frame(width: 58, height: 58).clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(on ? Color.appAccent : Color.primary.opacity(0.15), lineWidth: on ? 3 : 1))
                                Text(i.name).font(.caption2.weight(on ? .bold : .medium)).foregroundStyle(on ? Color.primary : Color.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 8)
            }
            Section {
                Toggle(isOn: bind(\.haptics)) { Label("Vibración", systemImage: "iphone.radiowaves.left.and.right") }
                Toggle(isOn: bind(\.reducedMotion)) { Label("Menos animaciones", systemImage: "figure.walk.motion") }
                Button(role: .destructive) { ask = true } label: { Label("Volver al aspecto de serie", systemImage: "arrow.uturn.backward") }
            }
        }
        .appList()
        .navigationTitle("Personalizar").navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
        .confirmationDialog("¿Volver al aspecto de serie?", isPresented: $ask, titleVisibility: .visible) { Button("Volver", role: .destructive) { withAnimation(.smooth) { Look.reset(&store.s.settings) }; AppIcons.set("") } }
    }

    private func block(_ id: String, on: Bool) -> some View {
        let b = Self.blocks.first { $0.id == id }
        return Toggle(isOn: Binding(get: { on }, set: { v in Haptic.select(); withAnimation { if v { store.s.settings.hoy.append(id) } else { store.s.settings.hoy.removeAll { $0 == id } } } })) { Label(b?.name ?? id, systemImage: b?.icon ?? "square") }
    }
    private func bind<V>(_ k: WritableKeyPath<Settings, V>) -> Binding<V> { Binding(get: { store.s.settings[keyPath: k] }, set: { v in withAnimation(.smooth) { store.s.settings[keyPath: k] = v } }) }
    private func seg(_ l: [(String, String)], _ k: WritableKeyPath<Settings, String>) -> some View { Picker("", selection: bind(k)) { ForEach(l, id: \.0) { Text($0.1).tag($0.0) } }.pickerStyle(.segmented).labelsHidden() }
    private func menu(_ t: String, _ l: [(String, String)], _ k: WritableKeyPath<Settings, String>) -> some View { Picker(t, selection: bind(k)) { ForEach(l, id: \.0) { Text($0.1).tag($0.0) } } }
}
