---
trigger: always_on
description: Centralized REST API configuration, ApiBaseHelper usage, and HTTP error handling standards for AGY (civic_connect).
---

# API & Networking Standards

- **Single Networking Entrypoint:** Route all HTTP requests (`GET`, `POST`, `PUT`, `PATCH`, `DELETE`) through `ApiBaseHelper` (`lib/utils/api/api_base_helper.dart`).
- **Centralized Constants:** Keep base URL, timeouts, default headers, authorization bearer handling, and endpoint paths in `ApiConst` (`lib/utils/api/api_const.dart`).
- **Typed Error Handling:** Handle HTTP status codes `400, 401, 402, 403, 404, 422, 429, 500, 502, 503, 504`, request timeouts, JSON format errors, and socket/TLS failures centrally via `ApiException` (`lib/utils/api/api_exceptions.dart`) and `ApiResponse` (`lib/utils/api/api_response.dart`).
- **Repository-Only Calls:** Only screen repositories (`repo/<screen>_repo.dart`) may invoke `ApiBaseHelper`. Never duplicate `http.Client`, `HttpClient`, status-code switches, or networking logic inside UI widgets, BLoCs/Cubits, or across screens.
- **Dependency Constraint:** `ApiBaseHelper` uses `package:http` for cross-platform (mobile, desktop, and web) compatibility. Do not add `dio` or other networking packages to `pubspec.yaml` without explicit user approval.
