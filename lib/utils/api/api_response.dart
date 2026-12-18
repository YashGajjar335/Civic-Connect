/// Immutable wrapper representing a parsed HTTP response.
class ApiResponse<T> {
  /// HTTP status code returned by the server.
  final int statusCode;

  /// Parsed payload data of type [T].
  final T? data;

  /// Optional status or server message.
  final String? message;

  /// Response headers normalized as a map.
  final Map<String, String> headers;

  /// Raw response body string.
  final String rawBody;

  /// Creates an [ApiResponse].
  const ApiResponse({
    required this.statusCode,
    this.data,
    this.message,
    this.headers = const <String, String>{},
    this.rawBody = '',
  });

  /// Whether [statusCode] is in the 2xx success range.
  bool get isSuccess => statusCode >= 200 && statusCode < 300;

  /// Creates a copy of this response with a transformed [data] payload.
  ApiResponse<R> mapData<R>(R Function(T? data) mapper) {
    return ApiResponse<R>(
      statusCode: statusCode,
      data: mapper(data),
      message: message,
      headers: headers,
      rawBody: rawBody,
    );
  }
}
