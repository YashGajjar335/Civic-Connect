# AGY (`civic_connect`) — AI Setup & Flutter Architecture Report

## 1. Original Project Architecture

Before this setup, the repository was a freshly generated Flutter starter template located at `/home/yash/Workspace/Flutter/civic_connect`:

- **Entrypoint & Screens:** Only `lib/main.dart` existed, containing `MyApp` (`StatelessWidget`) and `MyHomePage` (`StatefulWidget`) implementing the default counter app via `setState`.
- **State Management:** Local `setState` only; no `flutter_bloc`, `Cubit`, or `Bloc` files existed.
- **Networking / Repositories / Models / Services:** None existed.
- **Common Widgets & Validation:** None existed.
- **Routing / Assets / Theme:** Only inline `ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple))` in `lib/main.dart`; no `lib/res/`, `app_routes.dart`, or asset declarations in `pubspec.yaml`.
- **Tests:** Only `test/widget_test.dart` (`Counter increments smoke test`).
- **Version Control:** Not initialized as a Git repository (`git status` reported `Not a git repo`).

---

## 2. Existing Technology Stack

| Layer / Tool | Verified Value |
|---|---|
| Project Name / Package Name | AGY (workspace & `pubspec.yaml` name: `civic_connect`, v`1.0.0+1`) |
| Flutter SDK | `3.44.4` (stable) |
| Dart SDK | `3.12.2` (`sdk: ^3.12.2`) |
| Runtime Dependencies (`pubspec.yaml`) | `flutter` SDK, `cupertino_icons: ^1.0.8`, `flutter_bloc: ^9.1.2`, `equatable: ^3.0.0`, `http: ^1.7.0` |
| Dev Dependencies (`pubspec.yaml`) | `flutter_test` SDK, `flutter_lints: ^6.0.0`, `bloc_test: ^10.0.1` |
| Linter Config (`analysis_options.yaml`) | `include: package:flutter_lints/flutter.yaml` |
| Platforms Present | `android`, `ios`, `linux`, `macos`, `web`, `windows` |

No `pubspec.yaml` dependencies were added or modified during this setup.

---

## 3. Selected External Skills & Source Links

All four starter repositories plus additional community repositories were inspected directly via GitHub and their `SKILL.md` files read for Flutter 3.44.4 / Dart 3.12.2 compatibility and alignment with AGY's screen-oriented BLoC/Cubit architecture.

### Evaluated & Selected Reference Skills

