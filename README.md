<p align="center"><img src="Resources/logo.png" width="110" alt="Ondinha"></p>

<h1 align="center">Ondinha Player</h1>

<p align="center">A simple, fast music player for Mac.<br>Double-click a song and it plays.</p>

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

Plays **MP3, WAV, FLAC, AIFF and M4A**.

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

---

<details>
<summary>For developers: build from source</summary>

```sh
git clone https://github.com/hypnagonia/ondinha-music-player.git
cd ondinha-music-player
./build.sh install
```

Needs only the Xcode Command Line Tools (`xcode-select --install`).

</details>
