import Foundation
import UIKit

enum WikiWebInjector {
    static func resolvedWikiTheme(option: AppThemeOption, userInterfaceStyle: UIUserInterfaceStyle) -> String {
        switch option {
        case .light:
            return "light"
        case .dark:
            return "dark"
        case .system:
            return userInterfaceStyle == .dark ? "dark" : "light"
        }
    }

    /// Runs at documentStart to set GameKee's native `wikiTheme` cookie before SPA renders
    static func themeBootstrapScript(wikiTheme: String) -> String {
        """
        (function() {
          try {
            document.cookie = "wikiTheme=\(wikiTheme); path=/; max-age=31536000; SameSite=Lax";
            if (document.documentElement) {
              document.documentElement.setAttribute("theme", "\(wikiTheme)");
            }
          } catch (e) {}
        })();
        """
    }

    /// Runs at documentEnd and whenever settings change to clean intrusive banners and apply font scale
    static func enhancementScript(wikiTheme: String, cleanMode: Bool, fontScale: Double) -> String {
        let clampedScale = max(0.85, min(1.30, fontScale))
        let scalePercent = Int(round(clampedScale * 100))

        let cleanupCSS = cleanMode ? """
        /* Hide common download-app banners, floating promo cards and footer download bars */
        [class*="download-app"],
        [class*="downloadApp"],
        [class*="app-download"],
        [class*="open-app"],
        [class*="openApp"],
        [class*="guide-download"],
        [class*="top-banner-ad"],
        [class*="ad-wrapper"],
        [class*="advert"],
        [class*="float-ad"],
        [id*="download-banner"],
        .gamekee-download,
        .open-in-app {
          display: none !important;
          visibility: hidden !important;
          height: 0 !important;
          max-height: 0 !important;
          overflow: hidden !important;
          pointer-events: none !important;
        }
        """ : ""

        return """
        (function() {
          try {
            document.cookie = "wikiTheme=\(wikiTheme); path=/; max-age=31536000; SameSite=Lax";
            if (document.documentElement) {
              document.documentElement.setAttribute("theme", "\(wikiTheme)");
            }

            var styleId = "bd2wiki-ios-style";
            var styleEl = document.getElementById(styleId);
            if (!styleEl) {
              styleEl = document.createElement("style");
              styleEl.id = styleId;
              (document.head || document.documentElement).appendChild(styleEl);
            }

            styleEl.textContent = `
              html, body {
                -webkit-text-size-adjust: \(scalePercent)% !important;
                overscroll-behavior-y: auto;
              }
              body {
                padding-bottom: 16px !important;
              }
              img {
                max-width: 100%;
                height: auto;
              }
              \(cleanupCSS)
            `;

            if (\(cleanMode ? "true" : "false")) {
              var cleanDynamicBanners = function() {
                var nodes = document.querySelectorAll('a, div, section');
                for (var i = 0; i < nodes.length; i++) {
                  var el = nodes[i];
                  if (!el || el.dataset.bd2Checked) continue;
                  var cls = (typeof el.className === 'string') ? el.className.toLowerCase() : '';
                  var text = (el.innerText || '').trim();
                  if ((cls.indexOf('download') !== -1 || cls.indexOf('open-app') !== -1) &&
                      text.length < 40 &&
                      (text.indexOf('下载') !== -1 || text.indexOf('打开App') !== -1 || text.indexOf('APP') !== -1)) {
                    el.style.setProperty('display', 'none', 'important');
                  }
                  el.dataset.bd2Checked = '1';
                }
              };
              cleanDynamicBanners();
              if (!window.__bd2ObserverInstalled && document.body) {
                window.__bd2ObserverInstalled = true;
                var observer = new MutationObserver(function() {
                  cleanDynamicBanners();
                });
                observer.observe(document.body, { childList: true, subtree: true });
              }
            }
          } catch (e) {}
        })();
        """
    }
}
