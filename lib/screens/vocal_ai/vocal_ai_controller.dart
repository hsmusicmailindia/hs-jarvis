part of '../vocal_ai_screen.dart';

class _VocalAiController extends ChangeNotifier {
  _VocalAiController({
    required TickerProvider vsync,
    required this.onPermissionDenied,
    required this.onSessionCompleted,
    required this.sessionHistoryService,
  }) : pulseController = AnimationController(
         vsync: vsync,
         duration: const Duration(milliseconds: 1400),
       ),
       _pitchService = PitchService() {
    _pitchSubscription = _pitchService.stream.listen(_handlePitchData);
  }

  final VoidCallback onPermissionDenied;
  final void Function(_VocalSessionSummary summary) onSessionCompleted;
  final SessionHistoryService sessionHistoryService;

  final PitchService _pitchService;
  StreamSubscription<PitchData>? _pitchSubscription;
  final AnimationController pulseController;
  Timer? _practiceTimer;
  ProgressService? _progressService;

  PitchData pitchData = const PitchData(
    frequency: 0,
    note: '--',
    accuracy: 0,
    stability: 0,
    deviation: 0,
  );

  bool isPractising = false;
  int selectedScale = 0;
  DateTime? sessionStartedAt;
  int practiceSeconds = 0;

  int? lowestMidi;
  int? highestMidi;
  String? lastLowestNote;
  String? lastHighestNote;
  String? voiceType;
  int capturedNotes = 0;

  final List<double> _pitchClassWeights = List<double>.filled(12, 0);
  String? detectedScale;
  double scaleConfidence = 0;
  int scaleSamples = 0;

  String coachMessage = 'Start practice and sing a clear, steady note.';
  String coachStatus = 'Ready';
  IconData coachIcon = Icons.auto_awesome_rounded;
  Color coachColor = AppColors.brightRed;
  String? _sustainNote;
  DateTime? _sustainStartedAt;
  double currentSustainSeconds = 0;
  double bestSustainSeconds = 0;

  bool riyaazMode = false;
  int riyaazPattern = 0;
  int riyaazStep = 0;
  int riyaazCorrect = 0;
  int riyaazAttempts = 0;
  DateTime? _riyaazHoldStartedAt;
  String riyaazFeedback = 'Choose a pattern, then start practice.';
  bool riyaazLastCorrect = false;

  double _accuracyTotal = 0;
  double _stabilityTotal = 0;
  int _qualitySamples = 0;

  static const List<String> riyaazPatternNames = [
    'Sa',
    'Sa Re Ga',
    'Aaroh',
    'Aaroh–Avroh',
  ];

  static const List<List<int>> _riyaazPatterns = [
    [0],
    [0, 2, 4],
    [0, 2, 4, 5, 7, 9, 11, 12],
    [0, 2, 4, 5, 7, 9, 11, 12, 11, 9, 7, 5, 4, 2, 0],
  ];

  static const List<String> _sargamNames = [
    'Sa',
    'Re',
    'Ga',
    'Ma',
    'Pa',
    'Dha',
    'Ni',
    'Sa′',
  ];

