import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/recording_studio.dart';
import '../models/studio_export.dart';
import 'recording_studio_service.dart';
import 'studio_export_backend.dart';

class StudioExportService extends ChangeNotifier {
  StudioExportService({
    required RecordingStudioService recordingStudioService,
    DateTime Function()? nowProvider,
  }) : _recordingStudioService = recordingStudioService,
       _nowProvider = nowProvider ?? DateTime.now;

  static const _storageKey = 'hs_music_studio_exports_v1';
  static const _maxHistory = 30;

  final RecordingStudioService _recordingStudioService;
  final DateTime Function() _nowProvider;
  final List<StudioExportRecord> _exports = [];
  bool _loaded = false;
  bool _busy = false;
  StudioExportFormat? _busyFormat;
  StudioExportFormat _preferredFormat = StudioExportFormat.mp3;
  int _dataRevision = 0;

  bool get isLoaded => _loaded;
  bool get isBusy => _busy;
  StudioExportFormat? get busyFormat => _busyFormat;
  StudioExportFormat get preferredFormat => _preferredFormat;
  int get dataRevision => _dataRevision;
  List<StudioExportRecord> get exports => List.unmodifiable(_exports);
  StudioExportRecord? get latestExport =>
      _exports.isEmpty ? null : _exports.first;

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        final rawPreferred = map['preferred_format'] as String? ?? '';
        _preferredFormat = StudioExportFormat.values.firstWhere(
          (item) => item.name == rawPreferred,
          orElse: () => StudioExportFormat.mp3,
        );
        final records = (map['exports'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) =>
                  StudioExportRecord.fromMap(Map<String, dynamic>.from(item)),
            );
        for (final record in records.take(_maxHistory)) {
          if (await studioExportFileExists(record.filePath)) {
            _exports.add(record);
          }
        }
      } catch (_) {
        _exports.clear();
        _preferredFormat = StudioExportFormat.mp3;
      }
    }
    _sort();
    _loaded = true;
    notifyListeners();
  }

  Future<void> setPreferredFormat(StudioExportFormat format) async {
    _preferredFormat = format;
    await _commit();
  }

  Future<StudioExportActionResult> exportWav() =>
      _exportAudio(StudioExportFormat.wav);

  Future<StudioExportActionResult> exportMp3() =>
      _exportAudio(StudioExportFormat.mp3);

  Future<StudioExportActionResult> _exportAudio(
    StudioExportFormat format,
  ) async {
    if (_busy) {
      return const StudioExportActionResult(
        success: false,
        message: 'Another export is already running.',
      );
    }
    var project = _recordingStudioService.activeProject;
    if (project == null || project.tracks.isEmpty) {
      return const StudioExportActionResult(
        success: false,
        message: 'Open a recording project with at least one track first.',
      );
    }
    _setBusy(true, format);
    try {
      if (project.mixdownPath == null) {
        final mixResult = await _recordingStudioService.createMixdown();
        if (!mixResult.success) {
          return StudioExportActionResult(
            success: false,
            message: mixResult.message,
          );
        }
        project = _recordingStudioService.activeProject;
      }
      final sourcePath = project?.mixdownPath;
      if (project == null || sourcePath == null) {
        return const StudioExportActionResult(
          success: false,
          message: 'Create a mixdown before exporting this project.',
        );
      }
      final file = format == StudioExportFormat.wav
          ? await createWavStudioExport(sourcePath, project.title)
          : await createMp3StudioExport(sourcePath, project.title);
      if (file == null) {
        return StudioExportActionResult(
          success: false,
          message: format == StudioExportFormat.mp3
              ? 'MP3 encoding could not finish on this device.'
              : 'WAV export could not be created.',
        );
      }
      final record = await _addRecord(project, format, file);
      return StudioExportActionResult(
        success: true,
        message: format == StudioExportFormat.wav
            ? 'Lossless WAV master saved.'
            : 'High-quality 256 kbps MP3 saved.',
        record: record,
      );
    } catch (_) {
      return StudioExportActionResult(
        success: false,
        message: '${format.label} export failed. Please try again.',
      );
    } finally {
      _setBusy(false, null);
    }
  }

  Future<StudioExportActionResult> saveProjectBundle() async {
    if (_busy) {
      return const StudioExportActionResult(
        success: false,
        message: 'Another export is already running.',
      );
    }
    final project = _recordingStudioService.activeProject;
    if (project == null || project.tracks.isEmpty) {
      return const StudioExportActionResult(
        success: false,
        message: 'Open a recording project with at least one track first.',
      );
    }
    _setBusy(true, StudioExportFormat.projectBundle);
    try {
      final file = await createStudioProjectBundle(project);
      if (file == null) {
        return const StudioExportActionResult(
          success: false,
          message: 'The complete project bundle could not be saved.',
        );
      }
      final record = await _addRecord(
        project,
        StudioExportFormat.projectBundle,
        file,
      );
      return StudioExportActionResult(
        success: true,
        message: 'Project saved with its metadata and original WAV tracks.',
        record: record,
      );
    } catch (_) {
      return const StudioExportActionResult(
        success: false,
        message: 'The complete project bundle could not be saved.',
      );
    } finally {
      _setBusy(false, null);
    }
  }

  Future<StudioExportActionResult> shareExport(
    StudioExportRecord record, {
    Rect? sharePositionOrigin,
  }) async {
    if (!await studioExportFileExists(record.filePath)) {
      _exports.removeWhere((item) => item.id == record.id);
      await _commit();
      return const StudioExportActionResult(
        success: false,
        message: 'This exported file is no longer available on the device.',
      );
    }
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          title: 'Share from HS MUSIC AI',
          subject: '${record.projectTitle} • ${record.format.label}',
          text: 'Created with HS MUSIC AI • ${record.projectTitle}',
          files: [
            XFile(
              record.filePath,
              mimeType: record.format.mimeType,
              name: record.fileName,
            ),
          ],
          fileNameOverrides: [record.fileName],
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
      if (result.status == ShareResultStatus.dismissed) {
        return StudioExportActionResult(
          success: true,
          message: 'Share sheet closed. The export remains saved.',
          record: record,
        );
      }
      return StudioExportActionResult(
        success: true,
        message: 'Share sheet opened for ${record.fileName}.',
        record: record,
      );
    } catch (_) {
      return StudioExportActionResult(
        success: false,
        message: 'Could not open the phone share sheet.',
        record: record,
      );
    }
  }

  Future<void> deleteExport(String exportId) async {
    StudioExportRecord? record;
    for (final item in _exports) {
      if (item.id == exportId) {
        record = item;
        break;
      }
    }
    if (record == null) return;
    await deleteStudioExportFile(record.filePath);
    _exports.removeWhere((item) => item.id == exportId);
    await _commit();
  }

  Map<String, dynamic> exportForSync() => {
    'preferred_format': _preferredFormat.name,
    'completed_export_count': _exports.length,
    'latest_export': _exports.isEmpty
        ? null
        : _exports.first.toMap(includeLocalPath: false),
    'export_files': 'device_only',
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    final rawPreferred = map['preferred_format'] as String? ?? '';
    _preferredFormat = StudioExportFormat.values.firstWhere(
      (item) => item.name == rawPreferred,
      orElse: () => _preferredFormat,
    );
    await _commit();
  }

  Future<StudioExportRecord> _addRecord(
    RecordingStudioProject project,
    StudioExportFormat format,
    StudioExportFileData file,
  ) async {
    final now = _nowProvider();
    final record = StudioExportRecord(
      id: 'export_${now.microsecondsSinceEpoch}',
      projectId: project.id,
      projectTitle: project.title,
      format: format,
      filePath: file.path,
      fileName: file.fileName,
      sizeBytes: file.sizeBytes,
      createdAt: now,
    );
    _exports.insert(0, record);
    while (_exports.length > _maxHistory) {
      final removed = _exports.removeLast();
      await deleteStudioExportFile(removed.filePath);
    }
    _preferredFormat = format;
    await _commit();
    return record;
  }

  Future<void> _commit() async {
    _sort();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode({
        'preferred_format': _preferredFormat.name,
        'exports': _exports.map((item) => item.toMap()).toList(),
      }),
    );
    _dataRevision++;
    notifyListeners();
  }

  void _setBusy(bool value, StudioExportFormat? format) {
    _busy = value;
    _busyFormat = format;
    notifyListeners();
  }

  void _sort() {
    _exports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}
