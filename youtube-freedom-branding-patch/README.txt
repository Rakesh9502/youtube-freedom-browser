YouTube Freedom branding and Open App CTA patch

Included:
- project.yml: sets iOS display name to YouTube and app icon set to AppIcon.
- YouTubeFreedomBrowser/Assets.xcassets: iOS app icon asset catalog.
- YouTubeFreedomBrowser/YouTubeAppPromoHidingScript.swift: hides only exact YouTube Open App promotional CTA text.
- YouTubeFreedomBrowser/YouTubeWebView.swift: adds promo hider while retaining existing background script, media bridge, NowPlaying bridge, PiP and m.youtube.com.
- .github/workflows/ios-build.yml: uses the Xcode 27 runner.

Apply by extracting this ZIP into the root of the existing repository and allowing files to merge/replace.
Do not replace MediaBackgroundingScript.swift, YouTubeMediaBridgeScript.swift, MediaRemoteCommandManager.swift, ContentView.swift, or YouTubeFreedomBrowserApp.swift.
Then inspect git diff and push. GitHub Actions should produce YouTubeFreedomBrowser-iPhone.
