import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/guitar_ai.dart';
import '../models/session_record.dart';
import 'pitch_service.dart';
import 'session_history_service.dart';

class GuitarAiService extends ChangeNotifier {
  GuitarAiService({
    SessionHistoryService? historyService,
    PitchService? pitchService,
    DateTime Function()? nowProvider,
  }) : _historyService = historyService ?? SessionHistoryService.instance,
       _pitchService = pitchService ?? PitchService(),
       _nowProvider = nowProvider ?? DateTime.now {
    _historyService.addListener(_historyUpdated);
    _pitchSubscription = _pitchService.stream.listen(_handlePitch);
  }

  static const _storageKey = 'hs_music_guitar_ai_settings_v1';

  final SessionHistoryService _historyService;
  final PitchService _pitchService;
  final DateTime Function() _nowProvider;

  StreamSubscription<PitchData>? _pitchSubscription;
  Timer? _sessionTimer;
  Timer? _strumTimer;
  GuitarAiSettings _settings = const GuitarAiSettings();
  PitchData _pitch = const PitchData(
    frequency: 0,
    note: '--',
    accuracy: 0,
    stability: 0,
    deviation: 0,
  );
  bool _loaded = false;
  bool _tunerActive = false;
  bool _sessionActive = false;
  bool _strumming = false;
  bool _songMode = false;
  int _sessionSeconds = 0;
  int _currentStrumStep = 0;
  int _currentSongChordIndex = 0;
  int _strummingCycles = 0;
  int _dataRevision = 0;
  final Set<int> _tunedStrings = {};
  final Set<String> _completedChords = {};

  GuitarAiSettings get settings => _settings;
  PitchData get pitch => _pitch;
  bool get isLoaded => _loaded;
  bool get tunerActive => _tunerActive;
  bool get sessionActive => _sessionActive;
  bool get isStrumming => _strumming;
  bool get isSongMode => _songMode;
  int get sessionSeconds => _sessionSeconds;
  int get currentStrumStep => _currentStrumStep;
  int get currentSongChordIndex => _currentSongChordIndex;
  int get strummingCycles => _strummingCycles;
  int get dataRevision => _dataRevision;
  int get tunedStringCount => _tunedStrings.length;
  int get completedChordCount => _completedChords.length;

  GuitarTuning get tuning => _settings.tuning;
  GuitarChord get selectedChord => _settings.selectedChord;
  StrummingPattern get strummingPattern => _settings.strummingPattern;
  GuitarSongExercise get selectedSong => _settings.selectedSong;

  bool get hasSignal =>
      _pitch.frequency >= 55 &&
      _pitch.frequency <= 500 &&
      _pitch.accuracy >= 15;

