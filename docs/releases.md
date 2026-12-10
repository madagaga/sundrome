# Releases

The app and the downloader are released independently, each with its own tag.

**App** — tag `v<version>`:

```bash
git tag v1.1.0
git push origin v1.1.0
```

[`release.yml`](../.github/workflows/release.yml) builds split-per-ABI release
APKs (`--build-name` from the tag, `--build-number` from the workflow run
number so it always increases) and creates a GitHub release with them attached
and generated notes. The in-app update check reads this release.

**Downloader** — tag `downloader-v<version>`, only when it changed:

```bash
git tag downloader-v1.1.0
git push origin downloader-v1.1.0
```

[`downloader-release.yml`](../.github/workflows/downloader-release.yml) builds
and pushes `ghcr.io/<owner>/sundrome-downloader:<version>` and `:latest`
(linux/amd64 and linux/arm64). No GitHub release is created, so it never
shows up as an app update.

[`ci.yml`](../.github/workflows/ci.yml) runs `flutter analyze` / `flutter test`
and `go vet` / `go build` on every push and pull request.

## One-time setup: signing key

Android only installs an update over an app signed with the **same key**.
Without the secrets below, release APKs are debug-signed and users will have
to uninstall before updating.

```bash
keytool -genkey -v -keystore release.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias sundrome
base64 -w0 release.jks     # value for ANDROID_KEYSTORE_BASE64
```

Add these repository secrets (*Settings → Secrets and variables → Actions*):

| Secret | Content |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | base64 of `release.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_ALIAS` | `sundrome` |
| `ANDROID_KEY_PASSWORD` | key password |

Keep a backup of `release.jks`: losing it means losing the ability to update
existing installs. For local signed builds, put the same values in
`music_client/android/key.properties` (git-ignored, `storeFile` relative to
`music_client/android/`).

## Updating

- **Downloader**: `docker compose pull && docker compose up -d`. Pull
  regularly: yt-dlp needs frequent updates to keep working.
- **App**: at startup the app queries
  `https://api.github.com/repos/madagaga/sundrome/releases/latest`, compares
  `tag_name` with the installed version and offers to open the release page,
  where the user downloads and installs the APK.

## Before the first public release

- Check that the image name `ghcr.io/madagaga/sundrome-downloader` in `downloader/docker-compose.yml` and `docs/federation.md` matches the repository owner.
- Make the GHCR package public (*Packages → sundrome-downloader → Package
  settings*) so `docker compose pull` works without login.
