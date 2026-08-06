class CoachSessionResult {
  final String sessionId;
  final String sessionTitle;
  final String moduleName;

  final DateTime completedAt;

  final int practiceMinutes;

  final int coachScore;
  final int xpEarned;

  final double averageAccuracy;
  final double averageStability;

  final String bestNote;
  final double highestFrequency;
  final double longestSustain;

  const CoachSessionResult({
    required this.sessionId,
    required this.sessionTitle,
    required this.moduleName,
    required this.completedAt,
    required this.practiceMinutes,
    required this.coachScore,
    required this.xpEarned,
    required this.averageAccuracy,
    required this.averageStability,
    required this.bestNote,
    required this.highestFrequency,
    required this.longestSustain,
  });

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'sessionTitle': sessionTitle,
      'moduleName': moduleName,
      'completedAt': completedAt.toIso8601String(),
      'practiceMinutes': practiceMinutes,
      'coachScore': coachScore,
      'xpEarned': xpEarned,
      'averageAccuracy': averageAccuracy,
      'averageStability': averageStability,
      'bestNote': bestNote,
      'highestFrequency': highestFrequency,
      'longestSustain': longestSustain,
    };
  }

  factory CoachSessionResult.fromMap(Map<String, dynamic> map) {
    return CoachSessionResult(
      sessionId: map['sessionId'] ?? '',
      sessionTitle: map['sessionTitle'] ?? '',
      moduleName: map['moduleName'] ?? '',
      completedAt: DateTime.parse(map['completedAt']),
      practiceMinutes: map['practiceMinutes'] ?? 0,
      coachScore: map['coachScore'] ?? 0,
      xpEarned: map['xpEarned'] ?? 0,
      averageAccuracy:
          (map['averageAccuracy'] as num?)?.toDouble() ?? 0,
      averageStability:
          (map['averageStability'] as num?)?.toDouble() ?? 0,
      bestNote: map['bestNote'] ?? '--',
      highestFrequency:
          (map['highestFrequency'] as num?)?.toDouble() ?? 0,
      longestSustain:
          (map['longestSustain'] as num?)?.toDouble() ?? 0,
    );
  }
}