
import Foundation

enum YouTubeMediaBridgeScript {

    static let source = #"""
    (() => {
        "use strict";

        if (window.top !== window ||
            window.__youtubeFreedomBridgeInstalled) {
            return;
        }

        window.__youtubeFreedomBridgeInstalled = true;

        function getPlayer() {
            return document.getElementById("movie_player") ||
                   document.querySelector("ytm-player") ||
                   document.querySelector("ytd-player");
        }

        function getVideo() {
            return document.querySelector("video.html5-main-video") ||
                   document.querySelector("video");
        }

        function getButton(selectors) {
            for (const selector of selectors) {
                const element = document.querySelector(selector);

                if (
                    element &&
                    !element.disabled &&
                    element.getAttribute("aria-disabled") !== "true" &&
                    !element.classList.contains("disabled")
                ) {
                    return element;
                }
            }

            return null;
        }

        function getPlaylistState(player) {
            try {
                if (
                    player &&
                    typeof player.getPlaylist === "function"
                ) {
                    const playlist = player.getPlaylist();
                    const index = player.getPlaylistIndex();

                    if (
                        Array.isArray(playlist) &&
                        playlist.length > 0 &&
                        Number.isInteger(index) &&
                        index >= 0
                    ) {
                        return {
                            hasNext: index < playlist.length - 1,
                            hasPrevious: index > 0
                        };
                    }
                }
            } catch (error) {
                console.log("Playlist information unavailable:", error);
            }

            return null;
        }

        function postState() {
            try {
                const handler =
                    window.webkit?.messageHandlers?.mediaBridge;

                if (!handler) {
                    return;
                }

                const player = getPlayer();
                const video = getVideo();

                const playlist = getPlaylistState(player);

                const videoData =
                    player &&
                    typeof player.getVideoData === "function"
                        ? player.getVideoData()
                        : {};

                const duration =
                    video?.duration ||
                    player?.getDuration?.() ||
                    0;

                const currentTime =
                    video?.currentTime ||
                    player?.getCurrentTime?.() ||
                    0;

                const playerState = player?.getPlayerState?.();

                const isPlaying = video
                    ? !video.paused && !video.ended
                    : playerState === 1;

                const nextButton = getButton([
                    ".ytp-next-button",
                    "button[aria-label='Next']",
                    "button[title='Next']"
                ]);

                const previousButton = getButton([
                    ".ytp-prev-button",
                    "button[aria-label='Previous']",
                    "button[title='Previous']"
                ]);

                const state = {
                    title: videoData?.title || document.title || "YouTube",
                    duration: Number(duration) || 0,
                    currentTime: Number(currentTime) || 0,
                    isPlaying: Boolean(isPlaying),

                    hasNext: playlist
                        ? playlist.hasNext
                        : Boolean(nextButton),

                    hasPrevious: playlist
                        ? playlist.hasPrevious
                        : Boolean(previousButton)
                };

                handler.postMessage(state);

            } catch (error) {
                console.log("Media bridge error:", error);
            }
        }

        function performAction(action) {

            const player = getPlayer();
            const video = getVideo();

            try {

                switch (action) {

                    case "play":
                        if (typeof player?.playVideo === "function") {
                            player.playVideo();
                        } else {
                            video?.play();
                        }
                        break;

                    case "pause":
                        if (typeof player?.pauseVideo === "function") {
                            player.pauseVideo();
                        } else {
                            video?.pause();
                        }
                        break;

                    case "toggle":
                        if (video) {
                            if (video.paused) {
                                video.play();
                            } else {
                                video.pause();
                            }
                        }
                        break;

                    case "next":
                        if (typeof player?.nextVideo === "function") {
                            player.nextVideo();
                        } else {
                            getButton([
                                ".ytp-next-button",
                                "button[aria-label='Next']"
                            ])?.click();
                        }
                        break;

                    case "previous":
                        if (typeof player?.previousVideo === "function") {
                            player.previousVideo();
                        } else {
                            getButton([
                                ".ytp-prev-button",
                                "button[aria-label='Previous']"
                            ])?.click();
                        }
                        break;
                }

                setTimeout(postState, 500);

            } catch (error) {
                console.log("Media command failed:", error);
            }
        }

        window.__youtubeFreedomRemote = {
            play: () => performAction("play"),
            pause: () => performAction("pause"),
            toggle: () => performAction("toggle"),
            next: () => performAction("next"),
            previous: () => performAction("previous")
        };

        function attachVideoListeners() {
            const video = getVideo();

            if (!video || video.__freedomListenersAttached) {
                return;
            }

            video.__freedomListenersAttached = true;

            [
                "play",
                "pause",
                "ended",
                "loadedmetadata",
                "durationchange",
                "seeked"
            ].forEach(eventName => {
                video.addEventListener(eventName, postState);
            });

            video.addEventListener("timeupdate", () => {
                postState();
            });
        }

        attachVideoListeners();
        postState();

        const observer = new MutationObserver(() => {
            attachVideoListeners();
        });

        observer.observe(document.documentElement, {
            childList: true,
            subtree: true
        });

        // Refresh Now Playing metadata and playlist information.
        setInterval(() => {
            attachVideoListeners();
            postState();
        }, 1500);

        document.addEventListener("yt-navigate-finish", postState);

    })();
    """#
}
