import Foundation

/// A cautious first-pass WebKit content blocker.
/// It blocks selected third-party ad/marketing domains only.
/// YouTube's first-party ad delivery is intentionally not blocked here,
/// because broad rules on YouTube domains can break playback and navigation.
enum AdBlockingContentRules {
    static let identifier = "com.rakesh9502.youtubefreedombrowser.basic-content-blocker"

    static let encoded = #"""
    [
      {
        "trigger": {
          "url-filter": ".*",
          "if-domain": [
            "doubleclick.net",
            "*.doubleclick.net",
            "googlesyndication.com",
            "*.googlesyndication.com",
            "googleadservices.com",
            "*.googleadservices.com",
            "adservice.google.com",
            "*.adservice.google.com",
            "adnxs.com",
            "*.adnxs.com",
            "criteo.com",
            "*.criteo.com",
            "outbrain.com",
            "*.outbrain.com",
            "taboola.com",
            "*.taboola.com"
          ]
        },
        "action": {
          "type": "block"
        }
      }
    ]
    """#
}
