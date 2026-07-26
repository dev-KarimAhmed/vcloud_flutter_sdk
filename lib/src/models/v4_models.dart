import 'package:dio/dio.dart';

import 'participant_models.dart' show InvitationRole;
import 'room_models.dart' show RoomMetadata;

/// Configuration options for a signed VCloud v4 client.
class VCloudConfig {
  /// Creates VCloud v4 client configuration.
  const VCloudConfig({
    required this.apiKey,
    required this.secretKey,
    this.baseUrl,
    this.timeout = const Duration(seconds: 30),
  });

  /// VCloud API key.
  final String apiKey;

  /// Secret used to generate HMAC request signatures.
  final String secretKey;

  /// Optional v4 API base URL override.
  final String? baseUrl;

  /// Maximum duration allowed for one HTTP request.
  final Duration timeout;
}

/// Parameters for creating a project.
class CreateProjectParams {
  /// Creates project-creation parameters.
  const CreateProjectParams({
    required this.organizationId,
    required this.projectName,
    this.limits,
  });

  /// Organization that owns the project.
  final String organizationId;

  /// Project display name.
  final String projectName;

  /// Optional documented project limits configuration.
  final Map<String, dynamic>? limits;

  /// Converts the parameters to the VCloud v4 wire format.
  Map<String, dynamic> toJson() => {
        'organization_id': organizationId,
        'project_name': projectName,
        if (limits != null) 'limits': limits,
      };
}

/// Allowed project lifecycle states.
enum ProjectStatus { active, inactive }

/// User information accepted by v4 room-join endpoints.
class RoomUserInfo {
  /// Creates room-user information.
  const RoomUserInfo({
    required this.name,
    required this.role,
    this.isAdmin,
    this.isHidden,
  });

  /// User display name.
  final String name;

  /// User role accepted by the room endpoint.
  final String role;

  /// Whether the user is an administrator.
  final bool? isAdmin;

  /// Whether the user is hidden from other participants.
  final bool? isHidden;

  /// Converts the user data to the VCloud v4 wire format.
  Map<String, dynamic> toJson() => {
        'name': name,
        if (isAdmin != null) 'is_admin': isAdmin,
        if (isHidden != null) 'is_hidden': isHidden,
        'user_metadata': {'role': role},
      };
}

/// Parameters shared by documented v4 room-join endpoints.
class RoomJoinParams {
  /// Creates room-join parameters.
  const RoomJoinParams({required this.roomId, required this.userInfo});

  /// Room to join.
  final String roomId;

  /// Joining user information.
  final RoomUserInfo userInfo;

  /// Converts the parameters to the VCloud v4 wire format.
  Map<String, dynamic> toJson() => {
        'room_id': roomId,
        'user_info': userInfo.toJson(),
      };
}

/// Parameters for creating an instant audio or video room.
class CreateQuickRoomParams {
  /// Creates quick-room parameters.
  const CreateQuickRoomParams({
    required this.projectId,
    required this.clientRoomId,
    this.name,
    this.moderatorId,
    this.maxParticipants,
    this.emptyTimeout,
    this.metadata,
  });

  /// Project that owns the room.
  final String projectId;

  /// Caller-provided unique room identifier.
  final String clientRoomId;

  /// Optional display name for the room.
  final String? name;

  /// Optional room moderator identifier.
  final String? moderatorId;

  /// Maximum participants as an API-supported number or string.
  final Object? maxParticipants;

  /// Empty-room timeout as an API-supported number or string.
  final Object? emptyTimeout;

  /// Optional display metadata for the room.
  final RoomMetadata? metadata;

  /// Converts the parameters to the VCloud v4 wire format.
  Map<String, dynamic> toJson() => {
        'project_id': projectId,
        'client_room_id': clientRoomId,
        if (name != null) 'name': name,
        if (moderatorId != null) 'moderator_id': moderatorId,
        if (maxParticipants != null)
          'max_participants': _numberOrString(
            maxParticipants,
            'maxParticipants',
          ),
        if (emptyTimeout != null)
          'empty_timeout': _numberOrString(emptyTimeout, 'emptyTimeout'),
        if (metadata != null) 'metadata': metadata!.toJson(),
      };
}

