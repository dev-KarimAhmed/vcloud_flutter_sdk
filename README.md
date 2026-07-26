# V.cloud Flutter SDK

A Dart and Flutter client for the VCloud v4 API.

For a complete API guide, see [the SDK reference](docs/API_REFERENCE.md).

## Install

```yaml
dependencies:
  vcloud: ^0.2.0
```

## V4 client

VCloud v4 signs every request with an API key and secret key. Keep the secret
key out of untrusted client applications; use a trusted backend or another
secure secret-delivery strategy when appropriate.

```dart
import 'package:vcloud/vcloud.dart';

final client = VCloudClient.fromConfig(
  const VCloudConfig(
    apiKey: 'YOUR_API_KEY',
    secretKey: 'YOUR_SECRET_KEY',
  ),
);
```

## Rooms

```dart
final room = await client.rooms.createQuickVideoRoom(
  const CreateQuickRoomParams(
    projectId: 'project-id',
    clientRoomId: 'client-room-id',
    name: 'Daily stand-up',
    maxParticipants: 20,
    emptyTimeout: 300,
    metadata: RoomMetadata(
      roomTitle: 'Daily stand-up',
      welcomeMessage: 'Welcome',
    ),
  ),
);

print(room.finalLink);
```

Use `client.rooms` for quick and scheduled rooms, active room lookups,
historical rooms, invitation links, and room termination.

## Recordings, Analytics, and Branding

```dart
final urls = await client.recordings.getRecordingUrls('room-id');
final analytics = await client.analytics.getAnalytics('room-id');
```

Branding uploads accept `MultipartFile` values from Dio:

```dart
import 'package:dio/dio.dart';

await client.branding.update(
  BrandingParams(
    projectId: 'project-id',
    logo: MultipartFile.fromBytes([/* image bytes */], filename: 'logo.png'),
  ),
);
```

## Projects and webhooks

```dart
await client.projects.create(
  const CreateProjectParams(
    organizationId: 'organization-id',
    projectName: 'My project',
  ),
);

await client.projects.updateStatus('project-id', ProjectStatus.active);
final recordings = await client.recordings.getProjectRecordings('project-id');
final events = await client.webhooks.getRoomEvents('room-id');
```

Project update and webhook response schemas are intentionally returned as
`Map<String, dynamic>` because the v4 documentation defines them as open-ended
JSON objects.

## Errors

Requests throw `VCloudError` subclasses: `AuthError`, `ValidationError`,
`NotFoundError`, and `RateLimitError`.

```dart
try {
  await client.rooms.getActiveRoomInfo('room-id');
} on NotFoundError catch (error) {
  print(error.message);
}
```

## Migrating from v3

The old root-level methods remain available with `@Deprecated` annotations
where a compatible mapping is possible. Prefer the v4 resource API. The
deprecated `joinRoom` and `getRoomStatus` methods keep using VCloud v3 for
backward compatibility. New applications should use their signed v4
equivalents on `client.rooms`.
