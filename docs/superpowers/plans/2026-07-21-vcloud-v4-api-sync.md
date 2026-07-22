# VCloud v4 API Sync Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) or `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the Dart package's public API and wire behavior in line with the Qriib TypeScript v4 SDK while retaining practical, deprecated v3 compatibility shims.

**Architecture:** Make `VCloudClient` a signed v4 transport and expose scoped `Rooms`, `Recordings`, `Analytics`, and `Branding` resources. Keep JSON models in `lib/src/models/`, use `Dio` for all HTTP including multipart uploads, and isolate v3 wrappers from the v4 resource implementation.

**Tech Stack:** Dart 3, Flutter-compatible `Dio`, `package:crypto` for HMAC-SHA256, `package:test`.

## Global Constraints

- Source of truth: Qriib TypeScript SDK v4 docs and `@vconnct/devkit@1.0.0` declarations recorded in `API_SURFACE_AUDIT.md`.
- Do not change behavior outside this API synchronization.
- Preserve null safety and `package:lints/recommended.yaml` compliance.
- Use camel-case Dart fields and serialize API JSON using the TypeScript SDK's snake-case wire keys.
- Use `Future`, not JavaScript `Promise` equivalents.
- Use `Dio`'s `MultipartFile` for TypeScript `Blob | Buffer` branding parameters; this supports Flutter mobile, desktop, and web without importing `dart:io`.
- Do not log secrets, HMAC payloads, or raw authorization headers.
- Release this pre-1.0 breaking API update as `0.2.0`.
- Add `///` documentation to every new or changed public declaration.

## Compatibility Decision

This plan assumes the recommended policy: retain `joinRoom` and `getRoomStatus` as deprecated v3 compatibility calls, isolated from the v4 resource API. Their v3 endpoints must use a v3 base URL and API-key-only headers. All new APIs use v4 and require `secretKey` signing.

If this policy is not approved, omit the compatibility task for those two methods and remove them in the `0.2.0` release, documenting the v4 replacement for status as `client.rooms.getActiveRoomInfo(roomId)`.

## Planned File Structure

| File | Responsibility |
|---|---|
| `lib/src/errors.dart` | Typed v4 exception hierarchy and HTTP-status mapping. |
| `lib/src/models/v4_models.dart` | v4 configuration, parameter models, response models, and JSON conversion. |
| `lib/src/resources/base_resource.dart` | Shared protected client reference for v4 resources. |
| `lib/src/resources/rooms.dart` | v4 rooms endpoints. |
| `lib/src/resources/recordings.dart` | v4 recording lookup and URL splitting. |
| `lib/src/resources/analytics.dart` | v4 analytics lookup. |
| `lib/src/resources/branding.dart` | v4 multipart branding endpoints. |
| `lib/src/vcloud_client.dart` | Signed transport, public resources, deprecated root wrappers, and legacy routing. |
| `lib/vcloud.dart` | Complete public export barrel. |
| `lib/src/models/common.dart` | Deprecated compatibility aliases for the old exception/base URL symbols. |
| `lib/src/models/room_models.dart` | Deprecated v3 request/response adapters only. |
| `lib/src/models/participant_models.dart` | Deprecated v3 invitation and join models only. |
| `lib/src/models/recording_models.dart` | Deprecated v3 recording adapters only. |
| `test/v4/...` | Offline unit tests for v4 models, transport, resources, and errors. |
| `pubspec.yaml` | `crypto` dependency and version `0.2.0`. |
| `CHANGELOG.md` | Migration notes and the `0.2.0` release entry. |

---

### Task 1: Establish Test Support and the Crypto Dependency

**Files:**
- Modify: `pubspec.yaml`
- Create: `test/v4/test_dio_adapter.dart`
- Create: `test/v4/model_test.dart`

**Interfaces:**
- Produces a reusable `QueueHttpClientAdapter` that captures `RequestOptions` and returns queued JSON responses.
- Produces failing tests for `VCloudConfig`, `RoomMetadata`, and `CreateQuickRoomParams` before those types exist.

- [ ] **Step 1: Add model contract tests**

```dart
test('CreateQuickRoomParams uses v4 JSON keys', () {
  final params = CreateQuickRoomParams(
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
```

