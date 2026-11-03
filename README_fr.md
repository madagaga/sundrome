# SunDrome
[English](README.md) · **Français**

Une installation musicale chaleureuse et auto-hébergée, composée de trois éléments indépendants :

| Élément | Rôle | Où |
|---|---|---|
| **Navidrome** (ou tout serveur compatible Subsonic) | Possède et diffuse votre bibliothèque musicale | [navidrome.org](https://www.navidrome.org/) |
| **SunDrome** | Client Android (Flutter) qui lit la musique depuis votre serveur Subsonic | [`music_client/`](music_client) |
| **SunDrome Downloader** *(optionnel)* | Petit service Go qui recherche sur YouTube et télécharge l'audio dans le dossier musique de Navidrome avec `yt-dlp` | [`downloader/`](downloader) |

```
┌──────────────┐  API Subsonic   ┌───────────┐
│   SunDrome   │ ───────────────▶│ Navidrome │──┐ scanne
│  (Android)   │                 └───────────┘  ▼
│              │  X-Api-Key      ┌────────────┐  ┌──────────────┐
│              │ ───────────────▶│ Downloader │─▶│ dossier      │
└──────────────┘  recherche/dl   └────────────┘  │ musique      │
                                                 └──────────────┘
```

L'application ne contient ni identifiants YouTube ni logique de téléchargement.
Tout ce qui touche à YouTube vit dans le downloader, que vous hébergez vous-même.
L'application ne le contacte que si vous renseignez son URL et sa clé API dans
**Réglages → Downloader**.

## Démarrage rapide

1. Installez Navidrome sur un serveur (voir sa documentation).
2. *(Optionnel)* Déployez le downloader à côté : [`downloader/README.md`](downloader/README.md).
3. Installez l'APK de la [dernière release](https://github.com/madagaga/sundrome/releases/latest).
4. Reliez le tout : **[`docs/federation.md`](docs/federation.md)** (en anglais).

## Documentation

- [`docs/federation.md`](docs/federation.md) : installation de bout en bout, liaison des trois éléments, reverse proxy, sécurité.
- [`docs/releases.md`](docs/releases.md) : versions, signature, workflow de release, mises à jour.
- [`downloader/README.md`](downloader/README.md) : API, configuration et déploiement du downloader.
- [`music_client/README_fr.md`](music_client/README_fr.md) : fonctionnalités et développement de l'application.

## Organisation du dépôt

```
.github/workflows/   CI (analyze, test, vet) et release déclenchée par un tag
docs/                Documentation transverse
downloader/          Service Go + Dockerfile + docker-compose.yml
music_client/        Application Flutter (SunDrome)
```

## Licence

MIT. SunDrome n'est affilié ni à Navidrome ni à YouTube. Ne téléchargez que
du contenu que vous avez le droit de télécharger.
