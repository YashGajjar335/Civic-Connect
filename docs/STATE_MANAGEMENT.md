# State Management

## Policy

AGY uses **BLoC / Cubit (`flutter_bloc`)** scoped per screen:

- **Cubit (Default):** Use for straightforward async requests, form submissions, filters, toggles, and CRUD screens.
- **Bloc:** Use only when event-driven complexity justifies it (search debouncing, event concurrency transformers, multi-source event streams).
- **Disallowed Without Approval:** `GetX`, `Riverpod`, `Provider`, and business logic in `StatefulWidget.setState`.

## Current Verification Status

- **Implemented:** `flutter_bloc: ^9.1.2`, `equatable: ^3.0.0`, and `bloc_test: ^10.0.1` (dev) are installed in `pubspec.yaml`; `LoginCubit` (`lib/screens/non_auth/login/bloc/`), `RegisterCubit` (`lib/screens/non_auth/register/bloc/`), and `HomeCubit` (`lib/screens/auth/home/bloc/`) are implemented and tested.
- **Planned:** Add per-screen `bloc/` folders for upcoming screens (Registration, Explore, Report Issue, Profile) under `lib/screens/auth/` and `lib/screens/non_auth/`.

## State Design Guidelines

- Always model explicit `Initial`, `Loading`, `Success`, and `Failure` states (prefer Dart 3 `sealed class` hierarchies with exhaustive `switch`).
- Guard async emissions with `if (!isClosed) emit(...)`.
- Never inject `BuildContext` or call `ApiBaseHelper` directly inside a `Cubit` or `Bloc`.
