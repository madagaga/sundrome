# SunDrome Downloader

Optional companion service for [SunDrome](../music_client). It searches YouTube
and downloads audio (m4a with embedded metadata and thumbnail) into the music
folder that Navidrome scans. Go stdlib only, single `main.go`, web UI embedded
from `index.html`.

Setup with Navidrome and the app: [`../docs/federation.md`](../docs/federation.md).

## Deploy with Docker

```bash
cp .env.example .env      # set API_KEY, MUSIC_DIR, PUID, PGID
docker compose up -d
```

The image bundles `yt-dlp` and `ffmpeg`. To build it yourself, replace `image:`
with `build: .` in `docker-compose.yml`. Update with
`docker compose pull && docker compose up -d`.

## Configuration

| Variable | Default | Description |
|---|---|---|
| `API_KEY` | *(required)* | Shared secret expected in `X-Api-Key` |
| `MUSIC_DIR` | `/music` | Output folder (same as Navidrome's) |
| `YTDLP_PATH` | `/usr/local/bin/yt-dlp` (`/usr/bin/yt-dlp` in the image) | yt-dlp binary |
| `ADDR` | `:5000` | Listen address |

## API

All `/api/*` routes require the `X-Api-Key` header (constant-time compare).

| Route | Description |
|---|---|
| `GET /api/ping` | `204` if the key is valid |
| `GET /api/search?q=` | JSON array of `{title, artist, url, duration, thumbnail}` (10 results) |
| `POST /api/download` `{"url": "..."}` | Streams yt-dlp output as text. Max 2 concurrent; continues if the client disconnects |

Only https URLs on `youtube.com`, `music.youtube.com` and `youtu.be` are
accepted. Files are written to
`<artist|uploader>/<artist|uploader>-<title>.m4a`.

The web UI at `/` is public but needs the key to do anything (stored in the
browser's `localStorage`).

## Run without Docker

```bash
go build -o downloader .
API_KEY=secret MUSIC_DIR=./music YTDLP_PATH=$(which yt-dlp) ./downloader
```

Requires `yt-dlp` and `ffmpeg` on the host.

## Logs

stderr: startup, 401s, each search (query, count, duration) and download
(start, duration, tail of yt-dlp output on failure). The API key is never logged.
