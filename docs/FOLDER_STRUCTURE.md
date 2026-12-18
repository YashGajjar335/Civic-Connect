# Folder Structure

## Current Workspace Tree (Verified)

```text
civic_connect/
├── GEMINI.md                           # Canonical Google Antigravity project instructions
├── .agents/
│   ├── rules/                          # Always-on Antigravity workspace rules (4 files)
│   └── skills/                         # 9 Antigravity project-specific skills
├── docs/                               # Project & architecture documentation
├── lib/
│   ├── main.dart                       # App entrypoint wired to AppTheme & AppRoutes
│   ├── res/
│   │   ├── res_colors.dart             # Prototype color tokens
│   │   ├── res_fonts.dart              # Font family, radius & spacing tokens
│   │   └── res_text_styles.dart        # Typography scale & AppTheme.light
│   ├── screens/
│   │   ├── auth/
│   │   │   └── home/
│   │   │       ├── bloc/               # home_cubit.dart, home_state.dart
│   │   │       ├── repo/               # home_repo.dart
│   │   │       └── home.dart
│   │   └── non_auth/
│   │       ├── login/
│   │       │   ├── bloc/               # login_cubit.dart, login_state.dart
│   │       │   ├── repo/               # login_repo.dart
│   │       │   └── login.dart
│   │       └── register/
│   │           ├── bloc/               # register_cubit.dart, register_state.dart
│   │           ├── repo/               # register_repo.dart
│   │           └── register.dart
│   ├── utils/
│   │   ├── api/
│   │   │   ├── api_base_helper.dart    # Cross-platform HTTP client & error mapping
│   │   │   ├── api_const.dart          # Base URL, timeouts, headers, endpoint constants
│   │   │   ├── api_exceptions.dart     # Typed ApiException hierarchy (400..504, network, timeout)
│   │   │   └── api_response.dart       # Immutable ApiResponse<T> wrapper
│   │   ├── validators/
│   │   │   └── validator.dart          # Centralized form field validators
│   │   ├── app_logger.dart             # Debug-mode logger
│   │   ├── app_routes.dart             # Route names & BlocProvider route generator
│   │   └── constant.dart               # App constants & breakpoints
│   └── widget/
│       ├── ui/
│       │   ├── auth_split_layout.dart  # Shared responsive auth rail & backdrop
│       │   ├── civic_brand_logo.dart   # Custom-painted CivicConnect pin emblem & wordmark
│       │   └── common_loader.dart      # Reusable centered loader
│       └── view/
│           ├── common_button.dart      # Primary / soft / link pill button
│           └── common_textfield.dart   # Reusable Form text input widget
├── test/
│   ├── widget_test.dart
│   ├── screens/non_auth/
│   │   ├── login/
│   │   │   ├── bloc/login_cubit_test.dart
│   │   │   ├── repo/login_repo_test.dart
│   │   │   └── login_test.dart
│   │   └── register/
│   │       ├── bloc/register_cubit_test.dart
│   │       ├── repo/register_repo_test.dart
│   │       └── register_test.dart
│   ├── utils/
│   │   ├── api/api_base_helper_test.dart
│   │   └── validators/validator_test.dart
│   └── widget/view/
│       ├── common_button_test.dart
│       └── common_textfield_test.dart
├── analysis_options.yaml
└── pubspec.yaml
```

## Planned Additions

- `lib/res/res_assets.dart`
- `lib/screens/auth/explore/`, `report/`, `saved/`, `notifications/`, `profile/`
- `lib/widget/view/common_dialog.dart`, `lib/widget/ui/common_divider.dart`, `lib/widget/ui/common_empty_view.dart`
- `lib/services/` (e.g., persistent token/preferences storage)
