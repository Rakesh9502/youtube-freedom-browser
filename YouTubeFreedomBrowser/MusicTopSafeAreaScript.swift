import Foundation

enum MusicTopSafeAreaScript {
    static let source = #"""
    (() => {
      if (window.__freedomMusicSafeAreaInstalled) return;
      window.__freedomMusicSafeAreaInstalled = true;

      const style = document.createElement("style");
      style.id = "youtube-freedom-music-safe-area";
      style.textContent = `
        html, body {
          background-color: #0f0f0f !important;
        }
        ytmusic-nav-bar,
        #nav-bar {
          box-sizing: border-box !important;
          padding-top: env(safe-area-inset-top, 0px) !important;
        }
      `;
      (document.head || document.documentElement).appendChild(style);
    })();
    """#
}
