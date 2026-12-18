---
name: flutter-forms-validation
description: Build forms and text inputs in AGY (civic_connect) using CommonTextField and centralized Validator rules. Use when creating login, registration, profile, or input forms with validation, focus traversal, or password visibility.
---

# Flutter Forms & Validation

Follow [GEMINI.md](../../../GEMINI.md). Centralize all input rules in `lib/utils/validators/validator.dart` and UI inputs in `lib/widget/view/common_textfield.dart`.

## When to Use

- Building any screen or dialog containing `Form`, `TextFormField`, or user input validation.
- Adding new shared validation rules to `Validator`.

## Development Workflow

1. Check existing validators in `lib/utils/validators/validator.dart`:
   - `Validator.isEmpty`
   - `Validator.isEmail`
   - `Validator.isPassword`
   - `Validator.isPhone`
   - `Validator.isNumeric`
   - `Validator.isName`
   - `Validator.isConfirmPassword`
   - `Validator.combine`
2. Use `CommonTextField` from `lib/widget/view/common_textfield.dart` for every text input.
3. Declare `GlobalKey<FormState>`, `TextEditingController`, and `FocusNode` as `State` fields—never inside `build()`—and dispose controllers and focus nodes in `dispose()`.
4. Validate via `_formKey.currentState?.validate() ?? false` before dispatching to the screen's BLoC/Cubit.

## Architecture Rules

- **Zero inline duplicate regex/validation logic** in screen files; add reusable rules to `Validator` instead.
- **Zero raw `TextFormField` duplication** where `CommonTextField` applies.
- Keep submission logic (API calls, auth) inside the screen's `Cubit`/`Bloc` + `Repo`, not in the form widget.

## Coding Conventions

- Set `textInputAction` (`next` / `done`), `keyboardType`, and `autofillHints` for smooth keyboard ergonomics.
- Always pass `isPassword: true` to `CommonTextField` for password inputs instead of re-implementing visibility toggle state.
- For confirm-password fields, pass `(value) => Validator.isConfirmPassword(value, _passwordController.text)`.

## Good and Bad Examples

**Good — `CommonTextField` wired with `Validator` and proper disposal:**

```dart
CommonTextField(
  controller: _emailController,
  focusNode: _emailFocus,
  label: 'Email',
  hint: 'you@example.com',
  keyboardType: TextInputType.emailAddress,
  textInputAction: TextInputAction.next,
  validator: Validator.isEmail,
)
```

**Bad — Recreating `GlobalKey<FormState>` in `build()` or duplicating regex:**

```dart
// WRONG: Resets form state on rebuild and duplicates email validation
@override
Widget build(BuildContext context) {
  final formKey = GlobalKey<FormState>();
  return Form(
    key: formKey,
    child: TextFormField(
      validator: (v) => v == null || !v.contains('@') ? 'Bad email' : null,
    ),
  );
}
```

## Testing Requirements

- Unit test any new `Validator` method in `test/utils/validators/validator_test.dart`.
- Widget test form validation failure messages and valid submit behavior in the screen's widget test.

## Verification Checklist

- [ ] All fields use `CommonTextField`.
- [ ] All validation rules live in `Validator`.
- [ ] All `TextEditingController` and `FocusNode` instances are disposed.
- [ ] `GlobalKey<FormState>` is stored on `State`, never inside `build()`.
- [ ] `flutter test` passes.
