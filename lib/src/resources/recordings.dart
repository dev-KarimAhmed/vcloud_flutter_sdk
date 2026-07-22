import '../models/v4_models.dart';
import 'base_resource.dart';

/// VCloud v4 resource for room recordings.
class Recordings extends BaseResource {
  /// Creates a recordings resource.
  const Recordings(super.client);

  /// Gets recording data for [roomId].
  Future<RecordingData> getRecording(String roomId) => client.get(
        'recordings/get_record',
        params: {'room_id': roomId},
        decoder: (data) =>
            RecordingResponse.fromJson(data as Map<String, dynamic>).data,
      );

  /// Gets trimmed, non-empty recording URLs for [roomId].
  Future<List<String>> getRecordingUrls(String roomId) async {
    final recording = await getRecording(roomId);
    return recording.url
        .split(',')
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toList();
  }
}
