class SongPracticeResult {
  const SongPracticeResult({
    required this.correctNotes,
    required this.missedNotes,
    required this.averageAccuracy,
    required this.bestNote,
    required this.weakestNote,
    this.stabilityScore = 0.0,
    this.sustainScore = 0.0,
    this.confidenceScore = 0.0,
  });

  final int correctNotes;
  final int missedNotes;
  final double averageAccuracy;
  final double stabilityScore;
  final double sustainScore;
  final double confidenceScore;
  final String bestNote;
  final String weakestNote;

  int get totalNotes => correctNotes + missedNotes;

  double get completionScore =>
      totalNotes == 0 ? 0.0 : correctNotes / totalNotes * 100.0;

  double get overallScore =>
      (averageAccuracy * 0.55 +
              stabilityScore * 0.20 +
              sustainScore * 0.15 +
              completionScore * 0.10)
          .clamp(0.0, 100.0)
          .toDouble();

  String get grade {
    final score = overallScore;
    if (score >= 92) return 'A+';
    if (score >= 85) return 'A';
    if (score >= 75) return 'B';
    if (score >= 65) return 'C';
    if (score >= 50) return 'D';
    return 'Needs Practice';
  }
}
