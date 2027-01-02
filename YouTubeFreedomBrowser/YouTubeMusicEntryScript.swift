import Foundation

enum YouTubeMusicEntryScript {
    static let source = #"""
    (() => {
      if (window.__youtubeFreedomMusicEntryInstalled) return;
      window.__youtubeFreedomMusicEntryInstalled = true;
      const buttonId = "youtube-freedom-open-music";

      function onYouPage() {
        return location.pathname.startsWith("/feed/you") || location.pathname.startsWith("/feed/library");
      }

      function refresh() {
        const old = document.getElementById(buttonId);
        if (!onYouPage()) { old?.remove(); return; }
        if (old) return;

        const root = document.querySelector("ytm-browse") || document.querySelector("#content");
        if (!root) return;

        const button = document.createElement("button");
        button.id = buttonId;
        button.type = "button";
        button.style.cssText = "display:flex;align-items:center;gap:12px;width:calc(100% - 32px);margin:14px 16px;padding:15px 17px;border:1px solid rgba(255,255,255,.14);border-radius:14px;background:rgba(255,255,255,.08);color:white;font:600 15px -apple-system,BlinkMacSystemFont,sans-serif;text-align:left;cursor:pointer";
        const icon = document.createElement("span");
        icon.textContent = "♫";
        icon.style.cssText = "font-size:24px;width:28px;text-align:center";
        const label = document.createElement("span");
        label.textContent = "Open Music";
        label.style.flex = "1";
        const arrow = document.createElement("span");
        arrow.textContent = "›";
        arrow.style.cssText = "font-size:24px;opacity:.65";
        button.append(icon, label, arrow);
        button.addEventListener("click", () => window.webkit?.messageHandlers?.appNavigation?.postMessage("openMusic"));

        const header = root.querySelector("ytm-profile-header-renderer,ytm-c4-tabbed-header-renderer,ytm-account-section-list-renderer");
        if (header?.parentNode) header.insertAdjacentElement("afterend", button);
        else root.insertBefore(button, root.firstChild);
      }

      new MutationObserver(() => requestAnimationFrame(refresh)).observe(document.documentElement, {childList:true,subtree:true});
      document.addEventListener("yt-navigate-finish", refresh);
      window.addEventListener("popstate", refresh);
      refresh();
    })();
    """#
}
