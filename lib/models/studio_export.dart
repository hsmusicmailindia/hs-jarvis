enum StudioExportFormat { wav, mp3, projectBundle }

extension StudioExportFormatData on StudioExportFormat {
  String get label => switch (this) {
    StudioExportFormat.wav => 'WAV',
    StudioExportFormat.mp3 => 'MP3',
    StudioExportFormat.projectBundle => 'HS Project',
  };

  String get description => switch (this) {
    StudioExportFormat.wav => 'Lossless studio master',
    StudioExportFormat.mp3 => 'High-quality 256 kbps audio',
    StudioExportFormat.projectBundle => 'Project metadata and every WAV track',
  };

  String get mimeType => switch (this) {
    StudioExportFormat.wav => 'audio/wav',
    StudioExportFormat.mp3 => 'audio/mpeg',
    StudioExportFormat.projectBundle => 'application/zip',
  };
}

class StudioExportFileData {
  const StudioExportFileData({
    required this.path,
    required this.fileName,
    required this.sizeBytes,
  });

  final String path;
  final String fileName;
  final int sizeBytes;
}

class StudioExportRecord {
  const StudioExportRecord({
    required this.id,
    required this.projectId,
    required this.projectTitle,
    required this.format,
    required this.filePath,
    required this.fileName,
    required this.sizeBytes,
    required this.createdAt,
  });

  final String id;
  final String projectId;
  final String projectTitle;
  final StudioExportFormat format;
  final String filePath;
  final String fileName;
  final int sizeBytes;
  final DateTime createdAt;

  String get sizeLabel {
    if (sizeBytes >= 1048576) {
      return '${(sizeBytes / 1048576).toStringAsFixed(1)} MB';
    }
    if (sizeBytes >= 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$sizeBytes B';
  }

  Map<String, dynamic> toMap({bool includeLocalPath = true}) => {
    'id': id,
    'project_id': projectId,
    'project_title': projectTitle,
    'format': format.name,
    if (includeLocalPath) 'file_path': filePath,
    'file_name': fileName,
    'size_bytes': sizeBytes,
    'created_at': createdAt.toIso8601String(),
  };

  factory StudioExportRecord.fromMap(Map<String, dynamic> map) {
    final rawFormat = map['format'] as String? ?? '';
    return StudioExportRecord(
      id: map['id'] as String? ?? 'export',
      projectId: map['project_id'] as String? ?? '',
      projectTitle: (map['project_title'] as String? ?? 'Music Project').trim(),
      format: StudioExportFormat.values.firstWhere(
        (item) => item.name == rawFormat,
        orElse: () => StudioExportFormat.wav,
      ),
      filePath: map['file_path'] as String? ?? '',
      fileName: (map['file_name'] as String? ?? 'hs_music_export').trim(),
      sizeBytes: ((map['size_bytes'] as num?)?.toInt() ?? 0)
          .clamp(0, 2147483647)
          .toInt(),
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class StudioExportActionResult {
  const StudioExportActionResult({
    required this.success,
    required this.message,
    this.record,
  });

  final bool success;
  final String message;
  final StudioExportRecord? record;
}
