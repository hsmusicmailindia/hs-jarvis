import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist_score_ai.dart';
import '../models/session_record.dart';
import '../models/voice_coach.dart';
import 'artist_score_service.dart';
import 'session_history_service.dart';
import 'voice_coach_service.dart';

class ArtistScoreAiService extends ChangeNotifier {
  ArtistScoreAiService({
    required ArtistScoreService artistScoreService,
    required SessionHistoryService sessionHistoryService,
    required VoiceCoachService voiceCoachService,
    DateTime Function()? nowProvider,
  }) : _artistScoreService = artistScoreService,
       _sessionHistoryService = sessionHistoryService,
       _voiceCoachService = voiceCoachService,
       _nowProvider = nowProvider ?? DateTime.now {
    _artistScoreService.addListener(_sourceChanged);
    _sessionHistoryService.addListener(_sourceChanged);
    _voiceCoachService.addListener(_sourceChanged);
  }

  static const _storageKey = 'hs_music_artist_score_ai_v1';
  static const practiceMinuteOptions = [10, 15, 20, 30, 45, 60];

  final ArtistScoreService _artistScoreService;
  final SessionHistoryService _sessionHistoryService;
  final VoiceCoachService _voiceCoachService;
  final DateTime Function() _nowProvider;
  final List<SingingReportCard> _savedReportCards = [];

  AiPracticePlan? _generatedPracticePlan;
  int _preferredPracticeMinutes = 20;
  int _dataRevision = 0;
  bool _loaded = false;

  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;
  int get preferredPracticeMinutes => _preferredPracticeMinutes;
  int get artistScore => _artistScoreService.artistScore;
  String get artistRank => _artistScoreService.rankTitle;
  List<SingingReportCard> get savedReportCards =>
      List.unmodifiable(_savedReportCards);

  List<SessionRecord> get _performanceSessions {
    final result = _sessionHistoryService.sessions
        .where(
          (session) =>
              session.coachScore > 0 ||
              session.averageAccuracy > 0 ||
              session.averageStability > 0,
        )
        .toList();
    result.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return result;
  }

  VoiceDnaProProfile get voiceDnaPro {
    final sessions = _performanceSessions;
    final lowest = _rangeBoundary(sessions, lowest: true);
    final highest = _rangeBoundary(sessions, lowest: false);
    final scale = _mostFrequent(
      sessions.map((session) => session.detectedScale),
      fallback: 'Not detected',
    );
    final voiceType = _mostFrequent(
      sessions.map((session) => session.voiceType),
      fallback: 'Building profile',
    );
    final confidenceSessions = sessions
        .where((session) => session.detectedScale?.trim().isNotEmpty == true)
        .toList();
    final scaleConfidence = _average(
      confidenceSessions,
      (session) => session.scaleConfidence,
    );
    final sur = _average(sessions, (session) => session.averageAccuracy);
    final stability = _average(sessions, (session) => session.averageStability);
    final sustain = _average(sessions, (session) => session.bestSustainSeconds);
    final coach = _average(
      sessions,
      (session) => session.coachScore.toDouble(),
    );
    final dataConfidence = sessions.isEmpty
        ? 0
        : (18 + sessions.length * 11 + scaleConfidence * 0.22)
              .round()
              .clamp(0, 100)
              .toInt();
    final normalizedSustain = (sustain / 6 * 100).clamp(0.0, 100.0).toDouble();
    final strengthValues = <String, double>{
      'Sur Accuracy': sur,
      'Voice Stability': stability,
      'Breath Control': normalizedSustain,
      'Coach Performance': coach,
    };
    final strength = sessions.isEmpty
        ? 'Complete a Vocal AI session'
        : strengthValues.entries
              .reduce(
                (first, second) => first.value >= second.value ? first : second,
              )
              .key;

    return VoiceDnaProProfile(
      voiceType: voiceType,
      lowestNote: lowest ?? '—',
      highestNote: highest ?? '—',
      primaryScale: scale,
      scaleConfidence: scaleConfidence,
      surAccuracy: sur,
      voiceStability: stability,
      breathSustain: sustain,
      coachScore: coach,
      dataConfidence: dataConfidence,
      profileLevel: _profileLevel(
        _voiceCoachService.readinessScore,
        sessions.length,
      ),
      primaryStrength: strength,
      growthFocus: _voiceCoachService.primaryFocus.title,
      sessionsAnalysed: sessions.length,
    );
  }