/// Parameters for creating a scheduled audio or video room.
class CreateScheduleRoomParams extends CreateQuickRoomParams {
  /// Creates scheduled-room parameters.
  const CreateScheduleRoomParams({
    required super.projectId,
    required super.clientRoomId,
    required Object super.emptyTimeout,
    required this.startAt,
    super.name,
    super.moderatorId,
    super.maxParticipants,
    super.metadata,
  });

  /// Scheduled ISO-8601 start time.
  final String startAt;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'start_at': startAt,
      };
}

/// Parameters for fetching historical rooms.
class FetchPastRoomsParams {
  /// Creates historical-room query parameters.
  const FetchPastRoomsParams({
    required this.projectId,
    required this.roomIds,
    this.from,
    this.limit,
    this.orderBy,
  });

  /// Project from which rooms are fetched.
  final String projectId;

  /// Non-empty set of room identifiers to fetch.
  final List<String> roomIds;

  /// Pagination offset.
  final int? from;

  /// Maximum number of returned records.
  final int? limit;

  /// Sort direction: `ASC` or `DESC`.
  final String? orderBy;

  /// Converts the parameters to the VCloud v4 wire format.
  Map<String, dynamic> toJson() => {
        'project_id': projectId,
        'room_ids': roomIds,
        if (from != null) 'from': from,
        if (limit != null) 'limit': limit,
        if (orderBy != null) 'order_by': orderBy,
      };
}

/// Parameters for creating a room invitation link.
class InvitationLinkParams {
  /// Creates invitation-link parameters.
  const InvitationLinkParams({
    required this.roomId,
    this.userId,
    required this.role,
  });

  /// Room that owns the invitation.
  final String roomId;

  /// User the invitation is issued for, when applicable.
  final String? userId;

  /// Invitation role.
  final InvitationRole role;

  /// Converts the parameters to the VCloud v4 wire format.
  Map<String, dynamic> toJson() => {
        'room_id': roomId,
        if (userId != null) 'user_id': userId,
        'role': role.name,
      };
}

/// Parameters for starting a scheduled room.
class StartScheduleRoomParams {
  /// Creates scheduled-room start parameters.
  const StartScheduleRoomParams({required this.roomId, this.name});

  /// Room to start.
  final String roomId;

  /// Optional room name override.
  final String? name;

  /// Converts the parameters to the VCloud v4 wire format.
  Map<String, dynamic> toJson() => {
        'room_id': roomId,
        if (name != null) 'name': name,
      };
}

/// Response returned when the API creates or starts a room.
class CreateRoomResponse {
  /// Creates a room response from VCloud v4 fields.
  const CreateRoomResponse({
    required this.roomId,
    required this.status,
    this.finalLink,
    this.name,
    this.clientRoomId,
    this.moderatorId,
    this.maxParticipants,
    this.emptyTimeout,
    this.metadata,
  });

  /// Parses a VCloud v4 room response.
  factory CreateRoomResponse.fromJson(Map<String, dynamic> json) =>
      CreateRoomResponse(
        roomId: json['room_id'] as String,
        status: json['status'] as bool,
        finalLink: json['final_link'] as String?,
        name: json['name'] as String?,
        clientRoomId: json['client_room_id'] as String?,
        moderatorId: json['moderator_id'] as String?,
        maxParticipants: (json['max_participants'] as num?)?.toInt(),
        emptyTimeout: (json['empty_timeout'] as num?)?.toInt(),
        metadata: json['metadata'] is Map<String, dynamic>
            ? RoomMetadata.fromJson(json['metadata'] as Map<String, dynamic>)
            : null,
      );

  /// Server-assigned room identifier.
  final String roomId;

  /// Whether the operation succeeded.
  final bool status;

  /// Optional join URL.
  final String? finalLink;

  /// Optional room name.
  final String? name;

