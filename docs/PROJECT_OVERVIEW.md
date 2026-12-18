# Project Overview

## Identity

- **Project Name:** AGY
- **Package Name (`pubspec.yaml`):** `civic_connect`
- **Description (`pubspec.yaml`):** `"A new Flutter project."`
- **Version:** `1.0.0+1`
- **Publish Mode:** Private (`publish_to: 'none'`)

## Technology Stack

| Component | Verified Version / Status | Source |
|---|---|---|
| Flutter SDK | `3.44.4` (stable) | `flutter --version` |
| Dart SDK | `3.12.2` (`sdk: ^3.12.2`) | `pubspec.yaml`, `dart --version` |
| Material Design | Enabled (`uses-material-design: true`) | `pubspec.yaml` |
| `cupertino_icons` | `^1.0.8` | `pubspec.yaml` |
| `flutter_lints` | `^6.0.0` | `pubspec.yaml`, `analysis_options.yaml` |
| State Management (`flutter_bloc`, `equatable`) | `^9.1.2` / `^3.0.0` (**Installed**) | `pubspec.yaml` |
| BLoC Testing (`bloc_test`) | `^10.0.1` (dev dependency, **Installed**) | `pubspec.yaml` |
| Networking (`http`) | `^1.7.0` via `ApiBaseHelper` (cross-platform, **Installed**) | `pubspec.yaml`, `lib/utils/api/api_base_helper.dart` |
| Target Platforms Scaffolded | Android, iOS, Linux, macOS, Web, Windows | Project root directories, `.metadata` |

## Current Status Summary

- **Implemented:**
  - Prototype-aligned design tokens and Material 3 theme (`lib/res/`).
  - Application routing (`lib/utils/app_routes.dart`), constants (`lib/utils/constant.dart`), and logger (`lib/utils/app_logger.dart`).
  - Centralized validation utility (`lib/utils/validators/validator.dart`).
  - Reusable UI components (`CommonTextField`, `CommonButton`, `CommonLoader`, `CivicBrandLogo`, `AuthSplitLayout`).
  - Centralized cross-platform HTTP/API helper (`package:http`), constants, response wrapper, and typed exceptions (`lib/utils/api/`).
  - Screen-oriented `LoginScreen`, `RegisterScreen` (`lib/screens/non_auth/`), and `HomeScreen` shell (`lib/screens/auth/home/`).
  - Unit, BLoC, repository, and widget tests (`test/`).
  - Git repository initialized (`git init`) with Flutter `.gitignore`.
  - Android `INTERNET` permission configured in `android/app/src/main/AndroidManifest.xml`.
  - Antigravity-native AI context, rules, and skills setup (`GEMINI.md`, `.agents/rules/`, `.agents/skills/`, `docs/`).
- **Planned / Not Yet Implemented:**
  - Registration, Explore/Map, Report Issue, Saved Places, Notifications, and Profile screens.
  - Remaining common widgets (`CommonDialog`, `CommonDivider`, `CommonEmptyView`) and token storage service (`lib/services/`).
- **Unknown:**
  - Production backend API base URL, authentication contract, and domain data schemas.

## Maintenance Rule

Update this file whenever dependencies, supported platforms, or overall project capabilities change.
