import Foundation
import Testing
@testable import OndinhaCore

/// Runs real AVFoundation against real files generated on the fly.
@MainActor
@Suite("AVTrack (real audio files)")
struct AVTrackTests {
    @Test(arguments: [(44_100.0, 2), (48_000, 1), (96_000, 2)])
    func readsFormatAndDuration(sampleRate: Double, channels: Int) throws {
        let folder = try TemporaryFolder()
        let wav = try folder.wav("tone.wav", seconds: 0.5, sampleRate: sampleRate,
                                 channels: UInt32(channels))

        let track = try AVTrack(url: wav)

        #expect(abs(track.duration - 0.5) < 0.01)
        #expect(track.format == AudioFormat(sampleRate: sampleRate, channelCount: channels))
        #expect(!track.isPlaying)
    }

    @Test func seeksAndSetsVolume() throws {
        let folder = try TemporaryFolder()
        let track = try AVTrack(url: folder.wav("tone.wav", seconds: 1))

        track.currentTime = 0.5
        track.volume = 0.4

        #expect(abs(track.currentTime - 0.5) < 0.01)
        #expect(track.volume == 0.4)
    }

    @Test func rejectsFilesThatAreNotAudio() throws {
        let folder = try TemporaryFolder()
        let junk = try folder.file("junk.mp3", contents: Data("definitely not audio".utf8))

        #expect(throws: (any Error).self) { try AVTrack(url: junk) }
    }

    @Test func playerSkipsUnreadableFilesForReal() throws {
        let folder = try TemporaryFolder()
        let junk = try folder.file("1 junk.mp3", contents: Data("nope".utf8))
        let good = try folder.wav("2 good.wav", seconds: 0.5)
        let player = Player(defaults: .isolated())
        var failed: [URL] = []
        player.onError = { url, _ in failed.append(url) }

        player.play([junk, good])

        #expect(player.current == good)
        #expect(player.track is AVTrack)
        #expect(failed == [junk])
        player.pause()
    }
}