  /// Optional caller-provided room identifier.
  final String? clientRoomId;

  /// Optional moderator identifier.
  final String? moderatorId;

  /// Optional maximum participant count.
  final int? maxParticipants;

  /// Optional empty-room timeout.
  final int? emptyTimeout;

  /// Optional room metadata.
  final RoomMetadata? metadata;
}

/// Summary information for an active room.
class ActiveRoomInfo {
  /// Creates active-room information.
  const ActiveRoomInfo({
    required this.roomId,
    required this.status,
    this.moderatorId,
  });

  /// Parses active-room information.
  factory ActiveRoomInfo.fromJson(Map<String, dynamic> json) => ActiveRoomInfo(
        roomId: json['room_id'] as String,
        status: json['status'] as String,
        moderatorId: json['moderator_id'] as String?,
      );

  /// Server-assigned room identifier.
  final String roomId;

  /// Current room status.
  final String status;

  /// Optional moderator identifier.
  final String? moderatorId;
}

/// Response from an active-room lookup.
class GetActiveRoomResponse {
  /// Creates an active-room response.
  const GetActiveRoomResponse(
      {required this.status, required this.room, this.message});

  /// Parses an active-room response.
  factory GetActiveRoomResponse.fromJson(Map<String, dynamic> json) =>
      GetActiveRoomResponse(
        status: json['status'] as bool,
        message: (json['msg'] ?? json['message']) as String?,
        room: ActiveRoomInfo.fromJson(json['room'] as Map<String, dynamic>),
      );

  /// Whether the operation succeeded.
  final bool status;

  /// Optional API message.
  final String? message;

  /// Active-room information.
  final ActiveRoomInfo room;
}

/// Response from an active-room list lookup.
class GetActiveRoomsResponse {
  /// Creates an active-room list response.
  const GetActiveRoomsResponse({
    required this.status,
    required this.rooms,
    this.message,
  });

  /// Parses an active-room list response.
  factory GetActiveRoomsResponse.fromJson(Map<String, dynamic> json) =>
      GetActiveRoomsResponse(
        status: json['status'] as bool,
        message: (json['msg'] ?? json['message']) as String?,
        rooms: _roomList(json['rooms']),
      );

  /// Whether the operation succeeded.
  final bool status;

  /// Optional API message.
  final String? message;

  /// Active rooms.
  final List<ActiveRoomInfo> rooms;
}

/// Response from a historical-room lookup.
class FetchPastRoomsResponse {
  /// Creates a historical-room response.
  const FetchPastRoomsResponse({
    required this.status,
    this.message,
    this.rooms,
    this.result,
  });

  /// Parses a historical-room response.
  factory FetchPastRoomsResponse.fromJson(Map<String, dynamic> json) =>
      FetchPastRoomsResponse(
        status: json['status'] as bool,
        message: (json['msg'] ?? json['message']) as String?,
        rooms: json['rooms'] == null ? null : _roomList(json['rooms']),
        result: json['result'] == null ? null : _roomList(json['result']),
      );

  /// Whether the operation succeeded.
  final bool status;

  /// Optional API message.
  final String? message;

  /// Historical rooms returned in the `rooms` property.
  final List<ActiveRoomInfo>? rooms;

  /// Historical rooms returned in the alternate `result` property.
  final List<ActiveRoomInfo>? result;
}

/// Response from an invitation-link request.
class InvitationLinkResponse {
  /// Creates an invitation-link response.
  const InvitationLinkResponse({
    this.invitationLink,
    this.invitationUrl,
    this.status,
  });

  /// Parses an invitation-link response.
  factory InvitationLinkResponse.fromJson(Map<String, dynamic> json) =>
      InvitationLinkResponse(
        invitationLink: json['invitation_link'] as String?,
        invitationUrl: json['invitation_url'] as String?,
        status: json['status'] as bool?,
      );

  /// Primary invitation URL returned by v4.
  final String? invitationLink;

  /// Legacy invitation URL response field.
  final String? invitationUrl;

