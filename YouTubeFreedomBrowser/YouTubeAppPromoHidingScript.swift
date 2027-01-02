import Foundation

enum YouTubeAppPromoHidingScript {
    static let source = #"""
    (() => {
      if (window.__youtubeFreedomOpenAppPromoHiderInstalled) return;
      window.__youtubeFreedomOpenAppPromoHiderInstalled = true;
      const normalize = value => (value || "").replace(/\\s+/g, " ").trim().toLowerCase();
      const isOpenAppLabel = value => /^(open app|open in app|open in the app|open youtube app|open in youtube app|open in the youtube app)$/.test(normalize(value));
      const selectors = "a, button, [role='button'], [role='link'], ytm-button-renderer, yt-button-shape, tp-yt-paper-button, ytm-app-promo-renderer, ytm-app-promo, [class*='app-promo']";
      function hide(element) {
        if (!element || element.dataset.youtubeFreedomPromoHidden === "1") return;
        const wrapper = element.closest("ytm-app-promo-renderer, ytm-app-promo, .ytm-app-promo, [class*='app-promo'], [class*='open-app']");
        const target = wrapper || element;
        target.style.setProperty("display", "none", "important");
        target.dataset.youtubeFreedomPromoHidden = "1";
      }
      function inspect(element) {
        if (!element || element.nodeType !== 1) return;
        if (element.matches?.(selectors)) {
          const labels = [element.getAttribute("aria-label"), element.getAttribute("title"), element.getAttribute("aria-description"), element.innerText, element.textContent];
          if (labels.some(isOpenAppLabel)) hide(element);
          else if (/promo|open-app/i.test(String(element.className || "")) && /\\bopen\\s+(?:in\\s+(?:the\\s+)?)?app\\b/i.test(normalize(element.innerText || element.textContent))) hide(element);
        }
        element.querySelectorAll?.(selectors).forEach(child => {
          const labels = [child.getAttribute("aria-label"), child.getAttribute("title"), child.getAttribute("aria-description"), child.innerText, child.textContent];
          if (labels.some(isOpenAppLabel)) hide(child);
          else if (/promo|open-app/i.test(String(child.className || "")) && /\\bopen\\s+(?:in\\s+(?:the\\s+)?)?app\\b/i.test(normalize(child.innerText || child.textContent))) hide(child);
        });
      }
      function start() {
        inspect(document.documentElement);
        new MutationObserver(records => {
          for (const record of records) {
            if (record.type === "attributes") inspect(record.target);
            for (const node of record.addedNodes || []) inspect(node);
          }
        }).observe(document.documentElement, { childList: true, subtree: true, attributes: true, attributeFilter: ["aria-label", "title"] });
      }
      if (document.documentElement) start();
      else document.addEventListener("DOMContentLoaded", start, { once: true });
    })();
    """#
}
