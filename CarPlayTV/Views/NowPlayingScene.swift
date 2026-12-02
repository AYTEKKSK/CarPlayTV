import CarPlay
import Combine
import UIKit

/// Oynatma ekranı (CPNowPlayingTemplate).
final class NowPlayingScene: CPNowPlayingTemplate {
    private let player: StreamPlayer
    private var statusObservation: NSKeyValueObservation?
    private var channelObservation: NSKeyValueObservation?

    init(player: StreamPlayer) {
        self.player = player
        super.init()
    }

    override func willConnect(to interfaceController: CPInterfaceController) {
        super.willConnect(to: interfaceController)
        observePlayer()
        updateNowPlayingButtons()
    }

    deinit {
        statusObservation?.invalidate()
        channelObservation?.invalidate()
    }

    private func observePlayer() {
        channelObservation = player.$currentChannel
            .receive(on: DispatchQueue.main)
            .sink { [weak self] channel in
                guard let self else { return }
                self.nowPlayingTitle = channel?.name ?? "Canlı TV"
                self.updateNowPlayingButtons()
            }

        statusObservation = player.$isPlaying
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateNowPlayingButtons()
            }
    }

    private func updateNowPlayingButtons() {
        let isPlaying = player.isPlaying
        nowPlayingButtons = [
            CPNowPlayingImageButton(image: UIImage(systemName: isPlaying ? "pause.fill" : "play.fill")!) { [weak self] _ in
                self?.player.togglePlayPause()
                return true
            },
            CPNowPlayingImageButton(image: UIImage(systemName: "xmark")!) { [weak self] _ in
                self?.player.stop()
                self?.interfaceController?.popTemplate(animated: true, completion: nil)
                return true
            }
        ]

        if let error = player.errorMessage {
            nowPlayingTitle = "Yayın Hatası"
            nowPlayingSubtitle = error
        } else if let channel = player.currentChannel {
            nowPlayingSubtitle = channel.group
        }
    }
}