- [ ] **Step 2: Verify the test fails because v4 models are absent**

Run: `dart test test/v4/model_test.dart`

Expected: compilation failure mentioning `CreateQuickRoomParams`.

- [ ] **Step 3: Add the crypto dependency and release version**

Add a current Dart-3-compatible `crypto` release using `dart pub add crypto`, then set `version: 0.2.0` in `pubspec.yaml`. Do not add a platform-specific cryptography dependency.

- [ ] **Step 4: Add the queueing Dio adapter**

Implement `QueueHttpClientAdapter` as an `HttpClientAdapter` test double. It must retain the last `RequestOptions`, resolve queued `ResponseBody` values, and return a supplied status code and headers without network access.

- [ ] **Step 5: Confirm dependency resolution and the intended initial failure**

Run: `dart pub get && dart test test/v4/model_test.dart`

Expected: dependencies resolve; the test still fails only because the planned v4 models have not been implemented.

### Task 2: Define v4 Models and Typed Errors

**Files:**
- Create: `lib/src/models/v4_models.dart`
- Create: `lib/src/errors.dart`
- Modify: `lib/src/models/common.dart`
- Modify: `test/v4/model_test.dart`
- Create: `test/v4/errors_test.dart`

**Interfaces:**
- Produces `VCloudConfig`, `RoomMetadata`, `CreateQuickRoomParams`, `CreateScheduleRoomParams`, `FetchPastRoomsParams`, `InvitationLinkParams`, `StartScheduleRoomParams`, `CreateRoomResponse`, `ActiveRoomInfo`, `GetActiveRoomResponse`, `GetActiveRoomsResponse`, `FetchPastRoomsResponse`, `InvitationLinkResponse`, `EndRoomResponse`, `RecordingData`, `RecordingResponse`, `BrandingParams`, `BrandingResponse`, and `AnalyticsResponse`.
- Produces `VCloudError`, `AuthError`, `ValidationError`, `NotFoundError`, and `RateLimitError`.

- [ ] **Step 1: Add failing model and error tests**

```dart
test('NotFoundError retains status and response details', () {
  final error = NotFoundError('Room not found', {'room_id': 'missing'});

  expect(error.statusCode, 404);
  expect(error.details, {'room_id': 'missing'});
  expect(error.response, {'room_id': 'missing'});
});

test('RecordingData parses the v4 payload', () {
  final data = RecordingData.fromJson({
    'room_id': 'room-1',
    'url': 'https://example.test/one.mp4, https://example.test/two.mp4',
  });

  expect(data.roomId, 'room-1');
  expect(data.url, contains('one.mp4'));
});
```

- [ ] **Step 2: Verify the tests fail**

Run: `dart test test/v4/model_test.dart test/v4/errors_test.dart`

Expected: compilation failure because v4 models and errors are not defined.

- [ ] **Step 3: Implement model naming and wire conversion**

Use required Dart constructor fields when TypeScript marks the wire field required. Use nullable fields for TypeScript optional properties. For TypeScript `number | string`, accept `Object?` only after validating that it is a `num` or `String` in `toJson`; document the accepted values on `maxParticipants` and `emptyTimeout`.

Use the following Dart signatures as the public contract:

```dart
class VCloudConfig {
  const VCloudConfig({
    required this.apiKey,
    required this.secretKey,
    this.baseUrl,
    this.timeout = const Duration(seconds: 30),
  });
}

class CreateQuickRoomParams {
  const CreateQuickRoomParams({
    required this.projectId,
    required this.clientRoomId,
    this.name,
    this.moderatorId,
    this.maxParticipants,
    this.emptyTimeout,
    this.metadata,
  });
}

class CreateScheduleRoomParams extends CreateQuickRoomParams {
  const CreateScheduleRoomParams({
    required super.projectId,
    required super.clientRoomId,
    required this.startAt,
    required Object super.emptyTimeout,
    super.name,
    super.moderatorId,
    super.maxParticipants,
    super.metadata,
  });
}
```

- [ ] **Step 4: Implement typed errors without console output**

Make `VCloudError` implement `Exception` and retain `message`, `statusCode`, and `response`. Set fixed status codes in subclasses: `401`, `400`, `404`, and `429`. Keep `VCloudException` as a deprecated subclass of `VCloudError`; remove its constructor `print` side effect.

