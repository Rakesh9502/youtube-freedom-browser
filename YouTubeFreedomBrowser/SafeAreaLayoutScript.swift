import Foundation

/// Applies iPhone safe-area spacing to YouTube's own mobile page chrome
/// while allowing the page background and scrollable content to remain edge-to-edge.
enum SafeAreaLayoutScript {

    static let source = #"""
    (() => {
        "use strict";

        const styleID = "youtube-freedom-safe-area-layout";

        function installSafeAreaLayout() {
            const root = document.documentElement;
            if (!root) return;

            const head = document.head || root;

            // Ask WebKit for a full-screen viewport so the page background can
            // extend behind the status bar and home-indicator areas.
            let viewport = document.querySelector('meta[name="viewport"]');

            if (!viewport) {
                viewport = document.createElement("meta");
                viewport.name = "viewport";
                viewport.content =
                    "width=device-width, initial-scale=1, viewport-fit=cover";
                head.appendChild(viewport);
            } else if (!/viewport-fit\s*=\s*cover/i.test(viewport.content)) {
                viewport.content =
                    viewport.content + ", viewport-fit=cover";
            }

            // The top inset belongs to the page header, not the whole WebView.
            // Since the header remains in the page's normal scroll flow, it
            // moves away naturally when the user scrolls.
            if (!document.getElementById(styleID)) {
                const style = document.createElement("style");
                style.id = styleID;
                style.textContent = `
                    :root {
                        --youtube-freedom-safe-top: env(safe-area-inset-top, 0px);
                        --youtube-freedom-safe-bottom: env(safe-area-inset-bottom, 0px);
                    }

                    ytm-mobile-topbar-renderer,
                    ytmusic-nav-bar {
                        padding-top: var(--youtube-freedom-safe-top) !important;
                        box-sizing: border-box !important;
                    }

                    ytm-pivot-bar-renderer,
                    ytmusic-pivot-bar-renderer {
                        display: flex !important;
                        position: fixed !important;
                        left: 0 !important;
                        right: 0 !important;
                        bottom: 0 !important;
                        z-index: 10000 !important;
                        padding-bottom: var(--youtube-freedom-safe-bottom) !important;
                        box-sizing: border-box !important;
                    }
                `;

                head.appendChild(style);
            }
        }

        installSafeAreaLayout();

        // YouTube is a single-page app and may replace page elements while
        // navigating between Home, Shorts, Subscriptions and Music.
        const observer = new MutationObserver(() => {
            installSafeAreaLayout();
        });

        if (document.documentElement) {
            observer.observe(document.documentElement, {
                childList: true,
                subtree: true
            });
        }

        document.addEventListener(
            "DOMContentLoaded",
            installSafeAreaLayout,
            { once: true }
        );
    })();
    """#
}
