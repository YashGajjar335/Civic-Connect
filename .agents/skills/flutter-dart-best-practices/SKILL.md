---
name: flutter-dart-best-practices
description: Apply idiomatic Dart 3.12+ language features, null safety, Effective Dart documentation, strict typing, and analyzer hygiene in AGY (civic_connect). Use when writing new Dart classes, refactoring control flow, or resolving lint diagnostics.
---

# Flutter & Dart Best Practices

Follow [GEMINI.md](../../../GEMINI.md) and [docs/CODING_CONVENTIONS.md](../../../docs/CODING_CONVENTIONS.md). Targets Flutter 3.44.4 / Dart 3.12.2 (`sdk: ^3.12.2`).

## When to Use

- Writing new Dart models, utilities, repositories, or BLoC/Cubit classes.
- Refactoring verbose conditionals into Dart 3 pattern matching or cleaning analyzer warnings.

## Development Workflow

1. Rely on `dart format .`, `dart fix --apply`, and `flutter analyze` for mechanical checks.
2. Prefer Dart 3 idiomatic constructs (`sealed class`, exhaustive `switch` expressions, `abstract final class` for static namespaces, records/destructuring where they simplify code).
3. Document public classes, methods, and properties with `///` Effective Dart doc comments (no `@param`/`@return` Javadoc tags; use `[symbol]` links).

## Architecture Rules

- Avoid `dynamic` and unsafe `!` non-null assertions; prefer local null checks and type promotion.
- Use typed `ApiException` subclasses instead of throwing raw strings or untyped `Exception`s in networking code.

## Coding Conventions

- Always use `package:civic_connect/...` imports instead of relative imports (`../` or same-folder relative paths).
- Naming: `UpperCamelCase` for types, `lowerCamelCase` for members/variables/constants, `snake_case.dart` for files.
- Never prefix getters with `get` (`user.name`, not `user.getName()`).
- Guard `BuildContext` usage after `await` with `if (!mounted) return;` (for `State`) or `if (!context.mounted) return;`.
- Keep `analysis_options.yaml` rules respected without broad `// ignore_for_file: type=lint` suppressions.

## Good and Bad Examples

**Good — Exhaustive `switch` over a `sealed` class:**

```dart
String describeException(ApiException error) => switch (error) {
  UnauthorizedException() => 'Please sign in again.',
  NetworkException() => 'Check your internet connection.',
  _ => error.message,
};
```

**Bad — Chained `is` checks with force unwraps (`!`):**

```dart
// WRONG: Brittle manual checks and unsafe ! operator
String describe(Object? err) {
  if (err != null && err is ApiException) {
    return err.message!;
  }
  return 'Error';
}
```

## Testing Requirements

- Run `flutter analyze` and `flutter test` after every refactor; verify strict null-safety edge cases in unit tests.

## Verification Checklist

- [ ] Zero `flutter analyze` issues.
- [ ] `dart format` produces no pending diffs.
- [ ] Public APIs have clean `///` doc comments.
- [ ] No unsafe `!` or unnecessary `dynamic` types.
- [ ] `flutter test` passes.
