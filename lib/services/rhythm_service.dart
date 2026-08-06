import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/rhythm_settings.dart';
import '../models/session_record.dart';
import 'rhythm_renderer_stub.dart'
    if (dart.library.io) 'rhythm_renderer_io.dart'
    as rhythm_renderer;
import 'session_history_service.dart';

typedef RhythmLoopRenderer = Future<String?> Function(RhythmSettings settings);

class RhythmService extends ChangeNotifier {
  RhythmService({
    SessionHistoryService? historyService,
    RhythmLoopRenderer? renderer,
    AudioPlayer? player,
    DateTime Function()? nowProvider,
  }) : _historyService = historyService ?? SessionHistoryService.instance,
       _renderer = renderer ?? rhythm_renderer.renderRhythmLoop,
       _player = player ?? AudioPlayer(),
       _nowProvider = nowProvider ?? DateTime.now {
    _historyService.addListener(_historyUpdated);
    _playerStateSubscription = _player.playerStateStream.listen((_) {
      notifyListeners();
    });
  }

  static const _storageKey = 'hs_music_rhythm_settings_v1';

  final SessionHistoryService _historyService;
  final RhythmLoopRenderer _renderer;
  final AudioPlayer _player;
  final DateTime Function() _nowProvider;
  final Stopwatch _beatClock = Stopwatch();

  RhythmSettings _settings = const RhythmSettings();
  Timer? _sessionTimer;
  Timer? _beatTicker;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  String? _loadedAudioKey;
  bool _loaded = false;
  bool _preparing = false;
  int _sessionSeconds = 0;
  int _beatOffsetMilliseconds = 0;
  int _tapCount = 0;
  double _tapScoreTotal = 0;
  int _dataRevision = 0;
  String? _tapFeedback;
  String? _errorMessage;

  RhythmSettings get settings => _settings;
  bool get isLoaded => _loaded;
  bool get isPreparing => _preparing;
  bool get isPlaying => _player.playing;
  int get sessionSeconds => _sessionSeconds;
  int get tapCount => _tapCount;
  int get dataRevision => _dataRevision;
  String? get tapFeedback => _tapFeedback;
  String? get errorMessage => _errorMessage;

  int get completedSessions => _rhythmSessions.length;
  int get totalPracticeSeconds => _rhythmSessions.fold(
    0,
    (total, session) => total + session.practiceSeconds,
  );
  int get totalPracticeMinutes => (totalPracticeSeconds / 60).round();

  double get tapAccuracy => _tapCount == 0
      ? 0
      : (_tapScoreTotal / _tapCount).clamp(0, 100).toDouble();

  double get sessionProgress =>
      (_sessionSeconds / (_settings.targetMinutes * 60))
          .clamp(0.0, 1.0)
          .toDouble();

  int get currentBeat {
    if (!isPlaying && _beatOffsetMilliseconds == 0) return 0;
    final beat = (_totalBeatMilliseconds / _settings.beatMilliseconds).floor();
    return beat % _settings.taal.matras;
  }

  double get beatProgress {
    final raw = _totalBeatMilliseconds / _settings.beatMilliseconds;
    return raw - raw.floor();
  }

  String get currentBol => _settings.taal.bols[currentBeat];

  String get currentMarker => _settings.taal.beatMarker(currentBeat);

