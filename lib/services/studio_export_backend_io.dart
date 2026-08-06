import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';
import 'package:path_provider/path_provider.dart';

import '../models/recording_studio.dart';
import '../models/studio_export.dart';

Future<Directory> _exportDirectory() async {
  final documents = await getApplicationDocumentsDirectory();
  final directory = Directory(
    '${documents.path}${Platform.pathSeparator}HS MUSIC Exports',
  );
  if (!await directory.exists()) await directory.create(recursive: true);
  return directory;
}

Future<bool> studioExportFileExists(String path) async {
  if (path.trim().isEmpty) return false;
  return File(path).exists();
}

Future<void> deleteStudioExportFile(String path) async {
  if (path.trim().isEmpty) return;
  final file = File(path);
  if (await file.exists()) await file.delete();
}

Future<StudioExportFileData?> createWavStudioExport(
  String sourcePath,
  String projectTitle,
) async {
  final source = File(sourcePath);
  if (!await source.exists()) return null;
  final directory = await _exportDirectory();
  final fileName = '${_safeName(projectTitle)}_${_stamp()}.wav';
  final output = await source.copy(
    '${directory.path}${Platform.pathSeparator}$fileName',
  );
  return StudioExportFileData(
    path: output.path,
    fileName: fileName,
    sizeBytes: await output.length(),
  );
}

Future<StudioExportFileData?> createMp3StudioExport(
  String sourcePath,
  String projectTitle,
) async {
  final source = File(sourcePath);
  if (!await source.exists()) return null;
  final directory = await _exportDirectory();
  final fileName = '${_safeName(projectTitle)}_${_stamp()}.mp3';
  final output = File('${directory.path}${Platform.pathSeparator}$fileName');
  if (await output.exists()) await output.delete();
  final session = await FFmpegKit.executeWithArguments([
    '-y',
    '-i',
    source.path,
    '-vn',
    '-codec:a',
    'libmp3lame',
    '-b:a',
    '256k',
    '-ar',
    '44100',
    output.path,
  ]);
  final returnCode = await session.getReturnCode();
  if (!ReturnCode.isSuccess(returnCode) || !await output.exists()) {
    if (await output.exists()) await output.delete();
    return null;
  }
  return StudioExportFileData(
    path: output.path,
    fileName: fileName,
    sizeBytes: await output.length(),
  );
}

Future<StudioExportFileData?> createStudioProjectBundle(
  RecordingStudioProject project,
) async {
  if (project.tracks.isEmpty) return null;
  final temporaryRoot = await getTemporaryDirectory();
  final bundleId = '${project.id}_${DateTime.now().microsecondsSinceEpoch}';
  final sourceDirectory = Directory(
    '${temporaryRoot.path}${Platform.pathSeparator}hs_music_bundle_$bundleId',
  );
  final trackDirectory = Directory(
    '${sourceDirectory.path}${Platform.pathSeparator}tracks',
  );
  await trackDirectory.create(recursive: true);
  final exportDirectory = await _exportDirectory();
  final fileName = '${_safeName(project.title)}_${_stamp()}.hsmusic.zip';
  final outputPath =
      '${exportDirectory.path}${Platform.pathSeparator}$fileName';

  try {
    final manifestTracks = <Map<String, dynamic>>[];
    var trackNumber = 1;
    for (final track in project.tracks) {
      final source = File(track.filePath);
      if (!await source.exists()) continue;
      final bundledName =
          '${trackNumber.toString().padLeft(2, '0')}_${_safeName(track.name)}.wav';
      final relativePath = 'tracks/$bundledName';
      await source.copy(
        '${trackDirectory.path}${Platform.pathSeparator}$bundledName',
      );
      manifestTracks.add({
        ...track.toMap(includeLocalPath: false),
        'bundle_file': relativePath,
      });
      trackNumber++;
    }
    if (manifestTracks.isEmpty) return null;

    final manifest = {
      'format': 'hs_music_project',
      'format_version': 1,
      'app_version': '1.20.0',
      'saved_at': DateTime.now().toUtc().toIso8601String(),
      'project': {
        ...project.toMap(includeLocalPaths: false),
        'tracks': manifestTracks,
      },
    };
    await File(
      '${sourceDirectory.path}${Platform.pathSeparator}project.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(manifest));
    await File(
      '${sourceDirectory.path}${Platform.pathSeparator}README.txt',
    ).writeAsString(
      'HS MUSIC AI project bundle\n'
      'Contains project.json and the original PCM WAV tracks.\n'
      'Keep this file safe for future project restore support.\n',
    );
    final mixdownPath = project.mixdownPath;
    if (mixdownPath != null) {
      final mixdown = File(mixdownPath);
      if (await mixdown.exists()) {
        await mixdown.copy(
          '${sourceDirectory.path}${Platform.pathSeparator}mixdown.wav',
        );
      }
    }

    final encoder = ZipFileEncoder();
    await encoder.zipDirectory(sourceDirectory, filename: outputPath);
    final output = File(outputPath);
    if (!await output.exists()) return null;
    return StudioExportFileData(
      path: output.path,
      fileName: fileName,
      sizeBytes: await output.length(),
    );
  } finally {
    if (await sourceDirectory.exists()) {
      await sourceDirectory.delete(recursive: true);
    }
  }
}

String _safeName(String value) {
  final cleaned = value
      .trim()
      .replaceAll(RegExp('[^A-Za-z0-9_-]+'), '_')
      .replaceAll(RegExp('_+'), '_')
      .replaceAll(RegExp('^_|_\$'), '');
  return cleaned.isEmpty ? 'HS_MUSIC_PROJECT' : cleaned.toUpperCase();
}

String _stamp() {
  final now = DateTime.now();
  return '${now.year}'
      '${now.month.toString().padLeft(2, '0')}'
      '${now.day.toString().padLeft(2, '0')}_'
      '${now.hour.toString().padLeft(2, '0')}'
      '${now.minute.toString().padLeft(2, '0')}'
      '${now.second.toString().padLeft(2, '0')}_'
      '${now.millisecond.toString().padLeft(3, '0')}';
}
