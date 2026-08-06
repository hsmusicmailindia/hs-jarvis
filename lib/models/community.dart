enum CommunityLeaderboardPeriod { weekly, monthly, allTime }

extension CommunityLeaderboardPeriodData on CommunityLeaderboardPeriod {
  String get label => switch (this) {
    CommunityLeaderboardPeriod.weekly => 'Weekly',
    CommunityLeaderboardPeriod.monthly => 'Monthly',
    CommunityLeaderboardPeriod.allTime => 'All time',
  };
}

enum CommunityLeaderboardScope { allArtists, branch, course }

extension CommunityLeaderboardScopeData on CommunityLeaderboardScope {
  String get label => switch (this) {
    CommunityLeaderboardScope.allArtists => 'All artists',
    CommunityLeaderboardScope.branch => 'My branch',
    CommunityLeaderboardScope.course => 'My course',
  };
}

enum CommunityChallengeCategory {
  practice,
  learning,
  creativity,
  performance,
  community,
}

extension CommunityChallengeCategoryData on CommunityChallengeCategory {
  String get label => switch (this) {
    CommunityChallengeCategory.practice => 'Practice',
    CommunityChallengeCategory.learning => 'Learning',
    CommunityChallengeCategory.creativity => 'Creativity',
    CommunityChallengeCategory.performance => 'Performance',
    CommunityChallengeCategory.community => 'Community',
  };

  String get iconName => switch (this) {
    CommunityChallengeCategory.practice => 'timer',
    CommunityChallengeCategory.learning => 'school',
    CommunityChallengeCategory.creativity => 'auto_awesome',
    CommunityChallengeCategory.performance => 'mic',
    CommunityChallengeCategory.community => 'groups',
  };
}

enum CommunityChallengeMetric {
  practiceMinutes,
  sessions,
  lessons,
  exercises,
  stagePerformances,
  creativeActivities,
}

class CommunityChallenge {
  const CommunityChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.metric,
    required this.target,
    required this.rewardPoints,
    required this.startsAt,
    required this.endsAt,
    this.featured = false,
  });

  final String id;
  final String title;
  final String description;
  final CommunityChallengeCategory category;
  final CommunityChallengeMetric metric;
  final int target;
  final int rewardPoints;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool featured;

  bool isActiveAt(DateTime value) =>
      !value.isBefore(startsAt) && !value.isAfter(endsAt);

  String get targetLabel => switch (metric) {
    CommunityChallengeMetric.practiceMinutes => '$target practice minutes',
    CommunityChallengeMetric.sessions => '$target practice sessions',
    CommunityChallengeMetric.lessons => '$target course lessons',
    CommunityChallengeMetric.exercises => '$target lesson exercises',
    CommunityChallengeMetric.stagePerformances => '$target stage performance',
    CommunityChallengeMetric.creativeActivities => '$target creative activity',
  };
}

class CommunityChallengeProgress {
  const CommunityChallengeProgress({
    required this.challengeId,
    required this.joinedAt,
    required this.baselineValue,
    required this.rewardAwarded,
    this.claimedAt,
  });

  final String challengeId;
  final DateTime joinedAt;
  final int baselineValue;
  final bool rewardAwarded;
  final DateTime? claimedAt;

  bool get completed => claimedAt != null;

  CommunityChallengeProgress copyWith({
    bool? rewardAwarded,
    DateTime? claimedAt,
  }) {
    return CommunityChallengeProgress(
      challengeId: challengeId,
      joinedAt: joinedAt,
      baselineValue: baselineValue,
      rewardAwarded: rewardAwarded ?? this.rewardAwarded,
      claimedAt: claimedAt ?? this.claimedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'challenge_id': challengeId,
    'joined_at': joinedAt.toIso8601String(),
    'baseline_value': baselineValue,
    'reward_awarded': rewardAwarded,
    'claimed_at': claimedAt?.toIso8601String(),
  };

  factory CommunityChallengeProgress.fromMap(Map<String, dynamic> map) {
    return CommunityChallengeProgress(
      challengeId: map['challenge_id'] as String? ?? '',
      joinedAt:
          DateTime.tryParse(map['joined_at'] as String? ?? '') ??
          DateTime.now(),
      baselineValue: ((map['baseline_value'] as num?)?.toInt() ?? 0)
          .clamp(0, 1000000)
          .toInt(),
      rewardAwarded: map['reward_awarded'] as bool? ?? false,
      claimedAt: DateTime.tryParse(map['claimed_at'] as String? ?? ''),
    );
  }
}

enum CommunityCompetitionCategory { vocal, instrumental, dance, original }

extension CommunityCompetitionCategoryData on CommunityCompetitionCategory {
  String get label => switch (this) {
    CommunityCompetitionCategory.vocal => 'Vocal',
    CommunityCompetitionCategory.instrumental => 'Instrumental',
    CommunityCompetitionCategory.dance => 'Dance',
    CommunityCompetitionCategory.original => 'Original Music',
  };
}

enum CommunityCompetitionStatus { joined, submitted, finalist, winner }

extension CommunityCompetitionStatusData on CommunityCompetitionStatus {
  String get label => switch (this) {
    CommunityCompetitionStatus.joined => 'Joined',
    CommunityCompetitionStatus.submitted => 'Submitted',
    CommunityCompetitionStatus.finalist => 'Finalist',
    CommunityCompetitionStatus.winner => 'Winner',
  };
}

class CommunityCompetition {
  const CommunityCompetition({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.registrationDeadline,
    required this.submissionDeadline,
    required this.maxEntries,
    required this.prizeLabel,
    required this.rules,
    this.featured = false,
  });