- [ ] **Step 5: Run the model and error tests**

Run: `dart format lib/src/models/v4_models.dart lib/src/errors.dart lib/src/models/common.dart test/v4 && dart test test/v4/model_test.dart test/v4/errors_test.dart`

Expected: PASS.

### Task 3: Implement Signed v4 Transport

**Files:**
- Modify: `lib/src/vcloud_client.dart`
- Create: `test/v4/client_transport_test.dart`

**Interfaces:**
- Produces `VCloudClient.fromConfig(VCloudConfig config, {Dio? dio, Interceptor? interceptor, PrettyDioLogger? prettyDioLogger, bool isDebug})`.
- Produces `Future<String> generateSignature(String payload)`.
- Produces public generic `get`, `post`, `patch`, `postForm`, and `patchForm` helpers with optional decoders.

- [ ] **Step 1: Write failing signature and request tests**

```dart
test('POST signs the exact JSON body that it sends', () async {
  final adapter = QueueHttpClientAdapter.json({'status': true});
  final client = VCloudClient.fromConfig(
    const VCloudConfig(apiKey: 'api-key', secretKey: 'secret'),
    dio: Dio()..httpClientAdapter = adapter,
  );

  await client.post<Map<String, dynamic>>(
    'rooms/create_quick_audio_room',
    {'client_room_id': 'room-1', 'project_id': 'project-1'},
  );

  expect(adapter.lastOptions!.headers['key'], 'api-key');
  expect(adapter.lastOptions!.headers['hash-signature'], isNotEmpty);
});
```

- [ ] **Step 2: Verify the transport test fails**

Run: `dart test test/v4/client_transport_test.dart`

Expected: compilation failure because `VCloudClient.fromConfig` and `post` do not exist.

- [ ] **Step 3: Implement HMAC and JSON transport**

Normalize signatures exactly as the TypeScript client does: replace `\r\n` with `\n`, trim the payload, HMAC with SHA-256 and `secretKey`, then Base64 encode the digest. For JSON requests, encode the map once with `jsonEncode`, sign that exact string, and send the same string as the Dio request body with `Content-Type: application/json`.

For GET requests, construct the path payload as `/api/v4/<path>` plus the ordered encoded query string and sign it before sending. Omit query entries whose values are `null`.

- [ ] **Step 4: Implement multipart transport and error mapping**

Use `FormData` and `MultipartFile`, sign only the `project_id` value for `postForm` and `patchForm`, and do not manually set a multipart content-type boundary. Map Dio failures by status code to the typed errors from Task 2. Parse `Retry-After` as an integer for `RateLimitError.retryAfter`.

- [ ] **Step 5: Run transport tests**

Run: `dart format lib/src/vcloud_client.dart test/v4/client_transport_test.dart && dart test test/v4/client_transport_test.dart`

Expected: PASS.

### Task 4: Add v4 Resources

**Files:**
- Create: `lib/src/resources/base_resource.dart`
- Create: `lib/src/resources/rooms.dart`
- Create: `lib/src/resources/recordings.dart`
- Create: `lib/src/resources/analytics.dart`
- Create: `lib/src/resources/branding.dart`
- Create: `test/v4/resources_test.dart`

**Interfaces:**
- Produces exact resource methods from the TypeScript SDK, returning `Future` equivalents.

- [ ] **Step 1: Add failing endpoint tests**

```dart
test('recordings.getRecordingUrls trims and removes blank URLs', () async {
  final urls = await client.recordings.getRecordingUrls('room-1');

  expect(urls, [
    'https://example.test/one.mp4',
    'https://example.test/two.mp4',
  ]);
});

test('branding.update sends a multipart PATCH to branding', () async {
  await client.branding.update(
    BrandingParams(projectId: 'project-1', logo: MultipartFile.fromBytes([1])),
  );

  expect(adapter.lastOptions!.method, 'PATCH');
  expect(adapter.lastOptions!.path, endsWith('/branding'));
});
```

- [ ] **Step 2: Verify the resource tests fail**

Run: `dart test test/v4/resources_test.dart`

Expected: compilation failure because the resource classes are absent.

- [ ] **Step 3: Implement `Rooms`**

Implement these methods and endpoint paths:

