---
name: flutter-bloc-cubit
description: Implement or refactor screen-level state management in AGY (civic_connect) using Cubit for simple states or full BLoC for complex event-driven flows. Use when creating a screen's bloc/ or cubit/ layer, defining states/events, or wiring BlocProvider, BlocBuilder, BlocListener, or BlocConsumer.
---

# Flutter BLoC / Cubit

Follow the project-wide architecture in [GEMINI.md](../../../GEMINI.md). This skill governs screen-level state management.

## When to Use

- Adding state management to a new or existing screen under `lib/screens/auth/` or `lib/screens/non_auth/`.
- Choosing between `Cubit` and `Bloc`.
- Modeling loading, success, empty, and error states without `setState` business logic.

## Development Workflow

1. Inspect the target screen folder and its `repo/<screen>_repo.dart`.
2. Decide state manager type:
   - **Use `Cubit`** for simple async load/submit flows, toggles, or CRUD screens.
   - **Use `Bloc`** when event transformations (`debounce`, `restartable`, `droppable`), multiple concurrent event sources, or explicit event auditability are needed.
3. Define immutable state classes (using `sealed class` with Dart 3 exhaustive `switch`, extending `Equatable` when value equality is needed).
4. Implement the `Cubit` or `Bloc` injecting the screen's repository via constructor.
5. Wire `BlocProvider` at the screen route/entry and consume state in the UI using `BlocBuilder` / `BlocListener` / `BlocConsumer`.

## Architecture Rules

- **One screen, one state manager:** Each screen owns its own `bloc/` (or `cubit/`) folder.
- **No direct API or HTTP calls:** Delegate all network/data work to `<screen>_repo.dart`.
- **No `BuildContext` inside BLoC/Cubit:** Emit state changes and react with navigation/snackbars inside `BlocListener`.
- **No global state bloat:** Keep feature state inside the screen folder unless genuinely app-wide (e.g., auth session).
- **No GetX, Riverpod, or Provider** unless explicitly approved.

## Coding Conventions

- Name files `<screen>_cubit.dart` + `<screen>_state.dart` (for Cubit) or `<screen>_bloc.dart` + `<screen>_event.dart` + `<screen>_state.dart` (for Bloc).
- Guard async emissions against closed cubits/blocs (`if (isClosed) return;`) when awaiting long-running futures.
- Always model explicit `Initial`, `Loading`, `Success`, and `Failure` states (or status enum on a single immutable state).

## Good and Bad Examples

**Good — Cubit calling screen repository with sealed state:**

```dart
sealed class LoginState {
  const LoginState();
}

final class LoginInitial extends LoginState {
  const LoginInitial();
}

final class LoginLoading extends LoginState {
  const LoginLoading();
}

final class LoginSuccess extends LoginState {
  const LoginSuccess();
}

final class LoginFailure extends LoginState {
  final String message;
  const LoginFailure(this.message);
}

class LoginCubit extends Cubit<LoginState> {
  final LoginRepo _repo;
  LoginCubit(this._repo) : super(const LoginInitial());

  Future<void> submit({required String email, required String password}) async {
    emit(const LoginLoading());
    try {
      await _repo.login(email: email, password: password);
      if (!isClosed) emit(const LoginSuccess());
    } on ApiException catch (e) {
      if (!isClosed) emit(LoginFailure(e.message));
    }
  }
}
```

**Bad — HTTP call or navigation directly in Cubit / `setState` in widget:**

```dart
// WRONG: Direct HTTP call and BuildContext usage inside Cubit
class LoginCubit extends Cubit<LoginState> {
  Future<void> submit(BuildContext context, String email) async {
    final res = await ApiBaseHelper().post('/auth/login', body: {'email': email});
    Navigator.pushReplacementNamed(context, '/home');
  }
}
```

## Testing Requirements

- Unit test every `Cubit`/`Bloc` covering initial state, loading -> success transition, and loading -> failure transition using a fake or mocked `<screen>_repo.dart`.
- Widget test the screen's `BlocBuilder` / `BlocListener` behavior for loading, error, and success states.

## Verification Checklist

- [ ] State management lives inside the screen's `bloc/` folder.
- [ ] `Cubit` vs `Bloc` choice matches flow complexity.
- [ ] Zero HTTP/API calls inside BLoC/Cubit or UI widgets.
- [ ] Loading, success, and failure states are all handled cleanly.
- [ ] `flutter analyze` and `flutter test` pass.
