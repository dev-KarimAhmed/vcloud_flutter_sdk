import '../models/v4_models.dart';
import 'base_resource.dart';

/// VCloud v4 resource for room analytics.
class Analytics extends BaseResource {
  /// Creates an analytics resource.
  const Analytics(super.client);

  /// Gets the analytics payload for [roomId].
  Future<Map<String, dynamic>> getAnalytics(String roomId) => client.get(
        'analytics/get_analytics',
        params: {'room_id': roomId},
        decoder: (data) =>
            AnalyticsResponse.fromJson(data as Map<String, dynamic>).data,
      );
}
