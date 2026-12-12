import SwiftUI
import WebKit

struct Platform: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    let url: String
}

let platforms: [Platform] = [
    Platform(name: "网易云", icon: "music.note", url: "https://music.163.com/m/"),
    Platform(name: "QQ音乐", icon: "music.quarternote.3", url: "https://y.qq.com/n/ryqq/player"),
    Platform(name: "酷狗", icon: "headphones", url: "https://m.kugou.com/"),
    Platform(name: "酷我", icon: "waveform", url: "https://m.kuwo.cn/"),
]

struct ContentView: View {
    @State private var selected = 0
    var body: some View {
        TabView(selection: $selected) {
            ForEach(Array(platforms.enumerated()), id: \.offset) { index, platform in
                WebView(urlString: platform.url)
                    .ignoresSafeArea(edges: .bottom)
                    .tabItem { Label(platform.name, systemImage: platform.icon) }
                    .tag(index)
            }
        }
    }
}

struct WebView: UIViewRepresentable {
    let urlString: String
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        if let url = URL(string: urlString) {
            webView.load(URLRequest(url: url))
        }
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
