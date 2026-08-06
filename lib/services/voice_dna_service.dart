import 'dart:math' as math;

import '../models/voice_profile.dart';
import 'pitch_service.dart';

class VoiceAssessmentSample {
  const VoiceAssessmentSample({
    required this.frequency,
    required this.note,
    required this.accuracy,
    required this.stability,
    required this.capturedAt,
  });

  factory VoiceAssessmentSample.fromPitch(PitchData data) {
    return VoiceAssessmentSample(
      frequency: data.frequency,
      note: data.note,
      accuracy: data.accuracy,
      stability: data.stability,
      capturedAt: DateTime.now(),
    );
  }

  final double frequency;
  final String note;
  final double accuracy;
  final double stability;
  final DateTime capturedAt;

  bool get isUsable =>
      frequency >= 65 &&
      frequency <= 1400 &&
      note != '--' &&
      accuracy >= 25 &&
      stability >= 20;
}

class VoiceDnaService {
  const VoiceDnaService();

  VoiceProfile buildProfile(List<VoiceAssessmentSample> rawSamples) {
    final samples = rawSamples.where((sample) => sample.isUsable).toList();

    if (samples.length < 8) {
      throw StateError('Not enough clear voice samples. Please try again.');
    }

    final midiValues =
        samples
            .map((sample) => _frequencyToMidi(sample.frequency))
            .where((value) => value.isFinite)
            .toList()
          ..sort();

    if (midiValues.length < 8) {
      throw StateError('Voice range could not be measured. Please try again.');
    }

    final lowMidi = _percentile(midiValues, 0.08).round();
    final highMidi = _percentile(midiValues, 0.92).round();
    final comfortLow = _percentile(midiValues, 0.22).round();
    final comfortHigh = _percentile(midiValues, 0.78).round();

    final pitchAccuracy = _trimmedMean(
      samples.map((sample) => sample.accuracy).toList(),
    );
    final stability = _trimmedMean(
      samples.map((sample) => sample.stability).toList(),
    );

    final first = samples.first.capturedAt;
    final last = samples.last.capturedAt;
    final duration = math.max(
      0.0,
      last.difference(first).inMilliseconds / 1000.0,
    );

    final confidence = math.min(
      100.0,
      (samples.length / 60.0 * 55.0) +
          (pitchAccuracy * 0.25) +
          (stability * 0.20),
    );

    final voiceType = _classifyVoice(lowMidi, highMidi);

    return VoiceProfile(
      voiceType: voiceType,
      lowestNote: _midiToNote(lowMidi),
      highestNote: _midiToNote(highMidi),
      comfortRange: '${_midiToNote(comfortLow)} – ${_midiToNote(comfortHigh)}',
      pitchAccuracy: pitchAccuracy,
      stability: stability,
      sustainSeconds: duration,
      confidence: confidence,
      recommendation: _recommendation(
        pitchAccuracy: pitchAccuracy,
        stability: stability,
        rangeSemitones: highMidi - lowMidi,
      ),
      createdAt: DateTime.now(),
    );
  }

  double _frequencyToMidi(double frequency) {
    return 69 + 12 * (math.log(frequency / 440.0) / math.ln2);
  }

  String _midiToNote(int midi) {
    const names = <String>[
      'C',
      'C#',
      'D',
      'D#',
      'E',
      'F',
      'F#',
      'G',
      'G#',
      'A',
      'A#',
      'B',
    ];
    final safeMidi = midi.clamp(0, 127);
    final octave = (safeMidi ~/ 12) - 1;
    return '${names[safeMidi % 12]}$octave';
  }

  String _classifyVoice(int lowMidi, int highMidi) {
    final center = (lowMidi + highMidi) / 2.0;

    if (center < 50) return 'Bass';
    if (center < 57) return 'Baritone';
    if (center < 64) return 'Tenor / Alto';
    if (center < 70) return 'Mezzo-Soprano';
    return 'Soprano';
  }

  String _recommendation({
    required double pitchAccuracy,
    required double stability,
    required int rangeSemitones,
  }) {
    if (stability < 55) {
      return 'Focus on long-note sustain and steady breath support.';
    }
    if (pitchAccuracy < 65) {
      return 'Practice slow Sa–Re–Ga patterns with a tanpura.';
    }
    if (rangeSemitones < 12) {
      return 'Build range gradually with gentle ascending alankars.';
    }
    return 'Continue scale transitions and controlled upper-register practice.';
  }

  double _percentile(List<double> sortedValues, double percentile) {
    if (sortedValues.length == 1) return sortedValues.first;
    final position = (sortedValues.length - 1) * percentile;
    final lower = position.floor();
    final upper = position.ceil();
    if (lower == upper) return sortedValues[lower];
    final weight = position - lower;
    return sortedValues[lower] * (1 - weight) + sortedValues[upper] * weight;
  }

  double _trimmedMean(List<double> values) {
    if (values.isEmpty) return 0;
    values.sort();
    final trim = values.length >= 10 ? (values.length * 0.1).floor() : 0;
    final selected = values.sublist(trim, values.length - trim);
    return selected.reduce((a, b) => a + b) / selected.length;
  }
}
