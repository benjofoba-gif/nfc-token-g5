# NFC Token App

NFC Token App est une application mobile Flutter conçue pour créer, transférer et gérer des jetons numériques sécurisés en mode peer-to-peer, en privilégiant les échanges NFC hors ligne tout en offrant des modes de secours Bluetooth/Wi-Fi Direct et QR.

## Présentation

Ce projet implémente une application de gestion de jetons NFC avec :

- Création et stockage local de jetons numériques.
- Transfert de jetons via NFC.
- Authentification sécurisée par PIN et biométrie.
- Stockage chiffré et persistance locale avec SQLite.
- Export en PDF/CSV et partage de fichiers.
- Interface optimisée pour une utilisation mobile avec thèmes clair/sombre.

## Fonctionnalités principales

- **Onboarding et configuration**
  - Première utilisation guidée.
  - Installation d’un PIN et activation de la biométrie.

- **Authentification et sécurité**
  - Authentification locale via PIN et biométrie.
  - Chiffrement AES des données sensibles.
  - Stockage sécurisé des clés et paramètres dans `flutter_secure_storage`.

- **Transferts peer-to-peer**
  - Lecture et écriture NFC via `nfc_manager`.
  - Mode secours avec `nearby_connections` et `wifi_direct_service`.
  - Orchestration des transferts et notifications de réception.

- **Gestion de jetons**
  - Création et suivi des jetons numériques.
  - Historique des transactions et actions de l’utilisateur.
  - Tableaux analytiques et suivi des usages.

- **Export et partage**
  - Export PDF via `pdf`.
  - Export CSV via `csv`.
  - Partage de fichiers avec `share_plus`.

- **Interface et expérience utilisateur**
  - Thèmes clair et sombre.
  - Animations et effets avec `lottie`, `flutter_animate`, `shimmer`.
  - Fonts personnalisées avec `google_fonts`.

## Architecture du projet

### Point d’entrée

- `lib/main.dart`
  - Initialisation des services partagés (`EncryptionService`, `NotificationService`, `NfcService`, `BluetoothService`, `WifiDirectService`).
  - Chargement des préférences de thème et du profil.
  - Configuration des providers avec `provider`.
  - Démarrage de l’application `NfcTokenApp`.

- `lib/app.dart`
  - Construction de `MaterialApp`.
  - Gestion du thème clair/sombre.
  - Route de navigation principale via `_AuthGate`.
  - Écran d’onboarding, installation PIN, verrouillage et écran d’accueil.

### Domaines principaux

- `lib/core`
  - `services/` : services métiers pour NFC, chiffrement, export, notifications, Bluetooth, Wi-Fi Direct et orchestration de transfert.
  - `theme/` : thèmes d’application.
  - `utils/` : utilitaires partagés.

- `lib/providers`
  - `auth_provider.dart` : état et logique d’authentification.
  - `profile_provider.dart` : données utilisateur et préférences.
  - `theme_provider.dart` : gestion du thème.
  - `token_provider.dart` : gestion des jetons et des notifications.
  - `transfer_provider.dart` : gestion des transferts NFC/Bluetooth/Wi-Fi.
  - `history_provider.dart` : historique des actions.
  - `analytics_provider.dart` : suivi analytique interne.

- `lib/screens`
  - `auth/` : écran de configuration et de déverrouillage PIN.
  - `onboarding/` : écran de premier démarrage.
  - `home/` : écran principal et navigation d’application.
  - `transfer/` : flux de réception/envoi.
  - `history/` : historique des transactions.
  - `profile/` : gestion du profil utilisateur.
  - `settings/` : paramètres de l’application.

## Structure des dossiers

- `android/` : configuration Android et build Gradle.
- `ios/` : configuration iOS et projet Xcode.
- `lib/` : code source Flutter.
- `test/` : tests unitaires et de logique.
- `build/` : artefacts de build Flutter.

## Dépendances importantes

- Flutter SDK
- `provider` : gestion d’état
- `nfc_manager` : NFC
- `nearby_connections` : partage peer-to-peer
- `sqflite` + `path` : base SQLite
- `flutter_secure_storage` : stockage sécurisé
- `local_auth` : biométrie
- `encrypt` + `crypto` : chiffrement
- `pdf` : export PDF
- `csv` : export CSV
- `share_plus` : partage de fichiers
- `flutter_local_notifications` : notifications locales
- `mobile_scanner` + `qr_flutter` : QR code

## Configuration requise

- SDK Dart : `^3.11.5`
- Flutter : version compatible avec le SDK Dart 3.11
- Android / iOS : configurés via `android/` et `ios/`

## Installation

1. Ouvrir le projet dans VS Code ou Android Studio.
2. Installer les dépendances :
   ```bash
   flutter pub get
   ```
3. Lancer l’application :
   ```bash
   flutter run
   ```

## Tests

Le projet inclut des tests avec `flutter_test` et `sqflite_common_ffi` pour simuler SQLite en mémoire.

Lancer les tests :

```bash
flutter test
```

## Bonnes pratiques

- Vérifier les permissions NFC, Bluetooth et stockage avant usage.
- S’assurer que le PIN et la biométrie sont correctement configurés avant de limiter l’accès.
- Tester les transferts en conditions réelles NFC + fallback Bluetooth/Wi-Fi Direct.

## Notes

- Le fichier `pubspec.yaml` comporte des dépendances commentées telles que `printing` qui est actuellement désactivée.
- Le projet est prévu pour une utilisation privée (`publish_to: none`).
- Aucun actif externe n’est encore déclaré explicitement dans la section `assets`.

---

### Résumé

Cette application est un prototype complet de gestion de jetons numériques sécurisés, avec une architecture propre basée sur Flutter, `provider`, et des services métiers dédiés à la communication NFC et au chiffrement. Le README couvre l’installation, l’architecture, les fonctionnalités et les dépendances pour faciliter le développement et la maintenance.
