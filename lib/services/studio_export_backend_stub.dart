import '../models/recording_studio.dart';
import '../models/studio_export.dart';

Future<bool> studioExportFileExists(String path) async => false;

Future<void> deleteStudioExportFile(String path) async {}

Future<StudioExportFileData?> createWavStudioExport(
  String sourcePath,
  String projectTitle,
) async => null;

Future<StudioExportFileData?> createMp3StudioExport(
  String sourcePath,
  String projectTitle,
) async => null;

Future<StudioExportFileData?> createStudioProjectBundle(
  RecordingStudioProject project,
) async => null;
