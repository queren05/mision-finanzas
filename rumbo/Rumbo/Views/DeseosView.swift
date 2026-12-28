import SwiftUI
import WebKit

/// la web de deseos de los dos, dentro de Rumbo (la sesión se queda guardada)
struct DeseosView: View {
    @State private var web = WebModel()
    var body: some View {
        NavigationStack {
            ZStack {
                WebPage(model: web).ignoresSafeArea(edges: .bottom)
                if web.failed {
                    VStack(spacing: 14) {
                        Image(systemName: "wifi.slash").font(.largeTitle)
                        Text("Sin conexión").font(.headline)
                        Button("Reintentar") { web.load() }.buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(.systemGroupedBackground))
                } else if web.loading { ProgressView().controlSize(.large) }
            }
            .navigationTitle("Deseos").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button { Haptic.tap(); web.view.reload() } label: { Image(systemName: "arrow.clockwise") }.accessibilityLabel("Recargar") }
                ToolbarItem(placement: .topBarTrailing) { SettingsButton() }
            }
        }
    }
}

@MainActor @Observable
final class WebModel: NSObject, WKNavigationDelegate, WKUIDelegate {
    static let home = URL(string: "https://queren05.github.io/deseos/")!
    @ObservationIgnored let view: WKWebView
    var loading = true
    var failed = false

    override init() {
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .default()
        c.allowsInlineMediaPlayback = true
        view = WKWebView(frame: .zero, configuration: c)
        super.init()
        view.navigationDelegate = self; view.uiDelegate = self
        view.scrollView.contentInset.bottom = 72
        view.isOpaque = false; view.backgroundColor = .clear; view.allowsBackForwardNavigationGestures = true
        load()
    }
    func load() { failed = false; loading = true; view.load(URLRequest(url: Self.home)) }

    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { loading = false }
    func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { loading = false }
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { loading = false; failed = (e as NSError).code != NSURLErrorCancelled }
    /// las tiendas se abren en Safari; la web se queda aquí
    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let u = a.request.url, a.targetFrame?.isMainFrame ?? true, u.host() != Self.home.host(), u.scheme?.hasPrefix("http") == true else { return .allow }
        await UIApplication.shared.open(u)
        return .cancel
    }
    func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
        if let u = a.request.url { UIApplication.shared.open(u) }
        return nil
    }
    // los avisos y preguntas de la web
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo) async { _ = await ask(m, cancel: false) }
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo) async -> Bool { await ask(m, cancel: true) }
    private func ask(_ m: String, cancel: Bool) async -> Bool {
        var top = view.window?.rootViewController
        while let p = top?.presentedViewController { top = p }
        guard let top else { return false }
        return await withCheckedContinuation { c in
            let a = UIAlertController(title: nil, message: m, preferredStyle: .alert)
            if cancel { a.addAction(UIAlertAction(title: "Cancelar", style: .cancel) { _ in c.resume(returning: false) }) }
            a.addAction(UIAlertAction(title: "Vale", style: .default) { _ in c.resume(returning: true) })
            top.present(a, animated: true)
        }
    }
}

private struct WebPage: UIViewRepresentable {
    var model: WebModel
    func makeUIView(context: Context) -> WKWebView { model.view }
    func updateUIView(_ v: WKWebView, context: Context) {}
}
