import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../models/recording_studio.dart';

const _mixSampleRate = 44100;

Future<Directory> _projectDirectory(String projectId) async {
  final documents = await getApplicationDocumentsDirectory();
  final safeId = projectId.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');
  final directory = Directory(
    '${documents.path}${Platform.pathSeparator}hs_music_recordings'
    '${Platform.pathSeparator}$safeId',
  );
  if (!await directory.exists()) await directory.create(recursive: true);
  return directory;
}

Future<String?> createRecordingPath(String projectId, String trackId) async {
  final directory = await _projectDirectory(projectId);
  final safeId = trackId.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');
  return '${directory.path}${Platform.pathSeparator}$safeId.wav';
}

Future<bool> recordingFileExists(String path) async {
  if (path.trim().isEmpty) return false;
  return File(path).exists();
}

Future<int> readWavDurationMs(String path) async {
  final pcm = await _readWav(path);
  if (pcm == null || pcm.sampleRate <= 0 || pcm.channels <= 0) return 0;
  final bytesPerFrame = pcm.channels * 2;
  final frames = pcm.data.length ~/ bytesPerFrame;
  return ((frames / pcm.sampleRate) * 1000).round();
}

Future<void> deleteRecordingFile(String path) async {
  if (path.trim().isEmpty) return;
  final file = File(path);
  if (await file.exists()) await file.delete();
}

Future<String?> renderRecordingMixdown(RecordingStudioProject project) async {
  final hasSolo = project.tracks.any((item) => item.solo);
  final activeTracks = project.tracks
      .where((item) => !item.muted && (!hasSolo || item.solo))
      .toList();
  if (activeTracks.isEmpty || project.durationMs <= 0) return null;

  final sources = <_MixSource>[];
  for (final track in activeTracks) {
    final pcm = await _readWav(track.filePath);
    if (pcm == null ||
        pcm.bitsPerSample != 16 ||
        pcm.sampleRate != _mixSampleRate ||
        pcm.channels < 1 ||
        pcm.channels > 2) {
      continue;
    }
    sources.add(_MixSource(track: track, pcm: pcm));
  }
  if (sources.isEmpty) return null;

  final directory = await _projectDirectory(project.id);
  final path =
      '${directory.path}${Platform.pathSeparator}'
      'mixdown_${DateTime.now().millisecondsSinceEpoch}.wav';
  final output = File(path);
  final writer = await output.open(mode: FileMode.write);
  final totalFrames = ((project.durationMs / 1000) * _mixSampleRate).ceil();
  final dataBytes = totalFrames * 4;

  try {
    await writer.writeFrom(_wavHeader(dataBytes));
    const chunkFrames = 4096;
    var frameStart = 0;
    while (frameStart < totalFrames) {
      final frameCount = math.min(chunkFrames, totalFrames - frameStart);
      final bytes = Uint8List(frameCount * 4);
      final view = ByteData.sublistView(bytes);
      for (var localFrame = 0; localFrame < frameCount; localFrame++) {
        final outputFrame = frameStart + localFrame;
        var left = 0.0;
        var right = 0.0;
        for (final source in sources) {
          final value = source.sampleAt(outputFrame);
          if (value == null) continue;
          final pan = source.track.pan;
          final volume = source.track.volume;
          final leftGain = volume * (pan > 0 ? 1 - pan : 1);
          final rightGain = volume * (pan < 0 ? 1 + pan : 1);
          left += value * leftGain;
          right += value * rightGain;
        }
        final leftSample = left.round().clamp(-32768, 32767).toInt();
        final rightSample = right.round().clamp(-32768, 32767).toInt();
        final byteOffset = localFrame * 4;
        view.setInt16(byteOffset, leftSample, Endian.little);
        view.setInt16(byteOffset + 2, rightSample, Endian.little);
      }
      await writer.writeFrom(bytes);
      frameStart += frameCount;
    }
  } finally {
    await writer.close();
  }
  return path;
}

