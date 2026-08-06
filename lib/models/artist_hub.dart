enum ArtistCareerGoal {
  stagePerformer,
  playbackArtist,
  independentArtist,
  instrumentalist,
  musicCreator,
}

extension ArtistCareerGoalData on ArtistCareerGoal {
  String get label => switch (this) {
    ArtistCareerGoal.stagePerformer => 'Stage Performer',
    ArtistCareerGoal.playbackArtist => 'Playback Artist',
    ArtistCareerGoal.independentArtist => 'Independent Artist',
    ArtistCareerGoal.instrumentalist => 'Instrumentalist',
    ArtistCareerGoal.musicCreator => 'Music Creator',
  };

  String get description => switch (this) {
    ArtistCareerGoal.stagePerformer =>
      'Build confidence, repertoire and live-stage experience.',
    ArtistCareerGoal.playbackArtist =>
      'Develop studio control, expression and recording discipline.',
    ArtistCareerGoal.independentArtist =>
      'Create an original identity and release-ready portfolio.',
    ArtistCareerGoal.instrumentalist =>
      'Strengthen technique, timing and performance fluency.',
    ArtistCareerGoal.musicCreator =>
      'Turn musical ideas into original arrangements and songs.',
  };
}

enum ArtistGenre { bollywood, indianClassical, indie, devotional, pop, fusion }

extension ArtistGenreData on ArtistGenre {
  String get label => switch (this) {
    ArtistGenre.bollywood => 'Bollywood',
    ArtistGenre.indianClassical => 'Indian Classical',
    ArtistGenre.indie => 'Indie',
    ArtistGenre.devotional => 'Devotional',
    ArtistGenre.pop => 'Pop',
    ArtistGenre.fusion => 'Fusion',
  };
}

class ArtistHubProfile {
  const ArtistHubProfile({
    this.stageName = '',
    this.bio = '',
    this.genre = ArtistGenre.bollywood,
    this.careerGoal = ArtistCareerGoal.stagePerformer,
    this.openToCollaboration = false,
    this.featuredProjectIds = const [],
  });

  final String stageName;
  final String bio;
  final ArtistGenre genre;
  final ArtistCareerGoal careerGoal;
  final bool openToCollaboration;
  final List<String> featuredProjectIds;

  ArtistHubProfile copyWith({
    String? stageName,
    String? bio,
    ArtistGenre? genre,
    ArtistCareerGoal? careerGoal,
    bool? openToCollaboration,
    List<String>? featuredProjectIds,
  }) {
    return ArtistHubProfile(
      stageName: stageName ?? this.stageName,
      bio: bio ?? this.bio,
      genre: genre ?? this.genre,
      careerGoal: careerGoal ?? this.careerGoal,
      openToCollaboration: openToCollaboration ?? this.openToCollaboration,
      featuredProjectIds: featuredProjectIds ?? this.featuredProjectIds,
    );
  }

  Map<String, dynamic> toMap() => {
    'stage_name': stageName,
    'bio': bio,
    'genre': genre.name,
    'career_goal': careerGoal.name,
    'open_to_collaboration': openToCollaboration,
    'featured_project_ids': featuredProjectIds,
  };

  factory ArtistHubProfile.fromMap(Map<String, dynamic> map) {
    return ArtistHubProfile(
      stageName: (map['stage_name'] as String? ?? '').trim(),
      bio: (map['bio'] as String? ?? '').trim(),
      genre: ArtistGenre.values.firstWhere(
        (item) => item.name == map['genre'],
        orElse: () => ArtistGenre.bollywood,
      ),
      careerGoal: ArtistCareerGoal.values.firstWhere(
        (item) => item.name == map['career_goal'],
        orElse: () => ArtistCareerGoal.stagePerformer,
      ),
      openToCollaboration: map['open_to_collaboration'] as bool? ?? false,
      featuredProjectIds:
          (map['featured_project_ids'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .where((id) => id.trim().isNotEmpty)
              .take(3)
              .toList(),
    );
  }
}

class ArtistReadinessPillar {
  const ArtistReadinessPillar({
    required this.title,
    required this.detail,
    required this.score,
    required this.maximum,
  });

  final String title;
  final String detail;
  final int score;
  final int maximum;

  double get progress =>
      maximum == 0 ? 0 : (score / maximum).clamp(0.0, 1.0).toDouble();
}

class ArtistJourneyMilestone {
  const ArtistJourneyMilestone({
    required this.title,
    required this.description,
    required this.progress,
    required this.completed,
  });

  final String title;
  final String description;
  final double progress;
  final bool completed;
}

class ArtistHubActionResult {
  const ArtistHubActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
