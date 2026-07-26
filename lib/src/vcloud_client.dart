import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import 'errors.dart';
import 'models/participant_models.dart';
import 'models/recording_models.dart';
import 'models/room_models.dart';
import 'models/v4_models.dart';
import 'resources/analytics.dart';
import 'resources/branding.dart';
import 'resources/recordings.dart';
import 'resources/rooms.dart';
import 'resources/projects.dart';
import 'resources/webhooks.dart';

/// Default base URL for VCloud v4 API requests.
const String vCloudV4BaseUrl = 'https://v.cloudapi.vconnct.me/api/v4';

/// Main client for signed VCloud v4 API requests.
class VCloudClient {
  VCloudClient._({
    required Dio dio,
    required String apiKey,
    required String? secretKey,
    required String baseUrl,
    required Duration timeout,
    this.interceptor,
    this.prettyDioLogger,
    required this.isDebug,
  })  : _dio = dio,
        _apiKey = apiKey,
        _secretKey = secretKey,
        _baseUrl = _ensureTrailingSlash(baseUrl),
        _basePath = _basePathFor(baseUrl),
        _legacyBaseUrl = _legacyBaseUrlFor(baseUrl) {
    _dio.options
      ..baseUrl = _baseUrl
      ..connectTimeout = timeout
      ..receiveTimeout = timeout
      ..sendTimeout = timeout
      ..headers = {'Content-Type': Headers.jsonContentType};

    if (isDebug) {
      _dio.interceptors.add(
        prettyDioLogger ??
            PrettyDioLogger(
              requestHeader: true,
              requestBody: true,
              responseBody: true,
              responseHeader: false,
              error: true,
              compact: true,
            ),
      );
    }
    if (interceptor != null) {
      _dio.interceptors.add(interceptor!);
    }

    rooms = Rooms(this);
    recordings = Recordings(this);
    analytics = Analytics(this);
    branding = Branding(this);
    projects = Projects(this);
    webhooks = Webhooks(this);
  }

  /// Creates a signed v4 client from explicit configuration.
  factory VCloudClient.fromConfig(
    VCloudConfig config, {
    Dio? dio,
    Interceptor? interceptor,
    PrettyDioLogger? prettyDioLogger,
    bool isDebug = false,
  }) {
    return VCloudClient._(
      dio: dio ?? Dio(),
      apiKey: config.apiKey,
      secretKey: config.secretKey,
      baseUrl: config.baseUrl ?? vCloudV4BaseUrl,
      timeout: config.timeout,
      interceptor: interceptor,
      prettyDioLogger: prettyDioLogger,
      isDebug: isDebug,
    );
  }

  /// Creates a VCloud client using the legacy named-parameter style.
  @Deprecated('Use VCloudClient.fromConfig(VCloudConfig(...)) for v4 requests.')
  factory VCloudClient({
    Dio? dio,
    String? baseUrl,
    required String apiKey,
    String? secretKey,
    Interceptor? interceptor,
    PrettyDioLogger? prettyDioLogger,
    bool isDebug = true,
  }) {
    return VCloudClient._(
      dio: dio ?? Dio(),
      apiKey: apiKey,
      secretKey: secretKey,
      baseUrl: baseUrl ?? vCloudV4BaseUrl,
      timeout: const Duration(seconds: 30),
      interceptor: interceptor,
      prettyDioLogger: prettyDioLogger,
      isDebug: isDebug,
    );
  }

  final Dio _dio;
  String _apiKey;
  final String? _secretKey;
  String _baseUrl;
  String _basePath;
  String _legacyBaseUrl;

  /// Optional interceptor registered on the underlying Dio client.
  final Interceptor? interceptor;

  /// Optional request logger registered when [isDebug] is true.
  final PrettyDioLogger? prettyDioLogger;

  /// Whether request logging is enabled.
  final bool isDebug;

