import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/rhythm_settings.dart';
import 'package:hs_music_ai/services/rhythm_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Rhythm Studio', () {
    test('defines correct matras, divisions and markers', () {
      expect(IndianTaal.teentaal.matras, 16);
      expect(IndianTaal.teentaal.vibhagSizes, [4, 4, 4, 4]);
      expect(IndianTaal.teentaal.beatMarker(0), 'SAM');
      expect(IndianTaal.teentaal.beatMarker(8), 'KHALI');
      expect(IndianTaal.rupak.matras, 7);
      expect(IndianTaal.rupak.beatMarker(0), 'SAM • KHALI');
      expect(IndianTaal.ektaal.vibhagSizes, [2, 2, 2, 2, 2, 2]);
    });

    test('saves and restores rhythm preferences safely', () async {
      SharedPreferences.setMockInitialValues({});
      final service = RhythmService(renderer: (settings) async => null);
      await service.load();
      await service.updateSettings(
        service.settings.copyWith(
          taal: IndianTaal.jhaptal,
          soundMode: RhythmSoundMode.tablaAndClick,
          bpm: 108,
          targetMinutes: 15,
          clapTrainerEnabled: true,
        ),
      );

      final restored = RhythmService(renderer: (settings) async => null);
      await restored.load();
      expect(restored.settings.taal, IndianTaal.jhaptal);
      expect(restored.settings.soundMode, RhythmSoundMode.tablaAndClick);
      expect(restored.settings.bpm, 108);
      expect(restored.settings.targetMinutes, 15);
      expect(restored.settings.clapTrainerEnabled, isTrue);
      service.dispose();
      restored.dispose();
    });

    test('clamps imported tempo, volume and target', () {
      final settings = RhythmSettings.fromMap({
        'taal': 'dadra',
        'bpm': 600,
        'volume': -2,
        'target_minutes': 100,
      });
      expect(settings.taal, IndianTaal.dadra);
      expect(settings.bpm, 220);
      expect(settings.volume, 0.1);
      expect(settings.targetMinutes, 30);
    });
  });
}
