import 'dart:math' as math;

import '../models/song_practice_result.dart';
import 'song_analysis_service.dart';

class _PitchSample {
  const _PitchSample({
    required this.position,
    required this.cents,
    required this.detectorAccuracy,
    required this.stability,
  });

  final Duration position;
  final double cents;
  final double detectorAccuracy;
  final double stability;
}

class SegmentScore {
  const SegmentScore({
    required this.index,
    required this.targetNote,
    required this.pitchAccuracy,
    required this.stabilityScore,
    required this.sustainScore,
    required this.confidence,
    required this.correctSampleRatio,
    required this.medianCents,
    required this.validSamples,
    required this.isCorrect,
  });

  final int index;
  final String targetNote;
  final double pitchAccuracy;
  final double stabilityScore;
  final double sustainScore;
  final double confidence;
  final double correctSampleRatio;
  final double medianCents;
  final int validSamples;
  final bool isCorrect;

  double get overallScore =>
      (pitchAccuracy * 0.60 + stabilityScore * 0.20 + sustainScore * 0.20)
          .clamp(0.0, 100.0)
          .toDouble();
}

/// Multi-sample scoring engine for guided song practice.
///
/// A note is never marked correct because of one lucky pitch frame. The engine
/// ignores the beginning/end transition area, rejects unreliable detector
/// frames, and evaluates pitch, stability and sustain separately.
class ScoringEngine {
  ScoringEngine({
    required this.timeline,
    this.correctToleranceCents = 35.0,
    this.minimumDetectorAccuracy = 50.0,
    this.minimumStability = 35.0,
    this.minimumCorrectRatio = 0.60,
    this.minimumSustainRatio = 0.35,
    this.startGrace = const Duration(milliseconds: 250),
    this.endGrace = const Duration(milliseconds: 150),
  });

  final List<SongNoteEvent> timeline;
  final double correctToleranceCents;
  final double minimumDetectorAccuracy;
  final double minimumStability;
  final double minimumCorrectRatio;
  final double minimumSustainRatio;
  final Duration startGrace;
  final Duration endGrace;

  final Map<int, List<_PitchSample>> _samples = <int, List<_PitchSample>>{};
  final Map<int, SegmentScore> _completed = <int, SegmentScore>{};

  void reset() {
    _samples.clear();
    _completed.clear();
  }

  void addSample({
    required int segmentIndex,
    required Duration position,
    required double frequency,
    required double detectorAccuracy,
    required double stability,
    required SongAnalysisService analysis,
  }) {
    if (segmentIndex < 0 || segmentIndex >= timeline.length) return;
    if (!frequency.isFinite || frequency <= 0) return;

    final event = timeline[segmentIndex];
    final scoringStart = event.start + startGrace;
    final scoringEnd = event.end - endGrace;
    if (position < scoringStart || position >= scoringEnd) return;

    if (!detectorAccuracy.isFinite ||
        detectorAccuracy < minimumDetectorAccuracy) {
      return;
    }
    if (!stability.isFinite || stability < minimumStability) return;

    final cents = analysis.centsDifference(
      sungFrequency: frequency,
      targetNote: event.note,
    );
    if (!cents.isFinite) return;

    // Values beyond six semitones are almost certainly leakage/noise or an
    // octave-detection mistake and should not distort the result.
    if (cents.abs() > 600.0) return;

    _samples
        .putIfAbsent(segmentIndex, () => <_PitchSample>[])
        .add(
          _PitchSample(
            position: position,
            cents: cents,
            detectorAccuracy: detectorAccuracy.clamp(0.0, 100.0).toDouble(),
            stability: stability.clamp(0.0, 100.0).toDouble(),
          ),
        );
  }