  static const List<String> scales = [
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

  List<int> get activeRiyaazPattern => _riyaazPatterns[riyaazPattern];

  int get selectedTonicPitchClass => selectedScale % 12;

  int get targetPitchClass =>
      (selectedTonicPitchClass + activeRiyaazPattern[riyaazStep]) % 12;

  String get targetSargam {
    final currentInterval = activeRiyaazPattern[riyaazStep];
    final interval = currentInterval % 12;
    const intervals = [0, 2, 4, 5, 7, 9, 11];
    final index = intervals.indexOf(interval);
    if (currentInterval == 12) return 'Sa′';
    return index >= 0 ? _sargamNames[index] : 'Note';
  }

  String get targetWesternNote {
    const names = [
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
    return names[targetPitchClass];
  }

  String get formattedPracticeTime {
    final minutes = practiceSeconds ~/ 60;
    final seconds = practiceSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  double get averageAccuracy =>
      _qualitySamples == 0 ? 0 : _accuracyTotal / _qualitySamples;

  double get averageStability =>
      _qualitySamples == 0 ? 0 : _stabilityTotal / _qualitySamples;

  void attachProgressService(ProgressService service) {
    _progressService = service;
  }

  void selectScale(int index) {
    selectedScale = index;
    notifyListeners();
  }

  void setRiyaazMode(bool value) {
    if (isPractising) return;
    riyaazMode = value;
    if (value) _resetRiyaazSession();
    notifyListeners();
  }

  void selectRiyaazPattern(int index) {
    if (isPractising) return;
    riyaazPattern = index;
    _resetRiyaazSession();
    notifyListeners();
  }

  Future<void> togglePractice() async {
    if (isPractising) {
      await _stopPractice();
      return;
    }

    final permissionGranted = await _pitchService.requestPermission();
    if (!permissionGranted) {
      onPermissionDenied();
      return;
    }

    await _pitchService.start();
    _resetSession();
    isPractising = true;
    sessionStartedAt = DateTime.now();
    _startPracticeTimer();
    pulseController.repeat(reverse: true);
    notifyListeners();
  }

  Future<void> _stopPractice() async {
    await _pitchService.stop();
    _practiceTimer?.cancel();
    _practiceTimer = null;

    _finishRangeSession();
    _finishScaleSession();
    isPractising = false;
    pulseController
      ..stop()
      ..reset();

    final score = _calculateCoachScore();
    final xp = _calculateXp(score);
    final completedExercises = riyaazMode ? riyaazCorrect : capturedNotes;
    final now = DateTime.now();
    final safeSeconds = math.max(1, practiceSeconds);

    final sessionTitle = riyaazMode
        ? '${riyaazPatternNames[riyaazPattern]} Riyaaz'
        : 'Vocal AI Practice';

    final newlyUnlocked =
        _progressService?.completeSession(
          sessionTitle: sessionTitle,
          moduleName: 'Vocal AI',
          practiceSeconds: safeSeconds,
          xpEarned: xp,
          coachScore: score,
          completedExercises: completedExercises,
          completedAt: now,
        ) ??
        const <AchievementData>[];

    await sessionHistoryService.add(
      SessionRecord(
        id: now.microsecondsSinceEpoch.toString(),
        title: sessionTitle,
        moduleName: 'Vocal AI',
        completedAt: now,
        practiceSeconds: safeSeconds,
        coachScore: score,
        xpEarned: xp,
        averageAccuracy: averageAccuracy,
        averageStability: averageStability,
        bestSustainSeconds: bestSustainSeconds,
        lowestNote: lastLowestNote,
        highestNote: lastHighestNote,
        voiceType: voiceType,
        detectedScale: detectedScale,
        scaleConfidence: scaleConfidence,
        completedExercises: completedExercises,
      ),
    );

    onSessionCompleted(
      _VocalSessionSummary(
        practiceSeconds: safeSeconds,
        coachScore: score,
        xpEarned: xp,
        achievements: newlyUnlocked,
      ),
    );
    notifyListeners();
  }

  void _startPracticeTimer() {
    _practiceTimer?.cancel();
    _practiceTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      practiceSeconds++;
      notifyListeners();
    });
  }

  void _handlePitchData(PitchData data) {
    pitchData = data;
    if (isPractising) {
      _captureQualitySample(data);
      _captureVoiceRange(data);
      _updateAiCoach(data);
      if (riyaazMode) _updateRiyaaz(data);
    }
    notifyListeners();
  }

  void _captureQualitySample(PitchData data) {
    if (data.note == '--' || data.frequency <= 0 || data.accuracy < 20) return;
    _accuracyTotal += data.accuracy.clamp(0, 100);
    _stabilityTotal += data.stability.clamp(0, 100);
    _qualitySamples++;
  }

  int _calculateCoachScore() {
    if (_qualitySamples == 0) return 0;
    final accuracyPart = averageAccuracy * 0.55;
    final stabilityPart = averageStability * 0.30;
    final sustainPart = (bestSustainSeconds / 4.0).clamp(0.0, 1.0) * 10;
    final riyaazPart = riyaazMode && riyaazAttempts > 0
        ? (riyaazCorrect / riyaazAttempts).clamp(0.0, 1.0) * 5
        : 5.0;
    return (accuracyPart + stabilityPart + sustainPart + riyaazPart)
        .round()
        .clamp(0, 100)
        .toInt();
  }

  int _calculateXp(int coachScore) {
    final timeXp = math.min(60, (practiceSeconds / 15).round());
    final scoreXp = (coachScore * 0.55).round();
    final sustainBonus = bestSustainSeconds >= 4 ? 15 : 0;
    final riyaazBonus = riyaazMode ? math.min(25, riyaazCorrect * 2) : 0;
    return math.max(5, timeXp + scoreXp + sustainBonus + riyaazBonus);
  }

  void _resetSession() {
    lowestMidi = null;
    highestMidi = null;
    lastLowestNote = null;
    lastHighestNote = null;
    voiceType = null;
    capturedNotes = 0;
    _pitchClassWeights.fillRange(0, _pitchClassWeights.length, 0);
    detectedScale = null;
    scaleConfidence = 0;
    scaleSamples = 0;
    coachMessage = 'Sing a clear note and keep it near the centre.';
    coachStatus = 'Listening';
    coachIcon = Icons.hearing_rounded;
    coachColor = AppColors.brightRed;
    _sustainNote = null;
    _sustainStartedAt = null;
    currentSustainSeconds = 0;
    bestSustainSeconds = 0;
    practiceSeconds = 0;
    _accuracyTotal = 0;
    _stabilityTotal = 0;
    _qualitySamples = 0;
    if (riyaazMode) _resetRiyaazSession();
  }

  void _captureVoiceRange(PitchData data) {
    if (data.note == '--' || data.frequency <= 0 || data.accuracy < 35) return;
    final midi = noteToMidi(data.note);
    if (midi == null) return;
    lowestMidi = lowestMidi == null ? midi : math.min(lowestMidi!, midi);
    highestMidi = highestMidi == null ? midi : math.max(highestMidi!, midi);
    capturedNotes++;
    _captureScaleSample(midi, data);
  }

  void _updateAiCoach(PitchData data) {
    final hasPitch = data.note != '--' && data.frequency > 0;
    if (!hasPitch || data.accuracy < 20) {
      _resetCurrentSustain();
      coachStatus = 'Listening';
      coachMessage = 'Sing a clear note closer to the microphone.';
      coachIcon = Icons.hearing_rounded;
      coachColor = AppColors.textSecondary;
      return;
    }

    final cents = data.deviation;
    final absCents = cents.abs();
    final isSteady = absCents <= 8 && data.stability >= 60;

    if (isSteady) {
      if (_sustainNote != data.note || _sustainStartedAt == null) {
        _sustainNote = data.note;
        _sustainStartedAt = DateTime.now();
        currentSustainSeconds = 0;
      } else {
        currentSustainSeconds =
            DateTime.now().difference(_sustainStartedAt!).inMilliseconds /
            1000.0;
        bestSustainSeconds = math.max(
          bestSustainSeconds,
          currentSustainSeconds,
        );
      }
      coachStatus = absCents <= 5 ? 'Perfect Sur' : 'Almost Perfect';
      coachMessage = currentSustainSeconds >= 4
          ? 'Excellent sustain! Keep the airflow smooth.'
          : 'Hold ${data.note} steadily for ${math.max(0, 4 - currentSustainSeconds).ceil()} more sec.';
      coachIcon = Icons.check_circle_rounded;
      coachColor = AppColors.success;
      return;
    }

    _resetCurrentSustain();
    if (cents < -8) {
      coachStatus = 'Pitch Low';
      coachMessage =
          'Raise your pitch slightly. You are ${absCents.round()} cents flat.';
      coachIcon = Icons.arrow_upward_rounded;
      coachColor = AppColors.warning;
    } else if (cents > 8) {
      coachStatus = 'Pitch High';
      coachMessage =
          'Lower your pitch slightly. You are ${absCents.round()} cents sharp.';
      coachIcon = Icons.arrow_downward_rounded;
      coachColor = AppColors.warning;
    } else if (data.stability < 60) {
      coachStatus = 'Unstable Voice';
      coachMessage = 'Keep the note steady and avoid shaking the pitch.';
      coachIcon = Icons.waves_rounded;
      coachColor = AppColors.warning;
    } else {
      coachStatus = 'Keep Singing';
      coachMessage = 'Good attempt. Centre the note and hold it steadily.';
      coachIcon = Icons.multiline_chart_rounded;
      coachColor = AppColors.brightRed;
    }
  }

  void _resetCurrentSustain() {
    _sustainNote = null;
    _sustainStartedAt = null;
    currentSustainSeconds = 0;
  }

  void _resetRiyaazSession() {
    riyaazStep = 0;
    riyaazCorrect = 0;
    riyaazAttempts = 0;
    _riyaazHoldStartedAt = null;
    riyaazFeedback = 'Sing $targetSargam ($targetWesternNote).';
    riyaazLastCorrect = false;
  }

  void _updateRiyaaz(PitchData data) {
    if (data.note == '--' || data.frequency <= 0 || data.accuracy < 25) {
      _riyaazHoldStartedAt = null;
      riyaazFeedback = 'Sing $targetSargam ($targetWesternNote) clearly.';
      riyaazLastCorrect = false;
      return;
    }

    final midi = noteToMidi(data.note);
    if (midi == null) return;
    final detectedPitchClass = ((midi % 12) + 12) % 12;
    final correctNote = detectedPitchClass == targetPitchClass;
    final centred = data.deviation.abs() <= 28;
    final steady = data.stability >= 30;

    if (correctNote && centred && steady) {
      _riyaazHoldStartedAt ??= DateTime.now();
      final heldMs = DateTime.now()
          .difference(_riyaazHoldStartedAt!)
          .inMilliseconds;
      riyaazFeedback = heldMs < 550
          ? 'Correct note — hold it steadily…'
          : 'Excellent! Moving to the next note.';
      riyaazLastCorrect = true;
      if (heldMs >= 550) {
        riyaazCorrect++;
        riyaazAttempts++;
        riyaazStep = (riyaazStep + 1) % activeRiyaazPattern.length;
        _riyaazHoldStartedAt = null;
        riyaazFeedback = 'Now sing $targetSargam ($targetWesternNote).';
      }
      return;
    }

    _riyaazHoldStartedAt = null;
    riyaazLastCorrect = false;
    if (!correctNote) {
      riyaazFeedback =
          'Target: $targetSargam ($targetWesternNote). You sang ${data.note}.';
    } else if (data.deviation < -28) {
      riyaazFeedback = 'Correct note, but slightly flat. Raise the pitch.';
    } else if (data.deviation > 28) {
      riyaazFeedback = 'Correct note, but slightly sharp. Lower the pitch.';
    } else {
      riyaazFeedback = 'Correct note — keep it steadier.';
    }
  }

  void _captureScaleSample(int midi, PitchData data) {
    if (data.accuracy < 40 || data.stability < 25) return;
    final pitchClass = ((midi % 12) + 12) % 12;
    final qualityWeight =
        ((data.accuracy / 100.0) * 0.65 + (data.stability / 100.0) * 0.35)
            .clamp(0.1, 1.0)
            .toDouble();
    _pitchClassWeights[pitchClass] += qualityWeight;
    scaleSamples++;
    if (scaleSamples >= 8 && scaleSamples % 3 == 0) {
      final result = _analyseScale();
      detectedScale = result.$1;
      scaleConfidence = result.$2;
    }
  }

  (String?, double) _analyseScale() {
    final total = _pitchClassWeights.fold<double>(
      0,
      (sum, value) => sum + value,
    );
    if (total <= 0 || scaleSamples < 8) return (null, 0);

    const majorProfile = <double>[
      6.35,
      2.23,
      3.48,
      2.33,
      4.38,
      4.09,
      2.52,
      5.19,
      2.39,
      3.66,
      2.29,
      2.88,
    ];
    const minorProfile = <double>[
      6.33,
      2.68,
      3.52,
      5.38,
      2.60,
      3.53,
      2.54,
      4.75,
      3.98,
      2.69,
      3.34,
      3.17,
    ];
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

    final normalized = _pitchClassWeights
        .map((value) => value / total)
        .toList();
    final candidates = <({String name, double score})>[];
    for (var tonic = 0; tonic < 12; tonic++) {
      candidates.add((
        name: '${names[tonic]} Major',
        score: _profileScore(normalized, majorProfile, tonic),
      ));
      candidates.add((
        name: '${names[tonic]} Minor',
        score: _profileScore(normalized, minorProfile, tonic),
      ));
    }

    candidates.sort((a, b) => b.score.compareTo(a.score));
    final best = candidates.first;
    final separation = (best.score - candidates[1].score).clamp(0.0, 1.0);
    final sampleStrength = (scaleSamples / 30.0).clamp(0.0, 1.0);
    final confidence = ((0.55 + separation * 2.5) * sampleStrength * 100).clamp(
      0.0,
      99.0,
    );
    return (best.name, confidence.toDouble());
  }

  double _profileScore(List<double> observed, List<double> profile, int tonic) {
    var dot = 0.0;
    var observedMagnitude = 0.0;
    var profileMagnitude = 0.0;
    for (var pitchClass = 0; pitchClass < 12; pitchClass++) {
      final profileIndex = (pitchClass - tonic + 12) % 12;
      final observedValue = observed[pitchClass];
      final profileValue = profile[profileIndex];
      dot += observedValue * profileValue;
      observedMagnitude += observedValue * observedValue;
      profileMagnitude += profileValue * profileValue;
    }
    if (observedMagnitude == 0 || profileMagnitude == 0) return 0;
    return dot / math.sqrt(observedMagnitude * profileMagnitude);
  }

  void _finishScaleSession() {
    final result = _analyseScale();
    detectedScale = result.$1;
    scaleConfidence = result.$2;
  }

  int? noteToMidi(String note) {
    final match = RegExp(
      r'^([A-Ga-g])([#♯b♭]?)(-?\d+)$',
    ).firstMatch(note.trim());
    if (match == null) return null;
    final name = '${match.group(1)!.toUpperCase()}${match.group(2)!}'
        .replaceAll('♯', '#')
        .replaceAll('♭', 'b');
    final octave = int.tryParse(match.group(3)!);
    if (octave == null) return null;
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
    final semitone = semitones[name];
    if (semitone == null) return null;
    return (octave + 1) * 12 + semitone;
  }

  String midiToNote(int midi) {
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
    final name = names[midi % 12];
    final octave = (midi ~/ 12) - 1;
    return '$name$octave';
  }

  String _estimateVoiceType(int low, int high) {
    final centre = (low + high) / 2;
    if (centre < 49) return 'Bass';
    if (centre < 56) return 'Baritone';
    if (centre < 63) return 'Tenor';
    if (centre < 68) return 'Alto';
    if (centre < 73) return 'Mezzo-Soprano';
    return 'Soprano';
  }

  void _finishRangeSession() {
    if (lowestMidi == null || highestMidi == null || capturedNotes < 5) {
      lastLowestNote = null;
      lastHighestNote = null;
      voiceType = null;
      return;
    }
    lastLowestNote = midiToNote(lowestMidi!);
    lastHighestNote = midiToNote(highestMidi!);
    voiceType = _estimateVoiceType(lowestMidi!, highestMidi!);
  }

  @override
  void dispose() {
    _practiceTimer?.cancel();
    _pitchSubscription?.cancel();
    _pitchService.dispose();
    pulseController.dispose();
    super.dispose();
  }
}

class _VocalSessionSummary {
  const _VocalSessionSummary({
    required this.practiceSeconds,
    required this.coachScore,
    required this.xpEarned,
    required this.achievements,
  });

  final int practiceSeconds;
  final int coachScore;
  final int xpEarned;
  final List<AchievementData> achievements;
}
