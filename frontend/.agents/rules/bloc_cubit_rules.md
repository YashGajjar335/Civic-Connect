---
trigger: always_on
description: Screen-owned BLoC and Cubit state management rules for AGY (civic_connect).
---

# BLoC & Cubit Rules

- **Screen Ownership:** Every screen owns its own state manager under `<screen>/bloc/`.
- **Cubit by Default:** Use `Cubit` (`<screen>_cubit.dart` + `<screen>_state.dart`) for simple state transitions, form submissions, and standard CRUD loads.
- **Bloc for Complex Flows:** Use full `Bloc` (`<screen>_bloc.dart` + `_event.dart` + `_state.dart`) only when event-driven complexity (debouncing, concurrency transformers, multiple event streams) justifies it.
- **No Business Logic in `setState`:** Restrict `setState` to ephemeral local UI concerns (e.g., password visibility toggle inside `CommonTextField`, tab index). Never manage API or business state with `setState`.
- **Explicit States:** Model `Initial`, `Loading`, `Success`, and `Failure` states cleanly (prefer Dart 3 `sealed class` hierarchies with exhaustive `switch`).
- **Async & Context Safety:** Guard async state emissions with `if (!isClosed) emit(...)`. Never pass `BuildContext` into a BLoC or Cubit; handle navigation and snackbars in `BlocListener`.
- **Repository Injection:** Inject `<Screen>Repo` via the BLoC/Cubit constructor so tests can supply fake repositories.
