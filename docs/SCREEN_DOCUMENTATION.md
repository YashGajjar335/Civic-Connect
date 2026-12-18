# Screen Documentation

## Inventory

| Screen | Location | Auth Scope | State Manager | Repository | Status |
|---|---|---|---|---|---|
| `LoginScreen` | `lib/screens/non_auth/login/login.dart` | Non-Auth | `LoginCubit` (`LoginState`) | `LoginRepo` | **Implemented** |
| `HomeScreen` | `lib/screens/auth/home/home.dart` | Auth | `HomeCubit` (`HomeState`) | `HomeRepo` | **Partially Implemented (Auth Shell)** |
| `RegisterScreen` | `lib/screens/non_auth/register/register.dart` | Non-Auth | `RegisterCubit` (`RegisterState`) | `RegisterRepo` | **Implemented** |
| Explore / Reports | `lib/screens/auth/explore/` | Auth | `ExploreCubit` | `ExploreRepo` | **Planned** |

## Details

### `LoginScreen` (`lib/screens/non_auth/login/login.dart`)

- **Status:** Implemented.
- **UI & Theme:** Responsive `AuthSplitLayout` (`< 760px` single-column, `>= 760px` 430px white rail + `#ECF0F3` backdrop), `CivicBrandLogo`, `Welcome back` header, Email & Password `CommonTextField` inputs with required `Validator` checks (`Validator.isEmail` and non-empty `Validator.isEmpty` for password), `Sign in` primary pill button, `Create an account` soft pill button (pushes `RegisterScreen` onto the navigation stack), tap-outside keyboard dismissal with `ScrollViewKeyboardDismissBehavior.manual`, and `AppTelemetry` screen/event/error tracking.
- **State Manager:** `LoginCubit` (`LoginInitial`, `LoginLoading`, `LoginSuccess`, `LoginFailure`).
- **Repository:** `LoginRepo` calling `ApiBaseHelper.post(ApiConst.login)`.

### `RegisterScreen` (`lib/screens/non_auth/register/register.dart`)

- **Status:** Implemented.
- **UI & Theme:** Keyboard-responsive scrollable `AuthSplitLayout` (`LayoutBuilder` + `SingleChildScrollView` with `ScrollViewKeyboardDismissBehavior.manual` and tap-outside unfocus) scaled via `flutter_screenutil` (`393 x 852`), `CivicBrandLogo`, `Create an account` header, uniform `CommonTextField` inputs with built-in `title` and `NOTE:` footer (Full name, Email, Password with requirement `NOTE:`, Confirm password with matching `NOTE:`, and 12-digit `Aadhaar number` with verification `NOTE:`), required `Validator` checks (`Validator.isName`, `Validator.isEmail`, `Validator.isPassword`, `Validator.isConfirmPassword`, `Validator.isAadhaar`), `Create account` primary pill button, `Already registered? Sign in` soft pill button (pops back or opens `LoginScreen`), and `AppTelemetry` screen/event/error tracking.
- **State Manager:** `RegisterCubit` (`RegisterInitial`, `RegisterLoading`, `RegisterSuccess`, `RegisterFailure`).
- **Repository:** `RegisterRepo` calling `ApiBaseHelper.post(ApiConst.register)` with `name`, `email`, `password`, and `aadhaarNumber`.

### `HomeScreen` (`lib/screens/auth/home/home.dart`)

- **Status:** Partially Implemented (authenticated shell ready for Explore & Reports).
- **Behavior:** Displays the signed-in resident session, status pill, and `Sign out` button returning to `LoginScreen` (redirects to `LoginScreen` if initialized without an active session), with `AppTelemetry` screen view and sign-out tracking.
- **State Manager:** `HomeCubit` (`HomeLoading`, `HomeLoaded`, `HomeSignedOut`).
- **Repository:** `HomeRepo`.
