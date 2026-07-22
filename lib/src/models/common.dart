import '../errors.dart';

/// Base URL for the V.cloud v3 API.
const String vCloudBaseUrl = 'https://v.cloudapi.vconnct.me';

/// Legacy VCloud exception type.
@Deprecated('Use VCloudError or a typed VCloud error instead.')
class VCloudException extends VCloudError {
  /// Creates a legacy VCloud exception.
  const VCloudException(super.message, {super.statusCode, super.response});
}
