import Foundation
import SwiftUI
import UIKit
import WebKit

@MainActor
final class WikiWebViewStore: ObservableObject {
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var isLoading: Bool = false
    @Published var estimatedProgress: Double = 0
    @Published var pageTitle: String
    @Published var currentURL: URL
    @Published var lastErrorMessage: String?

    weak var webView: WKWebView?

    private var observations: [NSKeyValueObservation] = []
    private var initialLoadTriggered: Bool = false

    init(initialURL: URL, initialTitle: String = "棕色尘埃2 Wiki") {
        self.currentURL = initialURL
        self.pageTitle = initialTitle
    }

    func attach(webView: WKWebView) {
        self.webView = webView
        observations.removeAll()

        observations.append(
            webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in
                    self?.canGoBack = view.canGoBack
                }
            }
        )
        observations.append(
            webView.observe(\.canGoForward, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in
                    self?.canGoForward = view.canGoForward
                }
            }
        )
        observations.append(
            webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in
                    self?.isLoading = view.isLoading
                }
            }
        )
        observations.append(
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in
                    self?.estimatedProgress = view.estimatedProgress
                }
            }
        )
        observations.append(
            webView.observe(\.title, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in
                    if let title = view.title, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        self?.pageTitle = title
                    }
                }
            }
        )
        observations.append(
            webView.observe(\.url, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in
                    if let url = view.url {
                        self?.currentURL = url
                    }
                }
            }
        )

        if !initialLoadTriggered {
            initialLoadTriggered = true
            load(url: currentURL)
        }
    }

    func load(url: URL) {
        lastErrorMessage = nil
        currentURL = url
        var request = URLRequest(url: url)
        request.cachePolicy = .useProtocolCachePolicy
        webView?.load(request)
    }

    func goBack() {
        webView?.goBack()
    }

    func goForward() {
        webView?.goForward()
    }

    func reload() {
        lastErrorMessage = nil
        if webView?.url != nil {
            webView?.reload()
        } else {
            load(url: currentURL)
        }
    }

    func goHome() {
        load(url: BD2WikiURL.home)
    }

    func applyEnhancements(themeOption: AppThemeOption, cleanMode: Bool, fontScale: Double) {
        guard let webView else { return }
        let style = webView.traitCollection.userInterfaceStyle
        let wikiTheme = WikiWebInjector.resolvedWikiTheme(option: themeOption, userInterfaceStyle: style)
        let js = WikiWebInjector.enhancementScript(wikiTheme: wikiTheme, cleanMode: cleanMode, fontScale: fontScale)
        webView.evaluateJavaScript(js, completionHandler: nil)
    }
}
