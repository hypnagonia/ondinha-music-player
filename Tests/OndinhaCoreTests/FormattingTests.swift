import Foundation
import Testing
@testable import OndinhaCore

@Suite("Time format")
struct TimeFormatTests {
    @Test(arguments: [
        (0.0, "0:00"),
        (0.9, "0:00"),
        (7, "0:07"),
        (59.99, "0:59"),
        (61, "1:01"),
        (599, "9:59"),
        (3599, "59:59"),
        (3600, "1:00:00"),
        (3725, "1:02:05"),
        (36000, "10:00:00"),
    ])
    func formats(seconds: Double, expected: String) {
        #expect(TimeFormat.string(from: seconds) == expected)
    }

    @Test(arguments: [-1, -Double.infinity, Double.infinity, Double.nan])
    func invalidTimesShowZero(seconds: Double) {
        #expect(TimeFormat.string(from: seconds) == "0:00")
    }
}

@Suite("Track summary")
struct TrackSummaryTests {
    let url = URL(fileURLWithPath: "/music/01 Ocean Song.mp3")

    @Test func fallsBackToTheFileName() {
        let summary = TrackSummary(url: url)
        #expect(summary.title == "01 Ocean Song")
        #expect(summary.details == "MP3")
    }

    @Test func prefersTagsOverTheFileName() {
        let summary = TrackSummary(url: url, metadata: .init(title: "Ondinha", artist: "Wave Band"))
        #expect(summary.title == "Ondinha")
        #expect(summary.details.hasPrefix("Wave Band · MP3"))
    }

    @Test func showsEverythingItKnows() {
        let summary = TrackSummary(url: url, metadata: .init(artist: "Artist"),
                                   format: AudioFormat(sampleRate: 44_100, channelCount: 2),
                                   position: 2, count: 9)
        #expect(summary.details == "Artist · MP3 · 44.1 kHz · stereo · 2 / 9")
    }

    @Test func hidesPositionForASingleSong() {
        let summary = TrackSummary(url: url, format: AudioFormat(sampleRate: 48_000, channelCount: 1))
        #expect(summary.details == "MP3 · 48 kHz · mono")
    }

    @Test func handlesFilesWithoutAnExtension() {
        let summary = TrackSummary(url: URL(fileURLWithPath: "/music/demo"))
        #expect(summary.title == "demo")
        #expect(summary.details == "")
    }

    @Test(arguments: [(44_100.0, "44.1 kHz"), (48_000, "48 kHz"), (88_200, "88.2 kHz"),
                      (96_000, "96 kHz"), (192_000, "192 kHz"), (22_050, "22.05 kHz")])
    func sampleRates(hertz: Double, expected: String) {
        #expect(TrackSummary.kilohertz(hertz) == expected)
    }

    @Test(arguments: [(1, "mono"), (2, "stereo"), (6, "6 ch")])
    func channels(count: Int, expected: String) {
        #expect(TrackSummary.channels(count) == expected)
    }
}

@Suite("Track metadata")
struct TrackMetadataTests {
    @Test func blankTagsCountAsMissing() {
        let metadata = TrackMetadata(title: "  ", artist: "\n")
        #expect(metadata.title == nil)
        #expect(metadata.artist == nil)
    }

    @Test func tagsAreTrimmed() {
        let metadata = TrackMetadata(title: "  Song ", artist: "Band\n")
        #expect(metadata == TrackMetadata(title: "Song", artist: "Band"))
    }

    @Test func untaggedFileHasNoMetadata() async throws {
        let folder = try TemporaryFolder()
        let wav = try folder.wav("plain.wav", seconds: 0.1)

        let metadata = await TrackMetadata.load(from: wav)

        #expect(metadata == TrackMetadata())
    }

    @Test func unreadableFileHasNoMetadata() async throws {
        let folder = try TemporaryFolder()
        let junk = try folder.file("junk.mp3", contents: Data("not audio".utf8))

        #expect(await TrackMetadata.load(from: junk) == TrackMetadata())
    }
}
