import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/music_project.dart';
import 'music_preview_renderer_stub.dart'
    if (dart.library.io) 'music_preview_renderer_io.dart'
    as preview_renderer;

typedef MusicPreviewRenderer = Future<String?> Function(MusicProject project);

class AiMusicStudioService extends ChangeNotifier {
  AiMusicStudioService({
    DateTime Function()? nowProvider,
    MusicPreviewRenderer? previewRenderer,
    AudioPlayer? player,
  }) : _nowProvider = nowProvider ?? DateTime.now,
       _previewRenderer =
           previewRenderer ?? preview_renderer.renderMusicPreview,
       _player = player ?? AudioPlayer();

  static const _storageKey = 'hs_music_ai_creator_projects_v1';
  static const keyOptions = [
    'C',
    'C#',
    'D',
    'Eb',
    'E',
    'F',
    'F#',
    'G',
    'Ab',
    'A',
    'Bb',
    'B',
  ];

  final DateTime Function() _nowProvider;
  final MusicPreviewRenderer _previewRenderer;
  final AudioPlayer _player;
  final List<MusicProject> _projects = [];
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<PlayerState>? _stateSubscription;

  MusicProject? _selectedProject;
  String? _loadedProjectId;
  Duration _position = Duration.zero;
  Duration _previewDuration = const Duration(seconds: 16);
  bool _loaded = false;
  bool _generating = false;
  bool _resettingPlayback = false;
  int _dataRevision = 0;
  String? _errorMessage;

  List<MusicProject> get projects => List.unmodifiable(_projects);
  MusicProject? get selectedProject => _selectedProject;
  Duration get position => _position;
  Duration get previewDuration => _previewDuration;
  bool get isLoaded => _loaded;
  bool get isGenerating => _generating;
  bool get isPlaying => _player.playing;
  String? get errorMessage => _errorMessage;
  int get dataRevision => _dataRevision;

