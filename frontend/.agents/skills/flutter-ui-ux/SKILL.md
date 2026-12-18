---
name: flutter-ui-ux
description: Build clean, responsive, accessible Flutter UI following AGY's strict widget-creation and reuse rules. Use when creating or updating screens, reusable components under lib/widget/view/ or lib/widget/ui/, responsive layouts, or res/ theme tokens.
---

# Flutter UI / UX

Follow [GEMINI.md](../../../GEMINI.md) and [docs/UI_GUIDELINES.md](../../../docs/UI_GUIDELINES.md).

## When to Use

- Designing or modifying any screen UI, layout, theme, or component in `lib/widget/` or `lib/screens/`.
- Fixing layout overflows, unbounded constraints, or tablet/desktop responsiveness.

## Development Workflow

1. Check `lib/widget/view/`, `lib/widget/ui/`, and `lib/res/` first so you never duplicate existing components or tokens.
2. Decide widget placement:
   - Repeated small `Container` inside **one screen** -> **local helper method/function** (`Widget _buildBadge(...)`).
   - Simple `SizedBox`, `Divider`, `Padding`, or one-time decorative box -> **inline it**; never create a dedicated class.
   - Complex, stateful, or independently testable widget used on **one screen** -> `<screen>/widgets/`.
   - Interactive component reused across **multiple screens** -> `lib/widget/view/` (`CommonButton`, `CommonTextField`, `CommonDialog`).
   - Static/presentational component reused across **multiple screens** -> `lib/widget/ui/` (`CommonLoader`, `CommonDivider`, `CommonEmptyView`).
3. Use `LayoutBuilder` and `MediaQuery.sizeOf(context)` for adaptive breakpoints instead of device-type heuristics.
4. Keep screen files readable by extracting logical sections into clean helpers or widgets.

## Architecture Rules

- Never place API calls or business state mutations (`setState` for business data) inside UI widgets.
- Never duplicate `CommonTextField`, `CommonButton`, `CommonDialog`, or `CommonLoader`.
- Do not wrap scrollable lists inside `SafeArea`; apply safe-area bottom padding inside the scrollable's `padding` or as a trailing sliver/spacer.

## Coding Conventions

- Use `const` constructors and `const` widget instances wherever possible.
- Constrain wide forms/lists on large screens with `Center` + `ConstrainedBox(constraints: BoxConstraints(maxWidth: ...))`.
- Use `ListView.builder` / `GridView.builder` for dynamic or long collections.
- Keep `48x48` minimum touch targets and provide semantic labels/tooltips on icon-only controls.

## Good and Bad Examples

**Good — Local helper for repeated small container on one screen:**

```dart
Widget _buildStatChip(BuildContext context, String label, String value) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text('$label: $value'),
  );
}
```

**Bad — Creating separate widget classes for trivial spacing or one-off boxes:**

```dart
// WRONG: Over-engineered wrapper class for a SizedBox
class VerticalGap16 extends StatelessWidget {
  const VerticalGap16({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(height: 16);
}
```

## Testing Requirements

- Add widget tests for shared components in `test/widget/view/` or `test/widget/ui/`.
- Verify layout renders without `RenderFlex` overflow across mobile and wide viewports in widget tests.

## Verification Checklist

- [ ] Checked existing `lib/widget/view/` and `lib/widget/ui/` before creating widgets.
- [ ] No unnecessary classes for `SizedBox`, `Divider`, `Padding`, or one-off containers.
- [ ] Small repeated containers within a single screen use local helper functions.
- [ ] No layout overflow or unbounded viewport errors.
- [ ] `flutter analyze` and `flutter test` pass.
