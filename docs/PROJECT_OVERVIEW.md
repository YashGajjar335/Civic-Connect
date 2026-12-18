# Project Overview

## Identity

- **Project Name:** Civic Connect (Antigravity workspace: AGY)
- **Package Name (`pubspec.yaml`):** `civic_connect`
- **Concept:** Community-powered geospatial civic incident platform (proposed first pilot: **Surat, Gujarat**) — *"Report anonymously. Verify collectively. Resolve transparently."*
- **Concept Specification:** [Civic_Connect_Project_Documentation.md](Civic_Connect_Project_Documentation.md)
- **Version:** `1.0.0+1`
- **Publish Mode:** Private (`publish_to: 'none'`)

## Technology Stack

| Component | Verified Version / Status | Source |
|---|---|---|
| Flutter SDK | `3.44.4` (stable) | `flutter --version` |
| Dart SDK | `3.12.2` (`sdk: ^3.12.2`) | `pubspec.yaml`, `dart --version` |
| Material Design | Enabled (`uses-material-design: true`) | `pubspec.yaml` |
| `cupertino_icons` | `^1.0.8` | `pubspec.yaml` |
| State Management (`flutter_bloc`, `equatable`) | `^9.1.2` / `^3.0.0` (**Installed**) | `pubspec.yaml` |
| BLoC Testing (`bloc_test`) | `^10.0.1` (dev dependency, **Installed**) | `pubspec.yaml` |
| Networking (`http`) | `^1.7.0` via `ApiBaseHelper` (cross-platform, **Installed**) | `pubspec.yaml`, `lib/utils/api/api_base_helper.dart` |
| Responsive Sizing (`flutter_screenutil`) | `^5.9.3` (`393 x 852` iPhone 16 base) | `pubspec.yaml`, `lib/main.dart` |
| Firebase (`firebase_core`, `firebase_analytics`, `firebase_crashlytics`) | `^5.3.0` / `^13.2.0` / `^6.2.0` (**Configured**) | `pubspec.yaml`, `lib/firebase_options.dart`, `lib/services/app_telemetry.dart` |
| Session Analytics (`clarity_flutter`) | `^1.10.1` (**Configured**) | `pubspec.yaml`, `lib/main.dart` |
| OTP UI & Timer Persistence (`pinput`, `shared_preferences`) | `^6.0.0` / `^2.5.6` (**Installed**) | `pubspec.yaml`, `lib/screens/non_auth/otp_verification/`, `lib/services/otp_timer_store.dart` |
| Target Platforms Scaffolded | Android, iOS, Linux, macOS, Web, Windows | Project root directories, `.metadata` |

## Current Status Summary

- **Implemented:**
  - Design tokens and Material 3 theme (`lib/res/`) with `flutter_screenutil` (`393 x 852`) scaling.
  - Application routing (`lib/utils/app_routes.dart`), constants (`lib/utils/constant.dart`), and logger (`lib/utils/app_logger.dart`).
  - Centralized validation utility (`lib/utils/validators/validator.dart`) including `isPassword`, `isAadhaar`, and `isConfirmPassword`.
  - Reusable UI components (`CommonTextField` with built-in `title` and `NOTE:`, `CommonButton`, `CommonLoader`, `CivicBrandLogo`, `AuthSplitLayout`).
  - Centralized cross-platform HTTP/API helper (`package:http`), constants, response wrapper, and typed exceptions (`lib/utils/api/`).
  - Screen-oriented `LoginScreen`, `RegisterScreen` (`lib/screens/non_auth/`), and `HomeScreen` shell (`lib/screens/auth/home/`).
  - Firebase Analytics, Crashlytics (`AppTelemetry` in `lib/services/app_telemetry.dart`), Microsoft Clarity, and Android Firebase App Distribution script (`distribute.sh`).
  - Unit, BLoC, repository, telemetry, and widget tests (`test/`).
- **Planned / Not Yet Implemented:**
  - Explore/Map & List view, Duplicate-aware Report Incident flow, Saved Places, In-app Notifications, Community Verification/Closure Review, Simulated Officer Dashboard, Moderation & Profile screens.
  - Remaining common widgets (`CommonDialog`, `CommonDivider`, `CommonEmptyView`) and token storage service (`lib/services/`).
- **Unknown:**
  - Production backend API base URL, authentication contract, and municipal integration schemas.

## Maintenance Rule

Update this file whenever dependencies, supported platforms, or overall project capabilities change.
