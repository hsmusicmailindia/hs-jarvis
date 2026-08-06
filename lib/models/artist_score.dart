enum ArtistScoreActivityType {
  attendance,
  homework,
  blueMoonPerformance,
  stagePerformance,
  originalSong,
  recording,
  teacherRating,
  parentFeedback,
  quiz,
  certification,
  helpingOthers,
  communityChallenge,
  competitionPlacement,
}

extension ArtistScoreActivityTypeData on ArtistScoreActivityType {
  String get title {
    return switch (this) {
      ArtistScoreActivityType.attendance => 'Class Attendance',
      ArtistScoreActivityType.homework => 'Homework Completed',
      ArtistScoreActivityType.blueMoonPerformance => 'BlueMoon Performance',
      ArtistScoreActivityType.stagePerformance => 'Stage Performance',
      ArtistScoreActivityType.originalSong => 'Original Song',
      ArtistScoreActivityType.recording => 'Studio Recording',
      ArtistScoreActivityType.teacherRating => 'Teacher Rating',
      ArtistScoreActivityType.parentFeedback => 'Parent Feedback',
      ArtistScoreActivityType.quiz => 'Music Quiz',
      ArtistScoreActivityType.certification => 'HS MUSIC Certification',
      ArtistScoreActivityType.helpingOthers => 'Helping Other Artists',
      ArtistScoreActivityType.communityChallenge => 'Community Challenge',
      ArtistScoreActivityType.competitionPlacement => 'Competition Placement',
    };
  }

  int get maximumPointsPerEntry {
    return switch (this) {
      ArtistScoreActivityType.attendance => 10,
      ArtistScoreActivityType.homework => 10,
      ArtistScoreActivityType.blueMoonPerformance => 80,
      ArtistScoreActivityType.stagePerformance => 40,
      ArtistScoreActivityType.originalSong => 50,
      ArtistScoreActivityType.recording => 30,
      ArtistScoreActivityType.teacherRating => 60,
      ArtistScoreActivityType.parentFeedback => 40,
      ArtistScoreActivityType.quiz => 10,
      ArtistScoreActivityType.certification => 60,
      ArtistScoreActivityType.helpingOthers => 10,
      ArtistScoreActivityType.communityChallenge => 20,
      ArtistScoreActivityType.competitionPlacement => 40,
    };
  }
}

class ArtistScoreEvent {
  const ArtistScoreEvent({
    required this.id,
    required this.type,
    required this.title,
    required this.points,
    required this.verifiedAt,
    required this.verifiedBy,
    this.note,
  });

  final String id;
  final ArtistScoreActivityType type;
  final String title;
  final int points;
  final DateTime verifiedAt;
  final String verifiedBy;
  final String? note;

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.name,
    'title': title,
    'points': points,
    'verifiedAt': verifiedAt.toIso8601String(),
    'verifiedBy': verifiedBy,
    'note': note,
  };

  factory ArtistScoreEvent.fromMap(Map<String, dynamic> map) {
    final typeName = map['type'] as String? ?? '';
    final type = ArtistScoreActivityType.values.firstWhere(
      (item) => item.name == typeName,
      orElse: () => ArtistScoreActivityType.attendance,
    );

    return ArtistScoreEvent(
      id:
          map['id'] as String? ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      type: type,
      title: map['title'] as String? ?? type.title,
      points: (map['points'] as num?)?.toInt() ?? 0,
      verifiedAt:
          DateTime.tryParse(map['verifiedAt'] as String? ?? '') ??
          DateTime.now(),
      verifiedBy: map['verifiedBy'] as String? ?? 'HS MUSIC',
      note: map['note'] as String?,
    );
  }
}

class ArtistScorePillar {
  const ArtistScorePillar({
    required this.id,
    required this.title,
    required this.description,
    required this.score,
    required this.maximumScore,
    required this.iconName,
    required this.automatic,
  });

  final String id;
  final String title;
  final String description;
  final int score;
  final int maximumScore;
  final String iconName;
  final bool automatic;

  double get progress =>
      maximumScore == 0 ? 0 : (score / maximumScore).clamp(0.0, 1.0).toDouble();
}

class ArtistScoreBadge {
  const ArtistScoreBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    required this.unlocked,
  });

  final String id;
  final String title;
  final String description;
  final String iconName;
  final bool unlocked;
}
