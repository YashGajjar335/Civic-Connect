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

- **Status:** Implemented (matching `https://civic-connects-kappa.vercel.app/` prototype auth screen).
- **UI & Theme:** Responsive `AuthSplitLayout` (`< 760px` single-column, `>= 760px` 430px white rail + `#ECF0F3` backdrop), `CivicBrandLogo`, `Welcome back` header, Email & Password `CommonTextField` inputs with `Validator`, `Sign in` primary pill button, `Create an account` soft pill button (navigates to `RegisterScreen`), and `Explore demo` link button.
- **State Manager:** `LoginCubit` (`LoginInitial`, `LoginLoading`, `LoginSuccess`, `LoginFailure`).
- **Repository:** `LoginRepo` calling `ApiBaseHelper.post(ApiConst.login)` and `loginDemo()`.

### `RegisterScreen` (`lib/screens/non_auth/register/register.dart`)

- **Status:** Implemented (matching `https://civic-connects-kappa.vercel.app/` prototype sign-up screen).
- **UI & Theme:** Responsive `AuthSplitLayout`, `CivicBrandLogo`, `Create an account` header, Full name, Email, Password, and 12-digit `Aadhaar number · Demo only` `CommonTextField` inputs with `Validator`, `Create account` primary pill button, `Already registered? Sign in` soft pill button, and `Explore demo` link button.
- **State Manager:** `RegisterCubit` (`RegisterInitial`, `RegisterLoading`, `RegisterSuccess`, `RegisterFailure`).
- **Repository:** `RegisterRepo` calling `ApiBaseHelper.post(ApiConst.register)` (discarding dummy Aadhaar digits without transmitting) and `loginDemo()`.

### `HomeScreen` (`lib/screens/auth/home/home.dart`)

- **Status:** Partially Implemented (authenticated shell ready for Explore & Reports).
- **Behavior:** Displays the signed-in user or Demo Mode session, status pill, and `Sign out` button returning to `LoginScreen`.
- **State Manager:** `HomeCubit` (`HomeLoading`, `HomeLoaded`, `HomeSignedOut`).
- **Repository:** `HomeRepo`.