| Source Repository & Skill | Purpose | Compatibility & Conflict Check | Source URL |
|---|---|---|---|
| `flutter/agent-plugins` — `flutter-add-widget-test` | Component-level `WidgetTester` workflow | Compatible with Flutter 3.44.4; **no conflict** | https://github.com/flutter/agent-plugins/blob/main/skills/flutter-add-widget-test/SKILL.md |
| `flutter/agent-plugins` — `flutter-build-responsive-layout` | `LayoutBuilder` / `MediaQuery.sizeOf` adaptive UI | Compatible; **no conflict** | https://github.com/flutter/agent-plugins/blob/main/skills/flutter-build-responsive-layout/SKILL.md |
| `flutter/agent-plugins` — `flutter-fix-layout-issues` | Overflow & unbounded constraint diagnostics | Compatible; **no conflict** | https://github.com/flutter/agent-plugins/blob/main/skills/flutter-fix-layout-issues/SKILL.md |
| `flutter/agent-plugins` — `flutter-implement-json-serialization` | Safe manual `dart:convert` `fromJson`/`toJson` & `compute()` | Compatible; **no conflict** | https://github.com/flutter/agent-plugins/blob/main/skills/flutter-implement-json-serialization/SKILL.md |
| `flutter/agent-plugins` — `code-review` (`reidbaker-agent`) | Multi-step diff-targeted code review workflow | Compatible; **no conflict** | https://github.com/flutter/agent-plugins/blob/main/.agents/agents/reidbaker-agent/skills/code-review/SKILL.md |
| `dart-lang/skills` — `dart-add-unit-test` | Mirroring `lib/` in `test/`, `group`/`setUp`/`tearDown` | Compatible with Dart 3.12.2; **no conflict** | https://github.com/dart-lang/skills/blob/main/skills/dart-add-unit-test/SKILL.md |
| `dart-lang/skills` — `dart-run-static-analysis` | `dart analyze`, `dart fix --apply`, `dart format` | Compatible; **no conflict** | https://github.com/dart-lang/skills/blob/main/skills/dart-run-static-analysis/SKILL.md |
| `dart-lang/skills` — `dart-use-pattern-matching` | Dart 3 `sealed` classes, exhaustive `switch`, destructuring | Compatible with Dart 3.12.2; **no conflict** | https://github.com/dart-lang/skills/blob/main/skills/dart-use-pattern-matching/SKILL.md |
| `dart-lang/skills` — `dart-write-documentation` | Effective Dart `///` doc comments | Compatible; **no conflict** | https://github.com/dart-lang/skills/blob/main/skills/dart-write-documentation/SKILL.md |
| `gabuldev/flutter-skills` — `flutter-state` | Sealed status + Cubit pattern (adapted without RxDart/UseCases) | Adapted to AGY screen repos; **RxDart/UseCase parts excluded** | https://github.com/gabuldev/flutter-skills/blob/main/skills/flutter-state/SKILL.md |
| `gabuldev/flutter-skills` — `flutter-forms` | `GlobalKey<FormState>` field rules & disposal | Adapted to `CommonTextField` & `Validator`; **pt-BR masks excluded** | https://github.com/gabuldev/flutter-skills/blob/main/skills/flutter-forms/SKILL.md |
| `gabuldev/flutter-skills` — `flutter-dart-style` | Idiomatic Dart naming, null safety, `const`, `BuildContext` safety | Compatible; **no conflict** | https://github.com/gabuldev/flutter-skills/blob/main/skills/flutter-dart-style/SKILL.md |
| `gabuldev/flutter-skills` — `flutter-testing` | Preferring Fakes & test pyramid conventions | Adapted (omits Maestro/mocktail dependency requirement) | https://github.com/gabuldev/flutter-skills/blob/main/skills/flutter-testing/SKILL.md |
| `kamranbekirovyz/skills` — `flutter-ui-essentials` | Practical scrolling/tap-area/SafeArea list rules | Compatible; **no conflict** | https://github.com/kamranbekirovyz/skills/blob/main/flutter-ui-essentials/SKILL.md |
| `ChandraChaan/flutter-agent-skills` — `performance` | Profile-mode DevTools UI vs raster thread checklist | Adapted to BLoC/Cubit (Riverpod `ref.watch` examples replaced) | https://github.com/ChandraChaan/flutter-agent-skills/blob/main/plugins/flutter/skills/performance/SKILL.md |

### Inspected & Excluded Due to Architecture Conflicts

- `flutter/agent-plugins` — `flutter-apply-architecture-best-practices`: Uses MVVM + `ChangeNotifier` + `provider`/`get_it`; conflicts with AGY's screen-based BLoC/Cubit architecture.
- `flutter/agent-plugins` — `flutter-use-http-package`: Suggests `FutureBuilder` directly in UI and adding `package:http`; conflicts with AGY's `Repo -> ApiBaseHelper` and BLoC/Cubit flow.
- `gabuldev/flutter-skills` — `flutter-clean-arch` & `flutter-design-system`: Enforces multi-package Clean Architecture (`domain/usecases`, `design_system/` monorepo) and `Dio`; conflicts with AGY's single-app screen-oriented architecture.
- `quangDecember/flutter-agent-skills` — `flutter-modular-clean-bloc-app`: Assumes multi-package Clean Architecture (`packages/<feature>`), Mockito, and Firebase/Gemini boilerplate; conflicts with AGY's lightweight screen-oriented structure.
- `AbdelhakRazi/flutter-bloc-clean-architecture-skill`: Enforces strict Clean Architecture `data/datasources` + `domain/usecases` split; excluded in favor of AGY's screen-owned `repo/` + `bloc/`.
- `zakariaf/Flutter-Skills`: Timed out during SSL handshake (`_ssl.c:1063`) when querying GitHub API; not relied upon.

---

## 4. Skills Created and Installed

Nine project-tailored skills live under `.agents/skills/<skill-name>/SKILL.md`, Antigravity's canonical skill discovery path (confirmed in `agy` `1.6.0` and `agy-customizations`):

1. `flutter-bloc-cubit`
2. `flutter-feature-development`
3. `flutter-ui-ux`
4. `flutter-api-integration`
5. `flutter-forms-validation`
6. `flutter-testing`
7. `flutter-code-review`
8. `flutter-performance`
9. `flutter-dart-best-practices`

Each skill follows the Agent Skills YAML frontmatter (`name`, `description`) and includes: *When to Use*, *Development Workflow*, *Architecture Rules*, *Coding Conventions*, *Good and Bad Examples*, *Testing Requirements*, and *Verification Checklist*.

---

## 5. New AI Context & Antigravity Rule Files

