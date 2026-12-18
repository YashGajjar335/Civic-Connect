# Database & Local Storage Schema

## Current Status

- **Implemented:** None. No local database (`sqflite`, `drift`, `hive`, `isar`, `shared_preferences`, `flutter_secure_storage`) is installed or configured in `pubspec.yaml`.
- **Unknown:** Backend database schema and local offline persistence requirements have not yet been defined in this repository.

## Planned Storage Layers

When persistence or auth token storage is introduced:
1. Place storage wrappers in `lib/services/` (for example, `lib/services/token_storage_service.dart`).
2. Wire `ApiBaseHelper.tokenProvider` to read the persisted auth token without coupling repositories to storage plugins directly.
3. Document every table, box, key, and migration here upon implementation.
