import 'package:test/test.dart';
import 'package:vcloud/vcloud.dart';

void main() {
  test('InvitationLinkParams supports an invitation body without user_id', () {
    const params = InvitationLinkParams(
      roomId: 'room-1',
      role: InvitationRole.viewer,
    );

    expect(params.toJson(), {
      'room_id': 'room-1',
      'role': 'viewer',
    });
  });

  group('v4 models', () {
    test('CreateQuickRoomParams uses v4 JSON keys', () {
      const params = CreateQuickRoomParams(
        projectId: 'project-1',
        clientRoomId: 'client-room-1',
        maxParticipants: 25,
        metadata: RoomMetadata(
          roomTitle: 'Daily stand-up',
          welcomeMessage: 'Welcome',
        ),
      );

      expect(params.toJson(), {
        'project_id': 'project-1',
        'client_room_id': 'client-room-1',
        'max_participants': 25,
        'metadata': {
          'room_title': 'Daily stand-up',
          'welcome_message': 'Welcome',
        },
      });
    });

    test('CreateScheduleRoomParams requires a schedule payload', () {
      const params = CreateScheduleRoomParams(
        projectId: 'project-1',
        clientRoomId: 'client-room-1',
        emptyTimeout: 60,
        startAt: '2026-07-22T10:00:00Z',
        metadata: RoomMetadata(),
      );

      expect(params.toJson()['start_at'], '2026-07-22T10:00:00Z');
      expect(params.toJson()['empty_timeout'], 60);
    });

    test('RecordingData parses the v4 payload', () {
      final data = RecordingData.fromJson({
        'room_id': 'room-1',
        'url': 'https://example.test/one.mp4, https://example.test/two.mp4',
      });

      expect(data.roomId, 'room-1');
      expect(data.url, contains('one.mp4'));
    });

    test('EndRoomResponse defaults missing status to false', () {
      final response = EndRoomResponse.fromJson({});

      expect(response.status, isFalse);
    });
  });
}
