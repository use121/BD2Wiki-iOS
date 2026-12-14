import SwiftUI
import UIKit

struct WikiBrowserView: View {
    @ObservedObject var store: WikiWebViewStore
    @EnvironmentObject private var settings: AppSettingsStore
    var showHomeButton: Bool = true

    @State private var copiedToast: Bool = false

    private var isBookmarked: Bool {
        settings.isBookmarked(store.currentURL.absoluteString)
    }

    var body: some View {
        ZStack(alignment: .top) {
            WikiWebView(
                store: store,
                settings: settings,
                onPageFinished: { title, url in
                    settings.recordHistory(title: title, urlString: url.absoluteString)
                }
            )

            if store.isLoading && store.estimatedProgress < 1.0 {
                ProgressView(value: max(0.08, store.estimatedProgress))
                    .progressViewStyle(.linear)
                    .tint(.accentColor)
            }

            if let errorMessage = store.lastErrorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("页面加载失败")
                        .font(.headline)
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Button("重新加载") {
                        store.reload()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemBackground).opacity(0.96))
            }

            if copiedToast {
                Text("已复制链接")
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.top, 12)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarLeading) {
                Button {
                    store.goBack()
                } label: {
                    Image(systemName: "chevron.backward")
                }
                .disabled(!store.canGoBack)

                if showHomeButton {
                    Button {
                        store.goHome()
                    } label: {
                        Image(systemName: "house")
                    }
                }
            }

            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    settings.toggleBookmark(title: store.pageTitle, urlString: store.currentURL.absoluteString)
                } label: {
                    Image(systemName: isBookmarked ? "star.fill" : "star")
                        .foregroundStyle(isBookmarked ? Color.yellow : Color.accentColor)
                }

                Menu {
                    Button {
                        store.reload()
                    } label: {
                        Label("刷新页面", systemImage: "arrow.clockwise")
                    }

                    if store.canGoForward {
                        Button {
                            store.goForward()
                        } label: {
                            Label("前进一页", systemImage: "chevron.forward")
                        }
                    }

                    Button {
                        UIPasteboard.general.string = store.currentURL.absoluteString
                        withAnimation {
                            copiedToast = true
                        }
                        Task {
                            try? await Task.sleep(nanoseconds: 1_400_000_000)
                            withAnimation {
                                copiedToast = false
                            }
                        }
                    } label: {
                        Label("复制当前链接", systemImage: "doc.on.doc")
                    }

                    ShareLink(item: store.currentURL) {
                        Label("分享页面", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        UIApplication.shared.open(store.currentURL)
                    } label: {
                        Label("在 Safari 中打开", systemImage: "safari")
                    }

                    Divider()

                    Toggle(isOn: $settings.cleanReadingMode) {
                        Label("网页净化模式", systemImage: "sparkles")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
    }
}
