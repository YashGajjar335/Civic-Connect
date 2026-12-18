---
trigger: always_on
description: Screen-oriented Flutter feature architecture and strict layer dependency rules for AGY (civic_connect).
---

# Flutter Architecture Rules

Organize features under `lib/` using the screen-oriented layout (adapt sensibly without unnecessary migration of existing files):

```text
lib/
  main.dart
  res/                 # res_colors.dart, res_assets.dart, res_fonts.dart, res_text_styles.dart
  screens/
    auth/
      <screen>/
        bloc/          # <screen>_bloc.dart + _event.dart + _state.dart OR <screen>_cubit.dart + _state.dart
        repo/          # <screen>_repo.dart
        widgets/       # Complex or stateful widgets specific ONLY to <screen>
        <screen>.dart
    non_auth/
      <screen>/
        bloc/
        repo/
        widgets/
        <screen>.dart
  utils/
    api/               # api_base_helper.dart, api_const.dart, api_exceptions.dart, api_response.dart
    validators/        # validator.dart
    constant.dart
    app_routes.dart
    app_logger.dart
  widget/
    view/              # Reusable interactive components (CommonButton, CommonTextField, CommonDialog)
    ui/                # Reusable static components (CommonLoader, CommonDivider, CommonEmptyView)
  services/
```

## Mandatory Boundaries

- **Strict Call Flow:** `Screen UI -> BLoC/Cubit -> Screen Repo -> ApiBaseHelper`.
- Every screen owns its own `bloc/` and its own feature-specific repository in `repo/<screen>_repo.dart`.
- **Never** make API or HTTP calls inside UI widgets.
- **Never** make API or HTTP calls directly inside a BLoC or Cubit.
- Keep feature-specific widgets and logic inside that screen's folder.
- **Full Package Imports Everywhere:** Always use `package:civic_connect/...` imports in every screen, BLoC/Cubit, repository, widget, and test file (enforced via `always_use_package_imports: true` in `analysis_options.yaml`). Never use relative imports (`../` or local file paths).
- Do **not** introduce Clean Architecture (`domain/usecases`) layers that conflict with screen-oriented repos.
- Do **not** introduce `GetX`, `Riverpod`, or `Provider` unless explicitly justified and approved.
