# V.cloud Flutter SDK

A Dart and Flutter client for the VCloud v4 API.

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
deprecated `joinRoom` and `getRoomStatus` methods keep using VCloud v3 because
the TypeScript v4 SDK does not provide equivalent operations.