  double get playbackProgress {
    if (_previewDuration.inMilliseconds <= 0) return 0;
    return (_position.inMilliseconds / _previewDuration.inMilliseconds)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  bool isProjectPlaying(MusicProject project) =>
      _loadedProjectId == project.id && _player.playing;

  bool isProjectLoaded(MusicProject project) => _loadedProjectId == project.id;

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _projects
          ..clear()
          ..addAll(
            decoded.whereType<Map>().map(
              (item) => MusicProject.fromMap(Map<String, dynamic>.from(item)),
            ),
          );
        _sortProjects();
        if (_projects.isNotEmpty) _selectedProject = _projects.first;
      } catch (_) {
        _projects.clear();
      }
    }
    _positionSubscription = _player.positionStream.listen((value) {
      _position = value;
      notifyListeners();
    });
    _durationSubscription = _player.durationStream.listen((value) {
      if (value != null) _previewDuration = value;
      notifyListeners();
    });
    _stateSubscription = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed &&
          !_resettingPlayback) {
        unawaited(_resetCompletedPlayback());
      }
      notifyListeners();
    });
    _loaded = true;
    notifyListeners();
  }

  Future<MusicStudioActionResult> generate(
    MusicGenerationRequest request,
  ) async {
    if (_generating) {
      return const MusicStudioActionResult(
        success: false,
        message: 'Your arrangement is already being generated.',
      );
    }
    final cleanTitle = request.title.trim();
    if (cleanTitle.length < 2) {
      return const MusicStudioActionResult(
        success: false,
        message: 'Enter a song or idea title first.',
      );
    }

    _generating = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final project = _compose(request, cleanTitle);
      final audioPath = await _previewRenderer(project);
      final completed = project.copyWith(audioPath: audioPath);
      _projects.insert(0, completed);
      _selectedProject = completed;
      _sortProjects();
      _dataRevision++;
      await _save();
      return MusicStudioActionResult(
        success: true,
        message: audioPath == null
            ? 'Arrangement created and saved.'
            : 'Playable arrangement created and saved.',
      );
    } catch (_) {
      _errorMessage = 'The arrangement could not be generated. Please retry.';
      return MusicStudioActionResult(success: false, message: _errorMessage!);
    } finally {
      _generating = false;
      notifyListeners();
    }
  }

  Future<MusicStudioActionResult> togglePlayback(MusicProject project) async {
    try {
      if (_loadedProjectId == project.id) {
        if (_player.playing) {
          await _player.pause();
        } else {
          await _player.play();
        }
        return const MusicStudioActionResult(
          success: true,
          message: 'Preview updated.',
        );
      }

      await _player.stop();
      var playableProject = project;
      var path = project.audioPath;
      if (project.audioEngineVersion < currentMusicAudioEngineVersion) {
        playableProject = project.copyWith(
          audioEngineVersion: currentMusicAudioEngineVersion,
        );
        path = null;
      }
      if (path == null || path.isEmpty) {
        path = await _previewRenderer(playableProject);
      }
      if (path == null) {
        return const MusicStudioActionResult(
          success: false,
          message:
              'Playable preview is available on Android, iPhone and desktop.',
        );
      }
      try {
        await _player.setFilePath(path);
      } catch (_) {
        path = await _previewRenderer(playableProject);
        if (path == null) rethrow;
        await _player.setFilePath(path);
      }
      _loadedProjectId = project.id;
      _replaceProject(playableProject.copyWith(audioPath: path));
      await _save();
      await _player.play();
      return const MusicStudioActionResult(
        success: true,
        message: 'Playing AI arrangement preview.',
      );
    } catch (_) {
      return const MusicStudioActionResult(
        success: false,
        message: 'Preview could not play. Please generate it again.',
      );
    }
  }

  Future<void> seekTo(double progress) async {
    final milliseconds =
        (_previewDuration.inMilliseconds * progress.clamp(0.0, 1.0)).round();
    await _player.seek(Duration(milliseconds: milliseconds));
  }

  Future<void> selectProject(MusicProject project) async {
    _selectedProject = project;
    notifyListeners();
  }

  Future<void> toggleFavorite(MusicProject project) async {
    final updated = project.copyWith(isFavorite: !project.isFavorite);
    _replaceProject(updated);
    _selectedProject = updated;
    _sortProjects();
    _dataRevision++;
    await _save();
    notifyListeners();
  }

  Future<void> deleteProject(String id) async {
    if (_loadedProjectId == id) {
      await _player.stop();
      _loadedProjectId = null;
      _position = Duration.zero;
    }
    _projects.removeWhere((project) => project.id == id);
    if (_selectedProject?.id == id) {
      _selectedProject = _projects.isEmpty ? null : _projects.first;
    }
    _dataRevision++;
    await _save();
    notifyListeners();
  }

  Map<String, dynamic> exportForSync() => {
    'projects': _projects
        .map((project) => project.toMap(includeAudioPath: false))
        .toList(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final rawProjects = map['projects'];
    if (rawProjects is List) {
      _projects
        ..clear()
        ..addAll(
          rawProjects.whereType<Map>().map(
            (item) => MusicProject.fromMap(Map<String, dynamic>.from(item)),
          ),
        );
      _sortProjects();
      _selectedProject = _projects.isEmpty ? null : _projects.first;
      _dataRevision++;
      await _player.stop();
      _loadedProjectId = null;
      await _save();
      notifyListeners();
    }
  }

  MusicProject _compose(MusicGenerationRequest request, String cleanTitle) {
    final now = _nowProvider();
    final seed = cleanTitle.codeUnits.fold<int>(
      request.bpm + request.mood.index * 31,
      (value, code) => value + code,
    );
    final progression = _buildProgression(
      keySignature: request.keySignature,
      mood: request.mood,
      seed: seed,
    );
    final sections = _buildSections(request);
    final totalBars = sections.fold<int>(
      0,
      (sum, section) => sum + section.bars,
    );
    final duration = (totalBars * 4 * 60 / request.bpm).round();
    return MusicProject(
      id: 'music_${now.microsecondsSinceEpoch}_$seed',
      title: cleanTitle,
      mode: request.mode,
      instrument: request.instrument,
      keySignature: request.keySignature,
      bpm: request.bpm.clamp(50, 180).toInt(),
      level: request.level,
      mood: request.mood,
      notes: request.notes.trim(),
      chordProgression: progression,
      sections: sections,
      durationSeconds: duration,
      createdAt: now,
      isFavorite: false,
    );
  }

  List<String> _buildProgression({
    required String keySignature,
    required MusicMood mood,
    required int seed,
  }) {
    final degrees = switch (mood) {
      MusicMood.uplifting => const [
        (0, false),
        (7, false),
        (9, true),
        (5, false),
      ],
      MusicMood.emotional => const [
        (9, true),
        (5, false),
        (0, false),
        (7, false),
      ],
      MusicMood.calm => const [(0, false), (5, false), (9, true), (7, false)],
      MusicMood.energetic => const [
        (0, false),
        (7, false),
        (5, false),
        (7, false),
      ],
      MusicMood.devotional => const [
        (0, false),
        (5, false),
        (7, false),
        (0, false),
      ],
      MusicMood.bollywood => const [
        (9, true),
        (5, false),
        (0, false),
        (7, false),
      ],
    };
    const chromatic = [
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
    const keyIndexes = {
      'C': 0,
      'C#': 1,
      'D': 2,
      'Eb': 3,
      'E': 4,
      'F': 5,
      'F#': 6,
      'G': 7,
      'Ab': 8,
      'A': 9,
      'Bb': 10,
      'B': 11,
    };
    final root = keyIndexes[keySignature] ?? 0;
    final chords = degrees
        .map(
          (degree) =>
              '${chromatic[(root + degree.$1) % 12]}${degree.$2 ? 'm' : ''}',
        )
        .toList();
    if (seed.isOdd) {
      return [chords[0], chords[2], chords[3], chords[1]];
    }
    return chords;
  }

  List<MusicSection> _buildSections(MusicGenerationRequest request) {
    final focus = request.level == MusicSkillLevel.beginner
        ? 'Keep the rhythm simple and repeatable.'
        : request.level == MusicSkillLevel.intermediate
        ? 'Add movement while keeping the hook clear.'
        : 'Use dynamics, fills and confident transitions.';
    if (request.mode == MusicCreateMode.coverPractice) {
      return [
        MusicSection(name: 'Count-in', bars: 2, direction: focus),
        const MusicSection(
          name: 'Verse Practice',
          bars: 4,
          direction: 'Lock the chord changes with the original phrasing.',
        ),
        const MusicSection(
          name: 'Hook Practice',
          bars: 4,
          direction: 'Repeat the strongest section with steady timing.',
        ),
        const MusicSection(
          name: 'Full Run',
          bars: 6,
          direction: 'Perform without stopping and review the weak change.',
        ),
      ];
    }
    return [
      MusicSection(name: 'Intro', bars: 2, direction: focus),
      const MusicSection(
        name: 'Verse',
        bars: 4,
        direction: 'Introduce the musical story with a lighter texture.',
      ),
      const MusicSection(
        name: 'Hook',
        bars: 4,
        direction: 'Open the arrangement and repeat the central idea.',
      ),
      const MusicSection(
        name: 'Bridge',
        bars: 2,
        direction: 'Create contrast before the final return.',
      ),
      const MusicSection(
        name: 'Final Hook',
        bars: 4,
        direction: 'Finish with the fullest and most confident version.',
      ),
    ];
  }

  void _replaceProject(MusicProject updated) {
    final index = _projects.indexWhere((project) => project.id == updated.id);
    if (index >= 0) _projects[index] = updated;
    if (_selectedProject?.id == updated.id) _selectedProject = updated;
  }

  void _sortProjects() {
    _projects.sort((first, second) {
      if (first.isFavorite != second.isFavorite) {
        return first.isFavorite ? -1 : 1;
      }
      return second.createdAt.compareTo(first.createdAt);
    });
  }

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(_projects.map((project) => project.toMap()).toList()),
    );
  }

  Future<void> _resetCompletedPlayback() async {
    _resettingPlayback = true;
    try {
      await _player.pause();
      await _player.seek(Duration.zero);
    } finally {
      _resettingPlayback = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_positionSubscription?.cancel());
    unawaited(_durationSubscription?.cancel());
    unawaited(_stateSubscription?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }
}
