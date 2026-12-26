
import Foundation

enum YouTubeMediaBridgeScript {

    static let source = #"""
    (() => {
        "use strict";

        if (
            window.top !== window ||
            window.__youtubeFreedomBridgeInstalled
        ) {
            return;
        }

        window.__youtubeFreedomBridgeInstalled = true;

        let mediaSessionPatchInstalled = false;
        let mediaSessionActionsInstalled = false;

        // --------------------------------------------------
        // YouTube player access
        // --------------------------------------------------

        function getPlayer() {
            return document.getElementById("movie_player");
        }

        function getVideo() {
            return document.querySelector("video.html5-main-video") ||
                   document.querySelector("video");
        }

        function isUsable(element) {
            return Boolean(
                element &&
                !element.disabled &&
                element.getAttribute("aria-disabled") !== "true" &&
                element.getClientRects().length > 0
            );
        }

        // --------------------------------------------------
        // Playlist detection
        // --------------------------------------------------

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

                    if (pattern.test(label) && isUsable(element)) {
                        return element;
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
                        const videoID = url.searchParams.get("v");

                        if (videoID && !seen.has(videoID)) {
                            seen.add(videoID);
                            links.push(anchor);
                        }

                    } catch (_) {}
                });
            }

            return links;
        }

        function getPlaylistPosition() {

            const links = getPlaylistLinks();

            const currentID =
                new URL(location.href).searchParams.get("v");

            if (!currentID || links.length === 0) {
                return null;
            }

            const index = links.findIndex(anchor => {

                try {

                    return new URL(
                        anchor.href,
                        location.href
                    ).searchParams.get("v") === currentID;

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

            const player = getPlayer();

            if (
                player &&
                typeof player.getPlaylist === "function"
            ) {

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

            const playlist = getPlaylistPosition();

            if (playlist) {

                return {
                    hasPrevious: playlist.index > 0,
                    hasNext: playlist.index < playlist.count - 1,
                    index: playlist.index,
                    count: playlist.count
                };
            }

            return {
                hasPrevious: Boolean(getMobileButton("previous")),
                hasNext: Boolean(getMobileButton("next")),
                index: 0,
                count: 0
            };
        }

        // --------------------------------------------------
        // Previous / Next navigation
        // --------------------------------------------------

        function navigatePlaylist(direction) {

            const player = getPlayer();

            if (player) {

                const method = direction === "next"
                    ? "nextVideo"
                    : "previousVideo";

                if (typeof player[method] === "function") {

                    const playlist =
                        typeof player.getPlaylist === "function"
                            ? player.getPlaylist()
                            : null;

                    if (Array.isArray(playlist) && playlist.length > 0) {

                        const index = player.getPlaylistIndex();

                        const available = direction === "next"
                            ? index < playlist.length - 1
                            : index > 0;

                        if (available) {
                            player[method]();
                            setTimeout(postState, 1000);
                            return true;
                        }
                    }
                }
            }

            const button = getMobileButton(direction);

            if (button) {
                button.click();
                setTimeout(postState, 1000);
                return true;
            }

            const playlist = getPlaylistPosition();

            if (playlist) {

                const nextIndex = direction === "next"
                    ? playlist.index + 1
                    : playlist.index - 1;

                if (
                    nextIndex >= 0 &&
                    nextIndex < playlist.count
                ) {

                    const nextURL = new URL(
                        playlist.links[nextIndex].href,
                        location.href
                    );

                    location.assign(nextURL.href);
                    return true;
                }
            }

            console.log(
                "No playlist navigation available:",
                direction
            );

            return false;
        }

        // --------------------------------------------------
        // IMPORTANT:
        // Override the webpage Media Session API.
        //
        // YouTube can register seekbackward/seekforward,
        // which produces 10-second Lock Screen controls.
        //
        // We remove those handlers and register track
        // navigation instead.
        // --------------------------------------------------

        function installMediaSessionActions() {

            try {

                const mediaSession = navigator.mediaSession;

                if (
                    !mediaSession ||
                    typeof mediaSession.setActionHandler !== "function"
                ) {
                    return false;
                }

                // Remove YouTube's time-based skip actions.
                try {
                    mediaSession.setActionHandler(
                        "seekbackward",
                        null
                    );
                } catch (_) {}

                try {
                    mediaSession.setActionHandler(
                        "seekforward",
                        null
                    );
                } catch (_) {}

                // Register playlist navigation actions.
                try {

                    mediaSession.setActionHandler(
                        "previoustrack",
                        () => navigatePlaylist("previous")
                    );

                } catch (error) {

                    console.log(
                        "Previous track action unavailable:",
                        error
                    );
                }

                try {

                    mediaSession.setActionHandler(
                        "nexttrack",
                        () => navigatePlaylist("next")
                    );

                } catch (error) {

                    console.log(
                        "Next track action unavailable:",
                        error
                    );
                }

                mediaSessionActionsInstalled = true;

                return true;

            } catch (error) {

                console.log(
                    "Media Session registration error:",
                    error
                );

                return false;
            }
        }

        function patchMediaSessionAPI() {

            if (mediaSessionPatchInstalled) {
                return true;
            }

            try {

                const mediaSession = navigator.mediaSession;

                if (!mediaSession) {
                    return false;
                }

                let prototype = Object.getPrototypeOf(mediaSession);

                while (
                    prototype &&
                    !Object.prototype.hasOwnProperty.call(
                        prototype,
                        "setActionHandler"
                    )
                ) {
                    prototype = Object.getPrototypeOf(prototype);
                }

                if (!prototype) {
                    return false;
                }

                const descriptor =
                    Object.getOwnPropertyDescriptor(
                        prototype,
                        "setActionHandler"
                    );

                if (
                    !descriptor ||
                    typeof descriptor.value !== "function"
                ) {
                    return false;
                }

                const originalSetActionHandler = descriptor.value;

                Object.defineProperty(
                    prototype,
                    "setActionHandler",
                    {
                        configurable: true,
                        enumerable: descriptor.enumerable,
                        writable: true,

                        value: function(action, handler) {

                            // Never allow the webpage to restore
                            // time-based skip controls.
                            if (
                                action === "seekbackward" ||
                                action === "seekforward"
                            ) {
                                return originalSetActionHandler.call(
                                    this,
                                    action,
                                    null
                                );
                            }

                            // Keep Next and Previous connected
                            // to our YouTube navigation functions.
                            if (action === "previoustrack") {
                                handler = () => {
                                    navigatePlaylist("previous");
                                };
                            }

                            if (action === "nexttrack") {
                                handler = () => {
                                    navigatePlaylist("next");
                                };
                            }

                            return originalSetActionHandler.call(
                                this,
                                action,
                                handler
                            );
                        }
                    }
                );

                mediaSessionPatchInstalled = true;

                installMediaSessionActions();

                return true;

            } catch (error) {

                console.log(
                    "Could not patch Media Session API:",
                    error
                );

                // Try direct registration even if prototype
                // modification is not permitted.
                installMediaSessionActions();

                return false;
            }
        }

        // --------------------------------------------------
        // Send video metadata to Swift
        // --------------------------------------------------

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

                const videoID =
                    new URL(location.href).searchParams.get("v") ||
                    videoData?.video_id ||
                    "";

                handler.postMessage({

                    videoID: videoID,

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

                    queueCount: navigation.count,

                    mediaSessionSupported:
                        Boolean(navigator.mediaSession),

                    mediaSessionActionsInstalled:
                        mediaSessionActionsInstalled,

                    mediaSessionPatchInstalled:
                        mediaSessionPatchInstalled
                });

            } catch (error) {

                console.log(
                    "Media state reporting error:",
                    error
                );
            }
        }

        // --------------------------------------------------
        // Commands from native Swift
        // --------------------------------------------------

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

                console.log(
                    "Media command failed:",
                    error
                );
            }
        }

        window.__youtubeFreedomRemote = {

            play: () => performAction("play"),

            pause: () => performAction("pause"),

            toggle: () => performAction("toggle"),

            next: () => performAction("next"),

            previous: () => performAction("previous")
        };

        // --------------------------------------------------
        // Video listeners
        // --------------------------------------------------

        function attachVideoListeners() {

            const video = getVideo();

            if (!video || video.__freedomListenersAttached) {
                return;
            }

            video.__freedomListenersAttached = true;

            [
                "play",
                "playing",
                "pause",
                "ended",
                "loadedmetadata",
                "durationchange",
                "seeked"
            ].forEach(eventName => {

                video.addEventListener(
                    eventName,
                    function() {

                        if (
                            eventName === "play" ||
                            eventName === "playing"
                        ) {
                            patchMediaSessionAPI();
                            installMediaSessionActions();
                        }

                        postState();
                    }
                );
            });

            video.addEventListener(
                "timeupdate",
                postState
            );
        }

        // --------------------------------------------------
        // Initialise
        // --------------------------------------------------

        patchMediaSessionAPI();
        installMediaSessionActions();

        attachVideoListeners();
        postState();

        new MutationObserver(() => {

            patchMediaSessionAPI();
            installMediaSessionActions();

            attachVideoListeners();
            postState();

        }).observe(document.documentElement, {

            childList: true,
            subtree: true
        });

        // Reapply after YouTube changes its player or
        // registers new media-session actions.
        setInterval(() => {

            patchMediaSessionAPI();
            installMediaSessionActions();

            attachVideoListeners();
            postState();

        }, 1500);

        document.addEventListener(
            "yt-navigate-finish",
            () => {
                patchMediaSessionAPI();
                installMediaSessionActions();
                postState();
            }
        );

    })();
    """#
}