  AiCoachPrescription get coachPrescription {
    final profile = voiceDnaPro;
    if (!profile.hasBaseline) {
      return const AiCoachPrescription(
        headline: 'Create your vocal baseline',
        message:
            'Complete one Vocal AI check so the coach can map your sur, stability, breath and comfortable range.',
        focus: 'Vocal Baseline',
        nextMilestone: 'Complete your first analysed session',
        targetValue: 1,
        currentValue: 0,
      );
    }

    return switch (_voiceCoachService.primaryFocus) {
      VoiceCoachFocus.surAccuracy => AiCoachPrescription(
        headline: 'Land every sur cleanly',
        message:
            'Slow sargam will help each note settle before the next movement. Keep the tanpura audible and avoid rushing.',
        focus: VoiceCoachFocus.surAccuracy.title,
        nextMilestone:
            'Reach ${math.min(95, math.max(70, profile.surAccuracy.round() + 5))}% sur accuracy',
        targetValue: math
            .min(95, math.max(70, profile.surAccuracy + 5))
            .toDouble(),
        currentValue: profile.surAccuracy,
      ),
      VoiceCoachFocus.voiceStability => AiCoachPrescription(
        headline: 'Build a steady vocal centre',
        message:
            'Use a soft, relaxed tone. Hold Sa and Pa without increasing volume when the pitch begins to move.',
        focus: VoiceCoachFocus.voiceStability.title,
        nextMilestone:
            'Reach ${math.min(95, math.max(70, profile.voiceStability.round() + 5))}% stability',
        targetValue: math
            .min(95, math.max(70, profile.voiceStability + 5))
            .toDouble(),
        currentValue: profile.voiceStability,
      ),
      VoiceCoachFocus.breathControl => AiCoachPrescription(
        headline: 'Extend phrases with smooth airflow',
        message:
            'Take a silent low breath, begin gently and keep the airflow even until the note ends.',
        focus: VoiceCoachFocus.breathControl.title,
        nextMilestone:
            'Hold a controlled note for ${math.max(4, profile.breathSustain.ceil() + 1)} seconds',
        targetValue: math.max(4, profile.breathSustain.ceil() + 1).toDouble(),
        currentValue: profile.breathSustain,
      ),
      _ => AiCoachPrescription(
        headline: 'Strengthen ${_voiceCoachService.primaryFocus.title}',
        message: _voiceCoachService.coachMessage,
        focus: _voiceCoachService.primaryFocus.title,
        nextMilestone: 'Complete three focused sessions this week',
        targetValue: 3,
        currentValue: _voiceCoachService.weeklyDaysCompleted.toDouble(),
      ),
    };
  }

  AiPracticePlan get currentPracticePlan =>
      _generatedPracticePlan ?? _buildPracticePlan(_preferredPracticeMinutes);

