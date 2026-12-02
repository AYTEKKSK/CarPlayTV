import CarPlay
import Combine
import SwiftUI

/// Kanal listesi ekranı (CarPlay CPListTemplate kök şablonu).
final class ChannelListScene: CPListTemplate {
    private let store: ChannelStore
    private let player: StreamPlayer
    private var observers: [NSObjectProtocol] = []

    init(store: ChannelStore, player: StreamPlayer) {
        self.store = store
        self.player = player
        super.init(title: "Canlı TV", sections: [])
    }

    override func willConnect(to interfaceController: CPInterfaceController) {
        super.willConnect(to: interfaceController)
        reload()
        observeStore()
        Task { await store.load(); reload() }
    }

    deinit {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    // MARK: - Veri

    private func reload() {
        let groups = ChannelGroup.grouped(store.channels)
        var sections: [CPListSection] = []

        for group in groups {
            let items = group.channels.map { channel in
                CPListItem(text: channel.name, detailText: channel.group) { [weak self] _, completion in
                    self?.start(channel)
                    completion()
                }
            }
            sections.append(CPListSection(items: items, header: group.name, sectionIndexTitle: nil))
        }

        if sections.isEmpty {
            let placeholder = CPListItem(text: "Kanal listesi yükleniyor…", detailText: nil) { _, completion in
                completion()
            }
            sections.append(CPListSection(items: [placeholder], header: nil, sectionIndexTitle: nil))
        }

        updateSections(sections)
    }

    private func observeStore() {
        let observer = NotificationCenter.default.addObserver(
            forName: .channelStoreDidChange,
            object: store,
            queue: .main
        ) { [weak self] _ in
            self?.reload()
        }
        observers.append(observer)
    }

    private func start(_ channel: Channel) {
        player.play(channel)
        // Oynatma ekranına geç.
        interfaceController?.pushTemplate(
            CPNowPlayingTemplate.shared,
            animated: true,
            completion: nil
        )
    }
}
