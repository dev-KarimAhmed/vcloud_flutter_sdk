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

  /// Gets the download-link payload for a recording.
  Future<Map<String, dynamic>> getRecordingLink(String recordingId) =>
      client.get(
        'recordings/get_recording_link/$recordingId',
        decoder: (data) => Map<String, dynamic>.from(data as Map),
      );

  /// Gets the recordings payload for a project.
  Future<Map<String, dynamic>> getProjectRecordings(String projectId) =>
      client.get(
        'recordings/get_records',
        params: {'project_id': projectId},
        decoder: (data) => Map<String, dynamic>.from(data as Map),
      );
}
