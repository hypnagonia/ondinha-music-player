import Foundation
import Testing
@testable import OndinhaCore

@Suite("Audio files")
struct AudioFilesTests {
    @Test(arguments: ["song.mp3", "SONG.MP3", "take.wav", "take.wave", "a.aif", "a.aiff",
                      "a.aifc", "a.m4a", "a.aac", "a.flac", "a.caf"])
    func supportsCommonAudioFormats(name: String) {
        #expect(AudioFiles.isSupported(URL(fileURLWithPath: name)))
    }

    @Test(arguments: ["cover.jpg", "notes.txt", "video.mp4", "README", "mp3"])
    func ignoresEverythingElse(name: String) {
        #expect(!AudioFiles.isSupported(URL(fileURLWithPath: name)))
    }

    @Test func keepsTheOrderFilesWereGivenIn() throws {
        let folder = try TemporaryFolder()
        let b = try folder.file("b.mp3")
        let a = try folder.file("a.mp3")

        #expect(AudioFiles.playlist(from: [b, a]) == [b, a])
    }

    @Test func dropsUnsupportedAndMissingFiles() throws {
        let folder = try TemporaryFolder()
        let song = try folder.file("song.mp3")
        let text = try folder.file("notes.txt")
        let missing = folder.url.appendingPathComponent("gone.mp3")

        #expect(AudioFiles.playlist(from: [text, missing, song]) == [song])
    }

    @Test func expandsFoldersRecursivelyInFinderOrder() throws {
        let folder = try TemporaryFolder()
        try folder.file("10 Ten.mp3")
        try folder.file("2 Two.mp3")
        try folder.file("1 One.flac")
        try folder.file("Disc 2/1 Other.wav")
        try folder.file("artwork.png")

        let names = AudioFiles.playlist(from: [folder.url]).map { $0.lastPathComponent }

        #expect(names == ["1 One.flac", "2 Two.mp3", "10 Ten.mp3", "1 Other.wav"])
    }

    @Test func skipsHiddenFilesAndFolders() throws {
        let folder = try TemporaryFolder()
        try folder.file(".hidden.mp3")
        try folder.file(".cache/song.mp3")
        try folder.file("visible.mp3")

        let names = AudioFiles.playlist(from: [folder.url]).map { $0.lastPathComponent }

        #expect(names == ["visible.mp3"])
    }

    @Test func mixesFilesAndFolders() throws {
        let folder = try TemporaryFolder()
        let single = try folder.file("single.mp3")
        try folder.file("album/b.mp3")
        try folder.file("album/a.mp3")
        let album = folder.url.appendingPathComponent("album")

        let names = AudioFiles.playlist(from: [single, album]).map { $0.lastPathComponent }

        #expect(names == ["single.mp3", "a.mp3", "b.mp3"])
    }

    @Test func emptyFolderGivesEmptyPlaylist() throws {
        let folder = try TemporaryFolder()
        #expect(AudioFiles.playlist(from: [folder.url]).isEmpty)
    }
}
