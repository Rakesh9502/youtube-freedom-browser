import Foundation

enum MusicMediaBridgeScript {
    static let source = #"""
    (() => {
      if (window.top !== window || window.__freedomMusicBridgeInstalled) return;
      window.__freedomMusicBridgeInstalled = true;
      const video = () => document.querySelector("video");
      const findButton = (selectors) => {
        for (const selector of selectors) {
          const element = document.querySelector(selector);
          if (element) return element;
        }
        return null;
      };
      function postState() {
        const v = video();
        if (!v) return;
        const metadata = navigator.mediaSession?.metadata;
        const title = metadata?.title || document.querySelector(".title.ytmusic-player-bar")?.textContent?.trim() || document.title || "YouTube Music";
        const artist = metadata?.artist || document.querySelector(".byline.ytmusic-player-bar")?.textContent?.trim() || "YouTube Music";
        window.webkit?.messageHandlers?.mediaBridge?.postMessage({
          videoID: new URL(location.href).searchParams.get("v") || title,
          title, artist,
          duration: Number(v.duration) || 0,
          currentTime: Number(v.currentTime) || 0,
          isPlaying: !v.paused && !v.ended,
          hasNext: true, hasPrevious: true
        });
      }
      function click(selectors) { const element = findButton(selectors); if (element) element.click(); }
      function perform(action) {
        const v = video();
        if (action === "play") {
          if (v) { const p = v.play(); p?.catch?.(() => {}); }
          else click(["ytmusic-player-bar .play-pause-button", "ytmusic-player-bar [aria-label*='Play']"]);
        } else if (action === "pause") {
          if (v) v.pause(); else click(["ytmusic-player-bar .play-pause-button", "ytmusic-player-bar [aria-label*='Pause']"]);
        } else if (action === "toggle") {
          if (v) { if (v.paused) { const p = v.play(); p?.catch?.(() => {}); } else v.pause(); }
          else click(["ytmusic-player-bar .play-pause-button"]);
        } else if (action === "next") {
          click(["ytmusic-player-bar .next-button", "ytmusic-player-bar [aria-label='Next']", "tp-yt-paper-icon-button.next-button"]);
        } else if (action === "previous") {
          click(["ytmusic-player-bar .previous-button", "ytmusic-player-bar [aria-label='Previous']", "tp-yt-paper-icon-button.previous-button"]);
        }
        setTimeout(postState, 400);
      }
      window.__youtubeFreedomRemote = {
        play: () => perform("play"), pause: () => perform("pause"),
        toggle: () => perform("toggle"), next: () => perform("next"),
        previous: () => perform("previous")
      };
      function attach() {
        const v = video();
        if (!v || v.__freedomMusicListeners) return;
        v.__freedomMusicListeners = true;
        ["play","playing","pause","ended","loadedmetadata","durationchange","seeked","timeupdate"].forEach(name => v.addEventListener(name, postState));
        postState();
      }
      new MutationObserver(() => { attach(); postState(); }).observe(document.documentElement, {childList:true,subtree:true});
      document.addEventListener("yt-navigate-finish", () => setTimeout(attach, 300));
      setInterval(attach, 1000);
      attach();
    })();
    """#
}
