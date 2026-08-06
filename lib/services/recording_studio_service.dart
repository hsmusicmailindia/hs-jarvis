import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/recording_studio.dart';
import 'recording_storage.dart';

class RecordingStudioService extends ChangeNotifier {
  RecordingStudioService({
    AudioRecorder? recorder,
    DateTime Function()? nowProvider,
  }) : _recorder = recorder ?? AudioRecorder(),
       _nowProvider = nowProvider ?? DateTime.now;

  static const _storageKey = 'hs_music_recording_studio_v1';
  static const maxTracksPerProject = 8;
  static const maxMixdownDurationMs = 600000;

  final AudioRecorder _recorder;
  final DateTime Function() _nowProvider;
  final List<RecordingStudioProject> _projects = [];
  final Map<String, AudioPlayer> _trackPlayers = {};
  final AudioPlayer _mixdownPlayer = AudioPlayer();

  RecordingStudioProject? _activeProject;
  Timer? _playbackStopTimer;
  bool _loaded = false;
  bool _isRecording = false;
  bool _isPlaying = false;
  bool _isMixing = false;
  bool _isMixdownPlaying = false;
  bool _loopRecordingEnabled = true;
  bool _disposed = false;
  int _dataRevision = 0;
  int _playbackToken = 0;
  String? _pendingTrackId;
  String? _pendingTrackName;
  RecordingTrackType? _pendingTrackType;
  bool _pendingTrackLoop = false;
  DateTime? _recordingStartedAt;

