import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';
import 'package:vcloud/vcloud.dart';

void main() {
  group('VCloudClient v4 transport', () {
    test('POST signs and sends the exact JSON payload', () async {
      late RequestOptions request;
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              request = options;
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: options,
                  data: {'status': true},
                ),
              );
            },
          ),
        );
      final client = VCloudClient.fromConfig(
        const VCloudConfig(apiKey: 'api-key', secretKey: 'secret'),
        dio: dio,
        isDebug: false,
      );
      const body = {'client_room_id': 'room-1', 'project_id': 'project-1'};
      final payload = jsonEncode(body);

      final response = await client.post<Map<String, dynamic>>(
        'rooms/create_quick_audio_room',
        body,
      );

      final signature = base64.encode(Hmac(sha256, utf8.encode('secret'))
          .convert(utf8.encode(payload))
          .bytes);
      expect(response, {'status': true});
      expect(request.data, payload);
      expect(request.headers['key'], 'api-key');
      expect(request.headers['hash-signature'], signature);
    });

    test('GET signs the v4 path and query string', () async {
      late RequestOptions request;
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              request = options;
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: options,
                  data: {'status': true},
                ),
              );
            },
          ),
        );
      final client = VCloudClient.fromConfig(
        const VCloudConfig(apiKey: 'api-key', secretKey: 'secret'),
        dio: dio,
        isDebug: false,
      );

      await client.get<Map<String, dynamic>>(
        'rooms/get_active_room_info',
        params: {'room_id': 'room 1'},
      );

      const signedPayload = '/api/v4/rooms/get_active_room_info?room_id=room+1';
      final signature = base64.encode(Hmac(sha256, utf8.encode('secret'))
          .convert(utf8.encode(signedPayload))
          .bytes);
      expect(request.headers['hash-signature'], signature);
      expect(request.queryParameters, {'room_id': 'room 1'});
    });

    test('joins a base URL and resource path with one slash', () async {
      late RequestOptions request;
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              request = options;
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: options,
                  data: {'status': true},
                ),
              );
            },
          ),
        );
      final client = VCloudClient.fromConfig(
        const VCloudConfig(
          apiKey: 'api-key',
          secretKey: 'secret',
          baseUrl: 'https://api.qriib.dev',
        ),
        dio: dio,
        isDebug: false,
      );

      await client
          .post<Map<String, dynamic>>('rooms/create_quick_video_room', {});

      expect(request.uri.toString(),
          'https://api.qriib.dev/rooms/create_quick_video_room');
    });

    test('maps a 404 response to NotFoundError', () async {
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response<Map<String, dynamic>>(
                    requestOptions: options,
                    statusCode: 404,
                    data: {'message': 'Room not found'},
                  ),
                  type: DioExceptionType.badResponse,
                ),
              );
            },
          ),
        );
      final client = VCloudClient.fromConfig(
        const VCloudConfig(apiKey: 'api-key', secretKey: 'secret'),
        dio: dio,
        isDebug: false,
      );

      expect(
        () => client.get<Map<String, dynamic>>('rooms/missing'),
        throwsA(isA<NotFoundError>()),
      );
    });
  });
}
