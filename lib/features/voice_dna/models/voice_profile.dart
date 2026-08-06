class VoiceProfile {
  final String voiceType;

  final String lowestNote;
  final String highestNote;

  final String comfortStart;
  final String comfortEnd;

  final double pitchAccuracy;
  final double stability;
  final double sustain;
  final double breathControl;
  final double confidence;

  final DateTime createdAt;

  const VoiceProfile({
    required this.voiceType,
    required this.lowestNote,
    required this.highestNote,
    required this.comfortStart,
    required this.comfortEnd,
    required this.pitchAccuracy,
    required this.stability,
    required this.sustain,
    required this.breathControl,
    required this.confidence,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'voiceType': voiceType,
      'lowestNote': lowestNote,
      'highestNote': highestNote,
      'comfortStart': comfortStart,
      'comfortEnd': comfortEnd,
      'pitchAccuracy': pitchAccuracy,
      'stability': stability,
      'sustain': sustain,
      'breathControl': breathControl,
      'confidence': confidence,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory VoiceProfile.fromJson(Map<String, dynamic> json) {
    return VoiceProfile(
      voiceType: json['voiceType'],
      lowestNote: json['lowestNote'],
      highestNote: json['highestNote'],
      comfortStart: json['comfortStart'],
      comfortEnd: json['comfortEnd'],
      pitchAccuracy: (json['pitchAccuracy'] as num).toDouble(),
      stability: (json['stability'] as num).toDouble(),
      sustain: (json['sustain'] as num).toDouble(),
      breathControl: (json['breathControl'] as num).toDouble(),
      confidence: (json['confidence'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}
