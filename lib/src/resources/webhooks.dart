import '../models/v4_models.dart';
import 'base_resource.dart';

/// VCloud v4 resource for room event and webhook operations.
class Webhooks extends BaseResource {
  /// Creates a webhooks resource.
  const Webhooks(super.client);

  /// Gets the event payload for a room.
  Future<Map<String, dynamic>> getRoomEvents(String roomId) => client.get(
        'webhook/get_room_events/$roomId',
        decoder: _map,
      );

  /// Joins a room through the documented webhook room-event endpoint.
  Future<Map<String, dynamic>> joinRoom(RoomJoinParams params) => client.post(
        'webhook/get_room_events/${params.roomId}',
        params.toJson(),
        decoder: _map,
      );

  static Map<String, dynamic> _map(Object? data) =>
      Map<String, dynamic>.from(data as Map);
}
