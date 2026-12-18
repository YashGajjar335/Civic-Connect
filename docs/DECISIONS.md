# Architecture & Setup Decisions

## ADR-001: Screen-Oriented BLoC/Cubit Architecture

- **Decision:** Adopt feature-based, screen-oriented folders (`lib/screens/auth/<screen>/`, `lib/screens/non_auth/<screen>/`) where each screen owns its `bloc/` (BLoC or Cubit) and `repo/`.
- **Rationale:** Matches developer workflow, avoids premature global Clean Architecture boilerplate, and enforces clear separation (`UI -> BLoC/Cubit -> Repo -> ApiBaseHelper`).

## ADR-002: Cross-Platform `package:http` Networking & Core State Dependencies

- **Decision:** Install `flutter_bloc`, `equatable`, `http`, and `bloc_test` (dev) in `pubspec.yaml`, and update `ApiBaseHelper` from `dart:io` `HttpClient` to `package:http` (`http.Client`).
- **Rationale:** Because the project enables all 6 Flutter platforms including `web/` (`.metadata` lists `web`), `dart:io` `HttpClient` is incompatible with Flutter Web/Wasm. Using `package:http` (without adding `dio`) delivers lightweight cross-platform HTTP across mobile, desktop, and web while preserving `ApiBaseHelper`'s public interface.

## ADR-003: Google Antigravity-Native Configuration (`GEMINI.md` + `.agents/rules/` + `.agents/skills/`)

- **Decision:** Standardize exclusively on Antigravity's verified native customization paths: `GEMINI.md` at repository root, modular `.agents/rules/*.md` (`trigger: always_on`), and `.agents/skills/*/SKILL.md`. Remove Claude Code (`CLAUDE.md`, `.claude/`) and redundant `AGENTS.md` files after confirming Antigravity discovery.
- **Rationale:** Verified against installed Antigravity CLI `1.6.0` (`agy-customizations`) and official Antigravity documentation (`antigravity.google/docs/rules.md`, `skills.md`), where `.agents/` is the canonical customization directory (`.agent/` is legacy backward compatibility) and `GEMINI.md` is Antigravity's native project instruction file. Keeping `.agents/skills/` preserves all 9 skills cleanly without duplication.

## ADR-004: Preserve Existing `lib/main.dart` Starter App

- **Decision:** Keep `lib/main.dart` and `test/widget_test.dart` unmodified during AI environment setup.
- **Rationale:** Follows non-destructive setup rules; audit findings are documented in `docs/AI_SETUP_REPORT.md` for planned migration.
