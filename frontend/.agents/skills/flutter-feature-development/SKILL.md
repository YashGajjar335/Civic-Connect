---
name: flutter-feature-development
description: Scaffold and implement end-to-end screen-based features in AGY (civic_connect) under lib/screens/auth/ or lib/screens/non_auth/. Use when building a new screen, wiring repo -> bloc/cubit -> UI, adding routes, or updating feature documentation.
---

# Flutter Feature Development

Follow the project-wide architecture in [GEMINI.md](../../../GEMINI.md). Use this skill to build complete screens cleanly within the screen-oriented architecture.

## When to Use

- Creating a new authenticated (`lib/screens/auth/<screen>/`) or unauthenticated (`lib/screens/non_auth/<screen>/`) screen.
- Wiring a screen's repository, BLoC/Cubit, UI, route registration, and tests end-to-end.

## Development Workflow

1. Confirm whether the screen belongs in `lib/screens/auth/<screen>/` or `lib/screens/non_auth/<screen>/`.
2. Inspect `lib/widget/view/`, `lib/widget/ui/`, `lib/res/`, `lib/utils/api/api_const.dart`, and `lib/utils/validators/validator.dart` before creating anything new.
3. Scaffold the screen folder:
   - `repo/<screen>_repo.dart`
   - `bloc/<screen>_bloc.dart` (or `<screen>_cubit.dart`) + state (and event if BLoC)
   - `widgets/` (only for complex/stateful screen-specific widgets)
   - `<screen>.dart`
4. Implement the repository calling `ApiBaseHelper` (see `flutter-api-integration`).
5. Implement the Cubit/Bloc consuming the repository (see `flutter-bloc-cubit`).
6. Build the UI using shared `CommonTextField`, `CommonButton`, `CommonLoader`, and local helper functions for small repeated containers (see `flutter-ui-ux`).
7. Register the route in `lib/utils/app_routes.dart` (once created).
8. Add unit + widget tests (see `flutter-testing`).
9. Update `docs/SCREEN_DOCUMENTATION.md`, `docs/FEATURES.md`, and `docs/API_DOCUMENTATION.md` if endpoints changed.

## Architecture Rules

- Every screen owns its own repository and its own BLoC/Cubit.
- Keep screen-specific widgets inside `<screen>/widgets/`.
- Do not introduce Clean Architecture `domain/usecases` layers or cross-screen imports of private internals.
- Reuse `lib/utils/validators/validator.dart` and `lib/utils/api/api_base_helper.dart`.

## Coding Conventions

- Keep `<screen>.dart` focused on layout composition, `BlocProvider`, `BlocListener`, and `BlocBuilder`.
- Prefer constructor injection of `<Screen>Repo` into `<Screen>Cubit`/`<Screen>Bloc` so tests can pass a fake repository.

## Good and Bad Examples

**Good — Feature folder layout:**

```text
lib/screens/non_auth/login/
├── bloc/
│   ├── login_cubit.dart
│   └── login_state.dart
├── repo/
│   └── login_repo.dart
├── widgets/
│   └── login_header.dart
└── login.dart
```

**Bad — Scattering a single screen across global layers:**

```text
// WRONG: Over-engineered global layer split for a single screen
lib/domain/usecases/login_usecase.dart
lib/data/datasources/login_remote_datasource.dart
lib/presentation/pages/login_page.dart
```

## Testing Requirements

- Repository unit tests (success + error mapping).
- BLoC/Cubit state transition tests.
- Screen widget test verifying rendered states and interactions.

## Verification Checklist

- [ ] Screen placed under `auth/` or `non_auth/` correctly.
- [ ] Existing common widgets and validators reused.
- [ ] Tests added and passing (`flutter test`).
- [ ] `dart format .` and `flutter analyze` pass with zero issues.
- [ ] Relevant `docs/*.md` files updated to reflect verified implementation status.