  /// Optional operation status.
  final bool? status;
}

/// Response from ending a room.
class EndRoomResponse {
  /// Creates an end-room response.
  const EndRoomResponse({this.ended, this.status = false, this.message});

  /// Parses an end-room response.
  factory EndRoomResponse.fromJson(Map<String, dynamic> json) =>
      EndRoomResponse(
        ended: json['ended'] as bool?,
        status: json['status'] as bool? ?? false,
        message: (json['msg'] ?? json['message']) as String?,
      );

  /// Whether the room was ended.
  final bool? ended;

  /// Operation status, false when the API omits the optional field.
  final bool status;

  /// Optional API message.
  final String? message;
}

/// Recording data returned for a room.
class RecordingData {
  /// Creates recording data.
  const RecordingData({required this.roomId, required this.url});

  /// Parses recording data.
  factory RecordingData.fromJson(Map<String, dynamic> json) => RecordingData(
        roomId: json['room_id'] as String,
        url: json['url'] as String,
      );

  /// Room that owns the recording.
  final String roomId;

  /// Comma-separated recording URLs.
  final String url;
}

/// Response envelope returned by the recording endpoint.
class RecordingResponse {
  /// Creates a recording response.
  const RecordingResponse({required this.data, required this.status});

  /// Parses a recording response.
  factory RecordingResponse.fromJson(Map<String, dynamic> json) =>
      RecordingResponse(
        data: RecordingData.fromJson(json['data'] as Map<String, dynamic>),
        status: json['status'] as bool,
      );

  /// Recording data.
  final RecordingData data;

  /// Whether the operation succeeded.
  final bool status;
}

/// Image files and project identifier for a branding update.
class BrandingParams {
  /// Creates branding parameters.
  const BrandingParams({
    required this.projectId,
    this.favIcon,
    this.logo,
    this.darkLogo,
    this.mobileLogo,
    this.mobileDarkLogo,
  });

  /// Project that receives the branding.
  final String projectId;

  /// Optional favicon image upload.
  final MultipartFile? favIcon;

  /// Optional primary logo upload.
  final MultipartFile? logo;

  /// Optional dark-theme logo upload.
  final MultipartFile? darkLogo;

  /// Optional mobile logo upload.
  final MultipartFile? mobileLogo;

  /// Optional mobile dark-theme logo upload.
  final MultipartFile? mobileDarkLogo;
}

/// Response returned by the branding endpoints.
class BrandingResponse {
  /// Creates a branding response.
  const BrandingResponse({required this.message, required this.branding});

  /// Parses a branding response.
  factory BrandingResponse.fromJson(Map<String, dynamic> json) =>
      BrandingResponse(
        message: _map(json['message']),
        branding: _map(json['branding']),
      );

  /// API message payload.
  final Map<String, dynamic> message;

  /// Branding payload.
  final Map<String, dynamic> branding;
}

/// Response envelope returned by the analytics endpoint.
class AnalyticsResponse {
  /// Creates an analytics response.
  const AnalyticsResponse({required this.data, required this.status});

  /// Parses an analytics response.
  factory AnalyticsResponse.fromJson(Map<String, dynamic> json) =>
      AnalyticsResponse(
        data: _map(json['data']),
        status: json['status'] as bool,
      );

  /// Analytics payload, whose schema varies by room configuration.
  final Map<String, dynamic> data;

  /// Whether the operation succeeded.
  final bool status;
}

Object _numberOrString(Object? value, String name) {
  if (value is num) {
    return value;
  }
  if (value is String) {
    return value;
  }
  throw ArgumentError.value(value, name, 'Must be a number or string.');
}

List<ActiveRoomInfo> _roomList(Object? value) {
  return (value as List<dynamic>)
      .map((room) => ActiveRoomInfo.fromJson(room as Map<String, dynamic>))
      .toList();
}

Map<String, dynamic> _map(Object? value) => Map<String, dynamic>.from(
      value as Map<dynamic, dynamic>? ?? const <String, dynamic>{},
    );