  SegmentScore finalizeSegment(int index) {
    final existing = _completed[index];
    if (existing != null) return existing;

    final event = timeline[index];
    final samples = List<_PitchSample>.from(
      _samples[index] ?? const <_PitchSample>[],
    );
    final validCount = samples.length;

    if (validCount == 0) {
      final empty = SegmentScore(
        index: index,
        targetNote: event.note,
        pitchAccuracy: 0.0,
        stabilityScore: 0.0,
        sustainScore: 0.0,
        confidence: 0.0,
        correctSampleRatio: 0.0,
        medianCents: 0.0,
        validSamples: 0,
        isCorrect: false,
      );
      _completed[index] = empty;
      return empty;
    }

    final absCents = samples.map((sample) => sample.cents.abs()).toList()
      ..sort();
    final medianAbsCents = _median(absCents);
    final signedCents = samples.map((sample) => sample.cents).toList()..sort();
    final medianCents = _median(signedCents);

    // A trimmed mean prevents one transition/noise spike from ruining a note.
    final trimmed = _trimmed(absCents, 0.15);
    final meanAbsCents = trimmed.reduce((a, b) => a + b) / trimmed.length;
    final pitchError = medianAbsCents * 0.65 + meanAbsCents * 0.35;
    final pitchAccuracy = (100.0 - pitchError * 1.15)
        .clamp(0.0, 100.0)
        .toDouble();

    final correctCount = samples
        .where((sample) => sample.cents.abs() <= correctToleranceCents)
        .length;
    final correctRatio = correctCount / validCount;

    final detectorStability =
        samples.fold<double>(0.0, (sum, sample) => sum + sample.stability) /
        validCount;
    final centsMean = signedCents.reduce((a, b) => a + b) / validCount;
    final centsVariance =
        signedCents.fold<double>(
          0.0,
          (sum, value) => sum + math.pow(value - centsMean, 2).toDouble(),
        ) /
        validCount;
    final centsSpread = math.sqrt(centsVariance);
    final pitchStability = (100.0 - centsSpread * 1.35)
        .clamp(0.0, 100.0)
        .toDouble();
    final stabilityScore = (detectorStability * 0.45 + pitchStability * 0.55)
        .clamp(0.0, 100.0)
        .toDouble();

    // Count occupied 100 ms buckets instead of raw callback count. This keeps
    // sustain scoring fair across phones that emit pitch frames at different rates.
    const bucketMs = 100;
    final scoringStart = event.start + startGrace;
    final scoringEnd = event.end - endGrace;
    final scoringWindowMs = math.max(
      bucketMs,
      scoringEnd.inMilliseconds - scoringStart.inMilliseconds,
    );
    final expectedBuckets = math.max(1, (scoringWindowMs / bucketMs).ceil());
    final occupiedBuckets = samples
        .map(
          (sample) =>
              (sample.position.inMilliseconds - scoringStart.inMilliseconds) ~/
              bucketMs,
        )
        .where((bucket) => bucket >= 0 && bucket < expectedBuckets)
        .toSet()
        .length;
    final sustainRatio = (occupiedBuckets / expectedBuckets).clamp(0.0, 1.0);
    final sustainScore = sustainRatio * 100.0;

    final averageDetectorAccuracy =
        samples.fold<double>(
          0.0,
          (sum, sample) => sum + sample.detectorAccuracy,
        ) /
        validCount;
    final sampleConfidence = (validCount / 8.0).clamp(0.0, 1.0);
    final confidence =
        (averageDetectorAccuracy * 0.65 + sampleConfidence * 100.0 * 0.35)
            .clamp(0.0, 100.0)
            .toDouble();

    final minimumSamples = math.max(4, (expectedBuckets * 0.20).ceil());
    final isCorrect =
        validCount >= minimumSamples &&
        correctRatio >= minimumCorrectRatio &&
        sustainRatio >= minimumSustainRatio;

    final score = SegmentScore(
      index: index,
      targetNote: event.note,
      pitchAccuracy: pitchAccuracy,
      stabilityScore: stabilityScore,
      sustainScore: sustainScore,
      confidence: confidence,
      correctSampleRatio: correctRatio,
      medianCents: medianCents,
      validSamples: validCount,
      isCorrect: isCorrect,
    );
    _completed[index] = score;
    return score;
  }

  SongPracticeResult buildResult() {
    final scores = <SegmentScore>[
      for (var index = 0; index < timeline.length; index++)
        finalizeSegment(index),
    ];

    final correct = scores.where((score) => score.isCorrect).length;
    final missed = scores.length - correct;
    final pitchAccuracy = _weightedAverage(
      scores,
      (score) => score.pitchAccuracy,
    );
    final stability = _weightedAverage(scores, (score) => score.stabilityScore);
    final sustain = _weightedAverage(scores, (score) => score.sustainScore);
    final confidence = _weightedAverage(scores, (score) => score.confidence);

    final ranked = scores.where((score) => score.validSamples > 0).toList()
      ..sort((a, b) => b.overallScore.compareTo(a.overallScore));

    return SongPracticeResult(
      correctNotes: correct,
      missedNotes: missed,
      averageAccuracy: pitchAccuracy,
      stabilityScore: stability,
      sustainScore: sustain,
      confidenceScore: confidence,
      bestNote: ranked.isEmpty ? '--' : ranked.first.targetNote,
      weakestNote: ranked.isEmpty ? '--' : ranked.last.targetNote,
    );
  }

  int get correctCompleted =>
      _completed.values.where((score) => score.isCorrect).length;

  int get missedCompleted =>
      _completed.values.where((score) => !score.isCorrect).length;

  static double _weightedAverage(
    List<SegmentScore> scores,
    double Function(SegmentScore score) selector,
  ) {
    final usable = scores.where((score) => score.validSamples > 0).toList();
    if (usable.isEmpty) return 0.0;
    final totalWeight = usable.fold<double>(
      0.0,
      (sum, score) => sum + math.max(1, score.validSamples),
    );
    return usable.fold<double>(
          0.0,
          (sum, score) =>
              sum + selector(score) * math.max(1, score.validSamples),
        ) /
        totalWeight;
  }

  static double _median(List<double> sorted) {
    if (sorted.isEmpty) return 0.0;
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return (sorted[middle - 1] + sorted[middle]) / 2.0;
  }

  static List<double> _trimmed(List<double> sorted, double fraction) {
    if (sorted.length < 5) return List<double>.from(sorted);
    final trim = (sorted.length * fraction).floor();
    final start = trim.clamp(0, sorted.length - 1);
    final end = (sorted.length - trim).clamp(start + 1, sorted.length);
    return sorted.sublist(start, end);
  }
}
