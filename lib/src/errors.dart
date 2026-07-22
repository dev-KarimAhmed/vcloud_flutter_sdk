/// Base exception for failed VCloud API requests.
class VCloudError implements Exception {
  /// Creates an API error with an optional HTTP status code and response body.
  const VCloudError(this.message, {this.statusCode, this.response});

  /// Human-readable error message returned by the API.
  final String message;

  /// HTTP status code returned by the API, when available.
  final int? statusCode;

  /// Parsed API response associated with the error, when available.
  final Object? response;

  @override
  String toString() =>
      'VCloudError: $message${statusCode == null ? '' : ' (Status: $statusCode)'}';
}

/// Thrown when the API key or request signature is invalid.
class AuthError extends VCloudError {
  /// Creates an authentication error.
  const AuthError([
    String message = 'Authentication failed: Invalid API key or signature',
  ]) : super(message, statusCode: 401);
}

/// Thrown when the API rejects request parameters.
class ValidationError extends VCloudError {
  /// Creates a validation error with optional field-level messages.
  const ValidationError(String message, {this.fields})
      : super(message, statusCode: 400);

  /// Validation messages indexed by field name.
  final Map<String, String>? fields;
}

/// Thrown when the requested VCloud resource does not exist.
class NotFoundError extends VCloudError {
  /// Creates a not-found error with optional API response details.
  const NotFoundError(String message, [this.details])
      : super(message, statusCode: 404, response: details);

  /// API response details for the missing resource.
  final Object? details;
}

/// Thrown when the API rate limit has been exceeded.
class RateLimitError extends VCloudError {
  /// Creates a rate-limit error with an optional retry delay in seconds.
  const RateLimitError({
    String message = 'Rate limit exceeded',
    this.retryAfter,
  }) : super(message, statusCode: 429);

  /// Number of seconds to wait before retrying, when supplied by the API.
  final int? retryAfter;
}
