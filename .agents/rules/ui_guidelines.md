---
trigger: always_on
description: Strict UI widget creation, reuse, CommonTextField, and centralized Validator rules for AGY (civic_connect).
---

# UI & Validation Guidelines

## Mandatory Widget Creation Rules

1. **Repeated small `Container` in one screen:** Extract a **local helper function** (`Widget _buildBadge(...)`) instead of creating a separate widget class.
2. **Reused across multiple screens:** Place interactive components in `lib/widget/view/` (`CommonButton`, `CommonTextField`, `CommonDialog`) and static/presentational components in `lib/widget/ui/` (`CommonLoader`, `CommonDivider`, `CommonEmptyView`).
3. **Check before creating:** Always inspect `lib/widget/view/`, `lib/widget/ui/`, and `lib/res/` before creating new widgets or style tokens.
4. **No trivial wrapper classes:** Never create separate classes for simple `SizedBox`, `Divider`, `Padding`, or one-time decorative elements.
5. **Screen-specific complex UI:** Move complex, independently reusable, or stateful screen sub-components into `<screen>/widgets/`.
6. **Keep screens clean and readable:** Avoid over-engineering simple layouts.

## Centralized Inputs & Validation

- Always use `CommonTextField` (`lib/widget/view/common_textfield.dart`) instead of duplicating `TextFormField` styling, focus/controller wiring, or password visibility toggles.
- Always use `Validator` (`lib/utils/validators/validator.dart`) — `isEmpty`, `isEmail`, `isPassword`, `isPhone`, `isNumeric`, `isName`, `isConfirmPassword`, `isAadhaar`, `combine` — instead of inline validation regexes.
- Keep `GlobalKey<FormState>`, `TextEditingController`, and `FocusNode` on `State` (never inside `build()`) and dispose them in `dispose()`.

## Responsive Sizing (`flutter_screenutil`)

- Initialize `ScreenUtilInit` in `lib/main.dart` with iPhone 16 (`iOS 16`) logical dimensions `AppConstants.designSize` (`Size(393, 852)`), `minTextAdapt: true`, and `fontSizeResolver: FontSizeResolvers.radius`.
- Always use `flutter_screenutil` extensions for UI dimensions and typography: `.h` for heights/vertical spacing, `.w` for widths/horizontal spacing, `.sp` for font sizes, and `.r` for border radii (except desktop breakpoint comparisons in `LayoutBuilder`).

## Keyboard, Dynamic Content & Overflow Prevention (Global Rule)

- **Always account for keyboard visibility (`viewInsets`)** on every screen with inputs: keep `Scaffold.resizeToAvoidBottomInset: true` (default), wrap form/page content in `SingleChildScrollView` / `ListView` using default `ScrollViewKeyboardDismissBehavior.manual` (so scrolling never closes the keyboard or conflicts with drag/navigation gestures), and dismiss the keyboard via an explicit tap outside inputs (`GestureDetector(behavior: HitTestBehavior.translucent, onTap: () => FocusManager.instance.primaryFocus?.unfocus())`) while preserving standard platform back/swipe-back navigation stacks (`pushNamed` / `pop`).
- **Avoid rigid fixed heights** on screen containers or cards that hold variable text, validation errors, dropdowns, or dynamic lists; prefer `ConstrainedBox`, `Flexible`/`Expanded`, and scrollable viewports so content adapts safely across portrait, landscape, and compact viewports.
- **Make expandable & overlay UI overflow-safe:**
  - **Bottom sheets:** Use `isScrollControlled: true`, respect `MediaQuery.viewInsetsOf(context)` bottom padding, and wrap content in `SingleChildScrollView` / `ListView` inside `SafeArea`.
  - **Dialogs & popups:** Constrain width/height with `ConstrainedBox` and wrap multi-line or form content in `SingleChildScrollView`.
  - **Dropdowns & menus:** Use `isExpanded: true` (or `Flexible`) inside `Row`s and set bounded menu heights (`menuMaxHeight`) so long labels or large option lists never overflow.
- **No screen may produce `RenderFlex` overflow, layout exceptions, or inaccessible content** when the keyboard, dropdowns, bottom sheets, dialogs, or popups are opened across mobile, tablet, desktop, or landscape orientations.
