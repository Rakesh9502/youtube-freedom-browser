
import Foundation

// Copyright (c) 2026 The Brave Authors.
// Adapted from Brave's Media Backgrounding implementation.
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this file,
// You can obtain one at https://mozilla.org/MPL/2.0/.

enum MediaBackgroundingScript {

    static let source = #"""
    (function () {
        "use strict";

        function enableMediaBackgrounding() {

            // Preserve the browser's real visibility state internally.
            const descriptor = Object.getOwnPropertyDescriptor(
                Document.prototype,
                "visibilityState"
            );

            if (!descriptor || typeof descriptor.get !== "function") {
                return;
            }

            const originalVisibilityGetter = descriptor.get;

            // Prevent websites from reacting to the page becoming hidden.
            Object.defineProperty(Document.prototype, "visibilityState", {
                enumerable: descriptor.enumerable,
                configurable: descriptor.configurable,

                get: function () {
                    const actualState = originalVisibilityGetter.call(this);

                    if (actualState !== "visible") {
                        return "visible";
                    }

                    return actualState;
                }
            });

            // Preserve the original HTML video methods.
            const originalPause = HTMLVideoElement.prototype.pause;
            const originalPlay = HTMLVideoElement.prototype.play;

            // Track pauses initiated through the webpage's own controls.
            HTMLVideoElement.prototype.pause = function () {
                this.userHitPause = true;
                return originalPause.call(this);
            };

            HTMLVideoElement.prototype.play = function () {
                this.userHitPause = false;
                return originalPlay.call(this);
            };

            function addVideoListeners(video) {

                if (video.pauseListener) {
                    return;
                }

                video.pauseListener = true;

                video.visibilityState =
                    originalVisibilityGetter.call(document);

                document.addEventListener(
                    "visibilitychange",
                    function () {
                        video.visibilityState =
                            originalVisibilityGetter.call(document);
                    },
                    false
                );

                video.addEventListener(
                    "pause",
                    function () {

                        const actualVisibility =
                            originalVisibilityGetter.call(document);

                        // Don't override a pause explicitly requested by
                        // the user.
                        if (
                            !video.userHitPause &&
                            actualVisibility === "visible"
                        ) {

                            const onVisibilityChanged = function () {

                                document.removeEventListener(
                                    "visibilitychange",
                                    onVisibilityChanged
                                );

                                const currentVisibility =
                                    originalVisibilityGetter.call(document);

                                if (
                                    currentVisibility !== "visible" &&
                                    !video.ended
                                ) {
                                    originalPlay.call(video).catch(
                                        function (error) {
                                            console.log(
                                                "Background playback resume failed:",
                                                error
                                            );
                                        }
                                    );
                                }
                            };

                            document.addEventListener(
                                "visibilitychange",
                                onVisibilityChanged
                            );

                            setTimeout(function () {
                                document.removeEventListener(
                                    "visibilitychange",
                                    onVisibilityChanged
                                );
                            }, 2000);

                        } else if (
                            !video.userHitPause &&
                            video.visibilityState === "visible" &&
                            !video.ended
                        ) {

                            originalPlay.call(video).catch(
                                function (error) {
                                    console.log(
                                        "Background playback resume failed:",
                                        error
                                    );
                                }
                            );
                        }
                    },
                    false
                );

                // Prevent page scripts from reacting to PiP presentation
                // mode changes.
                if (!video.presentationModeListener) {

                    video.presentationModeListener = true;

                    video.addEventListener(
                        "webkitpresentationmodechanged",
                        function (event) {
                            event.stopPropagation();
                        },
                        true
                    );
                }
            }

            // Handle existing videos.
            document.querySelectorAll("video").forEach(function (video) {
                addVideoListeners(video);
            });

            // Handle videos that websites add dynamically.
            const observer = new MutationObserver(function (mutations) {

                mutations.forEach(function (mutation) {

                    mutation.addedNodes.forEach(function (node) {

                        if (node instanceof HTMLVideoElement) {
                            addVideoListeners(node);
                        }

                        if (node.querySelectorAll) {
                            node.querySelectorAll("video").forEach(
                                function (video) {
                                    addVideoListeners(video);
                                }
                            );
                        }
                    });
                });
            });

            observer.observe(document, {
                childList: true,
                subtree: true,
                attributes: false,
                characterData: false
            });
        }

        // This script is injected by our browser only when enabled.
        enableMediaBackgrounding();

    })();
    """#
}
