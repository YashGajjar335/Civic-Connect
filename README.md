# Civic Connect

> **Report anonymously. Verify collectively. Resolve transparently.**

**Civic Connect** (`civic_connect`) is a community-powered, map-first geospatial civic incident platform built with Flutter (proposed first pilot: **Surat, Gujarat**). It connects citizens, affected communities, moderators, and responsible service departments through one transparent incident record—helping residents report everyday public infrastructure issues and independently track whether repairs are actually completed.

For the complete product vision, workflows, user roles, and product rules, see [docs/Civic_Connect_Project_Documentation.md](docs/Civic_Connect_Project_Documentation.md).

---

## Core Project Idea

Civic Connect addresses six everyday civic reporting gaps:

1. **Geospatial Discovery:** Display public civic incidents (potholes, garbage accumulation, drainage overflow, water leakage, broken streetlights) on a shared map and accessible list view.
2. **Duplicate-Aware Reporting:** Suggest nearby open incidents in the same category so citizens can support, follow, or attach evidence to an existing case instead of fragmenting complaints.
3. **Hybrid Location & Saved-Area Alerts:** Reach affected residents via optional foreground location or saved area subscriptions (Home, Work, College, or neighbourhood) even when they are away from the area.
4. **Independent Community Verification:** Keep official repair disposal separate from community corroboration (`Observed present`, `Observed absent`, `Unable to verify` / `Fixed — observed`, `Still present — observed`).
5. **Responsible Service Routing:** Route incidents by category and ward/service boundaries toward the responsible department without inventing authority assignments.
6. **Public Anonymity & Safety:** Keep resident identity and home locations private from public maps while maintaining an auditable timeline. Emergency situations are always directed to **112** or official emergency channels.

---

## Current Implementation Status

This repository is under active development. Feature status is tracked honestly below:

### Implemented
- **Design System & Responsive Sizing (`lib/res/`, `flutter_screenutil`):** Color tokens (`ResColors`), typography (`ResTextStyles`), spacing/radii (`ResFonts`), Material 3 `AppTheme.light`, and `ScreenUtilInit` configured with iPhone 16 base dimensions (`393 x 852`).
- **Centralized Validation (`lib/utils/validators/validator.dart`):** `isEmpty`, `isEmail`, `isPassword` (min 8 chars, uppercase, lowercase, digit, special character), `isAadhaar` (required 12-digit format), `isConfirmPassword`, `isName`, `isPhone`, `isNumeric`, and `combine`.
- **Shared UI Components (`lib/widget/`):** `CommonTextField` (unified title, uniform input sizing, and `NOTE:` footer), `CommonButton`, `CommonPermissionDialog`, `CommonLoader`, `CivicBrandLogo`, and `AuthSplitLayout`.
- **Reusable Runtime Permission Handler (`lib/services/app_permission_service.dart`, `lib/widget/view/common_permission_dialog.dart`):** Centralized permission request flow for Location, Camera, Microphone, Photos, and Notifications with platform Settings step guidance, direct App Settings navigation, and resume status re-checking.
- **Explore Map (`lib/screens/auth/explore/`):** Interactive OpenFreeMap (`flutter_map` + `flutter_map_vector_tiles`) map with category marker pins, synchronized horizontal `PageView` preview cards, live geolocation + recenter, place autocomplete + issue search, Filter & Sort sheet, Map layers (`Standard`, `Simple`, `Night`), and Nearby Issues list/detail views.
- **Dashboard Tabs (`Saved`, `Alerts`, `Profile`) & Report Issue Flow (`lib/screens/auth/`):** Bottom-nav pill & unread dot indicators (`HomeScreen`), `SavedScreen` alert locations + followed issues, `AlertsScreen` unread inbox + filters, `ProfileScreen` resident card & permission controls, and two-step `ReportScreen` (OpenFreeMap location picker + category/details + camera photo capture with reusable permission handling).
- **Networking (`lib/utils/api/`):** Cross-platform `ApiBaseHelper` (`package:http`), `ApiConst`, `ApiResponse`, and `sealed class ApiException` mapping HTTP `400..504`, timeouts, format errors, and network failures.
- **Authentication Screens (`lib/screens/non_auth/`):**
  - `LoginScreen` (`LoginCubit` + `LoginRepo`): Email and required non-empty password validation, error snackbar feedback, and standard route stack navigation.
  - `RegisterScreen` (`RegisterCubit` + `RegisterRepo`): Keyboard-responsive scrollable sign-up form with Full name, Email, Password, Confirm password, and 12-digit Aadhaar verification fields, opening the OTP verification bottom sheet (`OtpVerificationSheet` with `pinput`) on submit.
  - `OtpVerificationSheet` (`OtpVerificationCubit` + `OtpVerificationRepo` + `OtpTimerStore`): Reusable bottom sheet for Sign Up and Forgot Password using `pinput` individual boxes, Resend OTP between the input area and Verify OTP button, and a timestamp-persisted 30-second countdown across app background/restart.
  - `ChangePasswordSheet` (`ChangePasswordCubit` + `ChangePasswordRepo`): Bottom sheet after Forgot Password OTP verification for setting and confirming a new password before returning to Sign In.
