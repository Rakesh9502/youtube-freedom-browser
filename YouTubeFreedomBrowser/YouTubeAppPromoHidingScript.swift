import Foundation

enum YouTubeAppPromoHidingScript {
    static let source = #"""
    (() => {
      if (window.__youtubeFreedomOpenAppPromoHiderInstalled) return;
      window.__youtubeFreedomOpenAppPromoHiderInstalled = true;
      const normalize = value => (value || "").replace(/\\s+/g, " ").trim().toLowerCase();
      const isOpenAppLabel = value => {
        const label = normalize(value);
        return /^(open app|open in app|open in the app|open youtube app|open in youtube app|open in the youtube app)$/.test(label);
      };
      function hide(element) {
        if (!element || element.dataset.youtubeFreedomPromoHidden === "1") return;
        const wrapper = element.closest("ytm-app-promo-renderer, ytm-app-promo, .ytm-app-promo, [class*='app-promo'], [class*='open-app']");
        const target = wrapper || element;
        target.style.setProperty("display", "none", "important");
        target.setAttribute("data-youtube-freedom-promo-hidden", "1");
        element.dataset.youtubeFreedomPromoHidden = "1";
      }
      function scan(root = document) {
        const selectors = "a, button, [role='button'], [role='link'], ytm-button-renderer, yt-button-shape, tp-yt-paper-button, ytm-app-promo-renderer, ytm-app-promo, [class*='app-promo']";
        if (root.nodeType === 1 && root.matches?.(selectors)) {
          const label = [root.getAttribute("aria-label"), root.getAttribute("title"), root.getAttribute("aria-description"), root.innerText, root.textContent].some(isOpenAppLabel);
          if (label) hide(root);
        }
        root.querySelectorAll?.(selectors).forEach(element => {
          const label = [element.getAttribute("aria-label"), element.getAttribute("title"), element.getAttribute("aria-description"), element.innerText, element.textContent].some(isOpenAppLabel);
          const promoText = normalize(element.innerText || element.textContent);
          if (label || (/\\bopen\\s+(?:in\\s+(?:the\\s+)?)?app\\b/.test(promoText) && /promo|open-app/i.test(element.className?.toString() || element.tagName))) hide(element);
        });
      }
      let scheduled = false;
      const scheduleScan = () => {
        if (scheduled) return;
        scheduled = true;
        setTimeout(() => { scheduled = false; scan(); }, 250);
      };
      function start() {
        scan();
        new MutationObserver(records => {
          for (const record of records) {
            for (const node of record.addedNodes) {
              if (node.nodeType === 1) scan(node);
            }
          }
          scheduleScan();
        }).observe(document.documentElement, { childList: true, subtree: true, attributes: true, attributeFilter: ["aria-label", "title"] });
      }
      if (document.documentElement) start();
      else document.addEventListener("DOMContentLoaded", start, { once: true });
    })();
    """#
}
