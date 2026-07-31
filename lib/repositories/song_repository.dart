import '../models/song.dart';

class SongRepository {
  const SongRepository();

  List<PracticeSong> getAll() => const [
        PracticeSong(
          id: 'sargam-c-major',
          title: 'Sa Re Ga Ma Warm-up',
          subtitle: 'Guided ascending and descending sargam',
          difficulty: SongDifficulty.beginner,
          scale: 'C Major',
          bpm: 72,
          duration: Duration(seconds: 16),
          audioAsset: 'assets/audio/sargam_c_major.wav',
          description:
              'A focused pitch exercise for matching each swar clearly and building stable note transitions.',
          focusAreas: ['Pitch matching', 'Note stability', 'Smooth transitions'],
        ),
        PracticeSong(
          id: 'sargam-control',
          title: 'Sargam Control Drill',
          subtitle: 'Repeat the guide notes with controlled breath',
          difficulty: SongDifficulty.intermediate,
          scale: 'C Major',
          bpm: 72,
          duration: Duration(seconds: 16),
          audioAsset: 'assets/audio/sargam_c_major.wav',
          description:
              'Use the same guided melody with stronger breath control and cleaner note endings.',
          focusAreas: ['Breath control', 'Pitch accuracy', 'Clean endings'],
        ),
        PracticeSong(
          id: 'sargam-performance',
          title: 'Sargam Performance Test',
          subtitle: 'Aim for maximum accuracy and minimum pitch drift',
          difficulty: SongDifficulty.advanced,
          scale: 'C Major',
          bpm: 72,
          duration: Duration(seconds: 16),
          audioAsset: 'assets/audio/sargam_c_major.wav',
          description:
              'A performance-style attempt designed to test consistency, accuracy and recovery between notes.',
          focusAreas: ['Consistency', 'Fast correction', 'Performance accuracy'],
        ),
      ];
}