  PerformanceAnalysis get performanceAnalysis {
    final sessions = _performanceSessions;
    final recent = sessions.take(5).toList();
    final previous = sessions.skip(5).take(5).toList();
    final metrics = <PerformanceMetricAnalysis>[
      _compareMetric(
        'Sur Accuracy',
        recent,
        previous,
        (session) => session.averageAccuracy,
        '%',
        1.5,
      ),
      _compareMetric(
        'Voice Stability',
        recent,
        previous,
        (session) => session.averageStability,
        '%',
        1.5,
      ),
      _compareMetric(
        'Breath Sustain',
        recent,
        previous,
        (session) => session.bestSustainSeconds,
        ' sec',
        0.25,
      ),
      _compareMetric(
        'AI Coach Score',
        recent,
        previous,
        (session) => session.coachScore.toDouble(),
        '',
        1.5,
      ),
    ];
    final coachDelta = metrics.last.delta;
    final overallTrend = previous.isEmpty
        ? ArtistAiTrend.buildingBaseline
        : _trendFor(coachDelta, 1.5);
    final consistency = _consistencyScore(recent);
    final best = sessions.isEmpty
        ? 'Complete your first Vocal AI session'
        : sessions
              .reduce(
                (first, second) =>
                    first.coachScore >= second.coachScore ? first : second,
              )
              .title;

    return PerformanceAnalysis(
      readinessScore: _voiceCoachService.readinessScore,
      readinessLabel: _voiceCoachService.readinessLabel,
      consistencyScore: consistency,
      overallTrend: overallTrend,
      recentSessionCount: recent.length,
      previousSessionCount: previous.length,
      bestSessionTitle: best,
      metrics: metrics,
    );
  }

