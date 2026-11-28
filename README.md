<p align="center"><img src="Resources/logo.png" width="110" alt="Ondinha"></p>

<h1 align="center">Ondinha Player</h1>

<p align="center">A simple, fast music player for Mac.<br>Double-click a song and it plays.</p>

<p align="center">
  <a href="https://github.com/hypnagonia/ondinha-music-player/releases/latest"><img src="https://img.shields.io/github/v/release/hypnagonia/ondinha-music-player?color=c663e7&label=download" alt="Download"></a>
  <a href="https://github.com/hypnagonia/ondinha-music-player/actions/workflows/ci.yml"><img src="https://github.com/hypnagonia/ondinha-music-player/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/macOS-12%2B-65bcfb" alt="macOS 12+">
  <img src="https://img.shields.io/badge/Swift-6-e94766" alt="Swift 6">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-fca236" alt="MIT"></a>
</p>

<p align="center"><img src="docs/screenshot.png" width="480" alt="Ondinha Player"></p>

## Download

1. Download the **OndinhaPlayer** zip from the [latest release](https://github.com/hypnagonia/ondinha-music-player/releases/latest).
2. Open the zip and drag **Ondinha Player** into your **Applications** folder.
3. The first time, **right-click** the app and choose **Open**. (macOS asks once because the app isn't from the App Store.)

Works on macOS 12 Monterey or newer, on both Apple Silicon and Intel Macs.

## Play music

- **Double-click** a song in Finder,
- **drag** songs or a whole folder onto the window,
- or press **⌘O**.

Plays **MP3, WAV, FLAC, AIFF and M4A**, including hi-res files, exactly as they are.

## Make it your default player

In the menu bar choose **Ondinha Player → Make Ondinha Player the Default** and confirm.
Now every song you double-click opens in Ondinha Player.

## Keyboard

| Key | What it does |
|---|---|
| Space | Play / Pause |
| ← → | Skip back / forward 5 seconds |
| ↑ ↓ | Volume |
| ⌘← ⌘→ | Previous / next song |

Your keyboard's media keys (⏯ ⏭) and Control Center work too.

## Light as a feather

| | |
|---|---|
| App size | ~1 MB |
| Opens in | ~0.1 s |
| CPU while playing | ~1–2 % |
| CPU while paused or hidden | ~0 % |
| Next song | opened ahead of time, starts instantly |

No Electron, no web views, no background services: just native AppKit and Apple's own audio engine.

---

<details>
<summary><b>For developers</b></summary>

### Build

```sh
git clone https://github.com/hypnagonia/ondinha-music-player.git
cd ondinha-music-player
make test       # run the unit tests
make install    # build and install into /Applications
```

Needs Xcode 16 or newer. `make zip` builds the release archive; pushing a `v*` tag publishes it to GitHub Releases.

### Layout

```
Sources/
  OndinhaCore/      playback, playlist and formatting logic: no UI, fully tested
  OndinhaPlayer/    the AppKit app: window, views, menu, media keys
Tests/
  OndinhaCoreTests/ Swift Testing suites, including real-audio tests against generated WAV files
```

`Player` talks to audio through the small `PlaybackTrack` protocol, so its playlist behaviour (skipping broken files,
preloading, restart-vs-previous, end of playlist) is tested with fakes, while `AVTrack` is tested against real files.

</details>
