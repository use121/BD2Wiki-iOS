import SwiftUI
import UIKit
import WebKit

struct WikiWebView: UIViewRepresentable {
    @ObservedObject var store: WikiWebViewStore
    @ObservedObject var settings: AppSettingsStore
    var onPageFinished: ((String, URL) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(store: store, settings: settings, onPageFinished: onPageFinished)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let controller = WKUserContentController()
        let initialStyle = UITraitCollection.current.userInterfaceStyle
        let initialTheme = WikiWebInjector.resolvedWikiTheme(option: settings.themeOption, userInterfaceStyle: initialStyle)

        let startScript = WKUserScript(
            source: WikiWebInjector.themeBootstrapScript(wikiTheme: initialTheme),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        let endScript = WKUserScript(
            source: WikiWebInjector.enhancementScript(
                wikiTheme: initialTheme,
                cleanMode: settings.cleanReadingMode,
                fontScale: settings.webFontScale
            ),
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        controller.addUserScript(startScript)
        controller.addUserScript(endScript)
        config.userContentController = controller

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.keyboardDismissMode = .onDrag
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.scrollView.backgroundColor = .systemBackground

        // Native pull-to-refresh
        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(
            context.coordinator,
            action: #selector(Coordinator.handlePullToRefresh(_:)),
            for: .valueChanged
        )
        webView.scrollView.refreshControl = refreshControl

        store.attach(webView: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.settings = settings
        context.coordinator.onPageFinished = onPageFinished

        let newSignature = "\(settings.themeOption.rawValue)-\(settings.cleanReadingMode)-\(settings.webFontScale)"
        if context.coordinator.lastConfigSignature != newSignature {
            context.coordinator.lastConfigSignature = newSignature
            store.applyEnhancements(
                themeOption: settings.themeOption,
                cleanMode: settings.cleanReadingMode,
                fontScale: settings.webFontScale
            )
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let store: WikiWebViewStore
        var settings: AppSettingsStore
        var onPageFinished: ((String, URL) -> Void)?
        var lastConfigSignature: String = ""

        init(store: WikiWebViewStore, settings: AppSettingsStore, onPageFinished: ((String, URL) -> Void)?) {
            self.store = store
            self.settings = settings
            self.onPageFinished = onPageFinished
        }

        @objc func handlePullToRefresh(_ sender: UIRefreshControl) {
            Task { @MainActor in
                store.reload()
                try? await Task.sleep(nanoseconds: 600_000_000)
                sender.endRefreshing()
            }
        }

        // Handle target="_blank" in-place so wiki links never fail silently
        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url, let scheme = url.scheme?.lowercased() else {
                decisionHandler(.allow)
                return
            }

            if scheme == "http" || scheme == "https" || scheme == "about" || scheme == "blob" || scheme == "data" {
                decisionHandler(.allow)
                return
            }

            // External app schemes (QQ group, Bilibili, mailto, etc.)
            Task { @MainActor in
                if UIApplication.shared.canOpenURL(url) {
                    UIApplication.shared.open(url, options: [:], completionHandler: nil)
                }
            }
            decisionHandler(.cancel)
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            Task { @MainActor in
                store.lastErrorMessage = nil
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor in
                webView.scrollView.refreshControl?.endRefreshing()
                store.applyEnhancements(
                    themeOption: settings.themeOption,
                    cleanMode: settings.cleanReadingMode,
                    fontScale: settings.webFontScale
                )
                if let url = webView.url {
                    let title = webView.title ?? store.pageTitle
                    onPageFinished?(title, url)
                }
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleError(error, webView: webView)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleError(error, webView: webView)
        }

        private func handleError(_ error: Error, webView: WKWebView) {
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
                return
            }
            // WebKit frame load interrupted by policy change (e.g. external app redirect)
            if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 {
                return
            }
            Task { @MainActor in
                webView.scrollView.refreshControl?.endRefreshing()
                store.lastErrorMessage = error.localizedDescription
            }
        }
    }
}
