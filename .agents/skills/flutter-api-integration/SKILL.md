---
name: flutter-api-integration
description: Implement REST API calls, models, and error handling through AGY's centralized ApiBaseHelper, ApiConst, ApiExceptions, and ApiResponse. Use when adding endpoints, creating screen repositories, or parsing JSON payloads.
---

# Flutter API Integration

Follow [GEMINI.md](../../../GEMINI.md) and [docs/API_DOCUMENTATION.md](../../../docs/API_DOCUMENTATION.md).

## When to Use

- Adding API endpoints to `lib/utils/api/api_const.dart`.
- Creating or updating a screen repository under `lib/screens/<auth|non_auth>/<screen>/repo/<screen>_repo.dart`.
- Parsing JSON responses into typed Dart models or handling HTTP/network errors.

## Development Workflow

1. Add or verify endpoint constants in `lib/utils/api/api_const.dart`.
2. Create or update the feature model with explicit `fromJson` / `toJson` methods using safe type casting.
3. Implement the repository method injecting `ApiBaseHelper` via constructor.
4. Call `apiHelper.get/post/put/patch/delete(...)`, parse `response.data`, and let typed `ApiException` subclasses propagate (or map domain-specific recovery cleanly).
5. Document new endpoints in `docs/API_DOCUMENTATION.md`.

## Architecture Rules

- **All HTTP calls go through `ApiBaseHelper` (`lib/utils/api/api_base_helper.dart`)**, backed by cross-platform `package:http`.
- **Only repositories call `ApiBaseHelper`.** Never call `ApiBaseHelper`, `http.Client`, `HttpClient`, or `dio` from UI widgets or BLoC/Cubit classes.
- **No duplicate networking or status-code switch statements** outside `lib/utils/api/`.
- Status codes `400, 401, 402, 403, 404, 422, 429, 500, 502, 503, 504`, timeouts, and socket failures are handled centrally via `ApiException`.
- Do not add `dio` or alternative networking packages to `pubspec.yaml` unless explicitly approved by the user.

## Coding Conventions

- Accept `ApiBaseHelper` via constructor in every repository (`final ApiBaseHelper _apiHelper;`).
- Offload heavy JSON parsing (>16ms / large arrays) with `Isolate.run` or `compute`.
- Validate JSON maps safely (`json['id'] as String? ?? ''`) rather than unsafe dynamic casts.
- Remember Android release builds require `<uses-permission android:name="android.permission.INTERNET" />` in `android/app/src/main/AndroidManifest.xml`.

## Good and Bad Examples

**Good — Repository using shared `ApiBaseHelper`:**

```dart
class ProfileRepo {
  final ApiBaseHelper _apiHelper;

  ProfileRepo(this._apiHelper);

  Future<UserProfile> fetchProfile() async {
    final response = await _apiHelper.get(ApiConst.profile);
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatApiException();
    }
    return UserProfile.fromJson(data);
  }
}
```

**Bad — Duplicating `HttpClient` or calling API inside BLoC:**

```dart
// WRONG: Direct HttpClient inside BLoC bypassing ApiBaseHelper and Repo
class ProfileCubit extends Cubit<ProfileState> {
  Future<void> load() async {
    final client = HttpClient();
    final req = await client.getUrl(Uri.parse('https://api.example.com/profile'));
  }
}
```

## Testing Requirements

- Unit test repository methods using a local `HttpServer` or a fake `ApiBaseHelper` for both 2xx responses and typed `ApiException` failures (`401`, `422`, `500`, `NetworkException`).

## Verification Checklist

- [ ] Endpoint defined in `lib/utils/api/api_const.dart`.
- [ ] Networking implemented only inside `<screen>_repo.dart` via `ApiBaseHelper`.
- [ ] Model parsing handles missing/unexpected JSON types safely.
- [ ] `docs/API_DOCUMENTATION.md` updated.
- [ ] `flutter analyze` and `flutter test` pass.
