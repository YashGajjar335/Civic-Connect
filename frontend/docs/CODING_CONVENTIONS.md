# Coding Conventions

## Toolchain & Static Analysis

- **Dart SDK:** `^3.12.2`
- **Linter Baseline:** `package:flutter_lints/flutter.yaml` (`flutter_lints: ^6.0.0`) configured in `analysis_options.yaml`.
- **Mandatory Checks:**
  - `dart format .`
  - `flutter analyze`
  - `flutter test`

## Naming Conventions

| Element | Style | Example |
|---|---|---|
| Files & folders | `snake_case` | `api_base_helper.dart`, `common_textfield.dart` |
| Classes, enums, typedefs | `UpperCamelCase` | `ApiBaseHelper`, `CommonTextField` |
| Methods, variables, constants | `lowerCamelCase` | `connectTimeout`, `isEmail` |
| Private members | leading `_` | `_clientFactory`, `_obscureText` |

## Dart & Flutter Rules

- Always use `package:civic_connect/...` imports instead of relative (`../` or local) imports (enforced via `always_use_package_imports: true` in `analysis_options.yaml`).
- Use `abstract final class` for static namespaces (`Validator`, `ApiConst`).
- Use `sealed class` hierarchies for exhaustive algebraic states and exceptions (`ApiException`).
- Document public APIs with `///` Effective Dart comments (no `@param`/`@return` Javadoc tags; reference symbols with `[symbol]`).
- Avoid `dynamic` and force-unwrap `!`; prefer pattern matching and explicit null checks.
- Dispose all `TextEditingController`, `FocusNode`, `ScrollController`, and `StreamSubscription` instances in `dispose()`.
- Guard `BuildContext` usage across `async` gaps with `if (!mounted) return;`.
- Centralize all form validation in `lib/utils/validators/validator.dart` and all HTTP calls in `lib/utils/api/api_base_helper.dart`.
- Log screen views (`AppTelemetry.logScreenView`) and user events (`AppTelemetry.logEvent`) on every screen, and report unexpected errors to Crashlytics via `AppTelemetry.recordError`.
