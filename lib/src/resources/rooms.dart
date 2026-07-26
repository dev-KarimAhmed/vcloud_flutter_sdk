import '../models/v4_models.dart';
import 'base_resource.dart';

/// VCloud v4 resource for audio and video room management.
class Rooms extends BaseResource {
  /// Creates a rooms resource.
  const Rooms(super.client);

  /// Creates an instant audio room.
  Future<CreateRoomResponse> createQuickAudioRoom(
    CreateQuickRoomParams params,
  ) =>
      client.post(
        'rooms/create_quick_audio_room',
        params.toJson(),
        decoder: _createRoom,
      );

  /// Creates an instant video room.
  Future<CreateRoomResponse> createQuickVideoRoom(
    CreateQuickRoomParams params,
  ) =>
      client.post(
        'rooms/create_quick_video_room',
        params.toJson(),
        decoder: _createRoom,
      );

  /// Creates a scheduled audio room.
  Future<CreateRoomResponse> createScheduleAudioRoom(
    CreateScheduleRoomParams params,
  ) =>
      client.post(
        'rooms/create_schedule_audio_room',
        params.toJson(),
        decoder: _createRoom,
      );

  /// Creates a scheduled video room.
  Future<CreateRoomResponse> createScheduleVideoRoom(
    CreateScheduleRoomParams params,
  ) =>
      client.post(
        'rooms/create_schedule_video_room',
        params.toJson(),
        decoder: _createRoom,
      );

  /// Starts a scheduled room.
  Future<CreateRoomResponse> startScheduledRoom(
    StartScheduleRoomParams params,
  ) =>
      client.post(
        'rooms/start_schedule_room',
        params.toJson(),
        decoder: _createRoom,
      );

  /// Gets information about an active room.
  Future<GetActiveRoomResponse> getActiveRoomInfo(String roomId) => client.get(
        'rooms/get_active_room_info',
        params: {'room_id': roomId},
        decoder: (data) =>
            GetActiveRoomResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Gets information about all active rooms.
  Future<GetActiveRoomsResponse> getAllActiveRooms() => client.get(
        'rooms/get_active_rooms_info',
        decoder: (data) =>
            GetActiveRoomsResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Fetches historical rooms.
  Future<FetchPastRoomsResponse> fetchPastRooms(
    FetchPastRoomsParams params,
  ) =>
      client.post(
        'rooms/fetch_past_rooms',
        params.toJson(),
        decoder: (data) =>
            FetchPastRoomsResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Creates an invitation link for a room user.
  Future<InvitationLinkResponse> createInvitationLink(
    InvitationLinkParams params,
  ) =>
      client.post(
        'rooms/create_invitation_link',
        params.toJson(),
        decoder: (data) =>
            InvitationLinkResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Ends an active room.
  Future<EndRoomResponse> endRoom(String roomId) => client.post(
        'rooms/end_room',
        {'room_id': roomId},
        decoder: (data) =>
            EndRoomResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Joins a room through the signed v4 endpoint.
  Future<Map<String, dynamic>> joinRoom(RoomJoinParams params) => client.post(
        'rooms/join_room',
        params.toJson(),
        decoder: (data) => Map<String, dynamic>.from(data as Map),
      );

  /// Gets the signed v4 room-status payload.
  Future<Map<String, dynamic>> getRoomStatus(String roomId) => client.get(
        'rooms/room_status',
        params: {'room_id': roomId},
        decoder: (data) => Map<String, dynamic>.from(data as Map),
      );

  static CreateRoomResponse _createRoom(Object? data) =>
      CreateRoomResponse.fromJson(data as Map<String, dynamic>);
}
