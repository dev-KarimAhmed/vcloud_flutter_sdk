import '../vcloud_client.dart';

/// Shared base class for VCloud v4 API resources.
abstract class BaseResource {
  /// Creates a resource bound to [client].
  const BaseResource(this.client);

  /// Signed client used by this resource.
  final VCloudClient client;
}
