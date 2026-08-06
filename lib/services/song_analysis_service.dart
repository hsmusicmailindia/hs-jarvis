import 'dart:math' as math;

import '../models/song_practice_result.dart';

/// One target note in the guided exercise timeline.
class SongNoteEvent {
  const SongNoteEvent({
    required this.note,
    required this.start,
    required this.end,
  });

  final String note;
  final Duration start;
  final Duration end;

  bool contains(Duration position) => position >= start && position < end;
}

class SongNoteAttempt {
  const SongNoteAttempt({
    required this.targetNote,
    required this.sungNote,
    required this.accuracy,
    required this.isCorrect,
  });

  final String targetNote;
  final String sungNote;
  final double accuracy;
  final bool isCorrect;
}

class SongAnalysisService {
  /// Matches the bundled 16-second C-major sargam guide track.
  static const List<SongNoteEvent> timeline = <SongNoteEvent>[
    SongNoteEvent(
      note: 'C4',
      start: Duration(seconds: 0),
      end: Duration(seconds: 2),
    ),
    SongNoteEvent(
      note: 'D4',
      start: Duration(seconds: 2),
      end: Duration(seconds: 4),
    ),
    SongNoteEvent(
      note: 'E4',
      start: Duration(seconds: 4),
      end: Duration(seconds: 6),
    ),
    SongNoteEvent(
      note: 'F4',
      start: Duration(seconds: 6),
      end: Duration(seconds: 8),
    ),
    SongNoteEvent(
      note: 'G4',
      start: Duration(seconds: 8),
      end: Duration(seconds: 10),
    ),
    SongNoteEvent(
      note: 'A4',
      start: Duration(seconds: 10),
      end: Duration(seconds: 12),
    ),
    SongNoteEvent(
      note: 'B4',
      start: Duration(seconds: 12),
      end: Duration(seconds: 14),
    ),
    SongNoteEvent(
      note: 'C5',
      start: Duration(seconds: 14),
      end: Duration(seconds: 16),
    ),
  ];

  static const double correctToleranceCents = 35.0;

  final List<SongNoteAttempt> _attempts = <SongNoteAttempt>[];

  void reset() => _attempts.clear();

  void addAttempt(SongNoteAttempt attempt) => _attempts.add(attempt);

  SongNoteEvent? eventAt(Duration position) {
    final index = eventIndexAt(position);
    return index < 0 ? null : timeline[index];
  }

  int eventIndexAt(Duration position) {
    for (var index = 0; index < timeline.length; index++) {
      if (timeline[index].contains(position)) return index;
    }
    return -1;
  }

  double centsDifference({
    required double sungFrequency,
    required String targetNote,
  }) {
    if (!sungFrequency.isFinite || sungFrequency <= 0) return 0.0;

    final targetFrequency = frequencyForNote(targetNote);
    if (targetFrequency <= 0) return 0.0;

    return 1200.0 * (math.log(sungFrequency / targetFrequency) / math.ln2);
  }

  double liveAccuracy({
    required double sungFrequency,
    required String targetNote,
  }) {
    if (!sungFrequency.isFinite || sungFrequency <= 0) return 0.0;

    final cents = centsDifference(
      sungFrequency: sungFrequency,
      targetNote: targetNote,
    ).abs();

    // Full score at the centre; reaches zero at one semitone away.
    return (100.0 - (cents / 100.0 * 100.0)).clamp(0.0, 100.0).toDouble();
  }

  bool isCorrect({required double sungFrequency, required String targetNote}) {
    if (!sungFrequency.isFinite || sungFrequency <= 0) return false;
    return centsDifference(
          sungFrequency: sungFrequency,
          targetNote: targetNote,
        ).abs() <=
        correctToleranceCents;
  }

  double frequencyForNote(String note) {
    final match = RegExp(r'^([A-Ga-g])([#b]?)(-?\d+)$').firstMatch(note.trim());
    if (match == null) return 0.0;

    final pitchClass = '${match.group(1)!.toUpperCase()}${match.group(2)!}';
    final octave = int.tryParse(match.group(3)!);
    if (octave == null) return 0.0;

    const semitones = <String, int>{
      'C': 0,
      'C#': 1,
      'Db': 1,
      'D': 2,
      'D#': 3,
      'Eb': 3,
      'E': 4,
      'F': 5,
      'F#': 6,
      'Gb': 6,
      'G': 7,
      'G#': 8,
      'Ab': 8,
      'A': 9,
      'A#': 10,
      'Bb': 10,
      'B': 11,
    };

    final semitone = semitones[pitchClass];
    if (semitone == null) return 0.0;

    final midi = (octave + 1) * 12 + semitone;
    return 440.0 * math.pow(2.0, (midi - 69.0) / 12.0).toDouble();
  }

  SongPracticeResult buildResult({required int totalNotes}) {
    final safeTotal = totalNotes < 0 ? 0 : totalNotes;
    final correct = _attempts
        .where((item) => item.isCorrect)
        .length
        .clamp(0, safeTotal)
        .toInt();
    final missed = (safeTotal - correct).clamp(0, safeTotal).toInt();
    final average = _attempts.isEmpty
        ? 0.0
        : _attempts.fold<double>(0.0, (sum, item) => sum + item.accuracy) /
              _attempts.length;

    final byTarget = <String, List<SongNoteAttempt>>{};
    for (final attempt in _attempts) {
      byTarget
          .putIfAbsent(attempt.targetNote, () => <SongNoteAttempt>[])
          .add(attempt);
    }

    var best = '--';
    var weakest = '--';
    var bestScore = -1.0;
    var weakScore = 101.0;

    for (final entry in byTarget.entries) {
      final score =
          entry.value.fold<double>(0.0, (sum, item) => sum + item.accuracy) /
          entry.value.length;
      if (score > bestScore) {
        bestScore = score;
        best = entry.key;
      }
      if (score < weakScore) {
        weakScore = score;
        weakest = entry.key;
      }
    }

    return SongPracticeResult(
      correctNotes: correct,
      missedNotes: missed,
      averageAccuracy: average.clamp(0.0, 100.0).toDouble(),
      bestNote: best,
      weakestNote: weakest,
    );
  }
}
