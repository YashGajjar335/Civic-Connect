---
name: flutter-testing
description: Write unit, BLoC/Cubit, repository, and widget tests in AGY (civic_connect) mirroring the lib/ directory structure under test/. Use when adding tests for utilities, validators, API helpers, repositories, BLoCs/Cubits, or screens.
---

# Flutter Testing

Follow [GEMINI.md](../../../GEMINI.md). Every new utility, repository, BLoC/Cubit, and screen requires tests.

## When to Use

- Adding unit tests for `lib/utils/`, `repo/`, or `bloc/`.
- Adding widget tests for `lib/widget/` or `lib/screens/`.
- Verifying regressions with `flutter test`.

## Development Workflow

1. Mirror the `lib/` path under `test/` with a `_test.dart` suffix (e.g., `lib/utils/validators/validator.dart` -> `test/utils/validators/validator_test.dart`).
2. Prefer simple hand-written `Fake` repository/helper classes (and `bloc_test` for `Bloc`/`Cubit` tests or `http.testing.MockClient` for `ApiBaseHelper` tests) over codegen mocks (avoid adding `mockito` unless approved).
3. Group related assertions with `group()`, initialize shared fixtures in `setUp()`, and clean up resources (`HttpServer`, `TextEditingController`, `FocusNode`) in `tearDown()`.
4. Run `flutter test` and verify 100% pass rate.

## Architecture Rules

- Test repositories against realistic HTTP responses (e.g., local `HttpServer` or fake `ApiBaseHelper`).
- Test BLoCs/Cubits across `Initial -> Loading -> Success` and `Initial -> Loading -> Failure` transitions.
- Wrap widgets under test in `MaterialApp` + `Scaffold` (and `BlocProvider` when testing connected screens).

## Coding Conventions

- Keep tests deterministic—no network calls to external hosts and no arbitrary `Future.delayed` sleeps where `pump()`/`pumpAndSettle()` suffice.
- Use `await tester.pump()` for single-frame state rebuilds and `await tester.pumpAndSettle()` for animations/transitions.
- Assert user-visible behavior (`find.text`, `find.byIcon`, state emissions) rather than private implementation details.

## Good and Bad Examples

**Good — Mirroring `lib/` and testing both success and error paths:**

```dart
void main() {
  group('Validator.isEmail', () {
    test('rejects malformed addresses and accepts valid emails', () {
      expect(Validator.isEmail('bad'), isNotNull);
      expect(Validator.isEmail('user@example.com'), isNull);
    });
  });
}
```

**Bad — Relying on live internet or un-disposed controllers in tests:**

```dart
// WRONG: Calls external network in unit test
test('fetches live profile', () async {
  final res = await ApiBaseHelper().get('https://api.example.com/user');
  expect(res.isSuccess, isTrue);
});
```

## Testing Requirements

- Utilities & Validators: unit tests covering valid, invalid, boundary, and null inputs.
- API & Repositories: 2xx parsing + error mapping (`400`, `401`, `422`, `500`, timeout/network).
- Common Widgets & Screens: rendering, validation errors, taps, loading/error states.

## Verification Checklist

- [ ] Test file mirrors `lib/` path under `test/` and ends with `_test.dart`.
- [ ] All controllers, focus nodes, and test servers are disposed/closed.
- [ ] Tests are offline and deterministic.
- [ ] `flutter test` passes with zero failures.