  /// VCloud v4 rooms resource.
  late final Rooms rooms;

  /// VCloud v4 recordings resource.
  late final Recordings recordings;

  /// VCloud v4 analytics resource.
  late final Analytics analytics;

  /// VCloud v4 branding resource.
  late final Branding branding;

  /// VCloud v4 projects resource.
  late final Projects projects;

  /// VCloud v4 webhook resource.
  late final Webhooks webhooks;

  /// API key used for VCloud requests.
  String get apiKey => _apiKey;

  /// Configured v4 base URL.
  String get baseUrl => _baseUrl;

  /// Generates a Base64 HMAC-SHA256 signature for a request payload.
  Future<String> generateSignature(String payload) async {
    final secretKey = _secretKey;
    if (secretKey == null || secretKey.isEmpty) {
      throw StateError(
          'A secretKey is required for signed VCloud v4 requests.');
    }
    final normalizedPayload = payload.replaceAll('\r\n', '\n').trim();
    final digest = Hmac(sha256, utf8.encode(secretKey))
        .convert(utf8.encode(normalizedPayload));
    return base64.encode(digest.bytes);
  }

  /// Sends a signed GET request and returns its decoded JSON response.
  Future<T> get<T>(
    String path, {
    Map<String, Object?>? params,
    T Function(Object? data)? decoder,
  }) async {
    final query = _queryParameters(params);
    final queryString = Uri(queryParameters: query).query;
    final signaturePayload = queryString.isEmpty
        ? '$_basePath/$path'
        : '$_basePath/$path?$queryString';
    final headers = await _signedHeaders(signaturePayload);
    return _send<T>(
      () => _dio.get<dynamic>(
        path,
        queryParameters: query.isEmpty ? null : query,
        options: Options(headers: headers),
      ),
      decoder,
    );
  }

  /// Sends a signed JSON POST request and returns its decoded response.
  Future<T> post<T>(
    String path,
    Object body, {
    T Function(Object? data)? decoder,
  }) =>
      _sendJson<T>('POST', path, body, decoder);

  /// Sends a signed JSON PATCH request and returns its decoded response.
  Future<T> patch<T>(
    String path,
    Object body, {
    T Function(Object? data)? decoder,
  }) =>
      _sendJson<T>('PATCH', path, body, decoder);

  /// Sends a signed JSON PUT request and returns its decoded response.
  Future<T> put<T>(
    String path,
    Object body, {
    Map<String, Object?>? params,
    T Function(Object? data)? decoder,
  }) =>
      _sendJson<T>('PUT', path, body, decoder, params: params);

  /// Sends a signed multipart POST request and returns its decoded response.
  Future<T> postForm<T>(
    String path,
    FormData formData, {
    T Function(Object? data)? decoder,
  }) =>
      _sendForm<T>('POST', path, formData, decoder);

  /// Sends a signed multipart PATCH request and returns its decoded response.
  Future<T> patchForm<T>(
    String path,
    FormData formData, {
    T Function(Object? data)? decoder,
  }) =>
      _sendForm<T>('PATCH', path, formData, decoder);

  /// Updates the base URL used by subsequent VCloud requests.
  @Deprecated('Provide baseUrl through VCloudConfig instead.')
  void setBaseUrl(String url) {
    _baseUrl = _ensureTrailingSlash(url);
    _basePath = _basePathFor(url);
    _legacyBaseUrl = _legacyBaseUrlFor(url);
    _dio.options.baseUrl = _baseUrl;
  }

  /// Updates the API key used by subsequent requests.
  @Deprecated('Create a new VCloudClient with VCloudConfig instead.')
  void setApiKey(String key) {
    _apiKey = key;
  }

  /// Closes the underlying Dio client.
  void close({bool force = false}) {
    _dio.close(force: force);
  }

