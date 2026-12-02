import Foundation

/// Tek bir canlı yayın kanalı.
struct Channel: Identifiable, Codable, Hashable {
    let id: Int
    let name: String
    let group: String
    let url: String
    let logo: String?
    /// Bazı yayıncılar sadece yetişkin içerik sunar; uygulama bunu işaretler.
    let isAdult: Bool

    init(id: Int, name: String, group: String, url: String, logo: String? = nil, isAdult: Bool = false) {
        self.id = id
        self.name = name
        self.group = group
        self.url = url
        self.logo = logo
        self.isAdult = isAdult
    }
}

/// Kanal listesini gruplara ayıran yardımcı.
enum ChannelGroup {
    static func grouped(_ channels: [Channel]) -> [(name: String, channels: [Channel])] {
        let order = [
            "Tüm Kanallar", "Ulusal", "Haber", "Spor", "Çocuk", "Belgesel",
            "Dizi", "Sinema", "Müzik", "Yaşam", "Yabancı", "Eğitim", "Dini", "Yerel"
        ]
        let groups = Dictionary(grouping: channels, by: \.group)
        let known = order.compactMap { name -> (String, [Channel])? in
            guard let list = groups[name], !list.isEmpty else { return nil }
            return (name, list.sorted { $0.name < $1.name })
        }
        let extra = groups.keys
            .filter { !order.contains($0) }
            .sorted()
            .compactMap { name -> (String, [Channel])? in
                guard let list = groups[name], !list.isEmpty else { return nil }
                return (name, list.sorted { $0.name < $1.name })
            }
        return known + extra
    }
}
