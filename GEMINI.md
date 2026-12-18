# GEMINI.md — AGY (`civic_connect`) Antigravity Project Instructions

This is the canonical Antigravity workspace instruction file for **AGY** (package name in `pubspec.yaml`: `civic_connect`).

## 1. Project Identity & Toolchain

- **Project Name:** AGY (`civic_connect` in `pubspec.yaml`)
- **Verified SDK Versions:** Flutter `3.44.4` (stable), Dart `3.12.2` (`sdk: ^3.12.2`)
- **Current Dependencies:** `flutter` SDK, `cupertino_icons: ^1.0.8`, `flutter_bloc: ^9.1.2`, `equatable: ^3.0.0`, `http: ^1.7.0`, `firebase_core: ^5.3.0`, `firebase_analytics: ^13.2.0`, `firebase_crashlytics: ^6.2.0`, `clarity_flutter: ^1.10.1`, `flutter_screenutil: ^5.9.3`, `pinput: ^6.0.0`, `shared_preferences: ^2.5.6`; Dev: `flutter_test`, `flutter_lints: ^6.0.0`, `bloc_test: ^10.0.1`
- **Constraint:** Do **not** add or upgrade `pubspec.yaml` dependencies, refactor untouched screens, or change existing functionality without explicit user approval.
- **Imports:** Always use full `package:civic_connect/...` imports across all screens and Dart files (never relative `../` or local imports).

## 2. Core Engineering Mandates

Detailed project rules are organized under `.agents/rules/`:

- [flutter_architecture.md](.agents/rules/flutter_architecture.md) — Screen-oriented feature structure and strict layer boundaries (`UI -> BLoC/Cubit -> Repo -> ApiBaseHelper`).
- [bloc_cubit_rules.md](.agents/rules/bloc_cubit_rules.md) — Screen-owned `Cubit` vs `Bloc` rules, state modeling, and `setState` restrictions.
- [ui_guidelines.md](.agents/rules/ui_guidelines.md) — Widget reuse, local helper functions, no trivial wrapper classes, and `CommonTextField`/`Validator` reuse.
- [api_standards.md](.agents/rules/api_standards.md) — Centralized `ApiBaseHelper`, `ApiConst`, `ApiResponse`, and `ApiException` error handling.

## 3. Available Antigravity Skills

Workspace skills live in `.agents/skills/` and load on demand:

- `flutter-bloc-cubit`
- `flutter-feature-development`
- `flutter-ui-ux`
- `flutter-api-integration`
- `flutter-forms-validation`
- `flutter-testing`
- `flutter-code-review`
- `flutter-performance`
- `flutter-dart-best-practices`

## 4. Testing, Documentation & Verification

- Mirror `lib/` paths under `test/` with `_test.dart` suffixes; prefer offline deterministic tests (local `HttpServer` or fake repositories).
- Keep `docs/*.md` updated whenever screens, features, APIs, or architectural decisions change. Clearly label **Implemented**, **Partially Implemented**, **Planned**, and **Unknown** items; never claim unverified features or tests.
- Before completing any code change, run and verify:
  1. `dart format .`
  2. `flutter analyze`
  3. `flutter test`
