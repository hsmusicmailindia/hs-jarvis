import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/recording_studio.dart';
import 'package:hs_music_ai/services/recording_studio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (_) async => null,
      );

  test('creates a project and manages an eight-track mixer', () async {
    SharedPreferences.setMockInitialValues({});
    var tick = 0;
    final service = RecordingStudioService(
      nowProvider: () => DateTime(2026, 8, 1, 10, 0, tick++),
    );
    await service.load();

    final created = await service.createProject(
      title: 'Original Song',
      bpm: 96,
      keyName: 'D',
    );
    expect(created.success, isTrue);
    expect(service.activeProject?.title, 'Original Song');

    for (var index = 0; index < 8; index++) {
      final result = await service.addRecordedTrack(
        path: '/device/take_$index.wav',
        name: 'Take ${index + 1}',
        type: index == 0
            ? RecordingTrackType.vocal
            : RecordingTrackType.instrument,
        durationMs: 60000 + (index * 1000),
        loopTrack: index == 1,
      );
      expect(result.success, isTrue);
    }

    expect(service.activeProject?.tracks.length, 8);
    expect(service.activeProject?.durationMs, 67000);

    final ninth = await service.addRecordedTrack(
      path: '/device/take_9.wav',
      name: 'Take 9',
      type: RecordingTrackType.harmony,
      durationMs: 50000,
      loopTrack: false,
    );
    expect(ninth.success, isFalse);

    final first = service.activeProject!.tracks.first;
    await service.updateTrack(first.id, volume: 0.65, pan: -0.25, muted: true);
    final updated = service.activeProject!.tracks.first;
    expect(updated.volume, 0.65);
    expect(updated.pan, -0.25);
    expect(updated.muted, isTrue);

    final backup = service.exportForSync();
    final project = (backup['projects'] as List).first as Map;
    final track = (project['tracks'] as List).first as Map;
    expect(track.containsKey('file_path'), isFalse);
    expect(backup['audio_location'], 'device_only');
  });

  test('repairs unsafe mixer values from saved metadata', () {
    final track = RecordingStudioTrack.fromMap({
      'id': 'track-1',
      'name': 'Lead',
      'file_path': '/device/lead.wav',
      'type': 'vocal',
      'duration_ms': -20,
      'offset_ms': -100,
      'volume': 4,
      'pan': -4,
      'muted': false,
      'solo': false,
      'loop_enabled': true,
    });

    expect(track.durationMs, 0);
    expect(track.offsetMs, 0);
    expect(track.volume, 1);
    expect(track.pan, -1);
    expect(track.loopEnabled, isTrue);
  });
}
