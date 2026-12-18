# Features

## Implemented

- **Design System & Theme (`lib/res/`):** Prototype-matched color tokens (`ResColors`), typography scale (`ResTextStyles`), radius/spacing tokens (`ResFonts`), and Material 3 `AppTheme.light` extracted from `https://civic-connects-kappa.vercel.app/`.
- **Reusable Common Widgets (`lib/widget/`):**
  - `CommonTextField` (`lib/widget/view/common_textfield.dart`) with built-in `title`, uniform input sizing, and optional `NOTE:` footer
  - `CommonButton` (`lib/widget/view/common_button.dart`) with `primary`, `soft`, and `link` variants
  - `CommonLoader` (`lib/widget/ui/common_loader.dart`)
  - `CivicBrandLogo` (`lib/widget/ui/civic_brand_logo.dart`)
  - `AuthSplitLayout` (`lib/widget/ui/auth_split_layout.dart`)
- **Centralized Form Validation (`lib/utils/validators/validator.dart`):** `isEmpty`, `isEmail`, `isPassword` (non-empty, min 8 chars, >= 1 uppercase, >= 1 lowercase, >= 1 number, >= 1 special character), `isAadhaar` (required 12-digit validation), `isOtp` (required 6-digit validation), `isPhone`, `isNumeric`, `isName`, `isConfirmPassword`, and `combine`.
- **Centralized Cross-Platform API Layer (`lib/utils/api/`):** `ApiBaseHelper` (`package:http`), `ApiConst`, `ApiResponse`, and `ApiException` supporting `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, auth bearer header injection, timeouts, network error mapping, and HTTP status handling (`400..504`).
- **Prototype Mock Auth Store (`lib/services/mock_auth_store.dart`):** Local/mock repository authentication state supporting Sign Up, Login, static OTP (`123456`), and Password Reset when `BASE_URL` uses the default placeholder.
- **Routing & Utilities (`lib/utils/`):** `AppRoutes` (`/login`, `/register`, `/home`, `/report`), `AppConstants`, and `AppLogger`.
- **Firebase Setup & App Distribution (`lib/firebase_options.dart`, `lib/main.dart`, `distribute.sh`):** Configured Firebase (`firebase_core`, `firebase_analytics`, `firebase_crashlytics`) for Android (`google-services` `4.4.2`, `crashlytics` `3.0.7`), iOS, and Web via FlutterFire CLI (`civicconnect-160f5`), wired `AppTelemetry` across `MyApp` and screens, integrated Microsoft Clarity (`clarity_flutter`, `AppConstants.clarityProjectId`), and added `distribute.sh` to build and upload release APKs to Firebase App Distribution group `DoomCoders` (`doomcoders`).
- **Telemetry Service (`lib/services/app_telemetry.dart`):** Centralized Firebase Analytics (`FirebaseAnalyticsObserver`, `logScreenView`, `logEvent`, `setUserId`) and Crashlytics (`FlutterError.onError`, `PlatformDispatcher.instance.onError`, `recordError`, breadcrumbs) with test-safe `TelemetryBackend` abstraction.
- **Centralized Reusable Permission Handler (`lib/services/app_permission_service.dart`, `lib/widget/view/common_permission_dialog.dart`):** Cross-platform runtime permission service (`AppPermissionService`) and universal `CommonPermissionDialog` supporting Location, Camera, Microphone, Photos, and Notifications with Android/iOS step-by-step Settings guidance, direct App Settings navigation (`openAppSettings()`), and `WidgetsBindingObserver` resume status re-checking.
- **Login & Forgot Password (`lib/screens/non_auth/login/`):** Required email (`Validator.isEmail`) and non-empty password (`Validator.isEmpty`) validation via `CommonTextField`, `LoginCubit` + `LoginRepo` sign-in, `Forgot password?` bottom sheet (`ForgotPasswordSheet`) routing to OTP Verification, loading state, error snackbar, navigation to `RegisterScreen`, and responsive layout.
- **Sign Up (`lib/screens/non_auth/register/`):** Keyboard-responsive scrollable layout (`SingleChildScrollView` + `LayoutBuilder`) sized with `flutter_screenutil` (`393 x 852`), uniform `CommonTextField` inputs with built-in titles and `NOTE:` footers, required validation on Full name, Email, Password, Confirm password, and 12-digit Aadhaar number (`Validator.isAadhaar`), `RegisterCubit` + `RegisterRepo` registration routing to OTP Verification, and sign-in switch.
- **OTP Verification Bottom Sheet (`lib/screens/non_auth/otp_verification/`, `lib/services/otp_timer_store.dart`):** Reusable bottom sheet (`OtpVerificationSheet`) for Sign Up and Forgot Password using `pinput` 6-box input (`Validator.isOtp`), `123456` static prototype OTP, Resend OTP control placed between the OTP input and Verify OTP button, and a 30-second countdown backed by persisted expiry timestamps (`SharedPreferences` + `WidgetsBindingObserver` resume sync).
- **Change Password Bottom Sheet (`lib/screens/non_auth/change_password/`):** Set and confirm new password bottom sheet (`ChangePasswordSheet`, `ChangePasswordCubit`, `ChangePasswordRepo`) closing back to Login with a confirmation snackbar after password reset.
- **Local Storage (`lib/services/local_session_store.dart`):** Persists authenticated `LoginSession` across restarts (`SharedPreferences`) and stores each logged-in user's selected Explore location (`saveExploreLocation` / `getExploreLocation`).
- **Explore Map Screen (`lib/screens/auth/explore/`, `lib/services/explore_location_service.dart`):** Interactive OpenFreeMap centered on Ahmedabad (`23.0225, 72.5714`) requiring GPS, map tap, or place search when no saved user location exists, paired with category chips, synchronized map pins & horizontal `PageView` cards (`ExploreIssueCard`), Filter & Sort sheet, Map layers sheet, `View all` Nearby Issues list, and issue detail sheet (`ExploreCubit` + `ExploreRepo`).
- **Saved & Alerts & Profile (`lib/screens/auth/saved/`, `alerts/`, `profile/`):** Dashboard tabs with AppBar titles (`Saved`, `Alerts`, `Profile`), alert-location subscriptions (`+ Add place`) & followed issues (`SavedCubit` + `SavedRepo`), simulated unread inbox with filter & `Mark all read` (`AlertsCubit` + `AlertsRepo`), private resident summary + runtime permission settings (`ProfileScreen`), and bottom-nav pill highlight + unread alert badge dot (`HomeScreen`).
- **Report Issue Workflow (`lib/screens/auth/report/`):** Two-step reporting wizard (`ReportCubit` + `ReportRepo` + `ReportCameraService`) featuring Step 1 OpenFreeMap location pin selection (`Confirm Location`, GPS recenter with centralized `CommonPermissionDialog` & manual placement) and Step 2 required category chips (`Pothole`, `Garbage`, `Water Leakage`, `Street Drainage`, `Plant/Tree Issues`, `Other`), validated title/description `CommonTextField` inputs, device camera capture (`image_picker`) with centralized Camera permission dialog & resume auto-capture, **Replace** / **Remove** photo actions, and submit state handling.

## Partially Implemented

- **Explore / Dashboard Live Feed:** Backend persistence uses prototype mock/local state on placeholder `BASE_URL` until the production REST API is connected.
- **API Configuration (`lib/utils/api/api_const.dart`):** Base URL defaults to documented placeholder `https://api.example.com/v1` (activating prototype mock auth; overridable via `--dart-define=BASE_URL=...`) until backend URL is provided.

## Planned

- Explore / Issue feed & map view, Report issue flow, Saved places, Notifications, and Profile screens.
- Remaining shared widgets (`CommonDialog`, `CommonDivider`, `CommonEmptyView`).
- Persistent token storage service (`lib/services/`).

## Unknown

- Production backend `BASE_URL` and finalized REST response schemas.
