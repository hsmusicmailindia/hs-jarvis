import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/tanpura_settings.dart';
import 'package:hs_music_ai/services/tanpura_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TanpuraService', () {
    test('saves and restores the selected shruti preset', () async {
      SharedPreferences.setMockInitialValues({});
      final service = TanpuraService(renderer: (settings) async => null);
      await service.load();

      await service.updateSettings(
        service.settings.copyWith(
          rootNote: 'G',
          pattern: TanpuraPattern.saMa,
          register: TanpuraRegister.high,
          fineTuneCents: 7,
          tempo: 82,
          targetMinutes: 15,
        ),
      );

      final restored = TanpuraService(renderer: (settings) async => null);
      await restored.load();
      expect(restored.settings.rootNote, 'G');
      expect(restored.settings.pattern, TanpuraPattern.saMa);
      expect(restored.settings.register, TanpuraRegister.high);
      expect(restored.settings.fineTuneCents, 7);
      expect(restored.settings.tempo, 82);
      expect(restored.settings.targetMinutes, 15);
      service.dispose();
      restored.dispose();
    });

    test('calculates pitch and safe imported values', () {
      final settings = TanpuraSettings.fromMap({
        'root_note': 'A',
        'register': 'middle',
        'fine_tune_cents': 120,
        'tempo': 500,
      });

      expect(settings.rootFrequency, closeTo(226.45, 0.3));
      expect(settings.fineTuneCents, 50);
      expect(settings.tempo, 110);
      expect(settings.audioKey, contains('saPa'));
    });
  });
}
