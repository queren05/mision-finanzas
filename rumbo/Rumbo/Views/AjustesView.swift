import SwiftUI

/// qué propósitos hay, cuántos días y con qué color
struct MetasEditor: View {
    @Environment(Store.self) private var store
    @State private var pending: Meta? = nil
    static let icons = ["star.fill", "book.fill", "drop.fill", "bed.double.fill", "figure.walk", "figure.run", "brain.head.profile", "heart.fill", "leaf.fill", "pencil", "guitars.fill", "iphone.slash", "sun.max.fill", "pawprint.fill", "graduationcap.fill", "wineglass"]
    static let colors = ["#8cc2ff", "#86ddb4", "#ffa983", "#bfaeff", "#f6c850", "#f2afcb", "#ff9a8f", "#9be0e6"]

    var body: some View {
        @Bindable var store = store
        List {
            ForEach($store.s.year.metas) { $m in
                Section {
                    HStack(spacing: 12) {
                        Menu {
                            ForEach(Self.icons, id: \.self) { i in Button { m.icon = i } label: { Label(i, systemImage: i).labelStyle(.iconOnly) } }
                        } label: { Image(systemName: m.icon).foregroundStyle(.black).frame(width: 38, height: 38).background(Color(hex: m.color), in: RoundedRectangle(cornerRadius: 11, style: .continuous)) }
                        TextField("Nombre", text: $m.name).font(.headline)
                        Toggle("", isOn: $m.on.animation()).labelsHidden()
                    }
                    if m.on {
                        if m.source != .money && m.source != .smoke { Stepper(m.perWeek >= 7 ? "Todos los días" : "\(m.perWeek) \(m.perWeek == 1 ? "día" : "días") por semana", value: $m.perWeek, in: 1...7) }
                        DatePicker("Empieza", selection: Binding(get: { Day.date(m.from ?? store.s.year.start) }, set: { m.from = Day.str($0) }), displayedComponents: .date)
                        HStack(spacing: 10) {
                            ForEach(Self.colors, id: \.self) { c in
                                Button { Haptic.select(); m.color = c } label: { Circle().fill(Color(hex: c)).frame(width: 28, height: 28).overlay(Circle().strokeBorder(Color.primary, lineWidth: m.color == c ? 3 : 0)) }.buttonStyle(.plain)
                            }
                        }
                        if m.source == .hand && m.id != "food" { Button("Eliminar", role: .destructive) { Haptic.warning(); pending = m } }
                    }
                }
            }
            .onMove { store.s.year.metas.move(fromOffsets: $0, toOffset: $1) }
            Button { Haptic.tap(); withAnimation { store.s.year.metas.append(Meta(name: "Nuevo propósito", icon: "star.fill", color: Self.colors[store.s.year.metas.count % Self.colors.count])) } } label: { Label("Añadir propósito", systemImage: "plus") }
        }
        .navigationTitle("Propósitos").navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("¿Seguro que quieres eliminar «\(pending?.name ?? "")»?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible, presenting: pending) { m in
            Button("Eliminar", role: .destructive) { withAnimation { store.s.year.metas.removeAll { $0.id == m.id } } }
        }
    }
}

/// notas, documentos, tareas y deseos de la versión anterior: no se ha borrado nada
struct OldData: View {
    @Environment(Store.self) private var store
    var body: some View {
        let s = store.s
        List {
            if !s.docs.isEmpty {
                Section("Documentos") {
                    ForEach(s.docs) { d in
                        if let f = d.file { ShareLink(item: Extract.url(f)) { Label(d.title, systemImage: d.folder.icon) } }
                        else { VStack(alignment: .leading) { Text(d.title).font(.headline); Text(d.text).font(.subheadline).foregroundStyle(.secondary).textSelection(.enabled) } }
                    }
                }
            }
            if !s.tasks.isEmpty { Section("Tareas") { ForEach(s.tasks) { t in Label(t.title, systemImage: t.done ? "checkmark.circle.fill" : "circle") } } }
            if !s.wishes.isEmpty { Section("Deseos") { ForEach(s.wishes) { w in LabeledContent(w.title, value: w.price.map(Money.eur) ?? "") } } }
            if !s.library.isEmpty { Section("Biblioteca") { ForEach(s.library) { LabeledContent($0.title, value: $0.author) } } }
        }
        .navigationTitle("Lo de antes").navigationBarTitleDisplayMode(.inline)
    }
}
