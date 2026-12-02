import Foundation
import Combine

extension Notification.Name {
    /// Kanal listesi güncellendiğinde yayınlanır.
    static let channelStoreDidChange = Notification.Name("channelStoreDidChange")
}

/// Kanal listesini yönetir: yerel M3U + uzak M3U (TiViBu listesi) kaynakları.
@MainActor
final class ChannelStore: ObservableObject {
    @Published private(set) var channels: [Channel] = []
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var sourceDescription: String = "yerel liste"

    /// Karalama ağırlıklı M3U kaynakları. Uzak listeler kararsız olduğunda
    /// yerel gömülü listeye düşülür.
    /// TiViBu kanal listesine en yakın açık kaynak; kurumun kendi yayın
    /// akışlarını doğrudan veren resmî listeler de dahildir.
    static let remoteSources: [URL] = [
        URL(string: "https://raw.githubusercontent.com/YosemiteSam6/turkiye-iptv-m3u-m3u8/main/kanallar.m3u")!,
        URL(string: "https://raw.githubusercontent.com/YosemiteSam6/turkiye-iptv-m3u-m3u8/main/top50.m3u")!,
        URL(string: "https://raw.githubusercontent.com/YosemiteSam6/turkiye-iptv-m3u-m3u8/main/cocuk.m3u")!
    ]

    func load() async {
        var loaded: [Channel] = []
        var usedRemote = false

        for url in Self.remoteSources {
            if let parsed = await Self.fetchAndParse(url), !parsed.isEmpty {
                loaded = parsed
                usedRemote = true
                sourceDescription = url.lastPathComponent
                break
            }
        }

        if loaded.isEmpty {
            loaded = LocalChannels.all
            sourceDescription = "gömülü liste (çevrimdışı)"
        }

        // Aynı isimdeki kanalları teke indir, ilk bulunanı koru.
        var seen = Set<String>()
        channels = loaded.filter { seen.insert($0.name.uppercased()).inserted }
        lastUpdated = Date()
        _ = usedRemote

        NotificationCenter.default.post(name: .channelStoreDidChange, object: self)
    }

    private static func fetchAndParse(_ url: URL) async -> [Channel]? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }
            guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
                return nil
            }
            return M3UParser.parse(text)
        } catch {
            return nil
        }
    }
}
