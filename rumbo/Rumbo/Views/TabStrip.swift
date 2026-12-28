import SwiftUI

/// barra de pestañas con todos los huecos iguales: la del medio queda en el centro exacto
/// (la del sistema reparte el ancho según lo largo que sea cada nombre)
struct TabStrip<ID: Hashable>: View {
    struct Item: Identifiable { var id: ID; var name: String; var icon: String }
    var items: [Item]
    @Binding var selection: ID
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { t in
                let on = t.id == selection
                Button { if !on { selection = t.id } } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.icon).font(.system(size: 20, weight: .semibold)).frame(height: 24)
                        Text(t.name).font(.system(size: 10, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(on ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.primary))
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background { if on { Capsule().fill(Color.primary.opacity(0.12)).matchedGeometryEffect(id: "tab", in: ns) } }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.name).accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(4)
        .modifier(StripBackground())
        .frame(maxWidth: 520)
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: selection)
        .dynamicTypeSize(.large)
    }
}

private struct StripBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) { content.glassEffect(.regular.interactive(), in: Capsule()) }
        else { content.background(.regularMaterial, in: Capsule()).overlay(Capsule().strokeBorder(Color.primary.opacity(0.1))).shadow(color: .black.opacity(0.3), radius: 14, y: 6) }
    }
}

extension View {
    /// esconde la barra del sistema y deja sitio para la nuestra
    func ownTabBar() -> some View {
        toolbar(.hidden, for: .tabBar).safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: 58) }
    }
}
