# V.cloud Dart / Flutter SDK reference

`vcloud` is a Dart SDK for the Qriib / V.cloud v4 API. It provides a signed
HTTP client and resource-oriented APIs for rooms, projects, recordings,
analytics, branding, and room events.

This document describes the public API exposed by `package:vcloud/vcloud.dart`.
For endpoint-level service semantics, limits, and account setup, see the
[Qriib v4 documentation](https://developers.qriib.dev/docs/v4).

## Contents

- [Installation](#installation)
- [Security and authentication](#security-and-authentication)
- [Creating a client](#creating-a-client)
- [Rooms](#rooms)
- [Projects](#projects)
- [Recordings, analytics, and branding](#recordings-analytics-and-branding)
- [Webhooks and room events](#webhooks-and-room-events)
- [Errors](#errors)
- [Low-level transport](#low-level-transport)
- [Migration from v3](#migration-from-v3)

## Installation

```yaml
dependencies:
  vcloud: ^0.2.0
```

Then run `dart pub get` (or `flutter pub get`) and import the package:

```dart
import 'package:vcloud/vcloud.dart';
```

The package supports Dart SDK `>=3.0.0 <4.0.0`.

## Security and authentication

V4 requests use an API key and a Base64-encoded HMAC-SHA256 signature. The
SDK adds the `key` and `hash-signature` request headers automatically.

Keep `secretKey` on a trusted server. Do **not** embed it in a distributed
mobile, web, or desktop application where users can extract it. A production
Flutter app should call a backend that owns the V.cloud credentials, or use a
secure server-side credential-delivery design approved for your deployment.

For JSON `POST`, `PATCH`, and `PUT` calls, the SDK signs the encoded JSON
payload. For `GET` calls, it signs the v4 path and serialized query string.
For multipart branding requests, it signs the `project_id` field.

## Creating a client

```dart
final client = VCloudClient.fromConfig(
  const VCloudConfig(
    apiKey: 'YOUR_API_KEY',
    secretKey: 'YOUR_SECRET_KEY',
    // Optional. Defaults to https://v.cloudapi.vconnct.me/api/v4.
    // baseUrl: 'https://your-api.example/api/v4',
    // Optional. Defaults to 30 seconds.
    // timeout: Duration(seconds: 20),
  ),
);
```

`VCloudConfig` fields:

| Field | Required | Description |
| --- | --- | --- |
| `apiKey` | Yes | V.cloud API key sent in the `key` header. |
| `secretKey` | Yes | HMAC signing secret. |
| `baseUrl` | No | v4 API base URL override. |
| `timeout` | No | Connect, send, and receive timeout; defaults to 30 seconds. |

The client exposes resource instances:

```dart
client.rooms;
client.projects;
client.recordings;
client.analytics;
client.branding;
client.webhooks;
```

Call `client.close()` when the client is no longer needed. Pass `force: true`
to terminate active work immediately.

## Rooms

All room operations are under `client.rooms`.

### Quick rooms

```dart
final room = await client.rooms.createQuickVideoRoom(
  const CreateQuickRoomParams(
    projectId: 'project-id',
    clientRoomId: 'daily-standup-2026-07-26',
    name: 'Daily stand-up',
    moderatorId: 'moderator-id',
    maxParticipants: 20,
    emptyTimeout: 300,
    metadata: RoomMetadata(
      roomTitle: 'Daily stand-up',
      welcomeMessage: 'Welcome',
    ),
  ),
);

print(room.roomId);
print(room.finalLink);
```

- `createQuickAudioRoom(CreateQuickRoomParams)` creates an audio room.
- `createQuickVideoRoom(CreateQuickRoomParams)` creates an audio/video room.

`CreateQuickRoomParams` requires `projectId` and `clientRoomId`. Optional
values are `name`, `moderatorId`, `maxParticipants`, `emptyTimeout`, and
`metadata`. Participant and timeout values accept either a number or string,
matching the v4 API.

### Scheduled rooms

```dart
final room = await client.rooms.createScheduleAudioRoom(
  const CreateScheduleRoomParams(
    projectId: 'project-id',
    clientRoomId: 'planning-session',
    startAt: '2026-07-30T09:00:00Z',
    emptyTimeout: 600,
  ),
);

await client.rooms.startScheduledRoom(
  const StartScheduleRoomParams(roomId: 'room-id'),
);
```

- `createScheduleAudioRoom(CreateScheduleRoomParams)`
- `createScheduleVideoRoom(CreateScheduleRoomParams)`
- `startScheduledRoom(StartScheduleRoomParams)`

`CreateScheduleRoomParams` extends the quick-room parameters and additionally
requires `startAt` (an ISO-8601 timestamp) and `emptyTimeout`.

### Lookups and lifecycle

```dart
final active = await client.rooms.getActiveRoomInfo('room-id');
final allActive = await client.rooms.getAllActiveRooms();
final history = await client.rooms.fetchPastRooms(
  const FetchPastRoomsParams(
    projectId: 'project-id',
    roomIds: ['room-id-1', 'room-id-2'],
    limit: 20,
    orderBy: 'DESC',
  ),
);
await client.rooms.endRoom('room-id');
```

| Method | Return type | Purpose |
| --- | --- | --- |
| `getActiveRoomInfo(roomId)` | `GetActiveRoomResponse` | Gets one active room. |
| `getAllActiveRooms()` | `GetActiveRoomsResponse` | Lists active rooms. |
| `fetchPastRooms(params)` | `FetchPastRoomsResponse` | Fetches historical rooms for a project. |
| `endRoom(roomId)` | `EndRoomResponse` | Ends an active room. |
| `getRoomStatus(roomId)` | `Map<String, dynamic>` | Gets the v4 room-status payload. |

`FetchPastRoomsParams` requires `projectId` and `roomIds`; `from`, `limit`,
and `orderBy` are optional. The server may use either `rooms` or `result` in a
past-room response, and both are represented by `FetchPastRoomsResponse`.

### Invitations and joining

```dart
final invitation = await client.rooms.createInvitationLink(
  const InvitationLinkParams(
    roomId: 'room-id',
    userId: 'user-id',
    role: InvitationRole.viewer,
  ),
);

final joined = await client.rooms.joinRoom(
  const RoomJoinParams(
    roomId: 'room-id',
    userInfo: RoomUserInfo(
      name: 'Ada Lovelace',
      role: 'attendee',
    ),
  ),
);
```

`InvitationLinkParams.role` is `InvitationRole.admin` or
`InvitationRole.viewer`. `RoomUserInfo.role` is sent as
`user_metadata.role`; use the roles accepted by the endpoint, such as
`host`, `moderator`, `presenter`, or `attendee`.

Room joins and room status return open-ended JSON maps because the v4 docs do
not define a stable full response schema for them.

## Projects

Use `client.projects` to provision and manage projects.

```dart
final project = await client.projects.create(
  const CreateProjectParams(
    organizationId: 'organization-id',
    projectName: 'Customer meetings',
    limits: {
      'max_active_rooms': 10,
      'max_participants_per_room': 100,
    },
  ),
);

await client.projects.update('project-id', {
  'project_name': 'Customer meetings – EMEA',
  'enable_analytics': true,
});
await client.projects.updateStatus('project-id', ProjectStatus.active);
```

| Method | HTTP operation | Return type |
| --- | --- | --- |
| `create(CreateProjectParams)` | `POST /projects/create_project` | `Map<String, dynamic>` |
| `get(projectId)` | `GET /projects/get_project` | `Map<String, dynamic>` |
| `getAll()` | `GET /projects/get_projects` | `Map<String, dynamic>` |
| `update(projectId, params)` | `PUT /projects/update_project/{projectId}` | `Map<String, dynamic>` |
| `updateStatus(projectId, status)` | `PUT /projects/update_project_status` | `Map<String, dynamic>` |

`CreateProjectParams` requires `organizationId` and `projectName`; `limits`
is an optional map. Project updates deliberately accept a map so newly added
configuration properties can be used without waiting for an SDK release.
`ProjectStatus` is `active` or `inactive`.

## Recordings, analytics, and branding

### Recordings

```dart
final recording = await client.recordings.getRecording('room-id');
final urls = await client.recordings.getRecordingUrls('room-id');
final linkPayload = await client.recordings.getRecordingLink('recording-id');
final projectPayload =
    await client.recordings.getProjectRecordings('project-id');
```

`RecordingData` contains `roomId` and the original comma-separated `url`
value. `getRecordingUrls` is a convenience method that splits the value,
trims whitespace, and removes empty entries.

### Analytics

```dart
final analytics = await client.analytics.getAnalytics('room-id');
```

Analytics schemas vary by room configuration, so the method returns the
unwrapped `Map<String, dynamic>` data payload.

### Branding

Branding requests use `MultipartFile` from Dio.

```dart
import 'package:dio/dio.dart';

await client.branding.update(
  BrandingParams(
    projectId: 'project-id',
    logo: MultipartFile.fromBytes(
      imageBytes,
      filename: 'logo.png',
    ),
  ),
);
```

`BrandingParams` requires `projectId` and optionally accepts `favIcon`,
`logo`, `darkLogo`, `mobileLogo`, and `mobileDarkLogo`.

- `branding.create(params)` creates branding with a multipart `POST`.
- `branding.update(params)` updates branding with a multipart `PATCH`.

Both return `BrandingResponse`, with `message` and `branding` maps.

## Webhooks and room events

```dart
final events = await client.webhooks.getRoomEvents('room-id');

final joined = await client.webhooks.joinRoom(
  const RoomJoinParams(
    roomId: 'room-id',
    userInfo: RoomUserInfo(name: 'Ada', role: 'attendee'),
  ),
);
```

- `getRoomEvents(roomId)` sends `GET /webhook/get_room_events/{roomId}`.
- `joinRoom(params)` sends `POST /webhook/get_room_events/{roomId}`.

Both return `Map<String, dynamic>` because their documented response payloads
are open-ended.

## Errors

The SDK converts Dio HTTP failures into typed V4 errors:

| HTTP status | Error type | Extra information |
| --- | --- | --- |
| 400 | `ValidationError` | `fields`, when the API supplies field errors. |
| 401 | `AuthError` | Invalid API key or signature. |
| 404 | `NotFoundError` | `details` holds the response body. |
| 429 | `RateLimitError` | `retryAfter` is read from the `Retry-After` header. |
| Other / transport | `VCloudError` | `statusCode` and `response`, when available. |

```dart
try {
  await client.rooms.getActiveRoomInfo('room-id');
} on ValidationError catch (error) {
  print(error.fields);
} on RateLimitError catch (error) {
  // Retry only after observing retryAfter and applying your own retry policy.
  print(error.retryAfter);
} on VCloudError catch (error) {
  print('${error.statusCode}: ${error.message}');
}
```

## Low-level transport

The client exposes signed low-level methods for endpoints not yet wrapped by a
resource:

```dart
final json = await client.get<Map<String, dynamic>>('path', params: {
  'filter': 'value',
});
final created = await client.post<Map<String, dynamic>>('path', {'name': 'x'});
final changed = await client.patch<Map<String, dynamic>>('path', {'name': 'y'});
final replaced = await client.put<Map<String, dynamic>>('path', {'name': 'z'});
```

The generic return type must match the JSON shape unless a `decoder` callback
is provided. Multipart calls are available through `postForm` and `patchForm`.

## Migration from v3

The package retains root-level v3-compatible methods for existing users, but
they are deprecated. Prefer the v4 resources (`client.rooms`,
`client.projects`, and so on) for every new integration.

In particular, use `client.rooms.joinRoom(RoomJoinParams(...))` and
`client.rooms.getRoomStatus(roomId)` instead of the deprecated root-level
`joinRoom` and `getRoomStatus` methods. The latter continue to target v3 for
backward compatibility.
