import AppKit
import MediaPlayer
import OndinhaCore

/// Connects the player to the keyboard's media keys and the Now Playing widget in Control Center.
@MainActor
final class NowPlaying {
    private let player: Player

    init(player: Player) {
        self.player = player
        let commands = MPRemoteCommandCenter.shared()
        handle(commands.togglePlayPauseCommand) { $0.togglePlayPause() }
        handle(commands.playCommand) { $0.play() }
        handle(commands.pauseCommand) { $0.pause() }
        handle(commands.nextTrackCommand) { $0.next() }
        handle(commands.previousTrackCommand) { $0.previous() }

        commands.changePlaybackPositionCommand.addTarget { event in
            guard let position = (event as? MPChangePlaybackPositionCommandEvent)?.positionTime else {
                return .commandFailed
            }
            Task { @MainActor in player.time = position }
            return .success
        }
    }

    func update(_ summary: TrackSummary, artist: String?) {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: summary.title,
            MPMediaItemPropertyPlaybackDuration: player.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: player.time,
            MPNowPlayingInfoPropertyPlaybackRate: player.isPlaying ? 1.0 : 0.0,
        ]
        if let artist { info[MPMediaItemPropertyArtist] = artist }
        if let artwork = Self.artwork { info[MPMediaItemPropertyArtwork] = artwork }
        let center = MPNowPlayingInfoCenter.default()
        center.nowPlayingInfo = info
        center.playbackState = player.isPlaying ? .playing : .paused
    }

    private static let artwork: MPMediaItemArtwork? = Brand.logo.map { logo in
        MPMediaItemArtwork(boundsSize: logo.size) { _ in logo }
    }

    private func handle(_ command: MPRemoteCommand, _ action: @escaping @MainActor (Player) -> Void) {
        let player = self.player
        command.addTarget { _ in
            Task { @MainActor in action(player) }
            return .success
        }
    }
}