Uint8List _wavHeader(int dataBytes) {
  final bytes = Uint8List(44);
  final view = ByteData.sublistView(bytes);
  void textAt(int offset, String value) {
    final encoded = ascii.encode(value);
    bytes.setRange(offset, offset + encoded.length, encoded);
  }

  textAt(0, 'RIFF');
  view.setUint32(4, 36 + dataBytes, Endian.little);
  textAt(8, 'WAVE');
  textAt(12, 'fmt ');
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little);
  view.setUint16(22, 2, Endian.little);
  view.setUint32(24, _mixSampleRate, Endian.little);
  view.setUint32(28, _mixSampleRate * 4, Endian.little);
  view.setUint16(32, 4, Endian.little);
  view.setUint16(34, 16, Endian.little);
  textAt(36, 'data');
  view.setUint32(40, dataBytes, Endian.little);
  return bytes;
}

Future<_WavPcm?> _readWav(String path) async {
  if (path.trim().isEmpty) return null;
  final file = File(path);
  if (!await file.exists()) return null;
  final bytes = await file.readAsBytes();
  if (bytes.length < 44) return null;
  final view = ByteData.sublistView(bytes);
  if (_text(bytes, 0, 4) != 'RIFF' || _text(bytes, 8, 4) != 'WAVE') {
    return null;
  }

  var offset = 12;
  int? sampleRate;
  int? channels;
  int? bitsPerSample;
  Uint8List? data;
  while (offset + 8 <= bytes.length) {
    final chunkName = _text(bytes, offset, 4);
    final chunkLength = view.getUint32(offset + 4, Endian.little);
    final chunkStart = offset + 8;
    final chunkEnd = math.min(chunkStart + chunkLength, bytes.length);
    if (chunkName == 'fmt ' && chunkLength >= 16 && chunkEnd <= bytes.length) {
      final audioFormat = view.getUint16(chunkStart, Endian.little);
      if (audioFormat != 1) return null;
      channels = view.getUint16(chunkStart + 2, Endian.little);
      sampleRate = view.getUint32(chunkStart + 4, Endian.little);
      bitsPerSample = view.getUint16(chunkStart + 14, Endian.little);
    } else if (chunkName == 'data') {
      data = Uint8List.sublistView(bytes, chunkStart, chunkEnd);
    }
    offset = chunkStart + chunkLength + (chunkLength.isOdd ? 1 : 0);
  }
  if (sampleRate == null ||
      channels == null ||
      bitsPerSample == null ||
      data == null) {
    return null;
  }
  return _WavPcm(
    sampleRate: sampleRate,
    channels: channels,
    bitsPerSample: bitsPerSample,
    data: data,
  );
}

String _text(Uint8List bytes, int offset, int length) {
  if (offset < 0 || offset + length > bytes.length) return '';
  return ascii.decode(bytes.sublist(offset, offset + length));
}

class _WavPcm {
  const _WavPcm({
    required this.sampleRate,
    required this.channels,
    required this.bitsPerSample,
    required this.data,
  });

  final int sampleRate;
  final int channels;
  final int bitsPerSample;
  final Uint8List data;
}

class _MixSource {
  const _MixSource({required this.track, required this.pcm});

  final RecordingStudioTrack track;
  final _WavPcm pcm;

  double? sampleAt(int outputFrame) {
    final offsetFrames = ((track.offsetMs / 1000) * _mixSampleRate).round();
    var sourceFrame = outputFrame - offsetFrames;
    if (sourceFrame < 0) return null;
    final frameCount = pcm.data.length ~/ (pcm.channels * 2);
    if (frameCount == 0) return null;
    if (sourceFrame >= frameCount) {
      if (!track.loopEnabled) return null;
      sourceFrame %= frameCount;
    }
    final view = ByteData.sublistView(pcm.data);
    final byteOffset = sourceFrame * pcm.channels * 2;
    final left = view.getInt16(byteOffset, Endian.little);
    if (pcm.channels == 1) return left.toDouble();
    final right = view.getInt16(byteOffset + 2, Endian.little);
    return (left + right) / 2;
  }
}
