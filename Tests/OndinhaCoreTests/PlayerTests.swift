import Foundation
import Testing
@testable import OndinhaCore

@MainActor
@Suite("Player")
struct PlayerTests {
    let harness = PlayerHarness()
    var player: Player { harness.player }

    // MARK: Starting

    @Test func startsPlayingTheFirstSong() {
        player.play(songs("a.mp3", "b.mp3"))

        #expect(player.current?.lastPathComponent == "a.mp3")
        #expect(player.isPlaying)
        #expect(harness.track?.volume == Player.defaultVolume)
    }

    @Test func canStartInTheMiddle() {
        player.play(songs("a.mp3", "b.mp3", "c.mp3"), startingAt: 2)
        #expect(player.current?.lastPathComponent == "c.mp3")
    }

    @Test func outOfRangeStartIsClamped() {
        player.play(songs("a.mp3", "b.mp3"), startingAt: 99)
        #expect(player.index == 1)
    }

    @Test func doesNothingBeforeAnythingIsOpened() {
        player.togglePlayPause()
        player.next()
        player.previous()
        player.seek(by: 10)

        #expect(player.track == nil)
        #expect(!player.isPlaying)
        #expect(player.time == 0)
    }

    // MARK: Play / pause

    @Test func togglePausesAndResumes() {
        player.play(songs("a.mp3"))

        player.togglePlayPause()
        #expect(!player.isPlaying)

        player.togglePlayPause()
        #expect(player.isPlaying)
    }

    @Test func playAndPauseAreIdempotent() {
        player.play(songs("a.mp3"))

        player.play()
        #expect(player.isPlaying)

        player.pause()
        player.pause()
        #expect(!player.isPlaying)
    }

    // MARK: Next / previous

    @Test func nextMovesThroughThePlaylistAndStopsAtTheEnd() {
        player.play(songs("a.mp3", "b.mp3"))

        player.next()
        #expect(player.current?.lastPathComponent == "b.mp3")
        #expect(!player.hasNext)

        player.next()
        #expect(player.current?.lastPathComponent == "b.mp3")
        #expect(harness.loaded.count == 2)
    }

    @Test func nextStopsThePreviousSong() {
        player.play(songs("a.mp3", "b.mp3"))
        let first = harness.track

        player.next()

        #expect(first?.isPlaying == false)
        #expect(first?.stopCount == 1)
    }

    @Test func previousEarlyInASongGoesBack() {
        player.play(songs("a.mp3", "b.mp3"), startingAt: 1)
        player.time = Player.restartThreshold - 1

        player.previous()

        #expect(player.current?.lastPathComponent == "a.mp3")
    }

    @Test func previousLaterInASongRestartsIt() {
        player.play(songs("a.mp3", "b.mp3"), startingAt: 1)
        player.time = 60

        player.previous()

        #expect(player.current?.lastPathComponent == "b.mp3")
        #expect(player.time == 0)
    }

    @Test func previousOnTheFirstSongRestartsIt() {
        player.play(songs("a.mp3", "b.mp3"))
        player.time = 1

        player.previous()

        #expect(player.index == 0)
        #expect(player.time == 0)
    }

    // MARK: End of song

    @Test func finishedSongMovesToTheNext() {
        player.play(songs("a.mp3", "b.mp3"))

        harness.track?.finish()

        #expect(player.current?.lastPathComponent == "b.mp3")
        #expect(player.isPlaying)
    }

    @Test func finishingTheLastSongRewindsAndStops() {
        player.play(songs("a.mp3"))

        harness.track?.finish()

        #expect(!player.isPlaying)
        #expect(player.time == 0)
        #expect(player.track != nil, "stays loaded so Play starts it again")

        player.togglePlayPause()
        #expect(player.isPlaying)
    }

    // MARK: Preloading

    @Test func preloadsTheNextSongSoItStartsInstantly() {
        player.play(songs("a.mp3", "b.mp3"))
        #expect(harness.loaded.map(\.url.lastPathComponent) == ["a.mp3", "b.mp3"])
        #expect(harness.loaded[1].isPlaying == false, "preloaded, not playing")

        harness.track?.finish()

        #expect(harness.track === harness.loaded[1], "reuses the preloaded track")
        #expect(harness.loaded.count == 2, "nothing opened twice")
        #expect(harness.track?.isPlaying == true)
    }

