enum SongDifficulty { beginner, intermediate, advanced }

class PracticeSong {
  const PracticeSong({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.difficulty,
    required this.scale,
    required this.bpm,
    required this.duration,
    required this.audioAsset,
    required this.description,
    required this.focusAreas,
  });

  final String id;
  final String title;
  final String subtitle;
  final SongDifficulty difficulty;
  final String scale;
  final int bpm;
  final Duration duration;
  final String audioAsset;
  final String description;
  final List<String> focusAreas;

  String get difficultyLabel => switch (difficulty) {
        SongDifficulty.beginner => 'Beginner',
        SongDifficulty.intermediate => 'Intermediate',
        SongDifficulty.advanced => 'Advanced',
      };

  String get durationLabel {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
