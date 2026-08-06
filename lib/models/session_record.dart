class SessionRecord {
  const SessionRecord({
    required this.id,
    required this.title,
    required this.moduleName,
    required this.completedAt,
    required this.practiceSeconds,
    required this.coachScore,
    required this.xpEarned,
    required this.averageAccuracy,
    required this.averageStability,
    required this.bestSustainSeconds,
    required this.lowestNote,
    required this.highestNote,
    required this.voiceType,
    required this.detectedScale,
    required this.scaleConfidence,
    required this.completedExercises,
    this.isFavorite = false,
  });

  final String id;
  final String title;
  final String moduleName;
  final DateTime completedAt;
  final int practiceSeconds;
  final int coachScore;
  final int xpEarned;
  final double averageAccuracy;
  final double averageStability;
  final double bestSustainSeconds;
  final String? lowestNote;
  final String? highestNote;
  final String? voiceType;
  final String? detectedScale;
  final double scaleConfidence;
  final int completedExercises;
  final bool isFavorite;

  String get formattedDuration {
    final minutes = practiceSeconds ~/ 60;
    final seconds = practiceSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get voiceRange {
    if (lowestNote == null || highestNote == null) return 'Not detected';
    return '$lowestNote – $highestNote';
  }

  SessionRecord copyWith({bool? isFavorite}) => SessionRecord(
    id: id,
    title: title,
    moduleName: moduleName,
    completedAt: completedAt,
    practiceSeconds: practiceSeconds,
    coachScore: coachScore,
    xpEarned: xpEarned,
    averageAccuracy: averageAccuracy,
    averageStability: averageStability,
    bestSustainSeconds: bestSustainSeconds,
    lowestNote: lowestNote,
    highestNote: highestNote,
    voiceType: voiceType,
    detectedScale: detectedScale,
    scaleConfidence: scaleConfidence,
    completedExercises: completedExercises,
    isFavorite: isFavorite ?? this.isFavorite,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'moduleName': moduleName,
    'completedAt': completedAt.toIso8601String(),
    'practiceSeconds': practiceSeconds,
    'coachScore': coachScore,
    'xpEarned': xpEarned,
    'averageAccuracy': averageAccuracy,
    'averageStability': averageStability,
    'bestSustainSeconds': bestSustainSeconds,
    'lowestNote': lowestNote,
    'highestNote': highestNote,
    'voiceType': voiceType,
    'detectedScale': detectedScale,
    'scaleConfidence': scaleConfidence,
    'completedExercises': completedExercises,
    'isFavorite': isFavorite,
  };

  factory SessionRecord.fromMap(Map<String, dynamic> map) => SessionRecord(
    id: map['id'] as String,
    title: map['title'] as String? ?? 'Vocal AI Practice',
    moduleName: map['moduleName'] as String? ?? 'Vocal AI',
    completedAt:
        DateTime.tryParse(map['completedAt'] as String? ?? '') ??
        DateTime.now(),
    practiceSeconds: (map['practiceSeconds'] as num?)?.toInt() ?? 0,
    coachScore: (map['coachScore'] as num?)?.toInt() ?? 0,
    xpEarned: (map['xpEarned'] as num?)?.toInt() ?? 0,
    averageAccuracy: (map['averageAccuracy'] as num?)?.toDouble() ?? 0,
    averageStability: (map['averageStability'] as num?)?.toDouble() ?? 0,
    bestSustainSeconds: (map['bestSustainSeconds'] as num?)?.toDouble() ?? 0,
    lowestNote: map['lowestNote'] as String?,
    highestNote: map['highestNote'] as String?,
    voiceType: map['voiceType'] as String?,
    detectedScale: map['detectedScale'] as String?,
    scaleConfidence: (map['scaleConfidence'] as num?)?.toDouble() ?? 0,
    completedExercises: (map['completedExercises'] as num?)?.toInt() ?? 0,
    isFavorite: map['isFavorite'] as bool? ?? false,
  );
}
