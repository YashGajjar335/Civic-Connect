/// Base exception hierarchy for centralized API and network error handling.
sealed class ApiException implements Exception {
  /// User-safe error description.
  final String message;

  /// HTTP status code when available, or `null` for transport errors.
  final int? statusCode;

  /// Optional parsed error payload from the server.
  final dynamic details;

  /// Optional raw response body for debugging.
  final String? rawBody;

  const ApiException({
    required this.message,
    this.statusCode,
    this.details,
    this.rawBody,
  });

  /// Maps an HTTP [statusCode] to a typed [ApiException].
  factory ApiException.fromStatusCode(
    int statusCode, {
    String? message,
    dynamic details,
    String? rawBody,
  }) {
    return switch (statusCode) {
      400 => BadRequestException(
        message: message ?? 'Invalid request. Please check your input.',
        details: details,
        rawBody: rawBody,
      ),
      401 => UnauthorizedException(
        message: message ?? 'Session expired. Please sign in again.',
        details: details,
        rawBody: rawBody,
      ),
      402 => PaymentRequiredException(
        message: message ?? 'Payment is required to complete this action.',
        details: details,
        rawBody: rawBody,
      ),
      403 => ForbiddenException(
        message:
            message ?? 'You do not have permission to perform this action.',
        details: details,
        rawBody: rawBody,
      ),
      404 => NotFoundException(
        message: message ?? 'Requested resource was not found.',
        details: details,
        rawBody: rawBody,
      ),
      422 => ValidationException(
        message: message ?? 'Submitted data failed server validation.',
        details: details,
        rawBody: rawBody,
      ),
      429 => TooManyRequestsException(
        message: message ?? 'Too many requests. Please try again later.',
        details: details,
        rawBody: rawBody,
      ),
      500 => InternalServerException(
        message: message ?? 'Internal server error. Please try again later.',
        details: details,
        rawBody: rawBody,
      ),
      502 => BadGatewayException(
        message: message ?? 'Bad gateway received from upstream server.',
        details: details,
        rawBody: rawBody,
      ),
      503 => ServiceUnavailableException(
        message: message ?? 'Service is temporarily unavailable.',
        details: details,
        rawBody: rawBody,
      ),
      504 => GatewayTimeoutException(
        message: message ?? 'Server gateway timed out. Please try again.',
        details: details,
        rawBody: rawBody,
      ),
      _ => UnknownApiException(
        message: message ?? 'Unexpected server error (HTTP $statusCode).',
        statusCode: statusCode,
        details: details,
        rawBody: rawBody,
      ),
    };
  }

  @override
  String toString() =>
      '$runtimeType(statusCode: $statusCode, message: $message)';
}

/// HTTP 400 Bad Request.
final class BadRequestException extends ApiException {
  const BadRequestException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 400);
}

/// HTTP 401 Unauthorized.
final class UnauthorizedException extends ApiException {
  const UnauthorizedException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 401);
}

/// HTTP 402 Payment Required.
final class PaymentRequiredException extends ApiException {
  const PaymentRequiredException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 402);
}

/// HTTP 403 Forbidden.
final class ForbiddenException extends ApiException {
  const ForbiddenException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 403);
}

/// HTTP 404 Not Found.
final class NotFoundException extends ApiException {
  const NotFoundException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 404);
}

/// HTTP 422 Unprocessable Entity.
final class ValidationException extends ApiException {
  const ValidationException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 422);
}

/// HTTP 429 Too Many Requests.
final class TooManyRequestsException extends ApiException {
  const TooManyRequestsException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 429);
}

/// HTTP 500 Internal Server Error.
final class InternalServerException extends ApiException {
  const InternalServerException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 500);
}

/// HTTP 502 Bad Gateway.
final class BadGatewayException extends ApiException {
  const BadGatewayException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 502);
}

/// HTTP 503 Service Unavailable.
final class ServiceUnavailableException extends ApiException {
  const ServiceUnavailableException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 503);
}

/// HTTP 504 Gateway Timeout.
final class GatewayTimeoutException extends ApiException {
  const GatewayTimeoutException({
    required super.message,
    super.details,
    super.rawBody,
  }) : super(statusCode: 504);
}

/// Network connectivity failure (no internet, DNS failure, TLS error).
final class NetworkException extends ApiException {
  const NetworkException({
    super.message = 'No internet connection. Please check your network.',
    super.details,
  });
}

/// Request or response exceeded configured timeout duration.
final class RequestTimeoutException extends ApiException {
  const RequestTimeoutException({
    super.message = 'Request timed out. Please try again.',
    super.details,
  });
}

/// Response body could not be parsed as expected JSON.
final class FormatApiException extends ApiException {
  const FormatApiException({
    super.message = 'Invalid response format received from server.',
    super.statusCode,
    super.details,
    super.rawBody,
  });
}

/// Fallback exception for unhandled status codes or unexpected failures.
final class UnknownApiException extends ApiException {
  const UnknownApiException({
    super.message = 'An unexpected error occurred.',
    super.statusCode,
    super.details,
    super.rawBody,
  });
}