  String get sessionTimeLabel {
    final minutes = _sessionSeconds ~/ 60;
    final seconds = _sessionSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  int get _totalBeatMilliseconds =>
      _beatOffsetMilliseconds +
      (_beatClock.isRunning ? _beatClock.elapsedMilliseconds : 0);

  List<SessionRecord> get _rhythmSessions => _historyService.sessions
      .where((session) => session.moduleName == 'Rhythm Studio')
      .toList(growable: false);

  Future<void> load() async {
    if (_loaded) return;
    await _historyService.load();
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _settings = RhythmSettings.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (_) {
        _settings = const RhythmSettings();
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<RhythmActionResult> togglePlayback() async {
    if (_preparing) {
      return const RhythmActionResult(
        success: false,
        message: 'Rhythm is preparing. Please wait a moment.',
      );
    }
    if (_player.playing) {
      await _player.pause();
      _pauseBeatClock();
      _stopTickers();
      notifyListeners();
      return const RhythmActionResult(success: true, message: 'Rhythm paused.');
    }
    return _startPlayback();
  }

  Future<RhythmActionResult> _startPlayback() async {
    _preparing = true;
    _errorMessage = null;
    notifyListeners();
    try {
      if (_loadedAudioKey != _settings.audioKey) {
        final path = await _renderer(_settings);
        if (path == null) {
          return const RhythmActionResult(
            success: false,
            message: 'Playable rhythm is available on Android and iPhone.',
          );
        }
        await _player.setFilePath(path);
        await _player.setLoopMode(LoopMode.one);
        _loadedAudioKey = _settings.audioKey;
        _resetBeatClock();
      }
      await _player.setVolume(_settings.volume);
      unawaited(_player.play());
      _beatClock.start();
      _startTickers();
      return RhythmActionResult(
        success: true,
        message: '${_settings.taal.label} started at ${_settings.bpm} BPM.',
      );
    } catch (_) {
      _errorMessage = 'Rhythm audio could not start. Please retry.';
      return RhythmActionResult(success: false, message: _errorMessage!);
    } finally {
      _preparing = false;
      notifyListeners();
    }
  }

  Future<void> updateSettings(RhythmSettings value) async {
    final soundChanged = value.audioKey != _settings.audioKey;
    final volumeChanged = value.volume != _settings.volume;
    final trainerChanged =
        value.clapTrainerEnabled != _settings.clapTrainerEnabled;
    final wasPlaying = _player.playing;
    _settings = value;
    _dataRevision++;
    _errorMessage = null;
    await _save();

    if (volumeChanged) await _player.setVolume(value.volume);
    if (soundChanged) {
      _loadedAudioKey = null;
      _resetBeatClock();
      _resetTrainer();
      if (wasPlaying) {
        await _player.stop();
        _stopTickers();
        await _startPlayback();
      }
    } else if (trainerChanged && !value.clapTrainerEnabled) {
      _tapFeedback = null;
    }
    notifyListeners();
  }

  RhythmActionResult registerTap() {
    if (!_settings.clapTrainerEnabled) {
      return const RhythmActionResult(
        success: false,
        message: 'Turn on Tap Trainer first.',
      );
    }
    if (!_player.playing) {
      return const RhythmActionResult(
        success: false,
        message: 'Start the rhythm before tapping.',
      );
    }

    final beatMs = _settings.beatMilliseconds;
    final position = _totalBeatMilliseconds.toDouble();
    final nearest = (position / beatMs).round() * beatMs;
    final error = (position - nearest).abs();
    final score = (100 * (1 - error / (beatMs / 2))).clamp(0, 100).toDouble();
    _tapCount++;
    _tapScoreTotal += score;
    _tapFeedback = switch (score) {
      >= 92 => 'Perfect!',
      >= 78 => 'Great timing',
      >= 58 => 'Close — feel the pulse',
      _ => 'Listen and tap on the next matra',
    };
    notifyListeners();
    return RhythmActionResult(success: true, message: _tapFeedback!);
  }

  Future<RhythmActionResult> finishSession() async {
    if (_sessionSeconds < 10) {
      return const RhythmActionResult(
        success: false,
        message: 'Practise for at least 10 seconds before finishing.',
      );
    }
    await _player.stop();
    _stopTickers();
    final now = _nowProvider();
    final seconds = _sessionSeconds;
    final accuracyBonus = (_tapCount > 0 ? tapAccuracy / 10 : 0).round();
    final xp = ((seconds / 15).round() + accuracyBonus).clamp(5, 100).toInt();
    final record = SessionRecord(
      id: 'rhythm_${now.microsecondsSinceEpoch}',
      title: '${_settings.taal.label} • ${_settings.bpm} BPM',
      moduleName: 'Rhythm Studio',
      completedAt: now,
      practiceSeconds: seconds,
      coachScore: 0,
      xpEarned: xp,
      averageAccuracy: 0,
      averageStability: 0,
      bestSustainSeconds: 0,
      lowestNote: null,
      highestNote: null,
      voiceType: _settings.soundMode.label,
      detectedScale:
          '${_settings.taal.matras} matras • ${_settings.taal.structure}',
      scaleConfidence: _tapCount == 0 ? 0 : tapAccuracy / 100,
      completedExercises: math.max(1, _tapCount).toInt(),
    );
    _sessionSeconds = 0;
    _resetBeatClock();
    _resetTrainer();
    await _historyService.add(record);
    notifyListeners();
    return RhythmActionResult(
      success: true,
      message: 'Rhythm session saved • $xp XP earned.',
    );
  }

  Map<String, dynamic> exportForSync() => {'settings': _settings.toMap()};

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final raw = map['settings'];
    if (raw is! Map) return;
    await _player.stop();
    _stopTickers();
    _sessionSeconds = 0;
    _loadedAudioKey = null;
    _resetBeatClock();
    _resetTrainer();
    _settings = RhythmSettings.fromMap(Map<String, dynamic>.from(raw));
    _dataRevision++;
    await _save();
    notifyListeners();
  }

  void _startTickers() {
    _sessionTimer?.cancel();
    _beatTicker?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_player.playing) return;
      _sessionSeconds++;
      notifyListeners();
    });
    _beatTicker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (_player.playing) notifyListeners();
    });
  }

  void _stopTickers() {
    _sessionTimer?.cancel();
    _beatTicker?.cancel();
    _sessionTimer = null;
    _beatTicker = null;
  }

  void _pauseBeatClock() {
    if (!_beatClock.isRunning) return;
    _beatOffsetMilliseconds += _beatClock.elapsedMilliseconds;
    _beatClock
      ..stop()
      ..reset();
  }

  void _resetBeatClock() {
    _beatClock
      ..stop()
      ..reset();
    _beatOffsetMilliseconds = 0;
  }

  void _resetTrainer() {
    _tapCount = 0;
    _tapScoreTotal = 0;
    _tapFeedback = null;
  }

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(_settings.toMap()));
  }

  void _historyUpdated() => notifyListeners();

  @override
  void dispose() {
    _historyService.removeListener(_historyUpdated);
    _stopTickers();
    unawaited(_playerStateSubscription?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }
}
