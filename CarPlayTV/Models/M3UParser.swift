import Foundation

/// M3U / M3U8 çalma listesi ayrıştırıcı.
enum M3UParser {
    static func parse(_ text: String) -> [Channel] {
        var channels: [Channel] = []
        var pendingName: String?
        var pendingGroup: String = "Diğer"
        var pendingLogo: String?
        var idCounter = 0

        let lines = text.components(separatedBy: .newlines)
        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }

            if line.hasPrefix("#EXTINF:") {
                let attributes = parseAttributes(String(line.dropFirst("#EXTINF:".count)))
                pendingName = attributes["tvg-name"] ?? attributes["name"]
                pendingGroup = normalizeGroup(attributes["group-title"])
                pendingLogo = attributes["tvg-logo"] ?? attributes["logo"]
                if pendingName == nil {
                    // #EXTINF:-1,TRT 1 biçiminde adı virgül sonrasından al.
                    let parts = line.components(separatedBy: ",")
                    if parts.count > 1 {
                        pendingName = parts[1].trimmingCharacters(in: .whitespaces)
                    }
                }
            } else if line.hasPrefix("#EXTGRP:") {
                pendingGroup = normalizeGroup(String(line.dropFirst("#EXTGRP:".count)))
            } else if line.hasPrefix("#") {
                // #EXTVLCOPT, #EXT-X-*, #PLAYLIST gibi diğer yorumlar
                continue
            } else {
                guard let name = pendingName, !name.isEmpty else {
                    pendingName = nil
                    continue
                }
                guard var url = URL(string: line), url.scheme?.lowercased() == "http" || url.scheme?.lowercased() == "https" else {
                    pendingName = nil
                    continue
                }
                // Bazı listeler kanal adını "#all" gibi bir çapa ile ekler.
                var cleanURL = url
                if let fragment = cleanURL.fragment {
                    cleanURL.fragment = nil
                    if !fragment.isEmpty && fragment != "all" {
                        cleanURL = URL(string: fragment) ?? cleanURL
                    }
                }
                idCounter += 1
                channels.append(
                    Channel(
                        id: idCounter,
                        name: name.trimmingCharacters(in: .whitespaces),
                        group: pendingGroup,
                        url: cleanURL.absoluteString,
                        logo: pendingLogo,
                        isAdult: isAdultChannel(name: name, group: pendingGroup)
                    )
                )
                pendingName = nil
                pendingLogo = nil
            }
        }
        return channels
    }

    private static func parseAttributes(_ text: String) -> [String: String] {
        var result: [String: String] = [:]
        // name değeri virgülle ayrılabilir; önce tvg-* özniteliklerini çek.
        let attributePattern = "([A-Za-z0-9_-]+)=\"([^\"]*)\""
        if let regex = try? NSRegularExpression(pattern: attributePattern) {
            let ns = text as NSString
            let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
            for match in matches {
                guard match.numberOfRanges >= 3,
                      let keyRange = Range(match.range(at: 1), in: text),
                      let valueRange = Range(match.range(at: 2), in: text) else { continue }
                result[String(text[keyRange]).lowercased()] = String(text[valueRange])
            }
        }
        // Kalan kısımdaki düz "ad" alanı
        if result["tvg-name"] == nil {
            let stripped = regexStripAttributes(text)
            let name = stripped
                .components(separatedBy: ",")
                .last?
                .trimmingCharacters(in: .whitespaces) ?? ""
            if !name.isEmpty { result["name"] = name }
        }
        return result
    }

    private static func regexStripAttributes(_ text: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: "[A-Za-z0-9_-]+=\"[^\"]*\"") else { return text }
        let ns = text as NSString
        let stripped = regex.stringByReplacingMatches(in: text, range: NSRange(location: 0, length: ns.length), withTemplate: "")
        return stripped.replacingOccurrences(of: ",,", with: ",")
    }

    private static func normalizeGroup(_ raw: String?) -> String {
        guard let raw, !raw.isEmpty else { return "Diğer" }
        let lower = raw.lowercased()

        // Liste başlıkları gibi meta gruplar elenir.
        let metaMarkers = ["tüm kanallar", "top 50", "tum kanallar", "sıralı", "sirali"]
        if metaMarkers.contains(where: { lower.contains($0) }) { return "Tüm Kanallar" }

        let map: [(String, String)] = [
            ("national", "Ulusal"), ("ulusal", "Ulusal"), ("turkiye", "Ulusal"),
            ("news", "Haber"), ("haber", "Haber"), ("belgesel", "Belgesel"), ("documentary", "Belgesel"),
            ("spor", "Spor"), ("sports", "Spor"), ("çocuk", "Çocuk"), ("cocuk", "Çocuk"), ("kids", "Çocuk"),
            ("dizi", "Dizi"), ("series", "Dizi"), ("sinema", "Sinema"), ("movie", "Sinema"),
            ("müzik", "Müzik"), ("muzik", "Müzik"), ("music", "Müzik"),
            ("yaşam", "Yaşam"), ("yasam", "Yaşam"), ("lifestyle", "Yaşam"),
            ("yabancı", "Yabancı"), ("yabanci", "Yabancı"), ("international", "Yabancı"),
            ("eğitim", "Eğitim"), ("egitim", "Eğitim"), ("education", "Eğitim"),
            ("yerel", "Yerel"), ("local", "Yerel"), ("showcase", "Tanıtım"), ("tanitim", "Tanıtım"),
            ("relig", "Dini"), ("dini", "Dini"), ("röportaj", "Belgesel")
        ]
        for (key, value) in map where lower.contains(key) { return value }
        return raw.capitalized
    }

    private static func isAdultChannel(name: String, group: String) -> Bool {
        let n = name.lowercased()
        let g = group.lowercased()
        if g.contains("adult") || g.contains("erotik") || g.contains("xxx") { return true }
        let markers = ["adult", "xxx", "erotik", "beynin", "18+", "porn", "seks", "xxx"]
        return markers.contains { n.contains($0) }
    }
}
