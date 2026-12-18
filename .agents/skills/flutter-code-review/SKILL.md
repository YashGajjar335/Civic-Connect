---
name: flutter-code-review
description: Audit AGY (civic_connect) code changes or existing files against screen-based BLoC/Cubit architecture, strict UI reuse rules, centralized API/validation standards, and documentation parity. Use when reviewing PRs, local edits, or auditing screens.
---

# Flutter Code Review

Review changes strictly against [GEMINI.md](../../../GEMINI.md) and [docs/CODING_CONVENTIONS.md](../../../docs/CODING_CONVENTIONS.md).

## When to Use

- Reviewing new features, bug fixes, or refactors before completion.
- Auditing existing screens for architectural drift or UI duplication.

## Development Workflow

1. Run automated checks first (`dart format --output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test`)—do not waste review effort on formatting the tools catch.
2. Inspect architecture boundaries:
   - Business logic in `setState`?
   - HTTP/API calls in UI or BLoC/Cubit instead of `repo/` via `ApiBaseHelper`?
   - Missing `repo/` or `bloc/` folder on a screen?
   - Unapproved state management (`GetX`, `Riverpod`, `Provider`) or unnecessary Clean Architecture layers?
3. Inspect UI rules:
   - Duplicate widgets instead of `lib/widget/view/` or `lib/widget/ui/`?
   - Separate widget classes created for simple `SizedBox`, `Divider`, `Padding`, or one-time boxes?
   - Small repeated containers inside one screen not extracted into a local helper function?
4. Inspect validation & networking:
   - Raw regex/validation duplicated outside `Validator`?
   - Raw `TextFormField` duplicating `CommonTextField`?
5. Verify documentation parity in `docs/` (`SCREEN_DOCUMENTATION.md`, `FEATURES.md`, `API_DOCUMENTATION.md`).

## Architecture Rules

- Flag only real bugs, architectural violations, missing error/loading states, resource leaks, or missing tests.
- Never claim a feature is implemented or verified unless read from source and executed.

## Coding Conventions

- Check `dispose()` for all `TextEditingController`, `FocusNode`, `ScrollController`, and `StreamSubscription` fields.
- Check `mounted` / `isClosed` guards across `async` gaps (`BuildContext` after `await`, `emit` after `await`).
- Flag silent `catch (_) {}` blocks that swallow errors without logging or emitting failure state.

## Good and Bad Examples

**Good — Actionable finding tied to project rules:**

> `lib/screens/non_auth/login/login.dart:45` calls `HttpClient` directly inside `_onSubmit`. Move the request into `LoginRepo` using `ApiBaseHelper.post(ApiConst.login)` and trigger it via `LoginCubit`.

**Bad — Vague praise or nitpicking machine-formatted style:**

> Looks good overall! Also consider adding a trailing comma on line 12.

## Testing Requirements

- Every behavioral change or new screen/repository/validator must include corresponding passing tests in `test/`.

## Verification Checklist

- [ ] Architecture boundaries (`UI -> Bloc/Cubit -> Repo -> ApiBaseHelper`) verified.
- [ ] UI reuse and widget-granularity rules verified.
- [ ] No leaked controllers, focus nodes, or unguarded async `BuildContext`/`emit`.
- [ ] Tests and `docs/` updates verified.
- [ ] `flutter analyze` and `flutter test` pass.
