class AssessmentResult {
  final double pitchAccuracy;

  final double stability;

  final double sustain;

  final String lowest;

  final String highest;

  const AssessmentResult({
    required this.pitchAccuracy,
    required this.stability,
    required this.sustain,
    required this.lowest,
    required this.highest,
  });
}
