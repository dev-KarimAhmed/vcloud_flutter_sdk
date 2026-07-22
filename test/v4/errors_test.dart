import 'package:test/test.dart';
import 'package:vcloud/vcloud.dart';

void main() {
  group('v4 errors', () {
    test('NotFoundError retains status and response details', () {
      final error = NotFoundError('Room not found', {'room_id': 'missing'});

      expect(error.statusCode, 404);
      expect(error.details, {'room_id': 'missing'});
      expect(error.response, {'room_id': 'missing'});
    });

    test('RateLimitError retains retry delay', () {
      final error = RateLimitError(retryAfter: 10);

      expect(error.statusCode, 429);
      expect(error.retryAfter, 10);
    });

    test('ValidationError retains field messages', () {
      final error = ValidationError(
        'Invalid room',
        fields: const {'room_id': 'is required'},
      );

      expect(error.statusCode, 400);
      expect(error.fields, {'room_id': 'is required'});
    });
  });
}
