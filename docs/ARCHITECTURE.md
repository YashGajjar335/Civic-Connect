# Architecture

## Architectural Style

AGY (`civic_connect`) follows a **feature-based, screen-oriented BLoC/Cubit architecture** with centralized shared utilities and UI primitives.

```text
Screen UI (<screen>.dart + widgets/)
   │  dispatches events / calls cubit methods
   ▼
Screen State Manager (bloc/<screen>_bloc.dart or <screen>_cubit.dart)
   │  calls feature data methods
   ▼
Screen Repository (repo/<screen>_repo.dart)
   │  executes HTTP operations
   ▼
Centralized API Layer (lib/utils/api/api_base_helper.dart)
```

## Core Rules

1. **Screen Ownership:** Every screen under `lib/screens/auth/` or `lib/screens/non_auth/` owns its own `bloc/` (or `cubit/`), `repo/`, and optional `widgets/` folder.
2. **Cubit vs. Bloc:**
   - Use `Cubit` for straightforward async loads, form submissions, and CRUD flows.
   - Use `Bloc` when event-driven complexity (debouncing, concurrency transformers, multiple event streams) justifies it.
3. **Strict Layer Boundaries:**
   - UI widgets must never invoke API calls or hold business logic in `setState`.
   - BLoCs/Cubits must never perform HTTP requests directly; they delegate to their screen repository.
   - Repositories must call `ApiBaseHelper` instead of instantiating raw HTTP clients.
4. **Simplicity Over Ceremony:** Do not introduce unnecessary Clean Architecture layers (`domain/usecases`), global state bloat, or unapproved packages (`GetX`, `Riverpod`, `Provider`).

## Current Implementation Reality

- **Implemented:** `flutter_bloc`, `equatable`, `http`, and `bloc_test` dependencies in `pubspec.yaml`; prototype design tokens (`lib/res/`); routing and constants (`lib/utils/app_routes.dart`, `lib/utils/constant.dart`, `lib/utils/app_logger.dart`); shared cross-platform API infrastructure (`lib/utils/api/`); centralized validator (`lib/utils/validators/validator.dart`); shared widgets (`CommonTextField`, `CommonButton`, `CommonLoader`, `CivicBrandLogo`); `LoginScreen` (`lib/screens/non_auth/login/`); and `HomeScreen` shell (`lib/screens/auth/home/`).
- **Planned:** Creating `lib/res/res_assets.dart`, remaining screens (`register`, `explore`, `report`, `profile`), `lib/services/`, and remaining `lib/widget/` components (`CommonDialog`, `CommonDivider`, `CommonEmptyView`).
