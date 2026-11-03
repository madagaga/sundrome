# SunDrome
[English](README.md) · **Français**

> Votre collection musicale. Chaleureuse, locale, et entièrement sous votre contrôle.

SunDrome est un client mobile pour [Navidrome](https://www.navidrome.org/), le serveur de streaming musical open-source. L'application vous donne accès à toute votre bibliothèque depuis votre téléphone, avec une interface pensée pour les amoureux de la musique — et sans abonnement, sans tracking, sans cloud tiers.

---

## Fonctionnalités

- **Lecture en arrière-plan** — contrôles sur l'écran de verrouillage et dans les notifications
- **Cache local** — synchronisation de la bibliothèque via SQLite pour une navigation rapide
- **Synchronisation différentielle** — au lancement, seules les nouveautés sont récupérées
- **Recherche** — instantanée dans votre bibliothèque locale, et sur YouTube via le downloader (optionnel)
- **Téléchargement** *(optionnel)* — ajoutez des morceaux YouTube dans Navidrome via le [downloader](../downloader)
- **Mix automatique** — un algorithme analyse vos habitudes d'écoute (récence, appétence, redécouverte) pour générer une playlist personnalisée
- **Playlists** — création, édition, synchronisation avec le serveur

---

## Prérequis

Un serveur compatible **Subsonic API** accessible depuis votre téléphone (local ou exposé via reverse proxy). SunDrome est compatible avec :

- [Navidrome](https://www.navidrome.org/) — recommandé, léger et moderne
- [Airsonic](https://airsonic.github.io/) — fork open-source de Subsonic
- [Subsonic](http://www.subsonic.org/) — le serveur original

Si vous n'avez pas encore de serveur, référez-vous à la documentation de Navidrome pour l'installation.

---

## Installation

1. Clonez le dépôt (le code de l’application est dans `music_client/`) ou téléchargez l’APK depuis les [releases](https://github.com/madagaga/sundrome/releases/latest)
2. Installez les dépendances Flutter : `flutter pub get`
3. Lancez sur Android : `flutter run`

Pour un APK de distribution :
```bash
flutter build apk --release --split-per-abi \
  --obfuscate --split-debug-info=build/debug-info
```

---

## Configuration

Au premier lancement, renseignez :
- **URL du serveur** Navidrome (ex. `http://navidrome.home.lan`)
- **Identifiant** et **mot de passe**


---

## Téléchargements automatisés

SunDrome permet de rechercher des morceaux sur YouTube Music et de les ajouter directement à votre bibliothèque Navidrome depuis l'application.

Cette fonctionnalité repose sur le [downloader](../downloader) auto-hébergé (basé sur yt-dlp), qui dépose les fichiers dans le dossier surveillé par Navidrome. Il est **optionnel** : renseignez son URL et sa clé API dans *Réglages → Downloader*. Aucune clé ni logique YouTube n’est embarquée dans l’application. Mise en place complète : [`docs/federation.md`](../docs/federation.md).

---

## Stack technique

| Composant | Technologie |
|---|---|
| Framework | Flutter / Dart |
| État | GetX |
| Audio | just_audio + audio_service |
| Cache | SQLite (sqflite) |
| Images | CachedNetworkImage |
| Typographie | Google Fonts (Fraunces, JetBrains Mono, Inter) |
| API serveur | Subsonic API (compatible Navidrome) |

---

## Design

SunDrome adopte une esthétique **"Sun Faded"** — papier chaud, typographie serif italique, palette sienna et moutarde. Un antidote aux interfaces sombres et néon saturées des grandes plateformes de streaming.

---

## Roadmap

- [ ] Paroles
- [ ] Égaliseur
- [ ] Support iOS
- [ ] Thème sombre (palette "Tape Deck")

---

## Licence

MIT — faites-en ce que vous voulez.

---

*SunDrome n'est pas affilié à Navidrome ou YouTube.*
