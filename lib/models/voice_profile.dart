class VoiceProfile {
  const VoiceProfile({
    required this.voiceType,
    required this.lowestNote,
    required this.highestNote,
    required this.comfortRange,
    required this.pitchAccuracy,
    required this.stability,
    required this.sustainSeconds,
    required this.confidence,
    required this.recommendation,
    required this.createdAt,
  });

  final String voiceType;
  final String lowestNote;
  final String highestNote;
  final String comfortRange;
  final double pitchAccuracy;
  final double stability;
  final double sustainSeconds;
  final double confidence;
  final String recommendation;
  final DateTime createdAt;
}
