class SongPracticeResult {
  const SongPracticeResult({
    required this.correctNotes,
    required this.missedNotes,
    required this.averageAccuracy,
    required this.bestNote,
    required this.weakestNote,
  });

  final int correctNotes;
  final int missedNotes;
  final double averageAccuracy;
  final String bestNote;
  final String weakestNote;

  int get totalNotes => correctNotes + missedNotes;

  double get overallScore {
    if (totalNotes == 0) return 0;
    final completion = correctNotes / totalNotes * 100;
    return (completion * 0.55 + averageAccuracy * 0.45).clamp(0, 100);
  }
}