```dart
Future<CreateRoomResponse> createQuickAudioRoom(CreateQuickRoomParams params);
Future<CreateRoomResponse> createQuickVideoRoom(CreateQuickRoomParams params);
Future<CreateRoomResponse> createScheduleAudioRoom(CreateScheduleRoomParams params);
Future<CreateRoomResponse> createScheduleVideoRoom(CreateScheduleRoomParams params);
Future<CreateRoomResponse> startScheduledRoom(StartScheduleRoomParams params);
Future<GetActiveRoomResponse> getActiveRoomInfo(String roomId);
Future<GetActiveRoomsResponse> getAllActiveRooms();
Future<FetchPastRoomsResponse> fetchPastRooms(FetchPastRoomsParams params);
Future<InvitationLinkResponse> createInvitationLink(InvitationLinkParams params);
Future<EndRoomResponse> endRoom(String roomId);
```

Prefix endpoints with `rooms/` only; the client owns the `/api/v4` base path.

- [ ] **Step 4: Implement recordings, analytics, and branding**

Implement `Recordings.getRecording`, `Recordings.getRecordingUrls`, `Analytics.getAnalytics`, `Branding.create`, and `Branding.update`. `getRecording` returns the nested `RecordingResponse.data`. `getAnalytics` returns the nested `AnalyticsResponse.data`. Branding must add only non-null image fields under `fav_icon`, `logo`, `dark_logo`, `mobile_logo`, and `mobile_dark_logo`.

- [ ] **Step 5: Run resource tests**

Run: `dart format lib/src/resources test/v4/resources_test.dart && dart test test/v4/resources_test.dart`

Expected: PASS.

### Task 5: Expose the v4 Client Surface and Migrate the Export Barrel

**Files:**
- Modify: `lib/src/vcloud_client.dart`
- Modify: `lib/vcloud.dart`
- Create: `test/v4/public_api_test.dart`

**Interfaces:**
- Produces immutable `rooms`, `recordings`, `analytics`, and `branding` properties initialized from the same client instance.
- Produces exports for every TypeScript v4 public class and type.

- [ ] **Step 1: Add public-surface tests**

```dart
test('client exposes all v4 resources', () {
  final client = VCloudClient.fromConfig(
    const VCloudConfig(apiKey: 'key', secretKey: 'secret'),
  );

  expect(client.rooms, isA<Rooms>());
  expect(client.recordings, isA<Recordings>());
  expect(client.analytics, isA<Analytics>());
  expect(client.branding, isA<Branding>());
});
```

- [ ] **Step 2: Verify the public-surface test fails**

Run: `dart test test/v4/public_api_test.dart`

Expected: failure until the client wires in resources and the barrel exports them.

- [ ] **Step 3: Wire resources and document public members**

Initialize each resource in both client constructors. Add docs that direct new users to `VCloudClient.fromConfig`, explain that `secretKey` is required for signed v4 calls, and describe the resource ownership model.

- [ ] **Step 4: Export the complete v4 surface**

Update `lib/vcloud.dart` to export the client, resources, v4 models, errors, and retained legacy adapters. Avoid exporting implementation-only transport helpers or the protected `BaseResource` class.

- [ ] **Step 5: Run public API tests and static analysis**

Run: `dart format lib/vcloud.dart lib/src/vcloud_client.dart test/v4/public_api_test.dart && dart test test/v4/public_api_test.dart && dart analyze`

Expected: PASS with no analyzer issues.

### Task 6: Add Deprecated v3 Adapters

**Files:**
- Modify: `lib/src/models/common.dart`
- Modify: `lib/src/models/room_models.dart`
- Modify: `lib/src/models/participant_models.dart`
- Modify: `lib/src/models/recording_models.dart`
- Modify: `lib/src/vcloud_client.dart`
- Create: `test/v4/legacy_compatibility_test.dart`

**Interfaces:**
- Retains old request and response types with `@Deprecated` annotations and migration messages.
- Retains root-level helpers that can deterministically delegate to v4 resource methods.

- [ ] **Step 1: Write failing wrapper tests**

