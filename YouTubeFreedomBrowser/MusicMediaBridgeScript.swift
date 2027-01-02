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

      let attachedVideo = null;
      let lastPostAt = 0;
      let pendingPost = 0;

      function postState(force = false) {
        const v = video();
        if (!v) return;
        const now = Date.now();
        if (!force && now - lastPostAt < 900) {
          if (!pendingPost) {
            pendingPost = setTimeout(() => {
              pendingPost = 0;
              postState(true);
            }, 900 - (now - lastPostAt));
          }
          return;
        }
        lastPostAt = now;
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

      function click(selectors) {
        const element = findButton(selectors);
        if (element) element.click();
      }

      let mediaSessionPatchInstalled = false;
      function patchMediaSessionAPI() {
        if (mediaSessionPatchInstalled) return;
        const mediaSession = navigator.mediaSession;
        if (!mediaSession) return;
        let prototype = Object.getPrototypeOf(mediaSession);
        while (prototype && !Object.prototype.hasOwnProperty.call(prototype, "setActionHandler")) {
          prototype = Object.getPrototypeOf(prototype);
        }
        if (!prototype) return;
        const descriptor = Object.getOwnPropertyDescriptor(prototype, "setActionHandler");
        if (!descriptor || typeof descriptor.value !== "function") return;
        const original = descriptor.value;
        try {
          Object.defineProperty(prototype, "setActionHandler", {
            configurable: true,
            enumerable: descriptor.enumerable,
            writable: true,
            value: function(action, handler) {
              if (action === "seekbackward" || action === "seekforward") handler = null;
              if (action === "previoustrack") handler = () => perform("previous");
              if (action === "nexttrack") handler = () => perform("next");
              return original.call(this, action, handler);
            }
          });
          mediaSessionPatchInstalled = true;
        } catch (_) {}
      }

      function installTrackActions() {
        const mediaSession = navigator.mediaSession;
        if (!mediaSession || typeof mediaSession.setActionHandler !== "function") return;
        try { mediaSession.setActionHandler("seekbackward", null); } catch (_) {}
        try { mediaSession.setActionHandler("seekforward", null); } catch (_) {}
        try { mediaSession.setActionHandler("previoustrack", () => perform("previous")); } catch (_) {}
        try { mediaSession.setActionHandler("nexttrack", () => perform("next")); } catch (_) {}
      }

      function perform(action) {
        const v = video();
        if (action === "play") {
          if (v) { const p = v.play(); p?.catch?.(() => {}); }
          else click(["ytmusic-player-bar .play-pause-button", "ytmusic-player-bar [aria-label*='Play']"]);
        } else if (action === "pause") {
          if (v) v.pause();
          else click(["ytmusic-player-bar .play-pause-button", "ytmusic-player-bar [aria-label*='Pause']"]);
        } else if (action === "toggle") {
          if (v) {
            if (v.paused) { const p = v.play(); p?.catch?.(() => {}); }
            else v.pause();
          } else click(["ytmusic-player-bar .play-pause-button"]);
        } else if (action === "next") {
          click(["ytmusic-player-bar .next-button", "ytmusic-player-bar [aria-label='Next']", "tp-yt-paper-icon-button.next-button"]);
        } else if (action === "previous") {
          click(["ytmusic-player-bar .previous-button", "ytmusic-player-bar [aria-label='Previous']", "tp-yt-paper-icon-button.previous-button"]);
        }
        setTimeout(() => postState(true), 450);
      }

      window.__youtubeFreedomRemote = {
        play: () => perform("play"),
        pause: () => perform("pause"),
        toggle: () => perform("toggle"),
        next: () => perform("next"),
        previous: () => perform("previous")
      };

      function attach() {
        const v = video();
        if (!v || v === attachedVideo) return;
        attachedVideo = v;
        ["play", "playing", "pause", "ended", "loadedmetadata", "durationchange", "seeked"].forEach(name => {
          v.addEventListener(name, () => postState(true));
        });
        v.addEventListener("timeupdate", () => postState(false));
        postState(true);
      }

      function nodeContainsVideo(node) {
        return node?.nodeType === 1 &&
          (node.tagName === "VIDEO" || !!node.querySelector?.("video"));
      }

      const observer = new MutationObserver(records => {
        for (const record of records) {
          for (const node of record.addedNodes) {
            if (nodeContainsVideo(node)) {
              attach();
              return;
            }
          }
        }
      });
      if (document.documentElement) {
        observer.observe(document.documentElement, { childList: true, subtree: true });
      }

      document.addEventListener("yt-navigate-finish", () => setTimeout(() => {
        attachedVideo = null;
        attach();
      }, 300));
      document.addEventListener("visibilitychange", () => { installTrackActions(); postState(true); });\n      installTrackActions();
      attach();
      // A low-frequency retry handles YouTube Music replacing its player without
      // producing a useful DOM insertion record; it does not post state each tick.
      setInterval(() => { patchMediaSessionAPI(); installTrackActions(); attach(); }, 2500);
    })();
    """#
}

        const mediaSession = navigator.mediaSession;
        if (!mediaSession || typeof mediaSession.setActionHandler !== "function") return;
        try { mediaSession.setActionHandler("seekbackward", null); } catch (_) {}
        try { mediaSession.setActionHandler("seekforward", null); } catch (_) {}
        try { mediaSession.setActionHandler("previoustrack", () => perform("previous")); } catch (_) {}
        try { mediaSession.setActionHandler("nexttrack", () => perform("next")); } catch (_) {}
      }

      function perform(action) {
        const v = video();
        if (action === "play") {
          if (v) { const p = v.play(); p?.catch?.(() => {}); }
          else click(["ytmusic-player-bar .play-pause-button", "ytmusic-player-bar [aria-label*='Play']"]);
        } else if (action === "pause") {
          if (v) v.pause();
          else click(["ytmusic-player-bar .play-pause-button", "ytmusic-player-bar [aria-label*='Pause']"]);
        } else if (action === "toggle") {
          if (v) {
            if (v.paused) { const p = v.play(); p?.catch?.(() => {}); }
            else v.pause();
          } else click(["ytmusic-player-bar .play-pause-button"]);
        } else if (action === "next") {
          click(["ytmusic-player-bar .next-button", "ytmusic-player-bar [aria-label='Next']", "tp-yt-paper-icon-button.next-button"]);
        } else if (action === "previous") {
          click(["ytmusic-player-bar .previous-button", "ytmusic-player-bar [aria-label='Previous']", "tp-yt-paper-icon-button.previous-button"]);
        }
        setTimeout(() => postState(true), 450);
      }

      window.__youtubeFreedomRemote = {
        play: () => perform("play"),
        pause: () => perform("pause"),
        toggle: () => perform("toggle"),
        next: () => perform("next"),
        previous: () => perform("previous")
      };

      function attach() {
        const v = video();
        if (!v || v === attachedVideo) return;
        attachedVideo = v;
        ["play", "playing", "pause", "ended", "loadedmetadata", "durationchange", "seeked"].forEach(name => {
          v.addEventListener(name, () => postState(true));
        });
        v.addEventListener("timeupdate", () => postState(false));
        postState(true);
      }

      function nodeContainsVideo(node) {
        return node?.nodeType === 1 &&
          (node.tagName === "VIDEO" || !!node.querySelector?.("video"));
      }

      const observer = new MutationObserver(records => {
        for (const record of records) {
          for (const node of record.addedNodes) {
            if (nodeContainsVideo(node)) {
              attach();
              return;
            }
          }
        }
      });
      if (document.documentElement) {
        observer.observe(document.documentElement, { childList: true, subtree: true });
      }

      document.addEventListener("yt-navigate-finish", () => setTimeout(() => {
        attachedVideo = null;
        attach();
      }, 300));
      document.addEventListener("visibilitychange", () => { installTrackActions(); postState(true); });\n      installTrackActions();
      attach();
      // A low-frequency retry handles YouTube Music replacing its player without
      // producing a useful DOM insertion record; it does not post state each tick.
      setInterval(attach, 2500);
    })();
    """#
}
