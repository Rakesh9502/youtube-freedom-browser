import Foundation

/// Hides only YouTube's promotional "Open App" control in the page header.
/// It deliberately does not remove navigation, video, playlist, or player controls.
enum YouTubeAppPromoHidingScript {

    static let source = #"""
    (() => {
        "use strict";

        if (window.__youtubeFreedomOpenAppPromoHiderInstalled) {
            return;
        }
        window.__youtubeFreedomOpenAppPromoHiderInstalled = true;

        const normalize = value => (value || "")
            .replace(/\s+/g, " ")
            .trim()
            .toLowerCase();

        const isOpenAppLabel = value => {
            const label = normalize(value);
            return label === "open app" ||
                   label === "open in app" ||
                   label === "open in the app" ||
                   label === "open youtube app" ||
                   label === "open in youtube app" ||
                   label === "open in the youtube app";
        };

        function hidePromoControl(element) {
            if (!element || element.dataset.youtubeFreedomPromoHidden === "1") {
                return;
            }

            // Prefer a dedicated app-promo wrapper, but otherwise hide only
            // the exact CTA element, not its whole header or player container.
            const wrapper = element.closest(
                "ytm-app-promo-renderer, ytm-app-promo, [class*='app-promo']"
            );
            const target = wrapper || element;

            target.style.setProperty("display", "none", "important");
            target.setAttribute("data-youtube-freedom-promo-hidden", "1");
            element.dataset.youtubeFreedomPromoHidden = "1";
        }

        function hasExactOpenAppLabel(element) {
            return [
                element.getAttribute("aria-label"),
                element.getAttribute("title"),
                element.innerText,
                element.textContent
            ].some(isOpenAppLabel);
        }

        function scanForOpenAppPromo() {
            if (!document.documentElement) return;

            // Dedicated promo containers may include supporting text, so
            // match the CTA phrase within those containers.
            document.querySelectorAll(
                "ytm-app-promo-renderer, ytm-app-promo, .ytm-app-promo, [class*='app-promo']"
            ).forEach(element => {
                const text = normalize(element.innerText || element.textContent);
                const label = normalize(element.getAttribute("aria-label")) ||
                              normalize(element.getAttribute("title"));

                if (
                    isOpenAppLabel(label) ||
                    /\bopen\s+(?:in\s+(?:the\s+)?)?app\b/.test(text)
                ) {
                    hidePromoControl(element);
                }
            });

            // Exact-label button/link detection for the header CTA.
            document.querySelectorAll(
                "a, button, [role='button'], [role='link'], ytm-button-renderer, yt-button-shape, tp-yt-paper-button"
            ).forEach(element => {
                if (hasExactOpenAppLabel(element)) {
                    hidePromoControl(element);
                }
            });
        }

        function startObserver() {
            scanForOpenAppPromo();

            const observer = new MutationObserver(() => {
                scanForOpenAppPromo();
            });

            observer.observe(document.documentElement, {
                childList: true,
                subtree: true,
                attributes: true,
                attributeFilter: ["aria-label", "title"]
            });
        }

        if (document.documentElement) {
            startObserver();
        } else {
            document.addEventListener("DOMContentLoaded", startObserver, {
                once: true
            });
        }
    })();
    """#
}