```dart
test('deprecated quick-room helper delegates to rooms resource', () async {
  final response = await client.createQuickAudioRoom(
    request: RoomCreationRequest(
      projectId: 'project-1',
      clientRoomId: 'client-room-1',
      name: 'Room',
      moderatorId: 'moderator-1',
      maxParticipants: 10,
      emptyTimeout: 60,
      metadata: RoomMetadata(roomTitle: 'Room', welcomeMessage: 'Welcome'),
    ),
  );

  expect(response.roomId, 'room-1');
  expect(adapter.lastOptions!.path, contains('rooms/create_quick_audio_room'));
});
```

- [ ] **Step 2: Verify wrapper tests fail**

Run: `dart test test/v4/legacy_compatibility_test.dart`

Expected: failure until the deprecated adapter is implemented.

- [ ] **Step 3: Implement safe v4 delegating wrappers**

Keep deprecated root wrappers for quick/scheduled room creation, starting a room, active-room information, active-room lists, recordings, and analytics. Convert their old request models to v4 parameter models and convert v4 responses back to the old response type where the old fields can be represented exactly.

- [ ] **Step 4: Implement v3-only compatibility routing**

Retain `joinRoom` and `getRoomStatus` as deprecated methods. Derive the v3 base URL from the configured host, send only the legacy `key` header, and keep these calls separate from the signed v4 request helpers. Mark them with messages that identify the v4 status replacement and the lack of a v4 join endpoint.

For `CreateInvitationRequest`, add optional `userId` and delegate to v4 only when it is provided; otherwise route through the deprecated v3 compatibility endpoint. Mark the model and method deprecated.

- [ ] **Step 5: Document unavoidable breaking response changes**

Make v4 `EndRoomResponse` and `FetchPastRoomsResponse` the canonical exported types. Their v3 shapes cannot share the same null-safe field types. Preserve old conversion helpers with distinct deprecated names where required, and list the migration in the changelog.

- [ ] **Step 6: Run compatibility tests**

Run: `dart format lib/src/models lib/src/vcloud_client.dart test/v4/legacy_compatibility_test.dart && dart test test/v4/legacy_compatibility_test.dart`

Expected: PASS.

### Task 7: Release Documentation and Full Verification

**Files:**
- Modify: `CHANGELOG.md`
- Modify: `README.md` only if it contains constructor or endpoint examples contradicted by v4
- Modify: `pubspec.yaml`

**Interfaces:**
- Produces a documented `0.2.0` release with v4 configuration, resource usage, compatibility notes, and breaking-change guidance.

- [ ] **Step 1: Update the changelog**

Add a `## [0.2.0]` section before `0.1.0` that lists: v4 signed client support, new resource namespaces, recordings URL parsing, branding support, typed errors, deprecated v3 helpers, the required `secretKey`, and changed response models.

- [ ] **Step 2: Update stale usage examples only where needed**

Use this canonical example in affected documentation:

```dart
final client = VCloudClient.fromConfig(
  const VCloudConfig(
    apiKey: 'your-api-key',
    secretKey: 'your-secret-key',
  ),
);

final room = await client.rooms.createQuickVideoRoom(
  const CreateQuickRoomParams(
    projectId: 'project-id',
    clientRoomId: 'client-room-id',
  ),
);
```

- [ ] **Step 3: Run the focused and complete test suites**

Run: `dart test test/v4`

Expected: PASS.

Run: `dart test`

Expected: PASS; existing commented-out network tests remain non-executing.

- [ ] **Step 4: Format and analyze the package**

Run: `dart format --set-exit-if-changed lib test && dart analyze`

Expected: both commands exit successfully.

- [ ] **Step 5: Inspect the release diff**

Run: `git diff --check && git diff -- pubspec.yaml CHANGELOG.md lib test README.md`

Expected: no whitespace errors; the diff contains only v4 API-sync changes and documented compatibility adaptations.

## Coverage Review

- All TypeScript v4 exported resource classes and methods are covered by Tasks 4 and 5.
- All TypeScript v4 exported models and errors are covered by Task 2.
- HMAC signing, JSON requests, GET query signing, multipart requests, and error conversion are covered by Task 3.
- Legacy API retention and known non-equivalences are covered by Task 6.
- Versioning, changelog, documentation, formatting, analysis, and offline tests are covered by Task 7.

## Approval Gate

Do not begin implementation until the user approves this plan and confirms the v3-only compatibility policy described above.