  bool get isLoaded => _loaded;
  bool get isRecording => _isRecording;
  bool get isPlaying => _isPlaying;
  bool get isMixing => _isMixing;
  bool get isMixdownPlaying => _isMixdownPlaying;
  bool get loopRecordingEnabled => _loopRecordingEnabled;
  int get dataRevision => _dataRevision;
  RecordingStudioProject? get activeProject => _activeProject;
  List<RecordingStudioProject> get projects => List.unmodifiable(_projects);
  Duration get recordingElapsed => _recordingStartedAt == null
      ? Duration.zero
      : _nowProvider().difference(_recordingStartedAt!);

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        final loadedProjects = (map['projects'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) => RecordingStudioProject.fromMap(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList();
        _projects
          ..clear()
          ..addAll(await _repairLocalProjects(loadedProjects));
        final activeId = map['active_project_id'] as String?;
        _activeProject =
            _findProject(activeId) ??
            (_projects.isEmpty ? null : _projects.first);
        _loopRecordingEnabled = map['loop_recording_enabled'] as bool? ?? true;
      } catch (_) {
        _projects.clear();
        _activeProject = null;
      }
    }
    _sortProjects();
    _loaded = true;
    notifyListeners();
  }

  Future<RecordingStudioActionResult> createProject({
    required String title,
    required int bpm,
    required String keyName,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.length < 2 || cleanTitle.length > 70) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Project name must contain 2 to 70 characters.',
      );
    }
    if (bpm < 40 || bpm > 240) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Choose a tempo between 40 and 240 BPM.',
      );
    }
    final now = _nowProvider();
    final project = RecordingStudioProject(
      id: 'studio_${now.microsecondsSinceEpoch}',
      title: cleanTitle,
      bpm: bpm,
      keyName: keyName.trim().isEmpty ? 'C' : keyName.trim(),
      tracks: const [],
      createdAt: now,
      updatedAt: now,
    );
    _projects.add(project);
    _activeProject = project;
    await _commit();
    return const RecordingStudioActionResult(
      success: true,
      message: 'Recording project created.',
    );
  }

  Future<void> selectProject(String projectId) async {
    if (_isRecording || _isMixing) return;
    final project = _findProject(projectId);
    if (project == null) return;
    await stopPlayback();
    _activeProject = project;
    await _commit();
  }

  Future<void> setLoopRecordingEnabled(bool value) async {
    _loopRecordingEnabled = value;
    await _commit();
  }

  Future<RecordingStudioActionResult> startRecording({
    required String trackName,
    required RecordingTrackType type,
    required bool loopTrack,
  }) async {
    final project = _activeProject;
    if (project == null) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Create or select a project first.',
      );
    }
    if (_isRecording) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'A track is already recording.',
      );
    }
    if (project.tracks.length >= maxTracksPerProject) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'This project already has the maximum 8 tracks.',
      );
    }
    final cleanName = trackName.trim();
    if (cleanName.length < 2 || cleanName.length > 50) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Track name must contain 2 to 50 characters.',
      );
    }

    try {
      if (!await _recorder.hasPermission()) {
        return const RecordingStudioActionResult(
          success: false,
          message: 'Microphone permission is required to record a track.',
        );
      }
      if (!await _recorder.isEncoderSupported(AudioEncoder.wav)) {
        return const RecordingStudioActionResult(
          success: false,
          message: 'WAV recording is not supported on this device.',
        );
      }
      await stopPlayback();
      final now = _nowProvider();
      final trackId = 'track_${now.microsecondsSinceEpoch}';
      final path = await createRecordingPath(project.id, trackId);
      if (path == null) {
        return const RecordingStudioActionResult(
          success: false,
          message: 'Recording storage is unavailable on this platform.',
        );
      }
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 44100,
          numChannels: 1,
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
        ),
        path: path,
      );
      _pendingTrackId = trackId;
      _pendingTrackName = cleanName;
      _pendingTrackType = type;
      _pendingTrackLoop = loopTrack;
      _recordingStartedAt = now;
      _isRecording = true;
      notifyListeners();
      if (_loopRecordingEnabled && project.tracks.isNotEmpty) {
        await playProject(loopAllTracks: true, forRecording: true);
      }
      return RecordingStudioActionResult(
        success: true,
        message: project.tracks.isEmpty
            ? 'Recording started.'
            : 'Loop recording started. Use headphones for a clean take.',
      );
    } catch (_) {
      await _clearPendingRecording(cancel: true);
      return const RecordingStudioActionResult(
        success: false,
        message: 'Recording could not start. Check the microphone and retry.',
      );
    }
  }

  Future<RecordingStudioActionResult> stopRecording() async {
    if (!_isRecording) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'No track is recording.',
      );
    }
    try {
      final path = await _recorder.stop();
      await stopPlayback();
      final id = _pendingTrackId;
      final name = _pendingTrackName;
      final type = _pendingTrackType;
      final project = _activeProject;
      if (path == null ||
          id == null ||
          name == null ||
          type == null ||
          project == null) {
        await _clearPendingRecording();
        return const RecordingStudioActionResult(
          success: false,
          message: 'The recording did not create an audio file.',
        );
      }
      final measuredDuration = await readWavDurationMs(path);
      final fallbackDuration = _recordingStartedAt == null
          ? 0
          : _nowProvider().difference(_recordingStartedAt!).inMilliseconds;
      final durationMs = measuredDuration > 0
          ? measuredDuration
          : fallbackDuration;
      final loopTrack = _pendingTrackLoop;
      _resetPendingRecording();
      if (durationMs < 300) {
        await deleteRecordingFile(path);
        notifyListeners();
        return const RecordingStudioActionResult(
          success: false,
          message: 'The take was too short. Record for at least one second.',
        );
      }
      return addRecordedTrack(
        path: path,
        name: name,
        type: type,
        durationMs: durationMs,
        loopTrack: loopTrack,
        trackId: id,
      );
    } catch (_) {
      await stopPlayback();
      _resetPendingRecording();
      notifyListeners();
      return const RecordingStudioActionResult(
        success: false,
        message: 'The take could not be saved. Please record it again.',
      );
    }
  }

  Future<void> cancelRecording() async {
    if (!_isRecording) return;
    await _clearPendingRecording(cancel: true);
    await stopPlayback();
  }

  Future<RecordingStudioActionResult> addRecordedTrack({
    required String path,
    required String name,
    required RecordingTrackType type,
    required int durationMs,
    required bool loopTrack,
    String? trackId,
  }) async {
    final project = _activeProject;
    if (project == null) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Create or select a project first.',
      );
    }
    if (project.tracks.length >= maxTracksPerProject) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'This project already has the maximum 8 tracks.',
      );
    }
    final now = _nowProvider();
    final track = RecordingStudioTrack(
      id: trackId ?? 'track_${now.microsecondsSinceEpoch}',
      name: name.trim(),
      filePath: path,
      type: type,
      durationMs: durationMs.clamp(300, 21600000).toInt(),
      offsetMs: 0,
      volume: 1,
      pan: 0,
      muted: false,
      solo: false,
      loopEnabled: loopTrack,
      createdAt: now,
    );
    final updated = project.copyWith(
      tracks: [...project.tracks, track],
      updatedAt: now,
      clearMixdown: true,
    );
    await _replaceProject(updated);
    return RecordingStudioActionResult(
      success: true,
      message: '${track.name} saved as Track ${updated.tracks.length}.',
      filePath: path,
    );
  }

  Future<void> updateTrack(
    String trackId, {
    double? volume,
    double? pan,
    bool? muted,
    bool? solo,
    bool? loopEnabled,
  }) async {
    final project = _activeProject;
    if (project == null) return;
    final index = project.tracks.indexWhere((item) => item.id == trackId);
    if (index < 0) return;
    final tracks = [...project.tracks];
    tracks[index] = tracks[index].copyWith(
      volume: volume?.clamp(0, 1).toDouble(),
      pan: pan?.clamp(-1, 1).toDouble(),
      muted: muted,
      solo: solo,
      loopEnabled: loopEnabled,
    );
    final livePlayer = _trackPlayers[trackId];
    if (livePlayer != null) {
      if (volume != null) unawaited(livePlayer.setVolume(volume));
      if (loopEnabled != null) {
        unawaited(
          livePlayer.setLoopMode(loopEnabled ? LoopMode.one : LoopMode.off),
        );
      }
    }
    await _replaceProject(
      project.copyWith(
        tracks: tracks,
        updatedAt: _nowProvider(),
        clearMixdown: true,
      ),
    );
  }

  Future<void> removeTrack(String trackId) async {
    final project = _activeProject;
    if (project == null || _isRecording) return;
    final track = _findTrack(project, trackId);
    if (track == null) return;
    await stopPlayback();
    await deleteRecordingFile(track.filePath);
    final tracks = project.tracks.where((item) => item.id != trackId).toList();
    await _replaceProject(
      project.copyWith(
        tracks: tracks,
        updatedAt: _nowProvider(),
        clearMixdown: true,
      ),
    );
  }

  Future<void> deleteProject(String projectId) async {
    if (_isRecording || _isMixing) return;
    final project = _findProject(projectId);
    if (project == null) return;
    await stopPlayback();
    for (final track in project.tracks) {
      await deleteRecordingFile(track.filePath);
    }
    if (project.mixdownPath != null) {
      await deleteRecordingFile(project.mixdownPath!);
    }
    _projects.removeWhere((item) => item.id == projectId);
    _activeProject = _projects.isEmpty ? null : _projects.first;
    await _commit();
  }

  Future<RecordingStudioActionResult> playProject({
    bool loopAllTracks = false,
    bool forRecording = false,
  }) async {
    final project = _activeProject;
    if (project == null || project.tracks.isEmpty) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Record at least one track before playback.',
      );
    }
    await stopPlayback();
    final hasSolo = project.tracks.any((item) => item.solo);
    final audible = project.tracks
        .where((item) => !item.muted && (!hasSolo || item.solo))
        .toList();
    if (audible.isEmpty) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Unmute a track before playback.',
      );
    }
    final token = ++_playbackToken;
    try {
      for (final track in audible) {
        if (!await recordingFileExists(track.filePath)) continue;
        final player = AudioPlayer();
        _trackPlayers[track.id] = player;
        await player.setFilePath(track.filePath);
        await player.setVolume(track.volume);
        await player.setLoopMode(
          loopAllTracks || track.loopEnabled ? LoopMode.one : LoopMode.off,
        );
      }
      if (_trackPlayers.isEmpty) {
        return const RecordingStudioActionResult(
          success: false,
          message: 'The local audio files for this project are unavailable.',
        );
      }
      _isPlaying = true;
      notifyListeners();
      for (final track in audible) {
        final player = _trackPlayers[track.id];
        if (player == null) continue;
        if (track.offsetMs > 0) {
          unawaited(
            Future<void>.delayed(Duration(milliseconds: track.offsetMs), () {
              if (token == _playbackToken) unawaited(player.play());
            }),
          );
        } else {
          unawaited(player.play());
        }
      }
      if (!loopAllTracks && !forRecording) {
        _playbackStopTimer = Timer(
          Duration(milliseconds: project.durationMs + 150),
          () => unawaited(stopPlayback()),
        );
      }
      return const RecordingStudioActionResult(
        success: true,
        message: 'Multi-track playback started.',
      );
    } catch (_) {
      await stopPlayback();
      return const RecordingStudioActionResult(
        success: false,
        message: 'Playback could not start for this project.',
      );
    }
  }

  Future<void> stopPlayback() async {
    _playbackToken++;
    _playbackStopTimer?.cancel();
    _playbackStopTimer = null;
    final players = _trackPlayers.values.toList();
    _trackPlayers.clear();
    for (final player in players) {
      await player.stop();
      await player.dispose();
    }
    final changed = _isPlaying;
    _isPlaying = false;
    if (changed && !_disposed) notifyListeners();
  }

  Future<RecordingStudioActionResult> createMixdown() async {
    final project = _activeProject;
    if (project == null || project.tracks.isEmpty) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Record at least one track before mixdown.',
      );
    }
    if (project.durationMs > maxMixdownDurationMs) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Mixdown currently supports projects up to 10 minutes.',
      );
    }
    if (_isRecording) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Stop recording before creating a mixdown.',
      );
    }
    await stopPlayback();
    _isMixing = true;
    notifyListeners();
    try {
      final path = await renderRecordingMixdown(project);
      if (path == null) {
        return const RecordingStudioActionResult(
          success: false,
          message: 'Mixdown needs at least one available WAV track.',
        );
      }
      final previousPath = project.mixdownPath;
      final updated = project.copyWith(
        mixdownPath: path,
        updatedAt: _nowProvider(),
      );
      await _replaceProject(updated);
      if (previousPath != null && previousPath != path) {
        await deleteRecordingFile(previousPath);
      }
      return RecordingStudioActionResult(
        success: true,
        message: 'Stereo WAV mixdown created on this device.',
        filePath: path,
      );
    } catch (_) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Mixdown could not be completed. Please retry.',
      );
    } finally {
      _isMixing = false;
      notifyListeners();
    }
  }

  Future<RecordingStudioActionResult> toggleMixdownPlayback() async {
    final path = _activeProject?.mixdownPath;
    if (path == null || !await recordingFileExists(path)) {
      return const RecordingStudioActionResult(
        success: false,
        message: 'Create a mixdown before previewing it.',
      );
    }
    if (_isMixdownPlaying) {
      await _mixdownPlayer.stop();
      _isMixdownPlaying = false;
      notifyListeners();
      return const RecordingStudioActionResult(
        success: true,
        message: 'Mixdown preview stopped.',
      );
    }
    try {
      await stopPlayback();
      await _mixdownPlayer.setFilePath(path);
      _isMixdownPlaying = true;
      notifyListeners();
      unawaited(
        _mixdownPlayer.play().whenComplete(() {
          _isMixdownPlaying = false;
          if (!_disposed) notifyListeners();
        }),
      );
      return const RecordingStudioActionResult(
        success: true,
        message: 'Mixdown preview started.',
      );
    } catch (_) {
      _isMixdownPlaying = false;
      notifyListeners();
      return const RecordingStudioActionResult(
        success: false,
        message: 'Mixdown preview could not start.',
      );
    }
  }

  Map<String, dynamic> exportForSync() => {
    'projects': _projects
        .map((item) => item.toMap(includeLocalPaths: false))
        .toList(),
    'active_project_id': _activeProject?.id,
    'loop_recording_enabled': _loopRecordingEnabled,
    'audio_location': 'device_only',
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final incoming = (map['projects'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map(
          (item) =>
              RecordingStudioProject.fromMap(Map<String, dynamic>.from(item)),
        )
        .toList();
    final merged = <RecordingStudioProject>[];
    for (final cloudProject in incoming) {
      final localProject = _findProject(cloudProject.id);
      final tracks = cloudProject.tracks.map((cloudTrack) {
        final localTrack = localProject == null
            ? null
            : _findTrack(localProject, cloudTrack.id);
        if (localTrack == null) return cloudTrack;
        return localTrack.copyWith(
          volume: cloudTrack.volume,
          pan: cloudTrack.pan,
          muted: cloudTrack.muted,
          solo: cloudTrack.solo,
          loopEnabled: cloudTrack.loopEnabled,
        );
      }).toList();
      merged.add(
        cloudProject.copyWith(
          tracks: tracks,
          mixdownPath: localProject?.mixdownPath,
        ),
      );
    }
    _projects
      ..clear()
      ..addAll(await _repairLocalProjects(merged));
    _activeProject =
        _findProject(map['active_project_id'] as String?) ??
        (_projects.isEmpty ? null : _projects.first);
    _loopRecordingEnabled = map['loop_recording_enabled'] as bool? ?? true;
    await _commit();
  }

  Future<List<RecordingStudioProject>> _repairLocalProjects(
    List<RecordingStudioProject> projects,
  ) async {
    final repaired = <RecordingStudioProject>[];
    for (final project in projects.take(30)) {
      final validTracks = <RecordingStudioTrack>[];
      for (final track in project.tracks.take(maxTracksPerProject)) {
        if (await recordingFileExists(track.filePath)) validTracks.add(track);
      }
      final mixdownPath = project.mixdownPath;
      final hasMixdown =
          mixdownPath != null && await recordingFileExists(mixdownPath);
      repaired.add(
        project.copyWith(
          tracks: validTracks,
          mixdownPath: hasMixdown ? mixdownPath : null,
          clearMixdown: !hasMixdown,
        ),
      );
    }
    return repaired;
  }

  Future<void> _replaceProject(RecordingStudioProject project) async {
    final index = _projects.indexWhere((item) => item.id == project.id);
    if (index < 0) return;
    _projects[index] = project;
    if (_activeProject?.id == project.id) _activeProject = project;
    await _commit();
  }

  RecordingStudioProject? _findProject(String? id) {
    if (id == null) return null;
    for (final project in _projects) {
      if (project.id == id) return project;
    }
    return null;
  }

  RecordingStudioTrack? _findTrack(
    RecordingStudioProject project,
    String trackId,
  ) {
    for (final track in project.tracks) {
      if (track.id == trackId) return track;
    }
    return null;
  }

  Future<void> _clearPendingRecording({bool cancel = false}) async {
    if (cancel) {
      try {
        await _recorder.cancel();
      } catch (_) {}
    }
    _resetPendingRecording();
    notifyListeners();
  }

  void _resetPendingRecording() {
    _isRecording = false;
    _pendingTrackId = null;
    _pendingTrackName = null;
    _pendingTrackType = null;
    _pendingTrackLoop = false;
    _recordingStartedAt = null;
  }

  Future<void> _commit() async {
    _sortProjects();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode({
        'projects': _projects.map((item) => item.toMap()).toList(),
        'active_project_id': _activeProject?.id,
        'loop_recording_enabled': _loopRecordingEnabled,
      }),
    );
    _dataRevision++;
    notifyListeners();
  }

  void _sortProjects() {
    _projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  @override
  void dispose() {
    _disposed = true;
    _playbackStopTimer?.cancel();
    unawaited(stopPlayback());
    unawaited(_mixdownPlayer.dispose());
    unawaited(_recorder.dispose());
    super.dispose();
  }
}
