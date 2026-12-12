import SwiftUI
import AVKit
import WebKit
import UniformTypeIdentifiers

struct Song: Identifiable, Decodable {
    var id: Int { trackId }
    let trackId: Int
    let trackName: String
    let artistName: String
    let artworkUrl100: String?
    let previewUrl: String?
}

struct SearchResponse: Decodable {
    let results: [Song]
}

class PlayerModel: ObservableObject {
    @Published var currentSong: Song?
    @Published var isPlaying = false
    var player: AVPlayer?
    func play(song: Song) {
        guard let urlString = song.previewUrl, let url = URL(string: urlString) else { return }
        currentSong = song
        player = AVPlayer(url: url)
        player?.play()
        isPlaying = true
    }
    func toggle() {
        if isPlaying { player?.pause() } else { player?.play() }
        isPlaying.toggle()
    }
}

struct ContentView: View {
    @StateObject var model = PlayerModel()
    var body: some View {
        TabView {
            MusicSearchView()
                .environmentObject(model)
                .tabItem { Label("听歌", systemImage: "music.note.list") }
            LinkPlayerView()
                .tabItem { Label("看视频", systemImage: "play.rectangle.fill") }
            MemberView()
                .tabItem { Label("会员", systemImage: "person.crop.circle.fill") }
        }
    }
}

struct MusicSearchView: View {
    @EnvironmentObject var model: PlayerModel
    @State private var keyword = ""
    @State private var songs: [Song] = []
    @State private var loading = false
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                HStack {
                    TextField("搜歌名或歌手", text: $keyword)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)
                    Button("搜索") { search() }
                        .buttonStyle(.borderedProminent)
                }
                .padding(10)
                if loading { ProgressView().padding() }
                List(songs) { song in
                    Button { model.play(song: song) } label: {
                        HStack(spacing: 12) {
                            AsyncImage(url: URL(string: song.artworkUrl100 ?? "")) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Color.gray.opacity(0.3)
                            }
                            .frame(width: 52, height: 52)
                            .cornerRadius(8)
                            .clipped()
                            VStack(alignment: .leading, spacing: 4) {
                                Text(song.trackName).font(.body).lineLimit(1)
                                Text(song.artistName).font(.caption).foregroundColor(.secondary).lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: model.currentSong?.trackId == song.trackId && model.isPlaying ? "pause.circle.fill" : "play.circle")
                                .font(.title2)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.plain)
                if let song = model.currentSong {
                    HStack(spacing: 12) {
                        AsyncImage(url: URL(string: song.artworkUrl100 ?? "")) { image in
                            image.resizable().scaledToFill()
                        } placeholder: { Color.gray.opacity(0.3) }
                        .frame(width: 44, height: 44)
                        .cornerRadius(6)
                        .clipped()
                        VStack(alignment: .leading) {
                            Text(song.trackName).font(.subheadline).lineLimit(1)
                            Text(song.artistName).font(.caption).foregroundColor(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Button { model.toggle() } label: {
                            Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                                .font(.title2)
                        }
                    }
                    .padding(10)
                    .background(Color(.secondarySystemBackground))
                }
            }
            .navigationTitle("音乐")
            .onAppear { if songs.isEmpty { keyword = "周杰伦"; search() } }
        }
    }
    func search() {
        let q = keyword.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty,
              let encoded = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://itunes.apple.com/search?term=\(encoded)&media=music&entity=song&limit=30&country=CN") else { return }
        loading = true
        URLSession.shared.dataTask(with: url) { data, _, _ in
            DispatchQueue.main.async {
                loading = false
                if let data = data, let decoded = try? JSONDecoder().decode(SearchResponse.self, from: data) {
                    songs = decoded.results.filter { $0.previewUrl != nil }
                }
            }
        }.resume()
    }
}

struct LinkPlayerView: View {
    @State private var linkText = ""
    @State private var player: AVPlayer?
    @State private var showImporter = false
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                TextField("粘贴 m3u8 / mp4 / mp3 直链", text: $linkText)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                HStack {
                    Button("播放链接") {
                        if let url = URL(string: linkText.trimmingCharacters(in: .whitespaces)) {
                            player = AVPlayer(url: url)
                            player?.play()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    Button("导入本地文件") { showImporter = true }
                        .buttonStyle(.bordered)
                }
                if let player = player {
                    VideoPlayer(player: player)
                        .frame(height: 280)
                        .cornerRadius(12)
                }
                Spacer()
            }
            .padding()
            .navigationTitle("看视频")
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.audio, .movie, .video]) { result in
                if case .success(let url) = result {
                    let accessed = url.startAccessingSecurityScopedResource()
                    player = AVPlayer(url: url)
                    player?.play()
                    if accessed { url.stopAccessingSecurityScopedResource() }
                }
            }
        }
    }
}

struct MemberPlatform: Identifiable {
    let id = UUID()
    let name: String
    let url: String
}

let memberPlatforms: [MemberPlatform] = [
    MemberPlatform(name: "酷狗", url: "https://m.kugou.com/"),
    MemberPlatform(name: "网易云", url: "https://music.163.com/m/"),
    MemberPlatform(name: "QQ音乐", url: "https://y.qq.com/n/ryqq/player"),
    MemberPlatform(name: "酷我", url: "https://m.kuwo.cn/"),
]

struct MemberView: View {
    @State private var selected = 0
    var body: some View {
        VStack(spacing: 0) {
            Picker("平台", selection: $selected) {
                ForEach(Array(memberPlatforms.enumerated()), id: \.offset) { index, platform in
                    Text(platform.name).tag(index)
                }
            }
            .pickerStyle(.segmented)
            .padding(8)
            MemberWebView(urlString: memberPlatforms[selected].url)
                .id(selected)
        }
    }
}

struct MemberWebView: UIViewRepresentable {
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
