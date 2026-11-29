# Codex Catalogue

A fictional lore archive and memory-transcription platform built with Flutter, Riverpod, and Firebase.

## Features

- **Grand Archive**: Browse catalogued entries across four divisions — **Artifacts**, **Realms**, **Groups of Interest**, and **Entities** — with search, sorting, anomaly class filtering, and dynamic historical era filters.
- **Truth Gate & Ritual Authentication**: Guests can browse titles and summaries, while reading full dossiers requires receiving *The Mark of Codex Catalogue* via custom GPU-cached ritual transitions.
- **Clairvoyance Studio (Transcribe)**: Single-page dossier composer with reorderable sections, custom era input, local draft auto-save, image staging, and inline `CodexMarkup` (`[font=...]`, `[size=...]`, stacked `[fx=glow,shake,glitch,whisper,redacted]`, and cross-log `[link=...]` hyperlinks).
- **Personal Vault**: Bookmark artifacts (`★`) and cache transcripts + relic illustrations (`⇩`) for offline reading.
- **Sanctum & Puppeteer's Council**: Manage Seeker rank/Truth Points, switch themes (**Dark**, **Light**, **Papyrus**), configure GitHub relic image storage, and review/canonize pending submissions with 4-digit artifact codes (`Artifact [0417]`).

## Tech Stack

- **Framework**: Flutter 3.x / Dart 3.x
- **State Management**: `flutter_riverpod`
- **Backend**: Firebase Auth & Cloud Firestore (with offline seed fallbacks)
- **Asset Storage**: GitHub Contents API (`flutter_secure_storage` + `http`)
- **Local Persistence**: `shared_preferences` & `path_provider`

## Getting Started

1. **Install dependencies**:
   ```bash
   flutter pub get
   ```
2. **Run the app**:
   ```bash
   flutter run
   ```
3. **Run tests**:
   ```bash
   flutter test
   ```

## Project Structure

```text
lib/
├── core/         # CodexMarkup parser, startup preloader, theme & tokens
├── features/     # Archive, Auth, Council, Landing, Reader, Sanctum, Transcribe, Vault
├── models/       # AppUser, Artifact, LoreConfig, LoreEntry
├── providers/    # Riverpod state & stream providers
├── services/     # Auth, Firestore, GitHub image commit, local Vault storage
├── widgets/      # Ambient shell, shared components, rich text, floating runes
└── main.dart     # App entry point & responsive navigation shell
```