  /// Creates a quick audio room using the legacy root-level API.
  @Deprecated('Use client.rooms.createQuickAudioRoom(params) instead.')
  Future<RoomCreationResponse> createQuickAudioRoom({
    required RoomCreationRequest request,
  }) async {
    final response = await rooms.createQuickAudioRoom(_quickParams(request));
    return _legacyRoomCreationResponse(response);
  }

  /// Creates a quick video room using the legacy root-level API.
  @Deprecated('Use client.rooms.createQuickVideoRoom(params) instead.')
  Future<RoomCreationResponse> createQuickVideoRoom({
    required RoomCreationRequest request,
  }) async {
    final response = await rooms.createQuickVideoRoom(_quickParams(request));
    return _legacyRoomCreationResponse(response);
  }

  /// Creates a scheduled audio room using the legacy root-level API.
  @Deprecated('Use client.rooms.createScheduleAudioRoom(params) instead.')
  Future<RoomCreationResponse> createScheduledAudioRoom({
    required RoomCreationRequest request,
    required DateTime startAt,
  }) async {
    final response = await rooms.createScheduleAudioRoom(
      _scheduledParams(request, startAt),
    );
    return _legacyRoomCreationResponse(response);
  }

  /// Creates a scheduled video room using the legacy root-level API.
  @Deprecated('Use client.rooms.createScheduleVideoRoom(params) instead.')
  Future<RoomCreationResponse> createScheduledVideoRoom({
    required RoomCreationRequest request,
    required DateTime startAt,
  }) async {
    final response = await rooms.createScheduleVideoRoom(
      _scheduledParams(request, startAt),
    );
    return _legacyRoomCreationResponse(response);
  }

  /// Starts a scheduled room using the legacy root-level API.
  @Deprecated('Use client.rooms.startScheduledRoom(params) instead.')
  Future<StartRoomResponse> startScheduledRoom({
    required StartRoomRequest request,
  }) async {
    final response = await rooms.startScheduledRoom(
      StartScheduleRoomParams(roomId: request.roomId, name: request.name),
    );
    return StartRoomResponse(
      status: response.status,
      finalLink: response.finalLink,
      roomId: response.roomId,
    );
  }

