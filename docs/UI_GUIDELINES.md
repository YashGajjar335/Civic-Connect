# UI Guidelines

## Mandatory Widget Creation Rules

1. **Repeated small `Container` on a single screen:** Extract a **local helper function/method** (`Widget _buildBadge(...)`) instead of creating a new widget class.
2. **Repeated across multiple screens:** Create a shared component in:
   - `lib/widget/view/` for interactive widgets (`CommonButton`, `CommonTextField`, `CommonDialog`).
   - `lib/widget/ui/` for static/presentational widgets (`CommonLoader`, `CommonDivider`, `CommonEmptyView`).
3. **Check existing components first:** Always inspect `lib/widget/view/`, `lib/widget/ui/`, and `lib/res/` before creating anything new.
4. **No trivial wrapper classes:** Never create dedicated widget classes for simple `SizedBox`, `Divider`, `Padding`, or one-time decorative boxes.
5. **Screen-specific complex/stateful widgets:** Extract into `lib/screens/<auth|non_auth>/<screen>/widgets/`.
6. **Keep screens clean and readable:** Avoid over-engineering simple UI.

## Form & Input Rules

- Use `CommonTextField` (`lib/widget/view/common_textfield.dart`) for text inputs.
- Store `GlobalKey<FormState>`, `TextEditingController`, and `FocusNode` on `State` (never inside `build()`).
- Use `Validator` (`lib/utils/validators/validator.dart`) instead of inline validation regexes.

## Layout & Responsiveness Rules

- Initialize `ScreenUtilInit` with iPhone 16 dimensions (`Size(393, 852)`) and use `flutter_screenutil` extensions (`.h`, `.w`, `.sp`, `.r`) for widget heights, widths, spacing, radii, and font sizes.
- Use `LayoutBuilder` and `MediaQuery.sizeOf(context)` rather than device-type assumptions.
- Constrain wide content on tablets/desktops using `Center` + `ConstrainedBox`.
- Use `ListView.builder` / `GridView.builder` for dynamic/long lists.
- Never wrap scrollable lists in `SafeArea` (apply bottom safe-area inset to scrollable padding instead).
- Prefer `const` constructors where possible and maintain accessible touch targets (`>= 48x48`).

## Keyboard, Dynamic Elements & Overflow Prevention

- Every screen with text inputs must handle keyboard visibility cleanly via `SingleChildScrollView` / `ListView` with default `ScrollViewKeyboardDismissBehavior.manual` and tap-outside unfocus (never `onDrag` or custom swipe overrides that conflict with scrolling or platform back/swipe-back navigation) so all fields and action buttons remain reachable without `RenderFlex` overflow.
- Avoid rigid fixed heights on dynamic layouts; support portrait, landscape, and compact viewports safely.
- Ensure dropdowns (`isExpanded: true`, bounded `menuMaxHeight`), bottom sheets (`isScrollControlled: true`, `viewInsets` bottom padding, scrollable body), dialogs (`ConstrainedBox` + `SingleChildScrollView`), and popups never cause `RenderFlex` overflow or inaccessible content.
