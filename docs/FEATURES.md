# Features

## Implemented

- **Design System & Theme (`lib/res/`):** Prototype-matched color tokens (`ResColors`), typography scale (`ResTextStyles`), radius/spacing tokens (`ResFonts`), and Material 3 `AppTheme.light` extracted from `https://civic-connects-kappa.vercel.app/`.
- **Reusable Common Widgets (`lib/widget/`):**
  - `CommonTextField` (`lib/widget/view/common_textfield.dart`) with built-in `title`, uniform input sizing, and optional `NOTE:` footer
  - `CommonButton` (`lib/widget/view/common_button.dart`) with `primary`, `soft`, and `link` variants
  - `CommonLoader` (`lib/widget/ui/common_loader.dart`)
  - `CivicBrandLogo` (`lib/widget/ui/civic_brand_logo.dart`)
  - `AuthSplitLayout` (`lib/widget/ui/auth_split_layout.dart`)
- **Centralized Form Validation (`lib/utils/validators/validator.dart`):** `isEmpty`, `isEmail`, `isPassword` (non-empty, min 8 chars, >= 1 uppercase, >= 1 lowercase, >= 1 number, >= 1 special character), `isAadhaar` (required 12-digit validation), `isPhone`, `isNumeric`, `isName`, `isConfirmPassword`, and `combine`.
- **Centralized Cross-Platform API Layer (`lib/utils/api/`):** `ApiBaseHelper` (`package:http`), `ApiConst`, `ApiResponse`, and `ApiException` supporting `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, auth bearer header injection, timeouts, network error mapping, and HTTP status handling (`400..504`).
- **Routing & Utilities (`lib/utils/`):** `AppRoutes` (`/login`, `/register`, `/home`), `AppConstants`, and `AppLogger`.
- **Firebase Setup & App Distribution (`lib/firebase_options.dart`, `lib/main.dart`, `distribute.sh`):** Configured Firebase (`firebase_core`, `firebase_analytics`, `firebase_crashlytics`) for Android (`google-services` `4.4.2`, `crashlytics` `3.0.7`), iOS, and Web via FlutterFire CLI (`civicconnect-160f5`), wired `AppTelemetry` across `MyApp`, `LoginScreen`, `RegisterScreen`, and `HomeScreen`, integrated Microsoft Clarity (`clarity_flutter`, `AppConstants.clarityProjectId`), and added `distribute.sh` to build and upload release APKs to Firebase App Distribution group `DoomCoders` (`doomcoders`).
- **Telemetry Service (`lib/services/app_telemetry.dart`):** Centralized Firebase Analytics (`FirebaseAnalyticsObserver`, `logScreenView`, `logEvent`, `setUserId`) and Crashlytics (`FlutterError.onError`, `PlatformDispatcher.instance.onError`, `recordError`, breadcrumbs) with test-safe `TelemetryBackend` abstraction.
- **Login Screen (`lib/screens/non_auth/login/`):** Required email (`Validator.isEmail`) and non-empty password (`Validator.isEmpty`) validation via `CommonTextField`, `LoginCubit` + `LoginRepo` API sign-in, loading state, error snackbar, navigation to `RegisterScreen`, and responsive layout.
- **Sign Up Screen (`lib/screens/non_auth/register/`):** Keyboard-responsive scrollable layout (`SingleChildScrollView` + `LayoutBuilder`) sized with `flutter_screenutil` (`393 x 852`), uniform `CommonTextField` inputs with built-in titles and `NOTE:` footers, required validation on Full name, Email, Password, Confirm password, and 12-digit Aadhaar number (`Validator.isAadhaar`), `RegisterCubit` + `RegisterRepo` API registration, and sign-in switch.

## Partially Implemented

- **Home Shell (`lib/screens/auth/home/`):** Authenticated landing shell displaying the signed-in session and `Sign out`; full Explore map/issue list UI is planned.
- **API Configuration (`lib/utils/api/api_const.dart`):** Base URL defaults to documented placeholder `https://api.example.com/v1` (overridable via `--dart-define=BASE_URL=...`) until backend URL is provided.

## Planned

- Explore / Issue feed & map view, Report issue flow, Saved places, Notifications, and Profile screens.
- Remaining shared widgets (`CommonDialog`, `CommonDivider`, `CommonEmptyView`).
- Persistent token storage service (`lib/services/`).

## Unknown

- Production backend `BASE_URL` and finalized REST response schemas.
