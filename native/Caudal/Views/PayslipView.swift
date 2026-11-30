import SwiftUI
import PhotosUI

/// fila de una nómina en Horas trabajadas
struct PayslipRow: View {
    var p: Payslip
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "doc.text.fill").font(.system(size: 17, weight: .bold))
                .frame(width: 44, height: 44).background(Color.income.opacity(0.22), in: Circle()).foregroundStyle(Color.income)
            VStack(alignment: .leading, spacing: 3) {
                Text(Day.monthYearLabel(p.month + "-01")).font(.body.weight(.semibold))
                Text(p.company.isEmpty ? "Nómina" : p.company).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 8)
            if let n = p.net { AmountText(value: n, font: .body.weight(.semibold), color: .income) }
            Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
    }
}

/// botón para guardar la foto de una nómina nueva
struct AddPayslipButton: View {
    @Environment(Store.self) private var store
    var month: String
    @State private var item: PhotosPickerItem? = nil
    @State private var busy = false
    @State private var error: String? = nil
    var body: some View {
        PhotosPicker(selection: $item, matching: .images) {
            HStack {
                Label(busy ? "Guardando…" : "Añadir nómina de \(Day.month(month + "-01").lowercased())", systemImage: "plus.circle.fill")
                if busy { Spacer(); ProgressView() }
            }
        }
        .disabled(busy)
        .onChange(of: item) { _, it in
            guard let it else { return }
            Task { await add(it) }
        }
        .alert("No se ha podido guardar", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("Vale", role: .cancel) {}
        } message: { Text(error ?? "") }
    }
    @MainActor
    private func add(_ it: PhotosPickerItem) async {
        busy = true
        defer { busy = false; item = nil }
        guard let d = try? await it.loadTransferable(type: Data.self), let img = UIImage(data: d), let jpg = img.jpegData(compressionQuality: 0.85) else { return }
        var p = Payslip(month: month, company: store.state.job?.company ?? "")
        p.net = store.jobTx(month)?.amount
        let name = "nomina-\(month)-\(p.id.prefix(6)).jpg"
        do {
            try await PayslipFiles.save(name, jpg)
            p.image = name
            withAnimation(Motion.layout) { store.state.payslips.append(p) }
            Haptic.success()
        } catch {
            self.error = "Mira que Tailscale esté conectado."
        }
    }
}

/// la nómina: la foto y qué significa cada cosa
struct PayslipView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var payslip: Payslip
    @State private var image: UIImage? = nil
    @State private var loading = true
    @State private var zoom = false
    @State private var askDelete = false

    private var p: Payslip { store.state.payslips.first { $0.id == payslip.id } ?? payslip }

    var body: some View {
        NavigationStack {
            List {
                Section { summary.listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
                if p.image != nil {
                    Section {
                        ZStack {
                            if let image {
                                Image(uiImage: image).resizable().scaledToFit()
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .onTapGesture { Haptic.tap(); zoom = true }
                            } else if loading {
                                ProgressView().frame(maxWidth: .infinity, minHeight: 160)
                            } else {
                                Label("No se ha podido traer la foto", systemImage: "wifi.exclamationmark").foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, minHeight: 80)
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    }
                }
                let earn = p.items.filter { !$0.deduction }, take = p.items.filter { $0.deduction }
                if !earn.isEmpty { Section("Lo que ganas") { ForEach(earn) { row($0) } } }
                if !take.isEmpty { Section("Lo que te quitan") { ForEach(take) { row($0) } } }
                if !p.note.isEmpty { Section { Text(p.note).font(.subheadline) } }
                Section { Button("Borrar nómina", role: .destructive) { Haptic.warning(); askDelete = true } }
            }
            .appList()
            .navigationTitle(Day.monthYearLabel(p.month + "-01"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title3) }.symbolRenderingMode(.hierarchical) } }
            .task {
                if let n = p.image, let d = await PayslipFiles.load(n) { image = UIImage(data: d) }
                loading = false
            }
            .fullScreenCover(isPresented: $zoom) { if let image { ZoomImage(image: image) } }
            .confirmationDialog("¿Seguro que quieres borrar esta nómina?", isPresented: $askDelete, titleVisibility: .visible) {
                Button("Borrar", role: .destructive) {
                    Haptic.heavy()
                    withAnimation(Motion.layout) { store.state.payslips.removeAll { $0.id == payslip.id } }
                    dismiss()
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(p.company.isEmpty ? "Nómina" : p.company).font(.title3.weight(.bold))
                if let f = p.from, let t = p.to {
                    Text("Del \(Day.shortLabel(f)) al \(Day.shortLabel(t))\(p.days.map { " · \($0) días" } ?? "")").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 10) {
                tile("Bruto", p.gross, .primary)
                tile("Te quitan", p.deductions, .red)
                tile("Te llega", p.net, .income)
            }
            if let g = p.gross, let n = p.net, let d = p.days, d > 0 {
                Text("\(store.hideAmounts ? "••••" : Money.eur(n / Double(d))) netos por día · \(store.hideAmounts ? "••••" : Money.eur(g / Double(d))) brutos")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 4)
    }
    private func tile(_ t: String, _ v: Double?, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(t).font(.caption).foregroundStyle(.secondary)
            if let v { AmountText(value: v, font: .subheadline.weight(.bold), color: c) } else { Text("—").font(.subheadline.weight(.bold)) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12).background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
    private func row(_ i: PayItem) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(i.name).font(.body.weight(.semibold))
                if let pc = i.pct { Text("\(Money.num(pc)) %").font(.caption.weight(.semibold)).foregroundStyle(.secondary) }
                Spacer(minLength: 8)
                AmountText(value: i.deduction ? -i.amount : i.amount, font: .body.weight(.semibold), color: i.deduction ? .red : .primary)
            }
            if !i.meaning.isEmpty { Text(i.meaning).font(.footnote).foregroundStyle(.secondary) }
        }
        .padding(.vertical, 2)
    }
}

/// foto a pantalla completa: pellizca para ampliar, arrastra para moverte
struct ZoomImage: View {
    var image: UIImage
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @State private var base: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var last: CGSize = .zero
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            Image(uiImage: image).resizable().scaledToFit()
                .scaleEffect(scale).offset(offset)
                .gesture(MagnifyGesture()
                    .onChanged { scale = max(1, min(6, base * $0.magnification)) }
                    .onEnded { _ in base = scale; if scale == 1 { withAnimation(Motion.layout) { offset = .zero; last = .zero } } })
                .simultaneousGesture(DragGesture()
                    .onChanged { v in if scale > 1 { offset = CGSize(width: last.width + v.translation.width, height: last.height + v.translation.height) } }
                    .onEnded { _ in last = offset })
                .onTapGesture(count: 2) {
                    withAnimation(Motion.layout) {
                        if scale > 1 { scale = 1; base = 1; offset = .zero; last = .zero } else { scale = 2.5; base = 2.5 }
                    }
                }
                .ignoresSafeArea()
            Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.largeTitle).symbolRenderingMode(.palette).foregroundStyle(.white, .white.opacity(0.25)) }
                .padding()
        }
    }
}
