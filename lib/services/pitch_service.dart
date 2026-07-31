import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_pitch_detection/flutter_pitch_detection.dart';
import 'package:record/record.dart';

class PitchData {
  final double frequency;
  final String note;
  final double accuracy;
  final double stability;
  final double deviation;

  const PitchData({
    required this.frequency,
    required this.note,
    required this.accuracy,
    required this.stability,
    required this.deviation,
  });
}

class PitchService {
  final AudioRecorder _permissionRecorder = AudioRecorder();
  final FlutterPitchDetection _pitchDetector = FlutterPitchDetection();

  final StreamController<PitchData> _controller =
      StreamController<PitchData>.broadcast();

  StreamSubscription<Map<String, dynamic>>? _pitchSubscription;

  Stream<PitchData> get stream => _controller.stream;

  bool _isRunning = false;

  Future<bool> requestPermission() {
    return _permissionRecorder.hasPermission();
  }

  Future<void> start() async {
    if (_isRunning) return;

    final allowed = await requestPermission();
    if (!allowed) return;

    await _pitchDetector.startDetection();

    _pitchSubscription = _pitchDetector.onPitchDetected.listen(
      _handlePitchData,
      onError: (Object error, StackTrace stackTrace) {
        // Detection errors are ignored so the UI remains responsive.
      },
    );

    _isRunning = true;
  }

  void _handlePitchData(Map<String, dynamic> data) {
    final rawNote = data['note']?.toString().trim() ?? '--';
    final octave = _parseOctave(data['octave']);

    final accuracy =
        ((data['accuracy'] as num?)?.toDouble() ?? 0.0)
            .clamp(0.0, 100.0)
            .toDouble();

    final deviation =
        (data['pitchDeviation'] as num?)?.toDouble() ?? 0.0;

    final stability =
        (100.0 - deviation.abs()).clamp(0.0, 100.0).toDouble();

    final frequency = _calculateFrequency(
      note: rawNote,
      octave: octave,
      deviationInCents: deviation,
    );

    if (_controller.isClosed) return;

    _controller.add(
      PitchData(
        frequency: frequency,
        note: octave == null || rawNote == '--'
            ? rawNote
            : '$rawNote$octave',
        accuracy: accuracy,
        stability: stability,
        deviation: deviation,
      ),
    );
  }

  int? _parseOctave(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  double _calculateFrequency({
    required String note,
    required int? octave,
    required double deviationInCents,
  }) {
    if (octave == null) return 0.0;

    const semitones = <String, int>{
      'C': 0,
      'C#': 1,
      'DB': 1,
      'D': 2,
      'D#': 3,
      'EB': 3,
      'E': 4,
      'FB': 4,
      'E#': 5,
      'F': 5,
      'F#': 6,
      'GB': 6,
      'G': 7,
      'G#': 8,
      'AB': 8,
      'A': 9,
      'A#': 10,
      'BB': 10,
      'B': 11,
      'CB': 11,
      'B#': 0,
    };

    final normalizedNote = note
        .replaceAll('♯', '#')
        .replaceAll('♭', 'b')
        .toUpperCase();

    final semitone = semitones[normalizedNote];
    if (semitone == null) return 0.0;

    var adjustedOctave = octave;
    if (normalizedNote == 'B#') adjustedOctave += 1;
    if (normalizedNote == 'CB') adjustedOctave -= 1;

    final midiNote = (adjustedOctave + 1) * 12 + semitone;
    final exactMidiNote = midiNote + (deviationInCents / 100.0);

    final frequency =
        440.0 * math.pow(2.0, (exactMidiNote - 69.0) / 12.0);

    if (!frequency.isFinite || frequency < 20.0 || frequency > 5000.0) {
      return 0.0;
    }

    return frequency;
  }

  Future<void> stop() async {
    if (!_isRunning) return;

    await _pitchSubscription?.cancel();
    _pitchSubscription = null;

    await _pitchDetector.stopDetection();
    _isRunning = false;
  }

  Future<void> dispose() async {
    await stop();
    await _permissionRecorder.dispose();

    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
