import 'package:dio/dio.dart';
import 'package:test/test.dart';
import 'package:vcloud/vcloud.dart';

void main() {
  test('projects list accepts an optional organization filter', () async {
    final requests = <RequestOptions>[];
    final client = _client(requests, (_) => {'status': true});

    await client.projects.getAll(organizationId: 'organization-1');

    expect(requests.single.path, 'projects/get_projects');
    expect(requests.single.queryParameters, {
      'organization_id': 'organization-1',
    });
  });

  group('v4 resources', () {
    test('rooms use every documented v4 endpoint', () async {
      final requests = <RequestOptions>[];
      final client = _client(
        requests,
        (options) => switch (options.path) {
          'rooms/get_active_room_info' => {
              'status': true,
              'room': {'room_id': 'room-1', 'status': 'active'},
            },
          'rooms/get_active_rooms_info' => {
              'status': true,
              'rooms': [
                {'room_id': 'room-1', 'status': 'active'},
              ],
            },
          'rooms/fetch_past_rooms' => {'status': true, 'rooms': []},
          'rooms/create_invitation_link' => {
              'status': true,
              'invitation_link': 'https://example.test/invite',
            },
          'rooms/end_room' => {'status': true, 'ended': true},
          _ => {'status': true, 'room_id': 'room-1'},
        },
      );
      const quick = CreateQuickRoomParams(
        projectId: 'project-1',
        clientRoomId: 'client-1',
        metadata: RoomMetadata(),
      );
      const scheduled = CreateScheduleRoomParams(
        projectId: 'project-1',
        clientRoomId: 'client-1',
        emptyTimeout: 60,
        startAt: '2026-07-22T10:00:00Z',
        metadata: RoomMetadata(),
      );

      await client.rooms.createQuickAudioRoom(quick);
      await client.rooms.createQuickVideoRoom(quick);
      await client.rooms.createScheduleAudioRoom(scheduled);
      await client.rooms.createScheduleVideoRoom(scheduled);
      await client.rooms.startScheduledRoom(
        const StartScheduleRoomParams(roomId: 'room-1'),
      );
      await client.rooms.getActiveRoomInfo('room-1');
      await client.rooms.getAllActiveRooms();
      await client.rooms.fetchPastRooms(
        const FetchPastRoomsParams(projectId: 'project-1', roomIds: ['room-1']),
      );
      await client.rooms.createInvitationLink(
        const InvitationLinkParams(
          roomId: 'room-1',
          userId: 'user-1',
          role: InvitationRole.viewer,
        ),
      );
      await client.rooms.endRoom('room-1');

      expect(requests.map((request) => request.path), [
        'rooms/create_quick_audio_room',
        'rooms/create_quick_video_room',
        'rooms/create_schedule_audio_room',
        'rooms/create_schedule_video_room',
        'rooms/start_schedule_room',
        'rooms/get_active_room_info',
        'rooms/get_active_rooms_info',
        'rooms/fetch_past_rooms',
        'rooms/create_invitation_link',
        'rooms/end_room',
      ]);
    });

    test('recordings split trimmed, non-empty URLs', () async {
      final client = _client(
        <RequestOptions>[],
        (_) => {
          'status': true,
          'data': {
            'room_id': 'room-1',
            'url':
                ' https://example.test/one.mp4, ,https://example.test/two.mp4 ',
          },
        },
      );

      final urls = await client.recordings.getRecordingUrls('room-1');

      expect(urls, [
        'https://example.test/one.mp4',
        'https://example.test/two.mp4',
      ]);
    });

    test(
        'recordings expose the documented recording-link and project-list endpoints',
        () async {
      final requests = <RequestOptions>[];
      final client = _client(requests, (_) => {'status': true});

      await client.recordings.getRecordingLink('recording-1');
      await client.recordings.getProjectRecordings('project-1');

      expect(requests.map((request) => request.path), [
        'recordings/get_recording_link/recording-1',
        'recordings/get_records',
      ]);
      expect(requests.last.queryParameters, {'project_id': 'project-1'});
    });

    test('projects use the documented signed v4 endpoints', () async {
      final requests = <RequestOptions>[];
      final client = _client(requests, (_) => {'status': true});

      await client.projects.create(
        const CreateProjectParams(
          organizationId: 'organization-1',
          projectName: 'Project One',
        ),
      );
      await client.projects.get('project-1');
      await client.projects.getAll();
      await client.projects.update('project-1', {'name': 'Updated'});
      await client.projects.updateStatus('project-1', ProjectStatus.active);

      expect(requests.map((request) => request.path), [
        'projects/create_project',
        'projects/get_project',
        'projects/get_projects',
        'projects/update_project/project-1',
        'projects/update_project_status',
      ]);
      expect(requests.map((request) => request.method),
          ['POST', 'GET', 'GET', 'PUT', 'PUT']);
      expect(requests[1].queryParameters, {'project_id': 'project-1'});
      expect(requests.last.queryParameters, {'project_id': 'project-1'});
    });

    test('rooms and webhooks expose the documented v4 room event endpoints',
        () async {
      final requests = <RequestOptions>[];
      final client = _client(requests, (_) => {'joined': true});
      const params = RoomJoinParams(
        roomId: 'room-1',
        userInfo: RoomUserInfo(name: 'Ada', role: 'attendee'),
      );

      await client.rooms.joinRoom(params);
      await client.rooms.getRoomStatus('room-1');
      await client.webhooks.getRoomEvents('room-1');
      await client.webhooks.joinRoom(params);

      expect(requests.map((request) => request.path), [
        'rooms/join_room',
        'rooms/room_status',
        'webhook/get_room_events/room-1',
        'webhook/get_room_events/room-1',
      ]);
      expect(requests.map((request) => request.method),
          ['POST', 'GET', 'GET', 'POST']);
    });

    test('analytics unwraps its response envelope', () async {
      final client = _client(
        <RequestOptions>[],
        (_) => {
          'status': true,
          'data': {'participants': 3}
        },
      );

      expect(
          await client.analytics.getAnalytics('room-1'), {'participants': 3});
    });

    test('branding update sends multipart PATCH data', () async {
      final requests = <RequestOptions>[];
      final client = _client(
        requests,
        (_) => {'message': {}, 'branding': {}},
      );

      await client.branding.update(
        BrandingParams(
          projectId: 'project-1',
          logo: MultipartFile.fromBytes([1], filename: 'logo.png'),
        ),
      );

      expect(requests.single.method, 'PATCH');
      expect(requests.single.path, 'branding');
      expect(requests.single.data, isA<FormData>());
    });
  });
}

VCloudClient _client(
  List<RequestOptions> requests,
  Map<String, dynamic> Function(RequestOptions options) data,
) {
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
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
    const VCloudConfig(apiKey: 'key', secretKey: 'secret'),
    dio: dio,
    isDebug: false,
  );
}
