import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/piano_ai.dart';
import '../models/session_record.dart';
import 'piano_renderer_stub.dart'
    if (dart.library.io) 'piano_renderer_io.dart'
    as piano_renderer;
import 'session_history_service.dart';

typedef PianoAudioRenderer =
    Future<String?> Function(
      List<int> midiNotes, {
      required bool simultaneous,
      required int bpm,
      required String cacheKey,
    });

class PianoAiService extends ChangeNotifier {
  PianoAiService({
    SessionHistoryService? historyService,
    PianoAudioRenderer? renderer,
    AudioPlayer? player,
    DateTime Function()? nowProvider,
  }) : _historyService = historyService ?? SessionHistoryService.instance,
       _renderer = renderer ?? piano_renderer.renderPianoAudio,
       _player = player ?? AudioPlayer(),
       _nowProvider = nowProvider ?? DateTime.now {
    _historyService.addListener(_historyUpdated);
    _playerStateSubscription = _player.playerStateStream.listen((_) {
      notifyListeners();
    });
  }

  static const _storageKey = 'hs_music_piano_ai_settings_v1';

  final SessionHistoryService _historyService;
  final PianoAudioRenderer _renderer;
  final AudioPlayer _player;
  final DateTime Function() _nowProvider;

  PianoAiSettings _settings = const PianoAiSettings();
  StreamSubscription<PlayerState>? _playerStateSubscription;
  Timer? _sessionTimer;
  Timer? _guideTimer;
  bool _loaded = false;
  bool _preparing = false;
  bool _sessionActive = false;
  bool _scalePlaying = false;
  bool _fingeringPlaying = false;
  int _sessionSeconds = 0;
  int _currentScaleStep = 0;
  int _currentFingeringStep = 0;
  int _completedScaleCycles = 0;
  int _sightIndex = 0;
  int _sightAttempts = 0;
  int _sightCorrect = 0;
  int _dataRevision = 0;
  String? _sightFeedback;
  String? _errorMessage;
  final Set<String> _completedChordIds = {};
  final Set<String> _completedFingeringIds = {};

  PianoAiSettings get settings => _settings;
  bool get isLoaded => _loaded;
  bool get isPreparing => _preparing;
  bool get sessionActive => _sessionActive;
  bool get isScalePlaying => _scalePlaying;
  bool get isFingeringPlaying => _fingeringPlaying;
  int get sessionSeconds => _sessionSeconds;
  int get currentScaleStep => _currentScaleStep;
  int get currentFingeringStep => _currentFingeringStep;
  int get completedScaleCycles => _completedScaleCycles;
  int get completedChordCount => _completedChordIds.length;
  int get completedFingeringCount => _completedFingeringIds.length;
  int get sightAttempts => _sightAttempts;
  int get sightCorrect => _sightCorrect;
  int get dataRevision => _dataRevision;
  String? get sightFeedback => _sightFeedback;
  String? get errorMessage => _errorMessage;

  PianoChord get selectedChord => _settings.chord;
  PianoFingeringExercise get selectedFingering => _settings.fingering;
  SightReadingNote get sightNote =>
      SightReadingNote.sequence[_sightIndex % SightReadingNote.sequence.length];

  int get activeScaleMidi =>
      _settings.scaleMidi[_currentScaleStep % _settings.scaleMidi.length];
  int get activeFingeringMidi =>
      _settings.fingeringMidi[_currentFingeringStep %
          _settings.fingeringMidi.length];
  int get activeFinger =>
      selectedFingering.fingers[_currentFingeringStep %
          selectedFingering.fingers.length];

  double get sightAccuracy => _sightAttempts == 0
      ? 0
      : (_sightCorrect / _sightAttempts * 100).clamp(0, 100).toDouble();

