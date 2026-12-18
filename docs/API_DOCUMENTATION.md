# API Documentation

## Centralized Networking Architecture

All HTTP calls are routed through `ApiBaseHelper` (`lib/utils/api/api_base_helper.dart`) using `package:http` (`http: ^1.7.0`), supporting Android, iOS, desktop, and Flutter Web.

- **Configuration:** `lib/utils/api/api_const.dart`
- **Response Wrapper:** `lib/utils/api/api_response.dart` (`ApiResponse<T>`)
- **Exception Hierarchy:** `lib/utils/api/api_exceptions.dart` (`sealed class ApiException`)

### Base URL & Timeouts

- **Base URL:** `ApiConst.baseUrl` via `String.fromEnvironment('BASE_URL', defaultValue: 'https://api.example.com/v1')` — **Placeholder / Unknown backend URL**.
- **Connect & Receive Timeouts:** `30 seconds` (`ApiConst.connectTimeout`, `ApiConst.receiveTimeout`).
- **Default Headers:** `Content-Type: application/json; charset=utf-8`, `Accept: application/json`, plus `Authorization: Bearer <token>` when `tokenProvider` returns a non-empty token and `requiresAuth` is `true`.

### Supported HTTP Methods

- `get(endpoint, {queryParameters, headers, requiresAuth})`
- `post(endpoint, {body, queryParameters, headers, requiresAuth})`
- `put(endpoint, {body, queryParameters, headers, requiresAuth})`
- `patch(endpoint, {body, queryParameters, headers, requiresAuth})`
- `delete(endpoint, {body, queryParameters, headers, requiresAuth})`

### Handled Status Codes & Exceptions

| Condition / Status | Exception Class |
|---|---|
| `400` | `BadRequestException` |
| `401` | `UnauthorizedException` (also invokes `onUnauthorized`) |
| `402` | `PaymentRequiredException` |
| `403` | `ForbiddenException` |
| `404` | `NotFoundException` |
| `422` | `ValidationException` |
| `429` | `TooManyRequestsException` |
| `500` | `InternalServerException` |
| `502` | `BadGatewayException` |
| `503` | `ServiceUnavailableException` |
| `504` | `GatewayTimeoutException` |
| Socket / TLS / HTTP error | `NetworkException` |
| Timeout | `RequestTimeoutException` |
| Invalid JSON | `FormatApiException` |
| Other | `UnknownApiException` |

## Endpoints

| Constant | Path | Status |
|---|---|---|
| `ApiConst.login` | `/auth/login` | **Wired in `LoginRepo` (mock fallback active on placeholder `BASE_URL`)** |
| `ApiConst.register` | `/auth/register` | **Wired in `RegisterRepo` (mock fallback active on placeholder `BASE_URL`)** |
| `ApiConst.verifyOtp` | `/auth/verify-otp` | **Wired in `OtpVerificationRepo` (mock fallback active on placeholder `BASE_URL`)** |
| `ApiConst.resendOtp` | `/auth/resend-otp` | **Wired in `OtpVerificationRepo` (mock fallback active on placeholder `BASE_URL`)** |
| `ApiConst.forgotPassword` | `/auth/forgot-password` | **Wired in `LoginRepo` (mock fallback active on placeholder `BASE_URL`)** |
| `ApiConst.resetPassword` | `/auth/reset-password` | **Wired in `ChangePasswordRepo` (mock fallback active on placeholder `BASE_URL`)** |
| `ApiConst.refreshToken` | `/auth/refresh` | **Planned (Placeholder)** |
| `ApiConst.profile` | `/user/profile` | **Planned (Placeholder)** |
| `ApiConst.issues` | `/issues` | **Wired in `ExploreRepo` (`GET`) & `ReportRepo` (`POST`) (mock fallback active on placeholder `BASE_URL`)** |

## Platform Notes & Caveats

- **Android Release Builds:** `<uses-permission android:name="android.permission.INTERNET" />` is configured in `android/app/src/main/AndroidManifest.xml`.
- **Cross-Platform Networking:** `ApiBaseHelper` uses `package:http` (`http.Client`), avoiding `dart:io` dependencies so repositories work identically on mobile, desktop, and Flutter Web.