    @Test func preloadedSongGetsTheCurrentVolume() {
        player.play(songs("a.mp3", "b.mp3"))
        player.volume = 0.2

        player.next()

        #expect(harness.track?.volume == 0.2)
    }

    @Test func goingBackLoadsTheRightSong() {
        player.play(songs("a.mp3", "b.mp3", "c.mp3"), startingAt: 1)

        player.previous()

        #expect(harness.track?.url.lastPathComponent == "a.mp3")
    }

    @Test func doesNotPreloadPastTheEnd() {
        player.play(songs("a.mp3"))
        #expect(harness.loaded.count == 1)
    }

    @Test func brokenNextSongIsReportedOnlyWhenReached() {
        player.play(songs("a.mp3", "broken.mp3"))
        #expect(harness.errors.isEmpty)

        player.next()

        #expect(harness.errors.map(\.lastPathComponent) == ["broken.mp3"])
    }

    // MARK: Broken files

    @Test func skipsSongsThatFailToOpen() {
        player.play(songs("broken1.mp3", "broken2.mp3", "good.mp3"))

        #expect(player.current?.lastPathComponent == "good.mp3")
        #expect(player.isPlaying)
        #expect(harness.errors.map(\.lastPathComponent) == ["broken1.mp3", "broken2.mp3"])
    }

    @Test func skipsBrokenSongsWhenAdvancing() {
        player.play(songs("a.mp3", "broken.mp3", "c.mp3"))

        harness.track?.finish()

        #expect(player.current?.lastPathComponent == "c.mp3")
    }

    @Test func playlistOfOnlyBrokenSongsPlaysNothing() {
        player.play(songs("broken1.mp3", "broken2.mp3"))

        #expect(player.track == nil)
        #expect(!player.isPlaying)
        #expect(harness.errors.count == 2)
    }

    // MARK: Seeking

    @Test(arguments: [(-50.0, 0.0), (42.0, 42.0), (999.0, 180.0)])
    func seekingIsClampedToTheSong(target: Double, expected: Double) {
        player.play(songs("a.mp3"))
        player.time = target
        #expect(player.time == expected)
    }

    @Test func seekByMovesRelativeToNow() {
        player.play(songs("a.mp3"))
        player.time = 30

        player.seek(by: 5)
        #expect(player.time == 35)

        player.seek(by: -100)
        #expect(player.time == 0)
    }

    // MARK: Volume

    @Test(arguments: [(-1 as Float, 0 as Float), (0.5, 0.5), (3, 1)])
    func volumeIsClamped(input: Float, expected: Float) {
        player.volume = input
        #expect(player.volume == expected)
    }

    @Test func volumeAppliesToTheCurrentAndNextSongs() {
        player.play(songs("a.mp3", "b.mp3"))

        player.volume = 0.3
        #expect(harness.track?.volume == 0.3)

        player.next()
        #expect(harness.track?.volume == 0.3)
    }

    @Test func volumeIsRememberedBetweenLaunches() {
        player.volume = 0.25

        let relaunched = PlayerHarness(defaults: harness.defaults).player

        #expect(relaunched.volume == 0.25)
    }

    // MARK: Notifications

    @Test func reportsChangesToTheUI() {
        player.play(songs("a.mp3", "b.mp3"))
        let afterStart = harness.changes

        player.togglePlayPause()
        player.next()
        player.time = 10

        #expect(afterStart >= 1)
        #expect(harness.changes == afterStart + 3)
    }

    // MARK: Opening from disk

    @Test func openBuildsThePlaylistFromFolders() throws {
        let folder = try TemporaryFolder()
        try folder.file("album/02 Second.mp3")
        try folder.file("album/01 First.wav")
        try folder.file("album/cover.jpg")

        #expect(player.open([folder.url]))
        #expect(player.queue.map(\.lastPathComponent) == ["01 First.wav", "02 Second.mp3"])
        #expect(player.isPlaying)
    }

    @Test func openingNothingPlayableKeepsTheCurrentSong() throws {
        let folder = try TemporaryFolder()
        let notes = try folder.file("notes.txt")
        player.play(songs("a.mp3"))

        #expect(!player.open([notes]))
        #expect(player.current?.lastPathComponent == "a.mp3")
        #expect(player.isPlaying)
    }
}
