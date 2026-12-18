# Screen Documentation

## Inventory

| Screen | Location | Auth Scope | State Manager | Repository | Status |
|---|---|---|---|---|---|
| `LoginScreen` | `lib/screens/non_auth/login/login.dart` | Non-Auth | `LoginCubit` (`LoginState`) | `LoginRepo` | **Implemented** |
| `RegisterScreen` | `lib/screens/non_auth/register/register.dart` | Non-Auth | `RegisterCubit` (`RegisterState`) | `RegisterRepo` | **Implemented** |
| `OtpVerificationSheet` (Bottom Sheet) | `lib/screens/non_auth/otp_verification/otp_verification_sheet.dart` | Non-Auth | `OtpVerificationCubit` (`OtpVerificationState`) | `OtpVerificationRepo` | **Implemented** |
| `ChangePasswordSheet` (Bottom Sheet) | `lib/screens/non_auth/change_password/change_password_sheet.dart` | Non-Auth | `ChangePasswordCubit` (`ChangePasswordState`) | `ChangePasswordRepo` | **Implemented** |
| `HomeScreen` (Dashboard) | `lib/screens/auth/home/home.dart` | Auth | `HomeCubit` (`HomeState`) | `HomeRepo` | **Implemented (Dashboard Shell)** |
| `ExploreScreen` | `lib/screens/auth/explore/explore.dart` | Auth | `ExploreCubit` (`ExploreState`) | `ExploreRepo` | **Implemented (OpenFreeMap + OSM)** |
| `SavedScreen` | `lib/screens/auth/saved/saved.dart` | Auth | `SavedCubit` (`SavedState`) | `SavedRepo` | **Implemented** |
| `AlertsScreen` | `lib/screens/auth/alerts/alerts.dart` | Auth | `AlertsCubit` (`AlertsState`) | `AlertsRepo` | **Implemented** |
| `ProfileScreen` | `lib/screens/auth/profile/profile.dart` | Auth | — | — | **Implemented** |
| `ReportScreen` | `lib/screens/auth/report/report.dart` | Auth | `ReportCubit` (`ReportState`) | `ReportRepo` | **Implemented** |

## Details

### `LoginScreen` (`lib/screens/non_auth/login/login.dart`)

- **Status:** Implemented.
- **UI & Theme:** Responsive `AuthSplitLayout` (`< 760px` single-column, `>= 760px` 430px white rail + `#ECF0F3` backdrop), `CivicBrandLogo`, `Welcome back` header, Email & Password `CommonTextField` inputs with required `Validator` checks (`Validator.isEmail` and non-empty `Validator.isEmpty` for password), `Forgot password?` link opening `ForgotPasswordSheet` bottom sheet, `Sign in` primary pill button, `Create an account` soft pill button (pushes `RegisterScreen`), tap-outside keyboard dismissal with `ScrollViewKeyboardDismissBehavior.manual`, and `AppTelemetry` tracking.
- **State Manager:** `LoginCubit` (`LoginInitial`, `LoginLoading`, `LoginSuccess`, `LoginFailure`, `ForgotPasswordLoading`, `ForgotPasswordOtpSent`, `ForgotPasswordFailure`).
- **Repository:** `LoginRepo` (mock prototype auth via `MockAuthStore` when `BASE_URL` is placeholder, or `ApiBaseHelper.post(ApiConst.login)` / `ApiConst.forgotPassword`).

### `RegisterScreen` (`lib/screens/non_auth/register/register.dart`)

- **Status:** Implemented.
- **UI & Theme:** Keyboard-responsive scrollable `AuthSplitLayout` (`LayoutBuilder` + `SingleChildScrollView` with `ScrollViewKeyboardDismissBehavior.manual` and tap-outside unfocus) scaled via `flutter_screenutil` (`393 x 852`), `CivicBrandLogo`, `Create an account` header, uniform `CommonTextField` inputs with built-in `title` and `NOTE:` footer (Full name, Email, Password with requirement `NOTE:`, Confirm password with matching `NOTE:`, and 12-digit `Aadhaar number` with verification `NOTE:`), `Create account` primary pill button (opens `OtpVerificationSheet`), `Already registered? Sign in` soft pill button, and `AppTelemetry` tracking.
- **State Manager:** `RegisterCubit` (`RegisterInitial`, `RegisterLoading`, `RegisterSuccess`, `RegisterFailure`).
- **Repository:** `RegisterRepo` (mock prototype auth via `MockAuthStore` or `ApiBaseHelper.post(ApiConst.register)`).

### `OtpVerificationSheet` (`lib/screens/non_auth/otp_verification/otp_verification_sheet.dart`)

