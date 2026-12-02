import AVFoundation
import Combine
import MediaPlayer

/// Tek bir HLS yayınını oynatan oynatıcı.
/// Sistem medya kontrolleri (MPNowPlayingInfoCenter / MPRemoteCommandCenter) ile
/// CarPlay üzerinden kumanda edilebilir.
@MainActor
final class StreamPlayer: ObservableObject {
    @Published private(set) var isPlaying = false
    @Published private(set) var currentChannel: Channel?
    @Published private(set) var errorMessage: String?

    let player = AVPlayer()

    private var statusObservation: NSKeyValueObservation?
    private var bufferObservation: NSKeyValueObservation?

    init() {
        configureAudioSession()
        configureRemoteCommands()
        observePlayer()
    }

    deinit {
        statusObservation?.invalidate()
        bufferObservation?.invalidate()
    }

    func play(_ channel: Channel) {
        guard let url = URL(string: channel.url) else {
            errorMessage = "Geçersiz yayın adresi: \(channel.name)"
            return
        }

        errorMessage = nil
        currentChannel = channel

        let item = AVPlayerItem(url: url)
        item.preferredForwardBufferDuration = 6
        player.replaceCurrentItem(with: item)
        player.play()

        updateNowPlaying(channel: channel, url: url)
        isPlaying = true
    }

    func stop() {
        player.pause()
        player.replaceCurrentItem(with: nil)
        isPlaying = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    func togglePlayPause() {
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
        updateNowPlayingPlaybackState()
    }

    // MARK: - Audio Session

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            // CarPlay ses uygulaması kategorisi: ses, arka planda çalar.
            try session.setCategory(.playback, mode: .moviePlayback, policy: .longFormVideo, options: [])
            try session.setActive(true)
        } catch {
            errorMessage = "Ses oturumu hatası: \(error.localizedDescription)"
        }
    }

    // MARK: - Remote commands (CarPlay / ekran kilidi / kulaklık)

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.player.play(); self?.isPlaying = true; self?.updateNowPlayingPlaybackState() }
            return .success
        }

        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.player.pause(); self?.isPlaying = false; self?.updateNowPlayingPlaybackState() }
            return .success
        }

        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }

        center.nextTrackCommand.addTarget { _ in .commandFailed }
        center.previousTrackCommand.addTarget { _ in .commandFailed }
        center.changePlaybackPositionCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.updateNowPlayingPlaybackState() }
            return .success
        }
    }

    private func observePlayer() {
        statusObservation = player.observe(\.status, options: [.new]) { [weak self] player, _ in
            Task { @MainActor in
                guard let self else { return }
                if player.status == .failed {
                    self.errorMessage = "Yayın açılamadı: \(player.error?.localizedDescription ?? "bilinmeyen hata")"
                    self.isPlaying = false
                }
                self.updateNowPlayingPlaybackState()
            }
        }

        bufferObservation = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            Task { @MainActor in
                guard let self else { return }
                self.isPlaying = player.timeControlStatus == .playing
                self.updateNowPlayingPlaybackState()
            }
        }
    }

    // MARK: - Now Playing

    private func updateNowPlaying(channel: Channel, url: URL) {
        var info: [String: Any] = [:]
        info[MPMediaItemPropertyTitle] = channel.name
        info[MPMediaItemPropertyAlbumTitle] = channel.group
        info[MPMediaItemPropertyPlaybackDuration] = 0.0
        info[MPNowPlayingInfoPropertyIsLiveStream] = true
        info[MPNowPlayingInfoPropertyMediaType] = MPNowPlayingInfoMediaType.video.rawValue
        info[MPNowPlayingInfoPropertyAssetURL] = url
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func updateNowPlayingPlaybackState() {
        guard var info = MPNowPlayingInfoCenter.default().nowPlayingInfo else { return }
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = player.currentTime().seconds
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
