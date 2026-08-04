import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/music_project.dart';
import 'package:hs_music_ai/services/ai_music_studio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AiMusicStudioService', () {
    test('creates and persists a playable original arrangement', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 1, 12);
      final service = AiMusicStudioService(
        nowProvider: () => now,
        previewRenderer: (project) async => '/tmp/${project.id}.wav',
      );
      await service.load();

      final result = await service.generate(
        const MusicGenerationRequest(
          mode: MusicCreateMode.originalIdea,
          title: 'My First Original',
          instrument: MusicInstrument.acousticGuitar,
          keySignature: 'C',
          bpm: 100,
          level: MusicSkillLevel.beginner,
          mood: MusicMood.uplifting,
          notes: 'Warm and hopeful',
        ),
      );

      expect(result.success, isTrue);
      expect(service.projects, hasLength(1));
      expect(service.projects.first.chordProgression, hasLength(4));
      expect(service.projects.first.sections, hasLength(5));
      expect(service.projects.first.audioPath, endsWith('.wav'));
      expect(
        service.projects.first.audioEngineVersion,
        currentMusicAudioEngineVersion,
      );

      final restored = AiMusicStudioService(
        nowProvider: () => now,
        previewRenderer: (project) async => null,
      );
      await restored.load();
      expect(restored.projects, hasLength(1));
      expect(restored.projects.first.title, 'My First Original');
      expect(restored.projects.first.notes, 'Warm and hopeful');
      service.dispose();
      restored.dispose();
    });

    test('recognises saved previews from the previous audio engine', () {
      final project = MusicProject.fromMap({
        'id': 'old-preview',
        'title': 'Old Guitar Idea',
        'instrument': 'acousticGuitar',
      });

      expect(project.audioEngineVersion, 1);
      expect(
        project.audioEngineVersion,
        lessThan(currentMusicAudioEngineVersion),
      );
    });

    test('builds a focused cover-practice structure', () async {
      SharedPreferences.setMockInitialValues({});
      final service = AiMusicStudioService(
        previewRenderer: (project) async => null,
      );
      await service.load();

      await service.generate(
        const MusicGenerationRequest(
          mode: MusicCreateMode.coverPractice,
          title: 'Practice Song',
          instrument: MusicInstrument.grandPiano,
          keySignature: 'G',
          bpm: 80,
          level: MusicSkillLevel.intermediate,
          mood: MusicMood.emotional,
          notes: '',
        ),
      );

      final project = service.projects.single;
      expect(project.sections.first.name, 'Count-in');
      expect(project.sections.last.name, 'Full Run');
      await service.toggleFavorite(project);
      expect(service.projects.first.isFavorite, isTrue);
      service.dispose();
    });

    test('offers a complete realistic instrument collection', () {
      expect(MusicInstrument.values, hasLength(9));
      expect(MusicInstrument.values, contains(MusicInstrument.electricGuitar));
      expect(MusicInstrument.values, contains(MusicInstrument.flute));
      expect(MusicInstrument.values, contains(MusicInstrument.tablaTanpura));
    });

    test('migrates instrument names saved by the earlier creator', () {
      expect(
        MusicProject.fromMap({'instrument': 'piano'}).instrument,
        MusicInstrument.grandPiano,
      );
      expect(
        MusicProject.fromMap({'instrument': 'loFi'}).instrument,
        MusicInstrument.loFiKeys,
      );
    });
  });
}
