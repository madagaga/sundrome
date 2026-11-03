# SunDrome
**English** · [Français](README_fr.md)

> Your music collection. Warm, local, and entirely under your control.

SunDrome is a mobile client for [Navidrome](https://www.navidrome.org/), the open-source music streaming server. It gives you access to your whole library from your phone, with an interface made for music lovers: no subscription, no tracking, no third-party cloud.

---

## Features

- **Background playback**: lock screen and notification controls
- **Local cache**: the library is synced into SQLite for fast browsing
- **Differential sync**: at launch, only new items are fetched
- **Search**: instant in your local library, and on YouTube through the downloader (optional)
- **Download** *(optional)*: add YouTube tracks to Navidrome through the [downloader](../downloader)
- **Automatic mix**: an algorithm analyses your listening habits (recency, affinity, rediscovery) to generate a personalised playlist
- **Playlists**: create, edit, sync with the server

---

## Requirements

A **Subsonic API** compatible server reachable from your phone (local or behind a reverse proxy). SunDrome works with:

- [Navidrome](https://www.navidrome.org/): recommended, light and modern
- [Airsonic](https://airsonic.github.io/): open-source Subsonic fork
- [Subsonic](http://www.subsonic.org/): the original server

If you don't have a server yet, see the Navidrome documentation to install one.

---

## Installation

1. Clone the repository (the app lives in `music_client/`) or download the APK from the [releases](https://github.com/madagaga/sundrome/releases/latest)
2. Install the Flutter dependencies: `flutter pub get`
3. Run on Android: `flutter run`

For a distribution APK:
```bash
flutter build apk --release --split-per-abi \
  --obfuscate --split-debug-info=build/debug-info
```

---

## Configuration

On first launch, enter:
- the Navidrome **server URL** (e.g. `http://navidrome.home.lan`)
- your **username** and **password**

---

## Automated downloads

SunDrome can search for tracks on YouTube and add them straight to your Navidrome library from the app.

This relies on the self-hosted [downloader](../downloader) (built on yt-dlp), which drops files into the folder watched by Navidrome. It is **optional**: enter its URL and API key in *Settings → Downloader*. No YouTube key or logic is embedded in the app. Full setup: [`docs/federation.md`](../docs/federation.md).

---

## Tech stack

| Component | Technology |
|---|---|
| Framework | Flutter / Dart |
| State | GetX |
| Audio | just_audio + audio_service |
| Cache | SQLite (sqflite) |
| Images | CachedNetworkImage |
| Typography | Google Fonts (Fraunces, JetBrains Mono, Inter) |
| Server API | Subsonic API (Navidrome compatible) |

---

## Design

SunDrome has a **"Sun Faded"** look: warm paper, italic serif type, sienna and mustard palette. An antidote to the dark, saturated neon interfaces of the big streaming platforms.

---

## Roadmap

- [ ] Lyrics
- [ ] Equalizer
- [ ] iOS support
- [ ] Dark theme ("Tape Deck" palette)

---

## License

MIT: do whatever you want with it.

---

*SunDrome is not affiliated with Navidrome or YouTube.*