Verified against installed Antigravity `1.6.0` (`agy-customizations` built-in docs & `antigravity.google/docs/rules.md`):

- `GEMINI.md`: Canonical Antigravity workspace instruction file covering project identity, toolchain, rules index, skills list, testing, and documentation maintenance.
- `.agents/rules/flutter_architecture.md` (`trigger: always_on`): Screen-oriented feature structure (`lib/screens/auth/`, `lib/screens/non_auth/`) and strict `UI -> BLoC/Cubit -> Repo -> ApiBaseHelper` boundaries.
- `.agents/rules/bloc_cubit_rules.md` (`trigger: always_on`): Screen-owned `Cubit` vs `Bloc` usage, sealed state modeling, and `setState` restrictions.
- `.agents/rules/ui_guidelines.md` (`trigger: always_on`): Widget reuse, local helper functions, no trivial wrapper classes, and `CommonTextField`/`Validator` mandates.
- `.agents/rules/api_standards.md` (`trigger: always_on`): Centralized `ApiBaseHelper`, `ApiConst`, `ApiResponse`, and `ApiException` error handling.

### Removed Redundant Non-Antigravity Configuration

After confirming live Antigravity discovery of `GEMINI.md`, all 4 `.agents/rules/*.md` files, and all 9 `.agents/skills/*/SKILL.md` files, the following unnecessary files were removed:
- `CLAUDE.md` (Claude Code only — not used by Antigravity)
- `.claude/` (`.claude/skills/*` symlinks for Claude Code — not used by Antigravity)
- `AGENTS.md` (redundant once `GEMINI.md` and `.agents/rules/*.md` were verified active in Antigravity)

> Note: `.agents/` was intentionally retained instead of migrating to `.agent/` because installed Antigravity `1.6.0` (`agy-customizations` and `antigravity.google/docs/rules.md`) defines `.agents/` as the canonical workspace customization directory (`.agent/` is legacy backward compatibility).

---

## 6. New Documentation Files

Created inside `docs/`:

- `docs/PROJECT_OVERVIEW.md`
- `docs/ARCHITECTURE.md`
- `docs/FOLDER_STRUCTURE.md`
- `docs/SCREEN_DOCUMENTATION.md`
- `docs/FEATURES.md`
- `docs/API_DOCUMENTATION.md`
- `docs/DATABASE_SCHEMA.md`
- `docs/STATE_MANAGEMENT.md`
- `docs/CODING_CONVENTIONS.md`
- `docs/UI_GUIDELINES.md`
- `docs/DECISIONS.md`
- `docs/AI_SETUP_REPORT.md` (this report)

---

## 7. Folder Structure Changes

Added without modifying existing `lib/main.dart` or `test/widget_test.dart`:

- `lib/utils/validators/validator.dart`
- `lib/widget/view/common_textfield.dart`
- `lib/utils/api/api_const.dart`
- `lib/utils/api/api_exceptions.dart`
- `lib/utils/api/api_response.dart`
- `lib/utils/api/api_base_helper.dart`
- `test/utils/validators/validator_test.dart`
- `test/widget/view/common_textfield_test.dart`
- `test/utils/api/api_base_helper_test.dart`
- `GEMINI.md`, `.agents/rules/*`, `.agents/skills/*`, `docs/*` (removed `AGENTS.md`, `CLAUDE.md`, `.claude/`)

---

## 8. Architecture Audit Findings

1. **Business logic in `setState`:** `lib/main.dart` (`_MyHomePageState._incrementCounter`) holds counter state in `setState` (starter template; intentionally left unrefactored per instructions).
2. **State management dependencies installed:** `flutter_bloc: ^9.1.2`, `equatable: ^3.0.0`, and `bloc_test: ^10.0.1` are now installed in `pubspec.yaml`; screen `bloc/` and `repo/` folders will be created as features are built.
3. **API calls in UI / BLoC:** None found (no networking existed prior to `lib/utils/api/`).
4. **Duplicate widgets / validation:** None existed prior to this setup; baseline `Validator` and `CommonTextField` are now in place to prevent future duplication.
5. **Missing UI & resource layers:** `lib/res/`, `lib/widget/ui/`, `CommonButton`, `CommonDialog`, `lib/utils/app_routes.dart`, `lib/utils/constant.dart`, `lib/utils/app_logger.dart`, and `lib/services/` are not yet implemented.
6. **Android release networking permission:** `<uses-permission android:name="android.permission.INTERNET" />` was missing and has now been added to `android/app/src/main/AndroidManifest.xml`.
7. **Project naming preserved:** Workspace directory, `pubspec.yaml`, Android `android:label`, and iOS `CFBundleName` intentionally remain `civic_connect` (`Civic Connect`).
8. **Git initialized:** Repository initialized via `git init` with existing Flutter `.gitignore` preserved.