- **Status:** Implemented (Modal Bottom Sheet).
- **UI & Behavior:** Reusable bottom sheet for `OtpPurpose.signUp` and `OtpPurpose.forgotPassword`, using `pinput` 6-box input (`Validator.isOtp`), static prototype OTP `123456`, Resend OTP area between `Pinput` and `Verify OTP` (`Resend OTP in Xs` while counting down, `Resend OTP` button at `0s`), persisted expiry timestamp via `OtpTimerStore` (`SharedPreferences`) with `WidgetsBindingObserver` resume sync, returning results to navigate to `HomeScreen` (Sign Up) or open `ChangePasswordSheet` (Forgot Password).
- **State Manager:** `OtpVerificationCubit` (`OtpVerificationState`).
- **Repository:** `OtpVerificationRepo` (`verifyOtp`, `resendOtp`).

### `ChangePasswordSheet` (`lib/screens/non_auth/change_password/change_password_sheet.dart`)

- **Status:** Implemented (Modal Bottom Sheet).
- **UI & Behavior:** Overflow-safe bottom sheet with New password (`Validator.isPassword`) and Confirm new password (`Validator.isConfirmPassword`) fields with `NOTE:` footers, closing back to `LoginScreen` with a confirmation snackbar on update.
- **State Manager:** `ChangePasswordCubit` (`ChangePasswordState`).
- **Repository:** `ChangePasswordRepo` (`resetPassword`).

### `HomeScreen` Dashboard (`lib/screens/auth/home/home.dart`)

- **Status:** Implemented.
- **Behavior:** Bottom navigation bar with active pill highlights (`ResColors.navActivePill`) for **Explore**, **Saved**, **Alerts** (with unread red dot badge), and **Profile**, plus a central `+` `FloatingActionButton` navigating to `ReportScreen`, and sign-out returning to `LoginScreen`.
- **State Manager:** `HomeCubit` (`HomeLoading`, `HomeLoaded` with `selectedIndex`, `HomeSignedOut`).
- **Repository:** `HomeRepo`.

### `SavedScreen` (`lib/screens/auth/saved/saved.dart`)

- **Status:** Implemented.
- **UI & Behavior:** `"Saved"` AppBar title, `Alert locations` list with `+ Add place` bottom sheet & delete actions, and `Following · N` bookmarked civic issue cards (`ExploreIssueCard`) with unfollow support.
- **State Manager:** `SavedCubit` (`SavedState`).
- **Repository:** `SavedRepo`.

### `AlertsScreen` (`lib/screens/auth/alerts/alerts.dart`)

- **Status:** Implemented.
- **UI & Behavior:** `"Alerts"` AppBar title, unread filter toggle (`Icons.tune`), unread count summary, `Mark all read` button, category-tinted notification rows with unread indicators, and `'Alerts are simulated on this device.'` disclosure.
- **State Manager:** `AlertsCubit` (`AlertsState`).
- **Repository:** `AlertsRepo`.

### `ProfileScreen` (`lib/screens/auth/profile/profile.dart`)

- **Status:** Implemented.
- **UI & Behavior:** `"Profile"` AppBar title, centered avatar initials + resident identity + `Verified resident` label, clean divider menu rows (`My reports`, `Saved places and issues`, `Alert settings`, `App permissions` opening centralized `CommonPermissionDialog` controls, and `Sign out`), and centered `CivicBrandLogo` footer.

### `ReportScreen` (`lib/screens/auth/report/report.dart`)

- **Status:** Implemented.
- **UI & Behavior:** Two-step issue reporting wizard:
  1. **Select Location:** Interactive OpenFreeMap map with tap/pan pin adjustment, GPS recenter button wired to centralized `AppPermissionService` / `CommonPermissionDialog` (with resume auto-check and manual fallback), and `Confirm Location`.
  2. **Category, Details & Photo:** Required category selection (`Pothole`, `Garbage`, `Water Leakage`, `Street Drainage`, `Plant/Tree Issues`, `Other`), `CommonTextField` Title & Description with `Validator.isEmpty`, `Add Photo` camera capture via `ReportCameraService` (`image_picker`) and reusable Camera `CommonPermissionDialog` (open App Settings + resume capture), photo preview with **Replace** / **Remove**, full form validation, and loading/success/failure submit states.
- **State Manager:** `ReportCubit` (`ReportState`).
- **Repository:** `ReportRepo` (`submitIssue`).

### `ExploreScreen` (`lib/screens/auth/explore/explore.dart`)

- **Status:** Implemented.
- **UI & Behavior:** Interactive OpenFreeMap vector map centered initially on Ahmedabad (`23.0225, 72.5714`) with no pre-selected neighborhood until restored from `LocalSessionStore` (when signed in), granted via GPS, searched via autocomplete (`ExploreSearchSheet`), or pinned on the map; once set, category marker pins sync bidirectionally with horizontal `PageView` preview cards (`ExploreIssueCard`), Filter & Sort sheet, Map Layers sheet (`Standard`, `Simple`, `Night`, `Map labels`, `Alert radius`), `View all` Nearby Issues list, and issue detail sheet.
- **State Manager:** `ExploreCubit` (`ExploreState`).
- **Repository:** `ExploreRepo` (`fetchIssues`, `searchLocations`, `toggleBookmark`, `toggleSupport`).
