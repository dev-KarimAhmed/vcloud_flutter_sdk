/// V.cloud API SDK
///
/// A Dart SDK for the V.cloud API that provides tools for building virtual
/// collaboration solutions with features like audio/video conferencing,
/// meeting management, participant control, and more.
library vcloud;

// Core client
export 'src/vcloud_client.dart' show VCloudClient;

// V4 errors and models
export 'src/errors.dart';
export 'src/models/v4_models.dart'
    show
        VCloudConfig,
        CreateProjectParams,
        ProjectStatus,
        RoomUserInfo,
        RoomJoinParams,
        CreateQuickRoomParams,
        CreateScheduleRoomParams,
        FetchPastRoomsParams,
        InvitationLinkParams,
        StartScheduleRoomParams,
        CreateRoomResponse,
        ActiveRoomInfo,
        GetActiveRoomResponse,
        GetActiveRoomsResponse,
        FetchPastRoomsResponse,
        InvitationLinkResponse,
        EndRoomResponse,
        RecordingData,
        RecordingResponse,
        BrandingParams,
        BrandingResponse,
        AnalyticsResponse;

// Common models and utilities
export 'src/models/common.dart' show VCloudException, vCloudBaseUrl;

// Room-related models
export 'src/models/room_models.dart'
    show
        RoomMetadata,
        RoomCreationRequest,
        RoomCreationResponse,
        StartRoomRequest,
        StartRoomResponse,
        RoomInfo,
        RoomStatusResponse,
        ActiveRoomResponse,
        ActiveRoomsResponse,
        EndRoomRequest,
        LegacyEndRoomResponse,
        FetchPastRoomsRequest,
        LegacyFetchPastRoomsResponse;

// Participant-related models
export 'src/models/participant_models.dart'
    show
        UserInfo,
        JoinRoomRequest,
        JoinRoomResponse,
        InvitationRole,
        CreateInvitationRequest,
        InvitationResponse;

// Recording-related models
export 'src/models/recording_models.dart'
    show RecordingInfo, GetRecordingResponse;

// V4 resources
export 'src/resources/analytics.dart' show Analytics;
export 'src/resources/branding.dart' show Branding;
export 'src/resources/recordings.dart' show Recordings;
export 'src/resources/rooms.dart' show Rooms;
export 'src/resources/projects.dart' show Projects;
export 'src/resources/webhooks.dart' show Webhooks;
