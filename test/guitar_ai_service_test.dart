import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/guitar_ai.dart';
import 'package:hs_music_ai/services/guitar_ai_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (_) async => null,
      );

  group('Guitar AI', () {
    test('provides complete tuning and lesson libraries', () {
      expect(GuitarTuning.presets.length, 5);
      expect(GuitarTuning.byId('standard').notes, [
        'E2',
        'A2',
        'D3',
        'G3',
        'B3',
        'E4',
      ]);
      expect(GuitarChord.library.length, 8);
      expect(GuitarChord.byId('c_major').frets, [-1, 3, 2, 0, 1, 0]);
      expect(StrummingPattern.patterns.length, 4);
      expect(GuitarSongExercise.exercises.length, 3);
    });

    test('saves and restores Guitar AI preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final service = GuitarAiService();
      await service.load();
      await service.updateSettings(
        service.settings.copyWith(
          tuningId: 'dadgad',
          autoString: false,
          selectedString: 4,
          selectedChordId: 'e_minor',
          strummingPatternId: 'down_up',
          strummingBpm: 96,
          selectedSongId: 'bollywood_acoustic',
        ),
      );

      final restored = GuitarAiService();
      await restored.load();
      expect(restored.settings.tuningId, 'dadgad');
      expect(restored.settings.autoString, isFalse);
      expect(restored.settings.selectedString, 4);
      expect(restored.settings.selectedChordId, 'e_minor');
      expect(restored.settings.strummingPatternId, 'down_up');
      expect(restored.settings.strummingBpm, 96);
      expect(restored.settings.selectedSongId, 'bollywood_acoustic');
      service.dispose();
      restored.dispose();
    });

    test('repairs unsupported imported settings', () {
      final settings = GuitarAiSettings.fromMap({
        'tuning_id': 'unknown',
        'selected_string': 20,
        'selected_chord_id': 'unknown',
        'strumming_bpm': 500,
      });
      expect(settings.tuningId, 'standard');
      expect(settings.selectedString, 5);
      expect(settings.selectedChordId, 'c_major');
      expect(settings.strummingBpm, 180);
    });
  });
}