  final String id;
  final String title;
  final CommunityCompetitionCategory category;
  final String description;
  final DateTime registrationDeadline;
  final DateTime submissionDeadline;
  final int maxEntries;
  final String prizeLabel;
  final List<String> rules;
  final bool featured;

  bool registrationOpenAt(DateTime value) =>
      !value.isAfter(registrationDeadline);

  bool submissionOpenAt(DateTime value) => !value.isAfter(submissionDeadline);
}

class CommunityCompetitionEntry {
  const CommunityCompetitionEntry({
    required this.competitionId,
    required this.joinedAt,
    required this.status,
    required this.submissionTitle,
    required this.submissionNote,
    required this.rewardAwarded,
    this.submittedAt,
  });

  final String competitionId;
  final DateTime joinedAt;
  final CommunityCompetitionStatus status;
  final String submissionTitle;
  final String submissionNote;
  final DateTime? submittedAt;
  final bool rewardAwarded;

  CommunityCompetitionEntry copyWith({
    CommunityCompetitionStatus? status,
    String? submissionTitle,
    String? submissionNote,
    DateTime? submittedAt,
    bool? rewardAwarded,
  }) {
    return CommunityCompetitionEntry(
      competitionId: competitionId,
      joinedAt: joinedAt,
      status: status ?? this.status,
      submissionTitle: submissionTitle ?? this.submissionTitle,
      submissionNote: submissionNote ?? this.submissionNote,
      submittedAt: submittedAt ?? this.submittedAt,
      rewardAwarded: rewardAwarded ?? this.rewardAwarded,
    );
  }

  Map<String, dynamic> toMap() => {
    'competition_id': competitionId,
    'joined_at': joinedAt.toIso8601String(),
    'status': status.name,
    'submission_title': submissionTitle,
    'submission_note': submissionNote,
    'submitted_at': submittedAt?.toIso8601String(),
    'reward_awarded': rewardAwarded,
  };

  factory CommunityCompetitionEntry.fromMap(Map<String, dynamic> map) {
    final rawStatus = map['status'] as String? ?? '';
    return CommunityCompetitionEntry(
      competitionId: map['competition_id'] as String? ?? '',
      joinedAt:
          DateTime.tryParse(map['joined_at'] as String? ?? '') ??
          DateTime.now(),
      status: CommunityCompetitionStatus.values.firstWhere(
        (item) => item.name == rawStatus,
        orElse: () => CommunityCompetitionStatus.joined,
      ),
      submissionTitle: (map['submission_title'] as String? ?? '').trim(),
      submissionNote: (map['submission_note'] as String? ?? '').trim(),
      submittedAt: DateTime.tryParse(map['submitted_at'] as String? ?? ''),
      rewardAwarded: map['reward_awarded'] as bool? ?? false,
    );
  }
}

class CommunityArtistEntry {
  const CommunityArtistEntry({
    required this.id,
    required this.displayName,
    required this.course,
    required this.branch,
    required this.artistScore,
    required this.weeklyXp,
    required this.monthlyXp,
    required this.streak,
    required this.badge,
    this.isCurrentUser = false,
  });

  final String id;
  final String displayName;
  final String course;
  final String branch;
  final int artistScore;
  final int weeklyXp;
  final int monthlyXp;
  final int streak;
  final String badge;
  final bool isCurrentUser;

  int pointsFor(CommunityLeaderboardPeriod period) => switch (period) {
    CommunityLeaderboardPeriod.weekly => weeklyXp,
    CommunityLeaderboardPeriod.monthly => monthlyXp,
    CommunityLeaderboardPeriod.allTime => artistScore,
  };
}

class RankedCommunityArtist {
  const RankedCommunityArtist({
    required this.rank,
    required this.points,
    required this.artist,
  });

  final int rank;
  final int points;
  final CommunityArtistEntry artist;
}

class CommunityActionResult {
  const CommunityActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
