import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/studio_export.dart';
import 'package:hs_music_ai/services/recording_studio_service.dart';
import 'package:hs_music_ai/services/studio_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (_) async => null,
      );

  test('keeps export preferences cloud-safe and requires a project', () async {
    SharedPreferences.setMockInitialValues({});
    final recording = RecordingStudioService();
    await recording.load();
    final service = StudioExportService(recordingStudioService: recording);
    await service.load();

    expect((await service.exportWav()).success, isFalse);
    expect((await service.exportMp3()).success, isFalse);
    expect((await service.saveProjectBundle()).success, isFalse);

    await service.setPreferredFormat(StudioExportFormat.wav);
    final backup = service.exportForSync();
    expect(backup['preferred_format'], 'wav');
    expect(backup['export_files'], 'device_only');
    expect(backup.containsKey('file_path'), isFalse);
  });

  test('repairs exported file metadata safely', () {
    final record = StudioExportRecord.fromMap({
      'id': 'export-1',
      'project_id': 'project-1',
      'project_title': 'Original Song',
      'format': 'mp3',
      'file_path': '/device/song.mp3',
      'file_name': 'song.mp3',
      'size_bytes': -200,
      'created_at': 'not-a-date',
    });

    expect(record.format, StudioExportFormat.mp3);
    expect(record.sizeBytes, 0);
    expect(record.fileName, 'song.mp3');
    expect(record.format.mimeType, 'audio/mpeg');
  });
}
