/// The page that holds YouTube's player and reports what happens to it.
struct TrailerPage {
    enum Event: String {
        case ended
        case failed
    }

    static let channel = "trailer"
    let trailer: MovieTrailer
    let languageCode: String
    let bundleID: String

    /// YouTube identifies an app by its bundle ID, sent as the page's address.
    var origin: String {
        "https://\(bundleID.lowercased())"
    }

    var html: String {
        """
        <!DOCTYPE html><html><head>
        <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
        <meta name="referrer" content="strict-origin-when-cross-origin">
        <style>
        html, body { margin: 0; height: 100%; background: #000; overflow: hidden }
        iframe { position: absolute; inset: 0; width: 100%; height: 100%; border: 0 }
        /* Behind the player, which hides it as soon as it loads. */
        #loading { position: absolute; top: 50%; left: 50%; width: 28px; height: 28px; margin: -16px;
          border: 2px solid #555; border-top-color: #fff; border-radius: 50%; animation: turn 1s linear infinite }
        @keyframes turn { to { transform: rotate(360deg) } }
        </style></head><body>
        <div id="loading"></div><div id="player"></div>
        <script>
        let isReady = false
        function send(event) { window.webkit.messageHandlers.\(Self.channel).postMessage(event) }
        setTimeout(function () { if (!isReady) send('failed') }, 15000)
        function onYouTubeIframeAPIReady() {
          new YT.Player('player', {
            width: '100%', height: '100%', videoId: '\(videoID)',
            host: 'https://www.youtube-nocookie.com',
            playerVars: { playsinline: 1, autoplay: 1, rel: 0, hl: '\(languageCode)', \(subtitles)origin: '\(origin)' },
            events: {
              onReady: function (e) { isReady = true; e.target.playVideo() },
              onStateChange: function (e) { if (e.data === YT.PlayerState.ENDED) send('ended') },
              onError: function () { send('failed') }
            }
          })
        }
        </script>
        <script src="https://www.youtube.com/iframe_api" onerror="send('failed')"></script>
        </body></html>
        """
    }

    /// The ID comes from TMDB, so only the characters YouTube uses are kept.
    private var videoID: String {
        trailer.youTubeID.filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }

    /// Asks for subtitles when the trailer is in another language. YouTube decides.
    private var subtitles: String {
        trailer.languageCode == languageCode ? "" : "cc_load_policy: 1, cc_lang_pref: '\(languageCode)', "
    }
}
