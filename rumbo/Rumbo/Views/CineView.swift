import SwiftUI

/// pelis y series
struct CineView: View {
    @Environment(Store.self) private var store
    @State private var searching = false
    @State private var query = ""
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) { CineSection(); Color.clear.frame(height: 30) }.padding(.horizontal, 16)
            }
            .background(Color(.systemGroupedBackground))
            .refreshable { _ = try? await store.syncJellyfin() }
            .navigationTitle("Mi cine")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button { query = ""; searching = true } label: { Image(systemName: "plus") } }
                ToolbarItem(placement: .topBarTrailing) { SettingsButton() }
            }
            .navigationDestination(for: Film.self) { FilmDetail(filmId: $0.id) }
            .sheet(isPresented: $searching) { FilmSearchSheet(query: query) }
            .task {
                let a = ProcessInfo.processInfo.arguments
                if let i = a.firstIndex(of: "-filmsearch"), i + 1 < a.count { query = a[i + 1]; searching = true }
            }
        }
    }
}