- **Firebase, Telemetry & Distribution:**
  - Configured Firebase (`civicconnect-160f5`) for Android, iOS, and Web via FlutterFire CLI (`lib/firebase_options.dart`).
  - `AppTelemetry` (`lib/services/app_telemetry.dart`) integrating **Firebase Analytics** (`FirebaseAnalyticsObserver`, screen views, custom events, user IDs) and **Firebase Crashlytics** (`FlutterError.onError`, `PlatformDispatcher.instance.onError`, `recordError`, breadcrumbs).
  - **Microsoft Clarity** (`clarity_flutter`) initialized in `lib/main.dart`.
  - Android release APK distribution script (`distribute.sh`) targeting Firebase App Distribution group `DoomCoders` (`doomcoders`).

### Partially Implemented
- **Home Shell (`lib/screens/auth/home/`):** Authenticated landing shell (`HomeScreen`, `HomeCubit`, `HomeRepo`) displaying the active resident session and `Sign out`.
- **API Base URL (`lib/utils/api/api_const.dart`):** Defaults to `https://api.example.com/v1` (override via `--dart-define=BASE_URL=...`) pending live backend deployment.

### Planned
- **P0 Citizen & Demo Workflows:** Public incident map and accessible list view, duplicate-aware report creation with manual pin placement, supporting/following incidents, saved-area subscriptions, in-app notification inbox, community observations/repair checks, simulated officer workflow, and moderation controls.
- **Infrastructure:** Persistent auth token storage (`lib/services/`) and remaining shared widgets (`CommonDialog`, `CommonDivider`, `CommonEmptyView`).
- **P1/P2 Pilot & Expansion:** Ward pilot workflows, validated service-area polygons, authorized municipal portal interoperability, multilingual support (Gujarati, Hindi, English), and historical heatmaps.

---

## Architecture & Tech Stack

- **Flutter / Dart:** Flutter `3.44.4` (stable), Dart `^3.12.2`
- **Architecture:** Screen-oriented BLoC/Cubit layers (`UI -> Cubit/BLoC -> Screen Repo -> ApiBaseHelper`)
- **Packages:** `flutter_bloc`, `equatable`, `http`, `flutter_screenutil`, `pinput`, `shared_preferences`, `flutter_map`, `flutter_map_vector_tiles`, `latlong2`, `geolocator`, `permission_handler`, `image_picker`, `firebase_core`, `firebase_analytics`, `firebase_crashlytics`, `clarity_flutter`, `cupertino_icons`; Dev: `flutter_test`, `flutter_lints`, `bloc_test`

```text
lib/
  main.dart                # Firebase, Crashlytics, Clarity, and ScreenUtilInit bootstrap
  firebase_options.dart    # FlutterFire generated options (Android, iOS, Web)
  res/                     # Colors, typography, spacing, and Material 3 theme
  screens/
    auth/home/             # Authenticated landing shell
    non_auth/login/        # Login screen, LoginCubit, LoginRepo
    non_auth/register/     # Sign Up screen, RegisterCubit, RegisterRepo
  services/                # Centralized Analytics & Crashlytics facade (AppTelemetry)
  utils/
    api/                   # ApiBaseHelper, ApiConst, ApiResponse, ApiExceptions
    validators/            # Centralized form validation rules
    app_routes.dart        # Route generator and dependency wiring
    constant.dart          # Design dimensions and app constants
  widget/
    ui/                    # AuthSplitLayout, CivicBrandLogo, CommonLoader
    view/                  # CommonTextField, CommonButton
```

---

## Getting Started

### Prerequisites
- Flutter SDK `3.44.4` (`dart ^3.12.2`)
- Firebase CLI & FlutterFire CLI (for regenerating `firebase_options.dart` or distributing builds)

### Run Locally
```bash
flutter pub get
flutter run --dart-define=BASE_URL=https://your-api-url/v1
```

### Format, Analyze & Test
```bash
dart format .
flutter analyze
flutter test
```

### Distribute Android Release APK
```bash
./distribute.sh "Release notes for testers"
```
This runs `flutter clean`, `flutter pub get`, `flutter build apk --release`, and uploads `build/app/outputs/flutter-apk/app-release.apk` to the `DoomCoders` tester group via Firebase App Distribution.

---

## Project Documentation (`docs/`)

- [Civic_Connect_Project_Documentation.md](docs/Civic_Connect_Project_Documentation.md) — Full product concept, user roles, incident lifecycle, and MVP scope
- [PROJECT_OVERVIEW.md](docs/PROJECT_OVERVIEW.md) — Project identity, stack, and status summary
- [ARCHITECTURE.md](docs/ARCHITECTURE.md) — Screen-oriented BLoC/Cubit architecture and boundaries
- [FEATURES.md](docs/FEATURES.md) — Implemented, partially implemented, and planned feature tracking
- [SCREEN_DOCUMENTATION.md](docs/SCREEN_DOCUMENTATION.md) — Screen inventory and behavior
- [API_DOCUMENTATION.md](docs/API_DOCUMENTATION.md) — Networking architecture and endpoint status
- [CODING_CONVENTIONS.md](docs/CODING_CONVENTIONS.md) — Dart/Flutter conventions and telemetry standards
- [UI_GUIDELINES.md](docs/UI_GUIDELINES.md) — Widget reuse, `flutter_screenutil`, and overflow-prevention rules
- [DECISIONS.md](docs/DECISIONS.md) — Architecture Decision Records (ADRs)
