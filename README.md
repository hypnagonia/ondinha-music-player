<p align="center"><img src="Resources/logo.png" width="120" alt="Ondinha"></p>

<h1 align="center">Ondinha Player</h1>

<p align="center">A tiny, fast audio player for macOS: WAV, MP3, AIFF, M4A, FLAC.</p>

<p align="center"><img src="docs/screenshot.png" width="480" alt="Ondinha Player"></p>

- **Light**: native AppKit + AVFoundation, ~1 MB app, no dependencies, launches instantly
- Opens files by double-click in Finder, drag & drop onto the window, or `⌘O` (files or whole folders)
- Media keys, Control Center and Now Playing support
- Reads title and artist tags

## Install

```sh
git clone https://github.com/hypnagonia/ondinha-music-player.git
cd ondinha-music-player
./build.sh install      # builds and copies to /Applications
```

Only the Xcode Command Line Tools are needed (`xcode-select --install`). Requires macOS 12+.

Or download the zip from [Releases](../../releases). The app is not notarized, so on first launch right-click → Open
(or run `xattr -dr com.apple.quarantine "/Applications/Ondinha Player.app"`).

## Make it the default player

Menu **Ondinha Player → Make Ondinha Player the Default**, or in Finder: Get Info on an audio file → Open with →
Ondinha Player → Change All.

## Keys

| Key | Action |
|---|---|
| `Space` | Play / pause |
| `←` `→` | Seek 5 s |
| `↑` `↓` | Volume |
| `⌘←` `⌘→` | Previous / next track |
| `⌘O` | Open |
