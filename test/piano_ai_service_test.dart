import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/piano_ai.dart';
import 'package:hs_music_ai/services/piano_ai_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Piano AI', () {
    test('provides scale, chord, fingering and sight-reading libraries', () {
      const settings = PianoAiSettings(
        rootIndex: 2,
        scaleType: PianoScaleType.major,
      );
      expect(settings.scaleName, 'D Major');
      expect(settings.scaleNotes, ['D', 'E', 'F#', 'G', 'A', 'B', 'C#', 'D']);
      expect(PianoChord.library.length, 8);
      expect(PianoChord.byId('c_major').midiNotes, [60, 64, 67]);
      expect(PianoFingeringExercise.exercises.length, 3);
      expect(SightReadingNote.sequence.length, 12);
    });

    test('saves and restores Piano AI preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final service = PianoAiService(renderer: _silentRenderer);
      await service.load();
      await service.updateSettings(
        service.settings.copyWith(
          rootIndex: 9,
          scaleType: PianoScaleType.naturalMinor,
          bpm: 104,
          chordId: 'a_minor',
          fingeringId: 'five_finger',
        ),
      );

      final restored = PianoAiService(renderer: _silentRenderer);
      await restored.load();
      expect(restored.settings.rootIndex, 9);
      expect(restored.settings.scaleType, PianoScaleType.naturalMinor);
      expect(restored.settings.bpm, 104);
      expect(restored.settings.chordId, 'a_minor');
      expect(restored.settings.fingeringId, 'five_finger');
      service.dispose();
      restored.dispose();
    });

    test('repairs unsupported imported settings', () {
      final settings = PianoAiSettings.fromMap({
        'root_index': 50,
        'scale_type': 'unsupported',
        'bpm': 600,
        'chord_id': 'unknown',
        'fingering_id': 'unknown',
      });
      expect(settings.rootIndex, 11);
      expect(settings.scaleType, PianoScaleType.major);
      expect(settings.bpm, 180);
      expect(settings.chordId, 'c_major');
      expect(settings.fingeringId, 'right_scale');
    });
  });
}

Future<String?> _silentRenderer(
  List<int> midiNotes, {
  required bool simultaneous,
  required int bpm,
  required String cacheKey,
}) async {
  return null;
}
