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
- **UI & Theme:** Responsive `AuthSplitLayout` (`< 760px` single-column, `>= 760px` 430px white rail + `#ECF0F3` backdrop), `CivicBrandLogo`, `Welcome back` header, Email & Password `CommonTextField` inputs with required `Validator` checks (password requires min 8 chars, 1 uppercase, 1 lowercase, 1 digit, and 1 special character), `Sign in` primary pill button, and `Create an account` soft pill button (navigates to `RegisterScreen`).
- **State Manager:** `LoginCubit` (`LoginInitial`, `LoginLoading`, `LoginSuccess`, `LoginFailure`).
- **Repository:** `LoginRepo` calling `ApiBaseHelper.post(ApiConst.login)`.

### `RegisterScreen` (`lib/screens/non_auth/register/register.dart`)

- **Status:** Implemented.
- **UI & Theme:** Responsive `AuthSplitLayout`, `CivicBrandLogo`, `Create an account` header, Full name, Email, Password, Confirm password, and 12-digit `Aadhaar number` `CommonTextField` inputs with required `Validator` checks (`Validator.isName`, `Validator.isEmail`, `Validator.isPassword`, `Validator.isConfirmPassword`, `Validator.isAadhaar`), `Create account` primary pill button, and `Already registered? Sign in` soft pill button.
- **State Manager:** `RegisterCubit` (`RegisterInitial`, `RegisterLoading`, `RegisterSuccess`, `RegisterFailure`).
- **Repository:** `RegisterRepo` calling `ApiBaseHelper.post(ApiConst.register)` with `name`, `email`, `password`, and `aadhaarNumber`.

### `HomeScreen` (`lib/screens/auth/home/home.dart`)

- **Status:** Partially Implemented (authenticated shell ready for Explore & Reports).
- **Behavior:** Displays the signed-in resident session, status pill, and `Sign out` button returning to `LoginScreen` (redirects to `LoginScreen` if initialized without an active session).
- **State Manager:** `HomeCubit` (`HomeLoading`, `HomeLoaded`, `HomeSignedOut`).
- **Repository:** `HomeRepo`.