  SingingReportCard get reportCardPreview => _createReportCard(save: false);
  SingingReportCard get latestReportCard =>
      _savedReportCards.isEmpty ? reportCardPreview : _savedReportCards.first;

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        final savedMinutes = (map['preferredPracticeMinutes'] as num?)?.toInt();
        if (savedMinutes != null &&
            practiceMinuteOptions.contains(savedMinutes)) {
          _preferredPracticeMinutes = savedMinutes;
        }
        final plan = map['generatedPracticePlan'];
        if (plan is Map) {
          _generatedPracticePlan = AiPracticePlan.fromMap(
            Map<String, dynamic>.from(plan),
          );
        }
        _savedReportCards
          ..clear()
          ..addAll(
            (map['savedReportCards'] as List<dynamic>? ?? const []).map(
              (item) => SingingReportCard.fromMap(
                Map<String, dynamic>.from(item as Map),
              ),
            ),
          );
      } catch (_) {
        _generatedPracticePlan = null;
        _savedReportCards.clear();
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<ArtistScoreAiActionResult> generatePracticePlan({int? minutes}) async {
    await load();
    final target = minutes ?? _preferredPracticeMinutes;
    if (!practiceMinuteOptions.contains(target)) {
      return const ArtistScoreAiActionResult(
        success: false,
        message: 'Choose a practice duration from the available options.',
      );
    }
    _preferredPracticeMinutes = target;
    _generatedPracticePlan = _buildPracticePlan(target);
    await _commit();
    return ArtistScoreAiActionResult(
      success: true,
      message: '$target-minute AI practice plan is ready.',
    );
  }

  Future<ArtistScoreAiActionResult> generateReportCard() async {
    await load();
    if (_performanceSessions.isEmpty) {
      return const ArtistScoreAiActionResult(
        success: false,
        message:
            'Complete one Vocal AI session before generating a report card.',
      );
    }
    final report = _createReportCard(save: true);
    _savedReportCards
      ..removeWhere((item) => item.id == report.id)
      ..insert(0, report);
    if (_savedReportCards.length > 12) {
      _savedReportCards.removeRange(12, _savedReportCards.length);
    }
    await _commit();
    return ArtistScoreAiActionResult(
      success: true,
      message:
          'Singing Report Card ${report.overallGrade} generated and saved.',
    );
  }

  Map<String, dynamic> exportForSync() => {
    'preferredPracticeMinutes': _preferredPracticeMinutes,
    'generatedPracticePlan': _generatedPracticePlan?.toMap(),
    'savedReportCards': _savedReportCards.map((item) => item.toMap()).toList(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final savedMinutes = (map['preferredPracticeMinutes'] as num?)?.toInt();
    if (savedMinutes != null && practiceMinuteOptions.contains(savedMinutes)) {
      _preferredPracticeMinutes = savedMinutes;
    }
    final plan = map['generatedPracticePlan'];
    _generatedPracticePlan = plan is Map
        ? AiPracticePlan.fromMap(Map<String, dynamic>.from(plan))
        : null;
    _savedReportCards
      ..clear()
      ..addAll(
        (map['savedReportCards'] as List<dynamic>? ?? const []).map(
          (item) =>
              SingingReportCard.fromMap(Map<String, dynamic>.from(item as Map)),
        ),
      );
    _loaded = true;
    await _persist();
    notifyListeners();
  }

  AiPracticePlan _buildPracticePlan(int totalMinutes) {
    final profile = voiceDnaPro;
    final focus = _voiceCoachService.primaryFocus;
    final warmupMinutes = math.max(2, (totalMinutes * 0.20).round()).toInt();
    final focusMinutes = math.max(3, (totalMinutes * 0.35).round()).toInt();
    final controlMinutes = math.max(2, (totalMinutes * 0.25).round()).toInt();
    final reviewMinutes = math
        .max(1, totalMinutes - warmupMinutes - focusMinutes - controlMinutes)
        .toInt();
    final focusExercise = switch (focus) {
      VoiceCoachFocus.surAccuracy => AiPracticeExercise(
        id: 'sur_precision',
        title: 'Tanpura Sur Precision',
        instruction:
            'Sing Sa–Re–Ga slowly and pause after every note to verify the pitch centre.',
        focus: focus.title,
        minutes: focusMinutes,
        target:
            'Clean note landings above ${math.max(70, profile.surAccuracy.round() + 3)}%',
      ),
      VoiceCoachFocus.voiceStability => AiPracticeExercise(
        id: 'steady_holds',
        title: 'Steady Sa–Pa Holds',
        instruction:
            'Hold Sa and Pa at soft volume. Keep the jaw loose and pitch movement small.',
        focus: focus.title,
        minutes: focusMinutes,
        target:
            'Stable holds above ${math.max(70, profile.voiceStability.round() + 3)}%',
      ),
      VoiceCoachFocus.breathControl => AiPracticeExercise(
        id: 'breath_sustain',
        title: 'Breath & Sustain Ladder',
        instruction:
            'Use one relaxed breath for each note and increase the hold without pushing.',
        focus: focus.title,
        minutes: focusMinutes,
        target:
            '${math.max(4, profile.breathSustain.ceil() + 1)}-second smooth hold',
      ),
      _ => AiPracticeExercise(
        id: 'adaptive_focus',
        title: 'Adaptive ${focus.title}',
        instruction: focus.description,
        focus: focus.title,
        minutes: focusMinutes,
        target: 'Three controlled repetitions',
      ),
    };

    final now = _nowProvider();
    return AiPracticePlan(
      id: 'plan_${now.microsecondsSinceEpoch}',
      createdAt: now,
      title: '${focus.title} Personal Plan',
      reason: profile.hasBaseline
          ? 'Generated from ${profile.sessionsAnalysed} Vocal AI sessions. ${focus.title} is the current growth priority.'
          : 'Baseline plan created for your first Vocal AI assessment.',
      totalMinutes: totalMinutes,
      difficulty: _difficulty(profile.coachScore, profile.sessionsAnalysed),
      exercises: [
        AiPracticeExercise(
          id: 'warmup',
          title: 'Gentle Vocal Reset',
          instruction:
              'Relaxed humming, lip rolls and easy Sa slides in a comfortable range.',
          focus: 'Warm-up',
          minutes: warmupMinutes,
          target: 'No throat pressure',
        ),
        focusExercise,
        AiPracticeExercise(
          id: 'phrase_control',
          title: 'Controlled Song Phrase',
          instruction:
              'Apply today’s focus to one short song line, first slowly and then in tempo.',
          focus: 'Musical Application',
          minutes: controlMinutes,
          target: 'Three clean takes',
        ),
        AiPracticeExercise(
          id: 'ai_review',
          title: 'AI Performance Check',
          instruction:
              'Finish with a Vocal AI check and compare the new reading with your baseline.',
          focus: 'AI Review',
          minutes: reviewMinutes,
          target: coachPrescription.nextMilestone,
        ),
      ],
    );
  }

  SingingReportCard _createReportCard({required bool save}) {
    final profile = voiceDnaPro;
    final analysis = performanceAnalysis;
    final sessions = _performanceSessions;
    final sustainScore = (profile.breathSustain / 6 * 100)
        .round()
        .clamp(0, 100)
        .toInt();
    final discipline = _disciplineScore();
    final values = <String, int>{
      'Sur Accuracy': profile.surAccuracy.round().clamp(0, 100).toInt(),
      'Voice Stability': profile.voiceStability.round().clamp(0, 100).toInt(),
      'Breath & Sustain': sustainScore,
      'AI Coach Performance': profile.coachScore.round().clamp(0, 100).toInt(),
      'Consistency': analysis.consistencyScore,
      'Practice Discipline': discipline,
    };
    final metrics = values.entries
        .map(
          (entry) => SingingReportMetric(
            title: entry.key,
            score: entry.value,
            grade: _grade(entry.value, hasData: profile.hasBaseline),
            feedback: _metricFeedback(entry.key, entry.value),
          ),
        )
        .toList();
    final overall = profile.hasBaseline
        ? (values['Sur Accuracy']! * 0.25 +
                  values['Voice Stability']! * 0.20 +
                  values['Breath & Sustain']! * 0.15 +
                  values['AI Coach Performance']! * 0.15 +
                  values['Consistency']! * 0.15 +
                  values['Practice Discipline']! * 0.10)
              .round()
              .clamp(0, 100)
              .toInt()
        : 0;
    final focus = _voiceCoachService.primaryFocus.title;
    final summary = !profile.hasBaseline
        ? 'Complete a Vocal AI session to unlock the assessed Singing Report Card.'
        : overall >= 80
        ? 'A strong vocal foundation is visible. ${profile.primaryStrength} is leading your current performance profile.'
        : overall >= 60
        ? 'Your singing foundation is developing consistently, with clear potential in ${profile.primaryStrength}.'
        : 'Your baseline is ready. Focused daily work will quickly improve control and confidence.';
    final recommendation = !profile.hasBaseline
        ? 'Start with a short Vocal AI baseline check.'
        : 'Prioritise $focus for ${_preferredPracticeMinutes} minutes and generate a fresh report after three more sessions.';
    final now = _nowProvider();

    return SingingReportCard(
      id: save ? 'report_${now.microsecondsSinceEpoch}' : 'preview',
      generatedAt: now,
      overallScore: overall,
      overallGrade: _grade(overall, hasData: profile.hasBaseline),
      artistRank: _artistScoreService.rankTitle,
      sessionsReviewed: sessions.length,
      practiceMinutes: _artistScoreService.totalPracticeMinutes,
      summary: summary,
      recommendation: recommendation,
      metrics: metrics,
    );
  }

  PerformanceMetricAnalysis _compareMetric(
    String label,
    List<SessionRecord> recent,
    List<SessionRecord> previous,
    double Function(SessionRecord session) selector,
    String unit,
    double threshold,
  ) {
    final current = _average(recent, selector);
    final older = _average(previous, selector);
    final delta = previous.isEmpty ? 0.0 : current - older;
    return PerformanceMetricAnalysis(
      label: label,
      currentValue: current,
      previousValue: older,
      delta: delta,
      trend: previous.isEmpty
          ? ArtistAiTrend.buildingBaseline
          : _trendFor(delta, threshold),
      unit: unit,
    );
  }

  ArtistAiTrend _trendFor(double delta, double threshold) {
    if (delta >= threshold) return ArtistAiTrend.improving;
    if (delta <= -threshold) return ArtistAiTrend.declining;
    return ArtistAiTrend.steady;
  }

  int _consistencyScore(List<SessionRecord> sessions) {
    if (sessions.isEmpty) return 0;
    if (sessions.length == 1) return 55;
    final average = _average(
      sessions,
      (session) => session.coachScore.toDouble(),
    );
    final variance =
        sessions.fold<double>(
          0,
          (sum, session) =>
              sum + math.pow(session.coachScore - average, 2).toDouble(),
        ) /
        sessions.length;
    final deviation = math.sqrt(variance);
    return (100 - deviation * 4).round().clamp(0, 100).toInt();
  }

  int _disciplineScore() {
    final sessions = _sessionHistoryService.sessions;
    final minutes = _artistScoreService.totalPracticeMinutes;
    return (sessions.length * 5 +
            _artistScoreService.currentStreak * 8 +
            minutes / 8)
        .round()
        .clamp(0, 100)
        .toInt();
  }

  String _metricFeedback(String title, int score) {
    if (score >= 85)
      return '$title is performance-ready. Maintain it under song pressure.';
    if (score >= 70)
      return '$title has a strong base. Add controlled repetition.';
    if (score >= 50)
      return '$title is developing. Slow, accurate practice will help.';
    return '$title needs foundation work with short, relaxed repetitions.';
  }

  String _grade(int score, {required bool hasData}) {
    if (!hasData) return '—';
    if (score >= 95) return 'A+';
    if (score >= 90) return 'A';
    if (score >= 85) return 'A−';
    if (score >= 80) return 'B+';
    if (score >= 70) return 'B';
    if (score >= 60) return 'C+';
    if (score >= 50) return 'C';
    return 'D';
  }

  String _profileLevel(int readiness, int sessions) {
    if (sessions == 0) return 'Awaiting Baseline';
    if (readiness >= 85 && sessions >= 5) return 'Performance Ready';
    if (readiness >= 70) return 'Controlled Voice';
    if (readiness >= 50) return 'Developing Voice';
    return 'Foundation Voice';
  }

  String _difficulty(double coachScore, int sessions) {
    if (sessions == 0 || coachScore < 55) return 'Foundation';
    if (coachScore < 75) return 'Developing';
    if (coachScore < 88) return 'Intermediate';
    return 'Performance';
  }

  String _mostFrequent(Iterable<String?> values, {required String fallback}) {
    final counts = <String, int>{};
    for (final raw in values) {
      final value = raw?.trim();
      if (value == null || value.isEmpty) continue;
      counts[value] = (counts[value] ?? 0) + 1;
    }
    if (counts.isEmpty) return fallback;
    return counts.entries
        .reduce((first, second) => first.value >= second.value ? first : second)
        .key;
  }

  String? _rangeBoundary(List<SessionRecord> sessions, {required bool lowest}) {
    final notes = <String>[];
    for (final session in sessions) {
      final value = lowest ? session.lowestNote : session.highestNote;
      if (value?.trim().isNotEmpty == true) notes.add(value!.trim());
    }
    if (notes.isEmpty) return null;
    notes.sort((first, second) {
      final firstMidi = _noteToMidi(first);
      final secondMidi = _noteToMidi(second);
      if (firstMidi == null || secondMidi == null)
        return first.compareTo(second);
      return firstMidi.compareTo(secondMidi);
    });
    return lowest ? notes.first : notes.last;
  }

  int? _noteToMidi(String note) {
    final match = RegExp(r'^([A-Ga-g])([#b]?)(-?\d+)$').firstMatch(note.trim());
    if (match == null) return null;
    const semitones = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};
    var value = semitones[match.group(1)!.toUpperCase()]!;
    if (match.group(2) == '#') value++;
    if (match.group(2) == 'b') value--;
    final octave = int.tryParse(match.group(3)!);
    return octave == null ? null : (octave + 1) * 12 + value;
  }

  double _average(
    List<SessionRecord> sessions,
    double Function(SessionRecord session) selector,
  ) {
    if (sessions.isEmpty) return 0;
    return sessions.fold<double>(0, (sum, session) => sum + selector(session)) /
        sessions.length;
  }

  void _sourceChanged() => notifyListeners();

  Future<void> _commit() async {
    _dataRevision++;
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(exportForSync()));
  }

  @override
  void dispose() {
    _artistScoreService.removeListener(_sourceChanged);
    _sessionHistoryService.removeListener(_sourceChanged);
    _voiceCoachService.removeListener(_sourceChanged);
    super.dispose();
  }
}