  String get sessionTimeLabel {
    final minutes = _sessionSeconds ~/ 60;
    final seconds = _sessionSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  int get completedSessions => _pianoSessions.length;
  int get totalPracticeSeconds => _pianoSessions.fold(
    0,
    (total, session) => total + session.practiceSeconds,
  );
  int get totalPracticeMinutes => (totalPracticeSeconds / 60).round();

  List<SessionRecord> get _pianoSessions => _historyService.sessions
      .where((session) => session.moduleName == 'Piano AI')
      .toList(growable: false);

  Future<void> load() async {
    if (_loaded) return;
    await _historyService.load();
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _settings = PianoAiSettings.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (_) {
        _settings = const PianoAiSettings();
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> updateSettings(PianoAiSettings value) async {
    final guideWasRunning = _scalePlaying || _fingeringPlaying;
    await _stopGuide();
    _settings = value;
    _dataRevision++;
    _errorMessage = null;
    await _save();
    if (guideWasRunning) {
      _sightFeedback = 'Settings updated. Start the guide again.';
    }
    notifyListeners();
  }

  Future<void> selectRoot(int index) async {
    await updateSettings(_settings.copyWith(rootIndex: index));
  }

  Future<void> selectScaleType(PianoScaleType type) async {
    await updateSettings(_settings.copyWith(scaleType: type));
  }

  Future<void> setBpm(int value) async {
    await updateSettings(_settings.copyWith(bpm: value.clamp(40, 180).toInt()));
  }

  Future<void> selectChord(String id) async {
    await updateSettings(_settings.copyWith(chordId: id));
  }

  Future<void> selectFingering(String id) async {
    await updateSettings(_settings.copyWith(fingeringId: id));
  }

  Future<PianoActionResult> playKey(int midi) async {
    if (_preparing) {
      return const PianoActionResult(
        success: false,
        message: 'Piano sound is preparing. Please wait.',
      );
    }
    _ensureSession();
    return _playNotes(
      [midi],
      simultaneous: true,
      cacheKey: 'key_$midi',
      successMessage: '${pianoNoteName(midi)} played.',
    );
  }

  Future<PianoActionResult> toggleScaleGuide() async {
    if (_scalePlaying) {
      await _stopGuide();
      notifyListeners();
      return const PianoActionResult(
        success: true,
        message: 'Scale guide stopped.',
      );
    }
    if (_preparing) {
      return const PianoActionResult(
        success: false,
        message: 'Piano sound is preparing. Please wait.',
      );
    }
    await _stopGuide();
    _ensureSession();
    final result = await _prepareNotes(
      _settings.scaleMidi,
      simultaneous: false,
      cacheKey:
          'scale_${_settings.rootIndex}_${_settings.scaleType.name}_${_settings.bpm}',
    );
    if (!result.success) return result;
    _scalePlaying = true;
    _currentScaleStep = 0;
    _startGuideTicker(
      length: _settings.scaleMidi.length,
      onStep: (step) => _currentScaleStep = step,
      onComplete: () {
        _completedScaleCycles++;
        _scalePlaying = false;
      },
    );
    unawaited(_player.play());
    notifyListeners();
    return PianoActionResult(
      success: true,
      message: '${_settings.scaleName} guide started.',
    );
  }

  Future<PianoActionResult> playChord() async {
    _ensureSession();
    return _playNotes(
      selectedChord.midiNotes,
      simultaneous: true,
      cacheKey: 'chord_${selectedChord.id}',
      successMessage: '${selectedChord.fullName} played.',
    );
  }

  PianoActionResult markChordComplete() {
    _ensureSession();
    final added = _completedChordIds.add(selectedChord.id);
    notifyListeners();
    return PianoActionResult(
      success: true,
      message: added
          ? '${selectedChord.fullName} completed.'
          : '${selectedChord.fullName} is already completed.',
    );
  }

  Future<PianoActionResult> toggleFingeringGuide() async {
    if (_fingeringPlaying) {
      await _stopGuide();
      notifyListeners();
      return const PianoActionResult(
        success: true,
        message: 'Fingering guide stopped.',
      );
    }
    if (_preparing) {
      return const PianoActionResult(
        success: false,
        message: 'Piano sound is preparing. Please wait.',
      );
    }
    await _stopGuide();
    _ensureSession();
    final result = await _prepareNotes(
      _settings.fingeringMidi,
      simultaneous: false,
      cacheKey:
          'finger_${selectedFingering.id}_${_settings.rootIndex}_${_settings.bpm}',
    );
    if (!result.success) return result;
    _fingeringPlaying = true;
    _currentFingeringStep = 0;
    _startGuideTicker(
      length: _settings.fingeringMidi.length,
      onStep: (step) => _currentFingeringStep = step,
      onComplete: () {
        _completedFingeringIds.add(selectedFingering.id);
        _fingeringPlaying = false;
      },
    );
    unawaited(_player.play());
    notifyListeners();
    return PianoActionResult(
      success: true,
      message: '${selectedFingering.name} started.',
    );
  }

  Future<PianoActionResult> playSightNote() {
    _ensureSession();
    return _playNotes(
      [sightNote.midi],
      simultaneous: true,
      cacheKey: 'sight_${sightNote.midi}',
      successMessage: 'Listen, then identify the note.',
    );
  }

  PianoActionResult submitSightAnswer(String noteName) {
    _ensureSession();
    _sightAttempts++;
    final correct = noteName == sightNote.name;
    if (correct) {
      _sightCorrect++;
      _sightFeedback = 'Correct • ${sightNote.fullName}';
      _sightIndex = (_sightIndex + 1) % SightReadingNote.sequence.length;
    } else {
      _sightFeedback = 'Try again • read the note position carefully';
    }
    notifyListeners();
    return PianoActionResult(success: correct, message: _sightFeedback!);
  }

  Future<PianoActionResult> finishSession() async {
    if (!_sessionActive || _sessionSeconds < 10) {
      return const PianoActionResult(
        success: false,
        message: 'Practise for at least 10 seconds before finishing.',
      );
    }
    await _stopGuide();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _sessionActive = false;

    final now = _nowProvider();
    final seconds = _sessionSeconds;
    final exerciseCount = math.max(
      1,
      _completedScaleCycles +
          _completedChordIds.length +
          _completedFingeringIds.length +
          _sightCorrect,
    );
    final xp = ((seconds / 15).round() + exerciseCount * 3)
        .clamp(5, 120)
        .toInt();
    final record = SessionRecord(
      id: 'piano_${now.microsecondsSinceEpoch}',
      title: '${_settings.scaleName} Piano Practice',
      moduleName: 'Piano AI',
      completedAt: now,
      practiceSeconds: seconds,
      coachScore: 0,
      xpEarned: xp,
      averageAccuracy: 0,
      averageStability: 0,
      bestSustainSeconds: 0,
      lowestNote: null,
      highestNote: null,
      voiceType:
          '${_completedChordIds.length} chords • ${_completedFingeringIds.length} fingering',
      detectedScale:
          '${_settings.scaleName} • ${sightAccuracy.round()}% sight reading',
      scaleConfidence: _sightAttempts == 0 ? 0 : sightAccuracy / 100,
      completedExercises: exerciseCount.toInt(),
    );
    _resetSessionStats();
    await _historyService.add(record);
    notifyListeners();
    return PianoActionResult(
      success: true,
      message: 'Piano session saved • $xp XP earned.',
    );
  }

  Future<void> pauseLiveTools() async {
    await _stopGuide();
    _sessionTimer?.cancel();
    _sessionTimer = null;
    notifyListeners();
  }

  Map<String, dynamic> exportForSync() => {'settings': _settings.toMap()};

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final raw = map['settings'];
    if (raw is! Map) return;
    await pauseLiveTools();
    _settings = PianoAiSettings.fromMap(Map<String, dynamic>.from(raw));
    _dataRevision++;
    await _save();
    notifyListeners();
  }

  Future<PianoActionResult> _playNotes(
    List<int> notes, {
    required bool simultaneous,
    required String cacheKey,
    required String successMessage,
  }) async {
    await _stopGuide();
    final result = await _prepareNotes(
      notes,
      simultaneous: simultaneous,
      cacheKey: cacheKey,
    );
    if (!result.success) return result;
    unawaited(_player.play());
    notifyListeners();
    return PianoActionResult(success: true, message: successMessage);
  }

  Future<PianoActionResult> _prepareNotes(
    List<int> notes, {
    required bool simultaneous,
    required String cacheKey,
  }) async {
    _preparing = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final path = await _renderer(
        notes,
        simultaneous: simultaneous,
        bpm: _settings.bpm,
        cacheKey: cacheKey,
      );
      if (path == null) {
        return const PianoActionResult(
          success: false,
          message: 'Playable piano audio is available on Android and iPhone.',
        );
      }
      await _player.stop();
      await _player.setFilePath(path);
      await _player.setLoopMode(LoopMode.off);
      return const PianoActionResult(success: true, message: 'Piano ready.');
    } catch (_) {
      _errorMessage = 'Piano audio could not start. Please retry.';
      return PianoActionResult(success: false, message: _errorMessage!);
    } finally {
      _preparing = false;
      notifyListeners();
    }
  }

  void _startGuideTicker({
    required int length,
    required void Function(int step) onStep,
    required VoidCallback onComplete,
  }) {
    _guideTimer?.cancel();
    var step = 0;
    final interval = Duration(milliseconds: (60000 / _settings.bpm).round());
    _guideTimer = Timer.periodic(interval, (timer) {
      step++;
      if (step >= length) {
        timer.cancel();
        _guideTimer = null;
        onComplete();
        unawaited(_player.stop());
      } else {
        onStep(step);
      }
      notifyListeners();
    });
  }

  Future<void> _stopGuide() async {
    _guideTimer?.cancel();
    _guideTimer = null;
    _scalePlaying = false;
    _fingeringPlaying = false;
    _currentScaleStep = 0;
    _currentFingeringStep = 0;
    await _player.stop();
  }

  void _ensureSession() {
    _sessionActive = true;
    if (_sessionTimer != null) return;
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_sessionActive) return;
      _sessionSeconds++;
      notifyListeners();
    });
  }

  void _resetSessionStats() {
    _sessionSeconds = 0;
    _completedScaleCycles = 0;
    _completedChordIds.clear();
    _completedFingeringIds.clear();
    _sightAttempts = 0;
    _sightCorrect = 0;
    _sightFeedback = null;
    _sightIndex = 0;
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
    _guideTimer?.cancel();
    unawaited(_playerStateSubscription?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }
}
