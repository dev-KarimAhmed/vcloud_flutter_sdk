import 'package:dio/dio.dart';
import 'package:test/test.dart';
import 'package:vcloud/vcloud.dart';

void main() {
  group('deprecated v3 compatibility', () {
    test('quick-room helper delegates to the v4 rooms endpoint', () async {
      late RequestOptions request;
      final client = _legacyClient((options) {
        request = options;
        return {'status': true, 'room_id': 'room-1'};
      });

      final response = await client.createQuickAudioRoom(
        request: RoomCreationRequest(
          projectId: 'project-1',
          clientRoomId: 'client-1',
          name: 'Room',
          moderatorId: 'moderator-1',
          maxParticipants: 10,
          emptyTimeout: 60,
          metadata: const RoomMetadata(),
        ),
      );

      expect(response.roomId, 'room-1');
      expect(request.path, 'rooms/create_quick_audio_room');
    });

    test('room status remains an API-key-only v3 compatibility request',
        () async {
      late RequestOptions request;
      final client = _legacyClient((options) {
        request = options;
        return {'status': true, 'message': 'active'};
      });

      final response = await client.getRoomStatus(roomId: 'room-1');

      expect(response.message, 'active');
      expect(request.uri.path, '/api/v3/rooms/room_status');
      expect(request.headers['key'], 'api-key');
      expect(request.headers.containsKey('hash-signature'), isFalse);
    });
  });
}

VCloudClient _legacyClient(Map<String, dynamic> Function(RequestOptions) data) {
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: data(options),
            ),
          );
        },
      ),
    );
  return VCloudClient.fromConfig(
    const VCloudConfig(apiKey: 'api-key', secretKey: 'secret'),
    dio: dio,
    isDebug: false,
  );
}