  /// Gets a v3 room status using the legacy API-key-only endpoint.
  @Deprecated('Use client.rooms.getRoomStatus(roomId) instead.')
  Future<RoomStatusResponse> getRoomStatus({required String roomId}) =>
      _legacyGet(
        '/api/v3/rooms/room_status',
        params: {'room_id': roomId},
        decoder: (data) =>
            RoomStatusResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Joins a room through the deprecated v3 endpoint.
  @Deprecated('Use client.rooms.joinRoom(RoomJoinParams(...)) instead.')
  Future<JoinRoomResponse> joinRoom({required JoinRoomRequest request}) =>
      _legacyPost(
        '/api/v3/rooms/join_room',
        request.toJson(),
        decoder: (data) =>
            JoinRoomResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Creates an invitation link using the legacy root-level API.
  @Deprecated('Use client.rooms.createInvitationLink(params) instead.')
  Future<InvitationResponse> createInvitationLink({
    required CreateInvitationRequest request,
  }) async {
    final userId = request.userId;
    if (userId == null) {
      return _legacyPost(
        '/api/v3/rooms/create_invitation_link',
        request.toJson(),
        decoder: (data) =>
            InvitationResponse.fromJson(data as Map<String, dynamic>),
      );
    }
    final response = await rooms.createInvitationLink(
      InvitationLinkParams(
        roomId: request.roomId,
        userId: userId,
        role: request.role,
      ),
    );
    return InvitationResponse(
      invitationUrl: response.invitationLink ?? response.invitationUrl,
    );
  }

  /// Gets v3 active-room information using the deprecated compatibility path.
  @Deprecated('Use client.rooms.getActiveRoomInfo(roomId) instead.')
  Future<ActiveRoomResponse> getActiveRoomInfo({required String roomId}) =>
      _legacyGet(
        '/api/v3/rooms/get_active_room_info',
        params: {'room_id': roomId},
        decoder: (data) =>
            ActiveRoomResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Gets v3 active-room information using the deprecated compatibility path.
  @Deprecated('Use client.rooms.getAllActiveRooms() instead.')
  Future<ActiveRoomsResponse> getActiveRoomsInfo() => _legacyGet(
        '/api/v3/rooms/get_active_rooms_info',
        decoder: (data) {
          final map = data as Map<String, dynamic>;
          return ActiveRoomsResponse.fromJson(
            (map['response'] ?? map) as Map<String, dynamic>,
          );
        },
      );

  /// Ends a room using the legacy root-level API shape.
  @Deprecated('Use client.rooms.endRoom(roomId) instead.')
  Future<EndRoomResponse> endRoom({required EndRoomRequest request}) =>
      rooms.endRoom(request.roomId);

  /// Fetches v3 historical rooms using the deprecated compatibility path.
  @Deprecated('Use client.rooms.fetchPastRooms(params) instead.')
  Future<LegacyFetchPastRoomsResponse> fetchPastRooms({
    required FetchPastRoomsRequest request,
  }) =>
      _legacyPost(
        '/api/v3/rooms/fetch_past_rooms',
        request.toJson(),
        decoder: (data) =>
            LegacyFetchPastRoomsResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Gets recording information using the legacy root-level API shape.
  @Deprecated('Use client.recordings.getRecording(roomId) instead.')
  Future<GetRecordingResponse> getRecording({required String roomId}) async {
    final recording = await recordings.getRecording(roomId);
    return GetRecordingResponse(
      status: true,
      recordings: [RecordingInfo(roomId: recording.roomId, url: recording.url)],
    );
  }

  /// Gets analytics data using the legacy root-level API shape.
  @Deprecated('Use client.analytics.getAnalytics(roomId) instead.')
  Future<Map<String, dynamic>> getAnalytics({required String roomId}) =>
      analytics.getAnalytics(roomId);

  Future<T> _sendJson<T>(
    String method,
    String path,
    Object body,
    T Function(Object? data)? decoder, {
    Map<String, Object?>? params,
  }) async {
    final payload = jsonEncode(body);
    final options = Options(
      method: method,
      contentType: Headers.jsonContentType,
      headers: await _signedHeaders(payload),
    );
    return _send<T>(
        () => _dio.request<dynamic>(
              path,
              data: payload,
              queryParameters: _queryParameters(params),
              options: options,
            ),
        decoder);
  }

  Future<T> _sendForm<T>(
    String method,
    String path,
    FormData formData,
    T Function(Object? data)? decoder,
  ) async {
    final projectId = formData.fields
        .where((field) => field.key == 'project_id')
        .map((field) => field.value)
        .firstOrNull;
    final options = Options(
      method: method,
      headers: await _signedHeaders(projectId ?? ''),
    );
    return _send<T>(
        () => _dio.request<dynamic>(path, data: formData, options: options),
        decoder);
  }

  Future<Map<String, String>> _signedHeaders(String payload) async => {
        'key': _apiKey,
        'hash-signature': await generateSignature(payload),
      };

  Future<T> _send<T>(
    Future<Response<dynamic>> Function() request,
    T Function(Object? data)? decoder,
  ) async {
    try {
      final response = await request();
      final data = response.data;
      return decoder == null ? data as T : decoder(data);
    } on DioException catch (error) {
      throw _mapDioException(error);
    }
  }

  VCloudError _mapDioException(DioException error) {
    final response = error.response;
    final responseData = response?.data;
    final data =
        responseData is Map ? Map<String, dynamic>.from(responseData) : null;
    final message = data?['message'] as String? ??
        data?['error'] as String? ??
        data?['msg'] as String? ??
        'Request failed';
    switch (response?.statusCode) {
      case 400:
        final rawFields = data?['fields'];
        final fields = rawFields is Map
            ? rawFields.map((key, value) => MapEntry('$key', '$value'))
            : null;
        return ValidationError(message, fields: fields);
      case 401:
        return AuthError(message);
      case 404:
        return NotFoundError(message, responseData);
      case 429:
        final retryAfter = response?.headers.value('retry-after');
        return RateLimitError(
          message: message,
          retryAfter: retryAfter == null ? null : int.tryParse(retryAfter),
        );
      default:
        return VCloudError(
          message,
          statusCode: response?.statusCode,
          response: responseData,
        );
    }
  }

  Map<String, dynamic> _queryParameters(Map<String, Object?>? params) {
    if (params == null) {
      return const <String, dynamic>{};
    }
    return {
      for (final entry in params.entries)
        if (entry.value != null) entry.key: entry.value,
    };
  }

  Future<T> _legacyGet<T>(
    String path, {
    Map<String, Object?>? params,
    required T Function(Object? data) decoder,
  }) =>
      _legacyRequest(
        'GET',
        path,
        queryParameters: _queryParameters(params),
        decoder: decoder,
      );

  Future<T> _legacyPost<T>(
    String path,
    Object body, {
    required T Function(Object? data) decoder,
  }) =>
      _legacyRequest('POST', path, data: body, decoder: decoder);

  Future<T> _legacyRequest<T>(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    required T Function(Object? data) decoder,
  }) {
    final uri = Uri.parse('$_legacyBaseUrl$path').replace(
      queryParameters: queryParameters == null || queryParameters.isEmpty
          ? null
          : queryParameters.map((key, value) => MapEntry(key, '$value')),
    );
    return _send<T>(
      () => _dio.requestUri<dynamic>(
        uri,
        data: data,
        options: Options(
          method: method,
          headers: {'key': _apiKey},
        ),
      ),
      decoder,
    );
  }

  CreateQuickRoomParams _quickParams(RoomCreationRequest request) =>
      CreateQuickRoomParams(
        projectId: request.projectId,
        clientRoomId: request.clientRoomId ?? request.name,
        name: request.name,
        moderatorId: request.moderatorId,
        maxParticipants: request.maxParticipants,
        emptyTimeout: request.emptyTimeout,
        metadata: request.metadata,
      );

  CreateScheduleRoomParams _scheduledParams(
    RoomCreationRequest request,
    DateTime startAt,
  ) =>
      CreateScheduleRoomParams(
        projectId: request.projectId,
        clientRoomId: request.clientRoomId ?? request.name,
        name: request.name,
        moderatorId: request.moderatorId,
        maxParticipants: request.maxParticipants,
        emptyTimeout: request.emptyTimeout,
        metadata: request.metadata,
        startAt: startAt.toUtc().toIso8601String(),
      );

  RoomCreationResponse _legacyRoomCreationResponse(
    CreateRoomResponse response,
  ) =>
      RoomCreationResponse(
        status: response.status,
        finalLink: response.finalLink,
        roomId: response.roomId,
        roomType: response.name,
      );
}

String _trimTrailingSlash(String value) =>
    value.endsWith('/') ? value.substring(0, value.length - 1) : value;

String _ensureTrailingSlash(String value) => '${_trimTrailingSlash(value)}/';

String _basePathFor(String baseUrl) {
  final path = Uri.tryParse(baseUrl)?.path ?? '/api/v4';
  final normalized = path.isEmpty ? '/api/v4' : _trimTrailingSlash(path);
  return normalized.startsWith('/') ? normalized : '/$normalized';
}

String _legacyBaseUrlFor(String baseUrl) {
  final uri = Uri.tryParse(baseUrl);
  if (uri == null || uri.scheme.isEmpty || uri.host.isEmpty) {
    return 'https://v.cloudapi.vconnct.me';
  }
  return '${uri.scheme}://${uri.authority}';
}
