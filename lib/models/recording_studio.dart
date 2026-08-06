enum RecordingTrackType { vocal, instrument, backing, harmony, other }

extension RecordingTrackTypeData on RecordingTrackType {
  String get label => switch (this) {
    RecordingTrackType.vocal => 'Lead Vocal',
    RecordingTrackType.instrument => 'Instrument',
    RecordingTrackType.backing => 'Backing Track',
    RecordingTrackType.harmony => 'Harmony',
    RecordingTrackType.other => 'Other',
  };
}

class RecordingStudioTrack {
  const RecordingStudioTrack({
    required this.id,
    required this.name,
    required this.filePath,
    required this.type,
    required this.durationMs,
    required this.offsetMs,
    required this.volume,
    required this.pan,
    required this.muted,
    required this.solo,
    required this.loopEnabled,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String filePath;
  final RecordingTrackType type;
  final int durationMs;
  final int offsetMs;
  final double volume;
  final double pan;
  final bool muted;
  final bool solo;
  final bool loopEnabled;
  final DateTime createdAt;

  RecordingStudioTrack copyWith({
    String? name,
    int? offsetMs,
    double? volume,
    double? pan,
    bool? muted,
    bool? solo,
    bool? loopEnabled,
  }) {
    return RecordingStudioTrack(
      id: id,
      name: name ?? this.name,
      filePath: filePath,
      type: type,
      durationMs: durationMs,
      offsetMs: offsetMs ?? this.offsetMs,
      volume: volume ?? this.volume,
      pan: pan ?? this.pan,
      muted: muted ?? this.muted,
      solo: solo ?? this.solo,
      loopEnabled: loopEnabled ?? this.loopEnabled,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap({bool includeLocalPath = true}) => {
    'id': id,
    'name': name,
    if (includeLocalPath) 'file_path': filePath,
    'type': type.name,
    'duration_ms': durationMs,
    'offset_ms': offsetMs,
    'volume': volume,
    'pan': pan,
    'muted': muted,
    'solo': solo,
    'loop_enabled': loopEnabled,
    'created_at': createdAt.toIso8601String(),
  };

  factory RecordingStudioTrack.fromMap(Map<String, dynamic> map) {
    final rawType = map['type'] as String? ?? '';
    return RecordingStudioTrack(
      id: map['id'] as String? ?? 'track',
      name: (map['name'] as String? ?? 'Audio Track').trim(),
      filePath: map['file_path'] as String? ?? '',
      type: RecordingTrackType.values.firstWhere(
        (item) => item.name == rawType,
        orElse: () => RecordingTrackType.other,
      ),
      durationMs: ((map['duration_ms'] as num?)?.toInt() ?? 0)
          .clamp(0, 21600000)
          .toInt(),
      offsetMs: ((map['offset_ms'] as num?)?.toInt() ?? 0)
          .clamp(0, 21600000)
          .toInt(),
      volume: ((map['volume'] as num?)?.toDouble() ?? 1).clamp(0, 1).toDouble(),
      pan: ((map['pan'] as num?)?.toDouble() ?? 0).clamp(-1, 1).toDouble(),
      muted: map['muted'] as bool? ?? false,
      solo: map['solo'] as bool? ?? false,
      loopEnabled: map['loop_enabled'] as bool? ?? false,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class RecordingStudioProject {
  const RecordingStudioProject({
    required this.id,
    required this.title,
    required this.bpm,
    required this.keyName,
    required this.tracks,
    required this.createdAt,
    required this.updatedAt,
    this.mixdownPath,
  });

  final String id;
  final String title;
  final int bpm;
  final String keyName;
  final List<RecordingStudioTrack> tracks;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? mixdownPath;

  int get durationMs {
    var longest = 0;
    for (final track in tracks) {
      final end = track.offsetMs + track.durationMs;
      if (end > longest) longest = end;
    }
    return longest;
  }

  int get audibleTrackCount {
    final hasSolo = tracks.any((item) => item.solo);
    return tracks
        .where((item) => !item.muted && (!hasSolo || item.solo))
        .length;
  }

  RecordingStudioProject copyWith({
    String? title,
    int? bpm,
    String? keyName,
    List<RecordingStudioTrack>? tracks,
    DateTime? updatedAt,
    String? mixdownPath,
    bool clearMixdown = false,
  }) {
    return RecordingStudioProject(
      id: id,
      title: title ?? this.title,
      bpm: bpm ?? this.bpm,
      keyName: keyName ?? this.keyName,
      tracks: tracks ?? this.tracks,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      mixdownPath: clearMixdown ? null : mixdownPath ?? this.mixdownPath,
    );
  }

  Map<String, dynamic> toMap({bool includeLocalPaths = true}) => {
    'id': id,
    'title': title,
    'bpm': bpm,
    'key_name': keyName,
    'tracks': tracks
        .map((item) => item.toMap(includeLocalPath: includeLocalPaths))
        .toList(),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    if (includeLocalPaths) 'mixdown_path': mixdownPath,
  };

  factory RecordingStudioProject.fromMap(Map<String, dynamic> map) {
    return RecordingStudioProject(
      id: map['id'] as String? ?? 'recording_project',
      title: (map['title'] as String? ?? 'Untitled Project').trim(),
      bpm: ((map['bpm'] as num?)?.toInt() ?? 90).clamp(40, 240).toInt(),
      keyName: (map['key_name'] as String? ?? 'C').trim(),
      tracks: (map['tracks'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (item) =>
                RecordingStudioTrack.fromMap(Map<String, dynamic>.from(item)),
          )
          .toList(),
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
      mixdownPath: map['mixdown_path'] as String?,
    );
  }
}

class RecordingStudioActionResult {
  const RecordingStudioActionResult({
    required this.success,
    required this.message,
    this.filePath,
  });

  final bool success;
  final String message;
  final String? filePath;
}
