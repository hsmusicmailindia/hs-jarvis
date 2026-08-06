import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/session_record.dart';
import '../models/tanpura_settings.dart';
import 'session_history_service.dart';
import 'tanpura_renderer_stub.dart'
    if (dart.library.io) 'tanpura_renderer_io.dart'
    as tanpura_renderer;

typedef TanpuraLoopRenderer =
    Future<String?> Function(TanpuraSettings settings);

class TanpuraService extends ChangeNotifier {
  TanpuraService({
    SessionHistoryService? historyService,
    TanpuraLoopRenderer? renderer,
    AudioPlayer? player,
    DateTime Function()? nowProvider,
  }) : _historyService = historyService ?? SessionHistoryService.instance,
       _renderer = renderer ?? tanpura_renderer.renderTanpuraLoop,
       _player = player ?? AudioPlayer(),
       _nowProvider = nowProvider ?? DateTime.now {
    _historyService.addListener(_historyUpdated);
    _playerStateSubscription = _player.playerStateStream.listen((_) {
      notifyListeners();
    });
  }

  static const _storageKey = 'hs_music_tanpura_settings_v1';

  final SessionHistoryService _historyService;
  final TanpuraLoopRenderer _renderer;
  final AudioPlayer _player;
  final DateTime Function() _nowProvider;

  TanpuraSettings _settings = const TanpuraSettings();
  Timer? _sessionTimer;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  String? _loadedAudioKey;
  bool _loaded = false;
  bool _preparing = false;
  int _sessionSeconds = 0;
  int _dataRevision = 0;
  String? _errorMessage;

  TanpuraSettings get settings => _settings;
  bool get isLoaded => _loaded;
  bool get isPreparing => _preparing;
  bool get isPlaying => _player.playing;
  int get sessionSeconds => _sessionSeconds;
  int get dataRevision => _dataRevision;
  String? get errorMessage => _errorMessage;

  int get completedSessions => _tanpuraSessions.length;
  int get totalPracticeSeconds => _tanpuraSessions.fold(
    0,
    (total, session) => total + session.practiceSeconds,
  );
  int get totalPracticeMinutes => (totalPracticeSeconds / 60).round();

  double get sessionProgress =>
      (_sessionSeconds / (_settings.targetMinutes * 60))
          .clamp(0.0, 1.0)
          .toDouble();

  String get sessionTimeLabel {
    final minutes = _sessionSeconds ~/ 60;
    final seconds = _sessionSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String get tuningLabel {
    final cents = _settings.fineTuneCents.round();
    if (cents == 0) return 'Concert pitch';
    return '${cents > 0 ? '+' : ''}$cents cents';
  }

  List<SessionRecord> get _tanpuraSessions => _historyService.sessions
      .where((session) => session.moduleName == 'Tanpura Studio')
      .toList(growable: false);

  Future<void> load() async {
    if (_loaded) return;
    await _historyService.load();
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _settings = TanpuraSettings.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (_) {
        _settings = const TanpuraSettings();
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<TanpuraActionResult> togglePlayback() async {
    if (_preparing) {
      return const TanpuraActionResult(
        success: false,
        message: 'Tanpura is preparing. Please wait a moment.',
      );
    }
    if (_player.playing) {
      await _player.pause();
      _stopTimer();
      notifyListeners();
      return const TanpuraActionResult(
        success: true,
        message: 'Tanpura paused.',
      );
    }
    return _startPlayback();
  }

  Future<TanpuraActionResult> _startPlayback() async {
    _preparing = true;
    _errorMessage = null;
    notifyListeners();
    try {
      if (_loadedAudioKey != _settings.audioKey) {
        final path = await _renderer(_settings);
        if (path == null) {
          return const TanpuraActionResult(
            success: false,
            message: 'Playable tanpura is available on Android and iPhone.',
          );
        }
        await _player.setFilePath(path);
        await _player.setLoopMode(LoopMode.one);
        _loadedAudioKey = _settings.audioKey;
      }
      await _player.setVolume(_settings.volume);
      unawaited(_player.play());
      _startTimer();
      return TanpuraActionResult(
        success: true,
        message: '${_settings.rootNote} ${_settings.pattern.label} started.',
      );
    } catch (_) {
      _errorMessage = 'Tanpura audio could not start. Please retry.';
      return TanpuraActionResult(success: false, message: _errorMessage!);
    } finally {
      _preparing = false;
      notifyListeners();
    }
  }

  Future<void> updateSettings(TanpuraSettings value) async {
    final soundChanged = value.audioKey != _settings.audioKey;
    final volumeChanged = value.volume != _settings.volume;
    final wasPlaying = _player.playing;
    _settings = value;
    _dataRevision++;
    _errorMessage = null;
    await _save();

    if (volumeChanged) await _player.setVolume(value.volume);
    if (soundChanged) {
      _loadedAudioKey = null;
      if (wasPlaying) {
        await _player.stop();
        _stopTimer();
        await _startPlayback();
      }
    }
    notifyListeners();
  }

  Future<TanpuraActionResult> finishSession() async {
    if (_sessionSeconds < 10) {
      return const TanpuraActionResult(
        success: false,
        message: 'Practise for at least 10 seconds before finishing.',
      );
    }
    await _player.stop();
    _stopTimer();
    final now = _nowProvider();
    final seconds = _sessionSeconds;
    final xp = (seconds / 15).round().clamp(5, 80).toInt();
    final record = SessionRecord(
      id: 'tanpura_${now.microsecondsSinceEpoch}',
      title: '${_settings.rootNote} ${_settings.pattern.label} Practice',
      moduleName: 'Tanpura Studio',
      completedAt: now,
      practiceSeconds: seconds,
      coachScore: 0,
      xpEarned: xp,
      averageAccuracy: 0,
      averageStability: 0,
      bestSustainSeconds: 0,
      lowestNote: null,
      highestNote: null,
      voiceType: _settings.register.voiceHint,
      detectedScale:
          '${_settings.octaveLabel} • ${_settings.pattern.stringOrder}',
      scaleConfidence: 0,
      completedExercises: 1,
    );
    _sessionSeconds = 0;
    await _historyService.add(record);
    notifyListeners();
    return TanpuraActionResult(
      success: true,
      message: 'Tanpura session saved • $xp XP earned.',
    );
  }

  Map<String, dynamic> exportForSync() => {'settings': _settings.toMap()};

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final raw = map['settings'];
    if (raw is! Map) return;
    await _player.stop();
    _stopTimer();
    _sessionSeconds = 0;
    _loadedAudioKey = null;
    _settings = TanpuraSettings.fromMap(Map<String, dynamic>.from(raw));
    _dataRevision++;
    await _save();
    notifyListeners();
  }

  void _startTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_player.playing) return;
      _sessionSeconds++;
      notifyListeners();
    });
  }

  void _stopTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = null;
  }

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(_settings.toMap()));
  }

  void _historyUpdated() => notifyListeners();

  @override
  void dispose() {
    _historyService.removeListener(_historyUpdated);
    _stopTimer();
    unawaited(_playerStateSubscription?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }
}
