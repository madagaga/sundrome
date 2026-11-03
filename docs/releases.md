# Releases

One Git tag releases both components under the same version.

```bash
git tag v1.1.0
git push origin v1.1.0
```

The [`release.yml`](../.github/workflows/release.yml) workflow then:

1. Builds split-per-ABI release APKs (`--build-name` from the tag,
   `--build-number` from the workflow run number so it always increases).
2. Builds and pushes `ghcr.io/<owner>/sundrome-downloader:<version>` and
   `:latest` (linux/amd64 and linux/arm64).
3. Creates a GitHub release with the APKs attached and generated notes.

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
- **App**: download the new APK from the release page and install it. An
  in-app update check can later query
  `https://api.github.com/repos/<owner>/<repo>/releases/latest`, compare
  `tag_name` with the installed version and link to the matching
  `sundrome-<tag>-<abi>.apk` asset; the asset naming above is stable for that
  purpose.

## Before the first public release

- Check that the image name `ghcr.io/madagaga/sundrome-downloader` in `downloader/docker-compose.yml` and `docs/federation.md` matches the repository owner.
- Make the GHCR package public (*Packages → sundrome-downloader → Package
  settings*) so `docker compose pull` works without login.