  int get targetStringIndex {
    if (!_settings.autoString) return _settings.selectedString;
    if (!hasSignal) return _settings.selectedString;
    var bestIndex = 0;
    var bestDistance = double.infinity;
    for (var index = 0; index < tuning.frequencies.length; index++) {
      final distance = _centsBetween(
        _pitch.frequency,
        tuning.frequencies[index],
      ).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = index;
      }
    }
    return bestIndex;
  }

  String get targetNote => tuning.notes[targetStringIndex];
  double get targetFrequency => tuning.frequencies[targetStringIndex];

  double get centsDeviation {
    if (!hasSignal) return 0;
    return _centsBetween(_pitch.frequency, targetFrequency);
  }

  double get displayDeviation => centsDeviation.clamp(-50, 50).toDouble();
  bool get isInTune => hasSignal && centsDeviation.abs() <= 5;

  String get tuningStatus {
    if (!_tunerActive) return 'Tuner ready';
    if (!hasSignal) return 'Play one string clearly';
    if (centsDeviation.abs() <= 2) return 'Perfect tuning';
    if (centsDeviation.abs() <= 5) return 'In tune';
    if (centsDeviation < 0) return 'Tune up • String is flat';
    return 'Tune down • String is sharp';
  }

  String get currentStroke => strummingPattern.strokes[currentStrumStep];

  String get currentCount => strummingPattern.count[currentStrumStep];

  String get currentSongChord =>
      selectedSong.chords[currentSongChordIndex % selectedSong.chords.length];

  String get sessionTimeLabel {
    final minutes = _sessionSeconds ~/ 60;
    final seconds = _sessionSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  int get completedSessions => _guitarSessions.length;
  int get totalPracticeSeconds => _guitarSessions.fold(
    0,
    (total, session) => total + session.practiceSeconds,
  );
  int get totalPracticeMinutes => (totalPracticeSeconds / 60).round();

  List<SessionRecord> get _guitarSessions => _historyService.sessions
      .where((session) => session.moduleName == 'Guitar AI')
      .toList(growable: false);

  Future<void> load() async {
    if (_loaded) return;
    await _historyService.load();
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _settings = GuitarAiSettings.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (_) {
        _settings = const GuitarAiSettings();
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<GuitarActionResult> toggleTuner() async {
    if (_tunerActive) {
      await stopTuner();
      return const GuitarActionResult(
        success: true,
        message: 'Smart Tuner paused.',
      );
    }
    final allowed = await _pitchService.requestPermission();
    if (!allowed) {
      return const GuitarActionResult(
        success: false,
        message: 'Microphone permission is required for Smart Tuner.',
      );
    }
    _ensureSession();
    await _pitchService.start();
    _tunerActive = true;
    notifyListeners();
    return const GuitarActionResult(
      success: true,
      message: 'Smart Tuner is listening.',
    );
  }

  Future<void> stopTuner() async {
    if (!_tunerActive) return;
    await _pitchService.stop();
    _tunerActive = false;
    _pitch = const PitchData(
      frequency: 0,
      note: '--',
      accuracy: 0,
      stability: 0,
      deviation: 0,
    );
    notifyListeners();
  }

  Future<void> updateSettings(GuitarAiSettings value) async {
    final rhythmChanged =
        value.strummingBpm != _settings.strummingBpm ||
        value.strummingPatternId != _settings.strummingPatternId;
    final wasStrumming = _strumming;
    final wasSongMode = _songMode;
    _settings = value;
    _dataRevision++;
    await _save();
    if (rhythmChanged && wasStrumming) {
      _stopStrummingInternal();
      _startStrummingInternal(songMode: wasSongMode);
    }
    notifyListeners();
  }

  Future<void> selectTuning(String id) async {
    _tunedStrings.clear();
    await updateSettings(_settings.copyWith(tuningId: id));
  }

  Future<void> selectString(int index) async {
    await updateSettings(
      _settings.copyWith(autoString: false, selectedString: index),
    );
  }

  Future<void> setAutoString(bool value) async {
    await updateSettings(_settings.copyWith(autoString: value));
  }

  Future<void> selectChord(String id) async {
    await updateSettings(_settings.copyWith(selectedChordId: id));
  }

  GuitarActionResult markChordComplete() {
    _ensureSession();
    final added = _completedChords.add(selectedChord.id);
    notifyListeners();
    return GuitarActionResult(
      success: true,
      message: added
          ? '${selectedChord.name} chord completed.'
          : '${selectedChord.name} is already completed in this session.',
    );
  }

  Future<void> selectStrummingPattern(String id) async {
    await updateSettings(_settings.copyWith(strummingPatternId: id));
  }

  Future<void> setStrummingBpm(int value) async {
    await updateSettings(
      _settings.copyWith(strummingBpm: value.clamp(40, 180).toInt()),
    );
  }

  void toggleStrumming() {
    if (_strumming && !_songMode) {
      _stopStrummingInternal();
    } else {
      _stopStrummingInternal();
      _startStrummingInternal(songMode: false);
    }
    notifyListeners();
  }

  Future<void> selectSong(String id) async {
    await updateSettings(_settings.copyWith(selectedSongId: id));
  }

  Future<void> toggleSongPractice() async {
    if (_strumming && _songMode) {
      _stopStrummingInternal();
      notifyListeners();
      return;
    }
    _stopStrummingInternal();
    final song = selectedSong;
    _settings = _settings.copyWith(
      strummingBpm: song.bpm,
      strummingPatternId: song.patternId,
    );
    _dataRevision++;
    await _save();
    _currentSongChordIndex = 0;
    _startStrummingInternal(songMode: true);
    notifyListeners();
  }

  Future<GuitarActionResult> finishSession() async {
    if (!_sessionActive || _sessionSeconds < 10) {
      return const GuitarActionResult(
        success: false,
        message: 'Practise for at least 10 seconds before finishing.',
      );
    }
    await stopTuner();
    _stopStrummingInternal();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _sessionActive = false;

    final now = _nowProvider();
    final seconds = _sessionSeconds;
    final exerciseCount = math.max(
      1,
      _tunedStrings.length + _completedChords.length + _strummingCycles,
    );
    final xp = ((seconds / 15).round() + exerciseCount * 3)
        .clamp(5, 120)
        .toInt();
    final record = SessionRecord(
      id: 'guitar_${now.microsecondsSinceEpoch}',
      title: '${tuning.label} Practice',
      moduleName: 'Guitar AI',
      completedAt: now,
      practiceSeconds: seconds,
      coachScore: 0,
      xpEarned: xp,
      averageAccuracy: 0,
      averageStability: 0,
      bestSustainSeconds: 0,
      lowestNote: null,
      highestNote: null,
      voiceType: '${_tunedStrings.length}/6 strings tuned',
      detectedScale:
          '${_completedChords.length} chords • $_strummingCycles rhythm cycles',
      scaleConfidence: 0,
      completedExercises: exerciseCount.toInt(),
    );
    _sessionSeconds = 0;
    _strummingCycles = 0;
    _currentSongChordIndex = 0;
    _tunedStrings.clear();
    _completedChords.clear();
    await _historyService.add(record);
    notifyListeners();
    return GuitarActionResult(
      success: true,
      message: 'Guitar session saved • $xp XP earned.',
    );
  }

  Future<void> pauseLiveTools() async {
    await stopTuner();
    _stopStrummingInternal();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    notifyListeners();
  }

  Map<String, dynamic> exportForSync() => {'settings': _settings.toMap()};

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final raw = map['settings'];
    if (raw is! Map) return;
    await pauseLiveTools();
    _settings = GuitarAiSettings.fromMap(Map<String, dynamic>.from(raw));
    _dataRevision++;
    await _save();
    notifyListeners();
  }

  void _handlePitch(PitchData value) {
    if (!_tunerActive) return;
    _pitch = value;
    if (isInTune) _tunedStrings.add(targetStringIndex);
    notifyListeners();
  }

  double _centsBetween(double frequency, double target) {
    if (frequency <= 0 || target <= 0) return 0;
    return 1200 * (math.log(frequency / target) / math.ln2);
  }

  void _ensureSession() {
    _sessionActive = true;
    if (_sessionTimer != null) return;
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_sessionActive) return;
      _sessionSeconds++;
      notifyListeners();
    });
  }

  void _startStrummingInternal({required bool songMode}) {
    _ensureSession();
    _songMode = songMode;
    _strumming = true;
    _currentStrumStep = 0;
    _playStroke();
    final interval = Duration(
      milliseconds: (60000 / _settings.strummingBpm / 2).round(),
    );
    _strumTimer = Timer.periodic(interval, (_) {
      _currentStrumStep =
          (_currentStrumStep + 1) % strummingPattern.strokes.length;
      _playStroke();
      if (_currentStrumStep == 0) {
        _strummingCycles++;
        if (_songMode) {
          _currentSongChordIndex =
              (_currentSongChordIndex + 1) % selectedSong.chords.length;
        }
      }
      notifyListeners();
    });
  }

  void _playStroke() {
    if (currentStroke == '-') return;
    unawaited(SystemSound.play(SystemSoundType.click));
  }

  void _stopStrummingInternal() {
    _strumTimer?.cancel();
    _strumTimer = null;
    _strumming = false;
    _songMode = false;
    _currentStrumStep = 0;
  }

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(_settings.toMap()));
  }

  void _historyUpdated() => notifyListeners();

  @override
  void dispose() {
    _historyService.removeListener(_historyUpdated);
    _sessionTimer?.cancel();
    _strumTimer?.cancel();
    unawaited(_pitchSubscription?.cancel());
    unawaited(_pitchService.dispose());
    super.dispose();
  }
}
