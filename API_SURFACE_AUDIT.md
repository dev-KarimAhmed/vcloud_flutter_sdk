# VCloud TypeScript SDK v4 vs Dart API Surface Audit

Sources:

- Qriib v4 TypeScript SDK docs: https://developers.qriib.dev/docs/v4/sdk
- Docs-linked npm package: `@vconnct/devkit@1.0.0`
- Dart public exports: `lib/vcloud.dart`

This is a Step 1 audit only. It does not propose implementation details or modify source code.

| TypeScript API (name + signature) | Function / purpose | Existing Dart equivalent (if any) | Status |
|---|---|---|---|
| `type VCloudConfig = { apiKey: string; secretKey: string; baseUrl?: string; timeout?: number }` | Configures the v4 SDK client, including API key, HMAC secret, base URL, and request timeout. | `VCloudClient({ Dio? dio, String? baseUrl, required String apiKey, Interceptor? interceptor, PrettyDioLogger? prettyDioLogger, bool isDebug = true })`; no `secretKey`, no `timeout`, no config type. | Outdated signature |
| `class VCloudClient` | Root v4 API client and owner of resource namespaces plus signed HTTP helpers. | `class VCloudClient` | Outdated signature |
| `new VCloudClient(config: VCloudConfig)` | Instantiates a signed v4 client from a single config object. | `VCloudClient({ ... named args ... })` | Outdated signature |
| `VCloudClient.rooms: Rooms` | Accesses room creation, lookup, invitation, history, and lifecycle methods. | None; room methods are flat on `VCloudClient`. | Missing |
| `VCloudClient.recordings: Recordings` | Accesses room recording data and recording URL helpers. | None; recording methods are flat on `VCloudClient`. | Missing |
| `VCloudClient.analytics: Analytics` | Accesses room analytics data. | None; analytics methods are flat on `VCloudClient`. | Missing |
| `VCloudClient.branding: Branding` | Accesses branding upload/create/update operations. | None | Missing |
| `VCloudClient.generateSignature(payload: string): Promise<string>` | Generates the Base64 HMAC SHA256 signature used in `hash-signature` headers. | None | Missing |
| `VCloudClient.get<T>(path, params?): Promise<T>` | Performs an authenticated signed GET request and returns typed JSON. | None public; uses private `Dio _dio` internally. | Missing |
| `VCloudClient.post<T>(path, body): Promise<T>` | Performs an authenticated signed JSON POST request. | None public | Missing |
| `VCloudClient.patch<T>(path, body): Promise<T>` | Performs an authenticated signed JSON PATCH request. | None public | Missing |
| `VCloudClient.postForm<T>(path, formData): Promise<T>` | Performs an authenticated multipart POST request for uploads. | None | Missing |
| `VCloudClient.patchForm<T>(path, formData): Promise<T>` | Performs an authenticated multipart PATCH request for uploads. | None | Missing |
| `class Rooms` | Resource class for managing video/audio rooms. | None | Missing |
| `Rooms.createQuickAudioRoom(params: CreateQuickRoomParams): Promise<CreateRoomResponse>` | Creates an instant audio-only room. | `VCloudClient.createQuickAudioRoom({ required RoomCreationRequest request })` using `/api/v3/...`. | Outdated signature |
| `Rooms.createQuickVideoRoom(params: CreateQuickRoomParams): Promise<CreateRoomResponse>` | Creates an instant video room. | `VCloudClient.createQuickVideoRoom({ required RoomCreationRequest request })` using `/api/v3/...`. | Outdated signature |
| `Rooms.createScheduleAudioRoom(params: CreateScheduleRoomParams): Promise<CreateRoomResponse>` | Creates an audio room scheduled for a future start time. | `VCloudClient.createScheduledAudioRoom({ required RoomCreationRequest request, required DateTime startAt })` | Outdated signature |
| `Rooms.createScheduleVideoRoom(params: CreateScheduleRoomParams): Promise<CreateRoomResponse>` | Creates a video room scheduled for a future start time. | `VCloudClient.createScheduledVideoRoom({ required RoomCreationRequest request, required DateTime startAt })` | Outdated signature |
| `Rooms.startScheduledRoom(params: StartScheduleRoomParams): Promise<CreateRoomResponse>` | Starts a previously scheduled room, optionally overriding its name. | `VCloudClient.startScheduledRoom({ required StartRoomRequest request }): Future<StartRoomResponse>` | Outdated signature |
| `Rooms.getActiveRoomInfo(roomId: string): Promise<GetActiveRoomResponse>` | Fetches information about one active room. | `VCloudClient.getActiveRoomInfo({ required String roomId }): Future<ActiveRoomResponse>` | Outdated signature |
| `Rooms.getAllActiveRooms(): Promise<GetActiveRoomsResponse>` | Lists all currently active rooms. | `VCloudClient.getActiveRoomsInfo(): Future<ActiveRoomsResponse>` | Outdated signature |
| `Rooms.fetchPastRooms(params: FetchPastRoomsParams): Promise<FetchPastRoomsResponse>` | Fetches historical room records by project and room IDs. | `VCloudClient.fetchPastRooms({ required FetchPastRoomsRequest request })` | Outdated signature |
| `Rooms.createInvitationLink(params: InvitationLinkParams): Promise<InvitationLinkResponse>` | Creates an invitation link for a user and role in a room. | `VCloudClient.createInvitationLink({ required CreateInvitationRequest request })`; Dart request lacks `user_id`. | Outdated signature |
| `Rooms.endRoom(roomId: string): Promise<EndRoomResponse>` | Terminates an active room. | `VCloudClient.endRoom({ required EndRoomRequest request })` | Outdated signature |
| `type RoomMetadata = { room_title: string; welcome_message: string }` | Carries display metadata shown in the room UI. | `RoomMetadata({ String? roomTitle, String? welcomeMessage })` | Outdated signature |
| `type CreateQuickRoomParams = { project_id; client_room_id; name?; moderator_id?; max_participants?: number \| string; empty_timeout?: number \| string; metadata? }` | Request body for instant audio/video room creation. | `RoomCreationRequest(projectId, name, clientRoomId?, moderatorId, maxParticipants, emptyTimeout, metadata)`; required/optional fields differ. | Outdated signature |
| `type CreateScheduleRoomParams extends CreateQuickRoomParams { start_at: string; empty_timeout: number \| string }` | Request body for scheduled audio/video room creation. | No dedicated type; uses `RoomCreationRequest` plus `DateTime startAt` argument. | Outdated signature |
| `type StartScheduleRoomParams = { room_id: string; name?: string }` | Request body for starting a scheduled room. | `StartRoomRequest(roomId, name)`; `name` required. | Outdated signature |
| `type FetchPastRoomsParams = { project_id; room_ids; from?; limit?; order_by?: 'ASC' \| 'DESC' }` | Request body for paged historical room lookups. | `FetchPastRoomsRequest(roomIds, from?, limit?, orderBy?)`; missing `projectId`, unrestricted `orderBy`. | Outdated signature |
| `type InvitationLinkParams = { room_id; user_id; role: 'admin' \| 'viewer' }` | Request body for creating a room invitation link. | `CreateInvitationRequest(roomId, role)`; missing `userId`. | Outdated signature |
| `type CreateRoomResponse = { room_id; final_link?; status; name?; client_room_id?; moderator_id?; max_participants?; empty_timeout?; metadata? }` | Response returned after room creation or scheduled room start. | `RoomCreationResponse(status, finalLink?, roomId?, message?, roomType?, startTime?)` | Outdated signature |
| `type ActiveRoomInfo = { room_id; status; moderator_id? }` | Minimal active room record used in v4 room list/detail responses. | `RoomInfo(data: RoomInfoData, participants: List<ParticipantsInfo>)` | Outdated signature |
| `type GetActiveRoomResponse = { status; msg?; room: ActiveRoomInfo }` | Wrapper response for a single active room lookup. | `ActiveRoomResponse(status, message, room?)` | Outdated signature |
| `type GetActiveRoomsResponse = { status; msg?; rooms: ActiveRoomInfo[] }` | Wrapper response for active room list lookup. | `ActiveRoomsResponse(status, message, rooms: List<RoomInfo>)` | Outdated signature |
| `type FetchPastRoomsResponse = { status; msg?; rooms?: ActiveRoomInfo[]; result?: ActiveRoomInfo[] }` | Wrapper response for historical room lookup. | `FetchPastRoomsResponse(status, rooms: RoomsData)` | Outdated signature |
| `type InvitationLinkResponse = { invitation_link?; invitation_url?; status? }` | Response containing generated invitation URL/link. | `InvitationResponse(invitationUrl?)` | Outdated signature |
| `type EndRoomResponse = { ended?; status?; msg? }` | Response returned after ending a room. | `EndRoomResponse(status, message)` | Outdated signature |
| `class Recordings` | Resource class for reading room recording data. | None | Missing |
| `Recordings.getRecording(roomId: string): Promise<RecordingData>` | Fetches recording data for a room. | `VCloudClient.getRecording({ required String roomId }): Future<GetRecordingResponse>` | Outdated signature |
| `Recordings.getRecordingUrls(roomId: string): Promise<string[]>` | Fetches and splits recording URLs into an array. | None | Missing |
| `type RecordingData = { room_id: string; url: string }` | Recording payload containing room ID and comma-separated recording URL string. | `RecordingInfo(roomId, url?)` | Outdated signature |
| `type RecordingResponse = { data: RecordingData; status: boolean }` | Wrapper response for recording data. | `GetRecordingResponse(status, recordings: List<RecordingInfo>)` | Outdated signature |
| `class Analytics` | Resource class for room analytics. | None | Missing |
| `Analytics.getAnalytics(roomId: string): Promise<Record<string, unknown>>` | Fetches analytics data for a room. | `VCloudClient.getAnalytics({ required String roomId }): Future<Map<String, dynamic>?>` | Outdated signature |
| `type AnalyticsResponse = { data: Record<string, unknown>; status: boolean }` | Wrapper response shape for analytics endpoint. | None typed; raw map only. | Missing |
| `class Branding` | Resource class for project branding operations. | None | Missing |
| `Branding.create(params: BrandingParams): Promise<BrandingResponse>` | Creates branding assets for a project. | None | Missing |
| `Branding.update(params: BrandingParams): Promise<BrandingResponse>` | Updates branding assets for a project. | None | Missing |
| `type BrandingParams = { project_id; fav_icon?: Blob \| Buffer; logo?: Blob \| Buffer; dark_logo?; mobile_logo?; mobile_dark_logo? }` | Multipart upload parameters for branding logos and favicon. | None | Missing |
| `type BrandingResponse = { message: Record<string, unknown>; branding: Record<string, unknown> }` | Response returned after branding create/update. | None | Missing |
| `class VCloudError extends Error { statusCode?; response? }` | Base SDK API exception containing status and raw response. | `VCloudException implements Exception { message; statusCode?; response? }` | Outdated signature |
| `class AuthError extends VCloudError` | Specific exception for authentication failures, usually HTTP 401. | None | Missing |
| `class ValidationError extends VCloudError { fields? }` | Specific exception for request validation failures, usually HTTP 400. | None | Missing |
| `class NotFoundError extends VCloudError { details? }` | Specific exception for missing resources, usually HTTP 404. | None | Missing |
| `class RateLimitError extends VCloudError { retryAfter? }` | Specific exception for rate limiting, usually HTTP 429. | None | Missing |
| No TS equivalent | v3 base URL constant without `/api/v4` path. | `vCloudBaseUrl = 'https://v.cloudapi.vconnct.me'`; TS default is v4 base URL with `/api/v4`. | Deprecated in TS but present in Dart |
| No TS equivalent | Runtime mutation helpers and explicit Dio close method. | `VCloudClient.setBaseUrl(String)`, `setApiKey(String)`, `close()` | Deprecated in TS but present in Dart |
| No TS equivalent | v3 room status endpoint. | `VCloudClient.getRoomStatus({ roomId })`, `RoomStatusResponse(status, message)` | Deprecated in TS but present in Dart |
| No TS equivalent | v3 join-room flow. | `VCloudClient.joinRoom({ JoinRoomRequest })`, `UserInfo`, `JoinRoomRequest`, `JoinRoomResponse` | Deprecated in TS but present in Dart |
| No TS equivalent | Role enum used by old Dart invitation request model. | `InvitationRole.admin/viewer`; TS uses string union `'admin' \| 'viewer'`. | Deprecated in TS but present in Dart |
| No TS equivalent | Detailed v3 room/participant response models. | `RoomsData`, `PastRoomInfo`, `RoomInfoData`, `ParticipantsInfo`, `Permission`, `Metadata`, `LockSettings` | Deprecated in TS but present in Dart |
