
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
            return document.getElementById("movie_player");
        }

        function getVideo() {
            return document.querySelector("video.html5-main-video") ||
                   document.querySelector("video");
        }

        function isUsable(element) {
            return element &&
                   !element.disabled &&
                   element.getAttribute("aria-disabled") !== "true" &&
                   element.getClientRects().length > 0;
        }

        function getMobileButton(direction) {

            const pattern = direction === "next"
                ? /next|up next/i
                : /previous|prev/i;

            const selectors = [
                ".player-controls-middle-core-buttons button",
                ".player-controls-middle-core-buttons [role='button']",
                ".player-middle-controls-prev-next-button",
                ".ytp-next-button",
                ".ytp-prev-button"
            ];

            for (const selector of selectors) {

                const elements = document.querySelectorAll(selector);

                for (const element of elements) {

                    const label = [
                        element.getAttribute("aria-label"),
                        element.getAttribute("title"),
                        element.innerText
                    ].filter(Boolean).join(" ");

                    if (
                        pattern.test(label) &&
                        isUsable(element)
                    ) {
                        return element;
                    }
                }
            }

            // Fallback for YouTube's mobile player control layout.
            const container = document.querySelector(
                ".player-controls-middle-core-buttons"
            );

            if (container) {

                const children = Array.from(container.children);

                const index = direction === "previous" ? 0 : 4;

                if (children[index]) {

                    const candidate =
                        children[index].querySelector(
                            "button, [role='button']"
                        ) || children[index];

                    if (isUsable(candidate)) {
                        return candidate;
                    }
                }
            }

            return null;
        }

        function getPlaylistLinks() {

            const selectors = [
                "ytm-playlist-panel-renderer a[href*='/watch?v=']",
                "ytm-playlist-video-renderer a[href*='/watch?v=']",
                "ytm-playlist-panel-video-renderer a[href*='/watch?v=']",
                ".playlist-items a[href*='/watch?v=']"
            ];

            const links = [];
            const seen = new Set();

            for (const selector of selectors) {

                document.querySelectorAll(selector).forEach(anchor => {

                    try {

                        const url = new URL(anchor.href, location.href);
                        const videoId = url.searchParams.get("v");

                        if (videoId && !seen.has(videoId)) {
                            seen.add(videoId);
                            links.push(anchor);
                        }

                    } catch (_) {}
                });
            }

            return links;
        }

        function getPlaylistPosition() {

            const links = getPlaylistLinks();
            const currentId =
                new URL(location.href).searchParams.get("v");

            if (!currentId || links.length === 0) {
                return null;
            }

            const index = links.findIndex(anchor => {

                try {
                    return new URL(
                        anchor.href,
                        location.href
                    ).searchParams.get("v") === currentId;
                } catch (_) {
                    return false;
                }
            });

            if (index < 0) {
                return null;
            }

            return {
                links,
                index,
                count: links.length
            };
        }

        function getNavigationAvailability() {

            const playlist = getPlaylistPosition();

            if (playlist) {
                return {
                    hasPrevious: playlist.index > 0,
                    hasNext: playlist.index < playlist.count - 1,
                    index: playlist.index,
                    count: playlist.count
                };
            }

            const player = getPlayer();

            if (player &&
                typeof player.getPlaylist === "function") {

                try {

                    const items = player.getPlaylist();
                    const index = player.getPlaylistIndex();

                    if (
                        Array.isArray(items) &&
                        Number.isInteger(index) &&
                        items.length > 0
                    ) {
                        return {
                            hasPrevious: index > 0,
                            hasNext: index < items.length - 1,
                            index,
                            count: items.length
                        };
                    }

                } catch (_) {}
            }

            return {
                hasPrevious: Boolean(
                    getMobileButton("previous")
                ),
                hasNext: Boolean(
                    getMobileButton("next")
                ),
                index: 0,
                count: 0
            };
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

                const playerState =
                    player?.getPlayerState?.();

                const navigation =
                    getNavigationAvailability();

                handler.postMessage({

                    title:
                        videoData?.title ||
                        document.title ||
                        "YouTube",

                    duration: Number(duration) || 0,

                    currentTime: Number(currentTime) || 0,

                    isPlaying: video
                        ? !video.paused && !video.ended
                        : playerState === 1,

                    hasNext: navigation.hasNext,

                    hasPrevious: navigation.hasPrevious,

                    queueIndex: navigation.index,

                    queueCount: navigation.count
                });

            } catch (error) {
                console.log("Media bridge error:", error);
            }
        }

        function navigatePlaylist(direction) {

            const player = getPlayer();

            // Use YouTube's player navigation API when available.
            if (player) {

                const method = direction === "next"
                    ? "nextVideo"
                    : "previousVideo";

                if (typeof player[method] === "function") {

                    player[method]();
                    setTimeout(postState, 800);
                    return true;
                }
            }

            // Try YouTube's actual mobile or desktop navigation button.
            const button = getMobileButton(direction);

            if (button) {
                button.click();
                setTimeout(postState, 800);
                return true;
            }

            // Finally, navigate through a visible playlist.
            const playlist = getPlaylistPosition();

            if (playlist) {

                const nextIndex = direction === "next"
                    ? playlist.index + 1
                    : playlist.index - 1;

                if (
                    nextIndex >= 0 &&
                    nextIndex < playlist.count
                ) {

                    const nextUrl =
                        new URL(
                            playlist.links[nextIndex].href,
                            location.href
                        );

                    location.assign(nextUrl.href);
                    return true;
                }
            }

            console.log(
                "No available playlist action:",
                direction
            );

            return false;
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
                            video.paused
                                ? video.play()
                                : video.pause();
                        }
                        break;

                    case "next":
                    case "previous":
                        navigatePlaylist(action);
                        return;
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

            video.addEventListener("timeupdate", postState);
        }

        attachVideoListeners();
        postState();

        new MutationObserver(() => {
            attachVideoListeners();
            postState();
        }).observe(document.documentElement, {
            childList: true,
            subtree: true
        });

        setInterval(() => {
            attachVideoListeners();
            postState();
        }, 2000);

        document.addEventListener(
            "yt-navigate-finish",
            postState
        );

    })();
    """#
}
