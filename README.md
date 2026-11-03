# SunDrome
**English** · [Français](README_fr.md)

A warm, self-hosted music setup made of three independent pieces:

| Piece | What it is | Where |
|---|---|---|
| **Navidrome** (or any Subsonic-compatible server) | Owns and serves your music library | [navidrome.org](https://www.navidrome.org/) |
| **SunDrome** | Android client (Flutter) that streams from your Subsonic server | [`music_client/`](music_client) |
| **SunDrome Downloader** *(optional)* | Small Go service that searches YouTube and downloads audio into the Navidrome music folder with `yt-dlp` | [`downloader/`](downloader) |

```
┌──────────────┐  Subsonic API   ┌───────────┐
│   SunDrome   │ ───────────────▶│ Navidrome │──┐ scans
│  (Android)   │                 └───────────┘  ▼
│              │  X-Api-Key      ┌────────────┐  ┌──────────────┐
│              │ ───────────────▶│ Downloader │─▶│ music folder │
└──────────────┘  search/download└────────────┘  └──────────────┘
```

The app never contains YouTube credentials or download logic. Everything
YouTube-related lives in the downloader, which you host yourself. The app only
talks to it if you enter its URL and API key in **Settings → Downloader**.

## Quick start

1. Run Navidrome on a server (see its docs).
2. *(Optional)* Deploy the downloader next to it: [`downloader/README.md`](downloader/README.md).
3. Install the APK from the [latest release](https://github.com/madagaga/sundrome/releases/latest).
4. Connect everything together: **[`docs/federation.md`](docs/federation.md)**.

## Documentation

- [`docs/federation.md`](docs/federation.md): end-to-end setup, wiring the three pieces, reverse proxy, security.
- [`docs/releases.md`](docs/releases.md): versioning, signing, release workflow, updating.
- [`downloader/README.md`](downloader/README.md): downloader API, configuration, deployment.
- [`music_client/README.md`](music_client/README.md): app features and development.

## Repository layout

```
.github/workflows/   CI (analyze, test, vet) and tag-triggered release
docs/                Cross-component documentation
downloader/          Go service + Dockerfile + docker-compose.yml
music_client/        Flutter app (SunDrome)
```

## License

MIT. SunDrome is not affiliated with Navidrome or YouTube. Only download
content you have the right to download.
