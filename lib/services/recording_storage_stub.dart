import '../models/recording_studio.dart';

Future<String?> createRecordingPath(String projectId, String trackId) async =>
    null;

Future<bool> recordingFileExists(String path) async => false;

Future<int> readWavDurationMs(String path) async => 0;

Future<void> deleteRecordingFile(String path) async {}

Future<String?> renderRecordingMixdown(RecordingStudioProject project) async =>
    null;
