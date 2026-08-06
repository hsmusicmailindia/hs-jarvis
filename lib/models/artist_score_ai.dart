enum ArtistAiTrend { improving, steady, declining, buildingBaseline }

extension ArtistAiTrendData on ArtistAiTrend {
  String get label => switch (this) {
    ArtistAiTrend.improving => 'Improving',
    ArtistAiTrend.steady => 'Steady',
    ArtistAiTrend.declining => 'Needs recovery',
    ArtistAiTrend.buildingBaseline => 'Building baseline',
  };
}

class VoiceDnaProProfile {
  const VoiceDnaProProfile({
    required this.voiceType,
    required this.lowestNote,
    required this.highestNote,
    required this.primaryScale,
    required this.scaleConfidence,
    required this.surAccuracy,
    required this.voiceStability,
    required this.breathSustain,
    required this.coachScore,
    required this.dataConfidence,
    required this.profileLevel,
    required this.primaryStrength,
    required this.growthFocus,
    required this.sessionsAnalysed,
  });

  final String voiceType;
  final String lowestNote;
  final String highestNote;
  final String primaryScale;
  final double scaleConfidence;
  final double surAccuracy;
  final double voiceStability;
  final double breathSustain;
  final double coachScore;
  final int dataConfidence;
  final String profileLevel;
  final String primaryStrength;
  final String growthFocus;
  final int sessionsAnalysed;

  bool get hasBaseline => sessionsAnalysed > 0;
  String get vocalRange =>
      hasBaseline ? '$lowestNote – $highestNote' : 'Not mapped';
}

class AiCoachPrescription {
  const AiCoachPrescription({
    required this.headline,
    required this.message,
    required this.focus,
    required this.nextMilestone,
    required this.targetValue,
    required this.currentValue,
  });

  final String headline;
  final String message;
  final String focus;
  final String nextMilestone;
  final double targetValue;
  final double currentValue;
}

class AiPracticeExercise {
  const AiPracticeExercise({
    required this.id,
    required this.title,
    required this.instruction,
    required this.focus,
    required this.minutes,
    required this.target,
  });

  final String id;
  final String title;
  final String instruction;
  final String focus;
  final int minutes;
  final String target;

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'instruction': instruction,
    'focus': focus,
    'minutes': minutes,
    'target': target,
  };

  factory AiPracticeExercise.fromMap(Map<String, dynamic> map) {
    return AiPracticeExercise(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? 'Vocal exercise',
      instruction: map['instruction'] as String? ?? '',
      focus: map['focus'] as String? ?? 'Vocal control',
      minutes: (map['minutes'] as num?)?.toInt() ?? 1,
      target: map['target'] as String? ?? 'Controlled practice',
    );
  }
}

class AiPracticePlan {
  const AiPracticePlan({
    required this.id,
    required this.createdAt,
    required this.title,
    required this.reason,
    required this.totalMinutes,
    required this.difficulty,
    required this.exercises,
  });

  final String id;
  final DateTime createdAt;
  final String title;
  final String reason;
  final int totalMinutes;
  final String difficulty;
  final List<AiPracticeExercise> exercises;

  Map<String, dynamic> toMap() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'title': title,
    'reason': reason,
    'totalMinutes': totalMinutes,
    'difficulty': difficulty,
    'exercises': exercises.map((item) => item.toMap()).toList(),
  };

  factory AiPracticePlan.fromMap(Map<String, dynamic> map) {
    return AiPracticePlan(
      id: map['id'] as String? ?? '',
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      title: map['title'] as String? ?? 'AI Vocal Plan',
      reason: map['reason'] as String? ?? '',
      totalMinutes: (map['totalMinutes'] as num?)?.toInt() ?? 20,
      difficulty: map['difficulty'] as String? ?? 'Foundation',
      exercises: (map['exercises'] as List<dynamic>? ?? const [])
          .map(
            (item) => AiPracticeExercise.fromMap(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class PerformanceMetricAnalysis {
  const PerformanceMetricAnalysis({
    required this.label,
    required this.currentValue,
    required this.previousValue,
    required this.delta,
    required this.trend,
    required this.unit,
  });

  final String label;
  final double currentValue;
  final double previousValue;
  final double delta;
  final ArtistAiTrend trend;
  final String unit;
}

class PerformanceAnalysis {
  const PerformanceAnalysis({
    required this.readinessScore,
    required this.readinessLabel,
    required this.consistencyScore,
    required this.overallTrend,
    required this.recentSessionCount,
    required this.previousSessionCount,
    required this.bestSessionTitle,
    required this.metrics,
  });

  final int readinessScore;
  final String readinessLabel;
  final int consistencyScore;
  final ArtistAiTrend overallTrend;
  final int recentSessionCount;
  final int previousSessionCount;
  final String bestSessionTitle;
  final List<PerformanceMetricAnalysis> metrics;
}

class SingingReportMetric {
  const SingingReportMetric({
    required this.title,
    required this.score,
    required this.grade,
    required this.feedback,
  });

  final String title;
  final int score;
  final String grade;
  final String feedback;

  Map<String, dynamic> toMap() => {
    'title': title,
    'score': score,
    'grade': grade,
    'feedback': feedback,
  };

  factory SingingReportMetric.fromMap(Map<String, dynamic> map) {
    return SingingReportMetric(
      title: map['title'] as String? ?? 'Vocal skill',
      score: (map['score'] as num?)?.toInt() ?? 0,
      grade: map['grade'] as String? ?? '—',
      feedback: map['feedback'] as String? ?? '',
    );
  }
}

class SingingReportCard {
  const SingingReportCard({
    required this.id,
    required this.generatedAt,
    required this.overallScore,
    required this.overallGrade,
    required this.artistRank,
    required this.sessionsReviewed,
    required this.practiceMinutes,
    required this.summary,
    required this.recommendation,
    required this.metrics,
  });

  final String id;
  final DateTime generatedAt;
  final int overallScore;
  final String overallGrade;
  final String artistRank;
  final int sessionsReviewed;
  final int practiceMinutes;
  final String summary;
  final String recommendation;
  final List<SingingReportMetric> metrics;

  Map<String, dynamic> toMap() => {
    'id': id,
    'generatedAt': generatedAt.toIso8601String(),
    'overallScore': overallScore,
    'overallGrade': overallGrade,
    'artistRank': artistRank,
    'sessionsReviewed': sessionsReviewed,
    'practiceMinutes': practiceMinutes,
    'summary': summary,
    'recommendation': recommendation,
    'metrics': metrics.map((item) => item.toMap()).toList(),
  };

  factory SingingReportCard.fromMap(Map<String, dynamic> map) {
    return SingingReportCard(
      id: map['id'] as String? ?? '',
      generatedAt:
          DateTime.tryParse(map['generatedAt'] as String? ?? '') ??
          DateTime.now(),
      overallScore: (map['overallScore'] as num?)?.toInt() ?? 0,
      overallGrade: map['overallGrade'] as String? ?? '—',
      artistRank: map['artistRank'] as String? ?? 'Starter Artist',
      sessionsReviewed: (map['sessionsReviewed'] as num?)?.toInt() ?? 0,
      practiceMinutes: (map['practiceMinutes'] as num?)?.toInt() ?? 0,
      summary: map['summary'] as String? ?? '',
      recommendation: map['recommendation'] as String? ?? '',
      metrics: (map['metrics'] as List<dynamic>? ?? const [])
          .map(
            (item) => SingingReportMetric.fromMap(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class ArtistScoreAiActionResult {
  const ArtistScoreAiActionResult({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}