---

## 9. UI Coding Guideline Implementation

- Implemented `CommonTextField` (`lib/widget/view/common_textfield.dart`) supporting `controller`, `focusNode`, `label`, `hint`, `prefixIcon`, `suffixIcon`, `isPassword` / `obscureText` toggle, `keyboardType`, `inputFormatters`, `readOnly`, `enabled`, `validator`, and custom `decoration`.
- Codified all 10 widget creation rules (local helper functions for small repeated `Container`s, `lib/widget/view/` vs `lib/widget/ui/`, no trivial `SizedBox`/`Divider`/`Padding` wrapper classes, screen-local `widgets/`) in `GEMINI.md`, `.agents/rules/ui_guidelines.md`, `docs/UI_GUIDELINES.md`, and `.agents/skills/flutter-ui-ux/SKILL.md`.

---

## 10. API and Validation Architecture Recommendations

- **Validation (`lib/utils/validators/validator.dart`):** Implemented `isEmpty`, `isEmail`, `isPassword`, `isPhone`, `isNumeric`, `isName`, `isConfirmPassword`, and `combine`. Add any future cross-screen validation rules here rather than inline in screens.
- **API (`lib/utils/api/`):** Implemented `ApiBaseHelper` (`GET`, `POST`, `PUT`, `PATCH`, `DELETE`), `ApiConst`, `ApiResponse<T>`, and typed `ApiException` subclasses covering `400, 401, 402, 403, 404, 422, 429, 500, 502, 503, 504`, timeouts, and network errors using cross-platform `package:http` (`http: ^1.7.0`, supporting Android, iOS, desktop, and Flutter Web without adding `dio`).

---

## 11. Missing or Incomplete Areas

- `lib/res/` (`res_colors.dart`, `res_assets.dart`, `res_fonts.dart`, `res_text_styles.dart`) not yet created.
- Remaining common widgets (`CommonButton`, `CommonDialog`, `CommonLoader`, `CommonDivider`, `CommonEmptyView`) not yet created.
- `lib/utils/app_routes.dart`, `lib/utils/constant.dart`, `lib/utils/app_logger.dart`, and `lib/services/` not yet created.
- Real backend `BASE_URL` and API endpoint contracts are unknown (`ApiConst.baseUrl` keeps the documented placeholder `https://api.example.com/v1`).

---

## 12. Verification Results

- `dart format --output=none --set-exit-if-changed lib test`: **Passed** (`11 files`, `0 changed`).
- `flutter analyze`: **Passed** (`No issues found!`).
- `flutter test`: **Passed** (all **16** test cases across 4 test files: `test/widget_test.dart`, `test/utils/validators/validator_test.dart`, `test/widget/view/common_textfield_test.dart`, `test/utils/api/api_base_helper_test.dart`).
- `flutter build web --no-pub`: **Passed** (`Built build/web`).
- Live Antigravity discovery verification: `GEMINI.md`, all 4 `.agents/rules/*.md` files, and all 9 `.agents/skills/*/SKILL.md` skills verified active and discovered.
- Git check: Repository initialized via `git init` with `.gitignore` preserved.

---

## 13. Errors or Blockers

- **SSL timeout on `zakariaf/Flutter-Skills`:** GitHub API query to `zakariaf/Flutter-Skills` timed out on TLS handshake; 15+ skills from `flutter/agent-plugins`, `dart-lang/skills`, `gabuldev/flutter-skills`, `quangDecember/flutter-agent-skills`, `kamranbekirovyz/skills`, `AbdelhakRazi/flutter-bloc-clean-architecture-skill`, and `ChandraChaan/flutter-agent-skills` were successfully retrieved and reviewed instead.

---

## 14. Recommended Next Steps

1. **Create initial baseline commit** (`git add . && git commit -m "chore: configure Antigravity setup, dependencies, and shared core"`) once you have reviewed the files.
2. **Supply real backend `BASE_URL` & API contracts** when ready (`--dart-define=BASE_URL=...` or updating `ApiConst`).
3. **Scaffold design tokens, routes & first screens:** Create `lib/res/*`, `CommonButton`, `CommonDialog`, `CommonLoader`, `CommonDivider`, `CommonEmptyView`, `lib/utils/app_routes.dart`, and screen-based `auth/` / `non_auth/` features when development begins.
