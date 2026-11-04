# Wiring Navidrome, the downloader and SunDrome together

Each piece works alone. SunDrome only needs a Subsonic server; the downloader
is an optional add-on that shares the music folder with that server.

## 1. Shared music folder (the only coupling)

The downloader writes files, Navidrome scans them. They must see **the same
folder**:

```
host:  path_to_your_music
  ├── Navidrome container   →  /music  (read-only is enough)
  └── Downloader container  →  /music  (read-write)
```

- Downloaded files land in `<artist|uploader>/<artist|uploader>-<title>.m4a`.
- Run the downloader as the user that owns the folder (`PUID`/`PGID` in
  `downloader/.env`), otherwise Navidrome may not be able to read new files.
- Navidrome picks up new files on its next scan. Set `ND_SCANSCHEDULE=@every 1m`
  (or trigger a scan) if you want downloads to appear quickly; SunDrome
  retries its library sync for freshly downloaded songs.

## 2. Deploy the downloader

See [`downloader/README.md`](../downloader/README.md). In short:

```bash
cd downloader
cp .env.example .env     # set API_KEY, MUSIC_DIR, PUID, PGID
docker compose up -d
curl -H "X-Api-Key: $API_KEY" -i http://localhost:5000/api/ping   # 204 expected
```

Example of a combined stack with Navidrome:

```yaml
services:
  navidrome:
    image: deluan/navidrome:latest
    ports: ["4533:4533"]
    environment:
      ND_SCANSCHEDULE: "@every 1m"
    volumes:
      - ./navidrome-data:/data
      - path_to_your_music:/music:ro
    restart: unless-stopped

  downloader:
    image: ghcr.io/madagaga/sundrome-downloader:latest
    environment:
      API_KEY: ${API_KEY:?set API_KEY in .env}
    user: "${PUID:-1000}:${PGID:-1000}"
    volumes:
      - path_to_your_music:/music
    ports: ["5000:5000"]
    restart: unless-stopped
```

## 3. Expose both services to your phone

Your phone must reach both services, on the LAN or through a reverse proxy.
When exposed to the internet, **always use HTTPS** (the Subsonic token and the
API key travel in requests). Example with Caddy:

```
music.example.com {
    reverse_proxy navidrome:4533
}
dl.example.com {
    @noauth not header X-Api-Key {env.DOWNLOADER_API_KEY}
    respond @noauth 401

    reverse_proxy downloader:5000
}
```

## 4. Configure SunDrome

1. **Server**: on first launch enter the Navidrome URL, username and password.
2. **Downloader** (optional): *Settings → Downloader*
   - URL: `https://dl.example.com` (or `http://192.168.1.10:5000`)
   - API key: the `API_KEY` from `downloader/.env`
   - Press **Test**: it calls `GET /api/ping` and must succeed.
3. A **Search online** button now appears in the search screen. Selecting a
   result calls `POST /api/download`; when finished the song shows up in your
   library after Navidrome's next scan.

Leave the downloader fields empty to keep the app fully independent from YouTube.

## 5. Security notes

- The API key is the only protection of the downloader. Use a long random value
  (`openssl rand -hex 32`) and HTTPS.
- The web UI at `/` is public but useless without the key.
- Only `youtube.com`, `music.youtube.com` and `youtu.be` URLs are accepted.
- Never commit `.env` files.

## 6. Troubleshooting

| Symptom | Check |
|---|---|
| "Downloader unreachable" snackbar | URL reachable from the phone? HTTPS? `docker logs` for 401s |
| Test button fails with 401 | `API_KEY` in the app differs from `.env` |
| Search returns nothing / errors | yt-dlp outdated: pull/rebuild the image, check the logs |
| Download succeeds but song missing | Folder not shared with Navidrome, wrong permissions, or scan not run yet |
| Library looks empty after an app update | Clear the app data once (the local SQLite schema has no migration) |
