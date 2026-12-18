# Features

## Implemented

- **Design System & Theme (`lib/res/`):** Prototype-matched color tokens (`ResColors`), typography scale (`ResTextStyles`), radius/spacing tokens (`ResFonts`), and Material 3 `AppTheme.light` extracted from `https://civic-connects-kappa.vercel.app/`.
- **Reusable Common Widgets (`lib/widget/`):**
  - `CommonTextField` (`lib/widget/view/common_textfield.dart`)
  - `CommonButton` (`lib/widget/view/common_button.dart`) with `primary`, `soft`, and `link` variants
  - `CommonLoader` (`lib/widget/ui/common_loader.dart`)
  - `CivicBrandLogo` (`lib/widget/ui/civic_brand_logo.dart`)
  - `AuthSplitLayout` (`lib/widget/ui/auth_split_layout.dart`)
- **Centralized Form Validation (`lib/utils/validators/validator.dart`):** `isEmpty`, `isEmail`, `isPassword` (non-empty, min 8 chars, >= 1 uppercase, >= 1 lowercase, >= 1 number, >= 1 special character), `isAadhaar` (required 12-digit validation), `isPhone`, `isNumeric`, `isName`, `isConfirmPassword`, and `combine`.
- **Centralized Cross-Platform API Layer (`lib/utils/api/`):** `ApiBaseHelper` (`package:http`), `ApiConst`, `ApiResponse`, and `ApiException` supporting `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, auth bearer header injection, timeouts, network error mapping, and HTTP status handling (`400..504`).
- **Routing & Utilities (`lib/utils/`):** `AppRoutes` (`/login`, `/register`, `/home`), `AppConstants`, and `AppLogger`.
- **Login Screen (`lib/screens/non_auth/login/`):** Email and strict password validation, `LoginCubit` + `LoginRepo` API sign-in, loading state, error snackbar, navigation to `RegisterScreen`, and responsive layout.
- **Sign Up Screen (`lib/screens/non_auth/register/`):** Required validation on Full name, Email, Password (min 8 chars, uppercase, lowercase, number, special character), Confirm password (`Validator.isConfirmPassword`), and 12-digit Aadhaar number (`Validator.isAadhaar`), `RegisterCubit` + `RegisterRepo` API registration, sign-in switch, and responsive layout.

## Partially Implemented

- **Home Shell (`lib/screens/auth/home/`):** Authenticated landing shell displaying the signed-in session and `Sign out`; full Explore map/issue list UI is planned.
- **API Configuration (`lib/utils/api/api_const.dart`):** Base URL defaults to documented placeholder `https://api.example.com/v1` (overridable via `--dart-define=BASE_URL=...`) until backend URL is provided.

## Planned

- Explore / Issue feed & map view, Report issue flow, Saved places, Notifications, and Profile screens.
- Remaining shared widgets (`CommonDialog`, `CommonDivider`, `CommonEmptyView`).
- Persistent token storage service (`lib/services/`).

## Unknown

- Production backend `BASE_URL` and finalized REST response schemas.
