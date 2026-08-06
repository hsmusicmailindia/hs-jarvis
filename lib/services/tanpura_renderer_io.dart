import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/tanpura_settings.dart';

Future<String?> renderTanpuraLoop(TanpuraSettings settings) {
  return Isolate.run(() => _render(settings));
}

Future<String?> _render(TanpuraSettings settings) async {
  const sampleRate = 22050;
  const seconds = 24;
  final sampleCount = sampleRate * seconds;
  final mix = Float64List(sampleCount);
  final root = settings.rootFrequency;
  final companion = switch (settings.pattern) {
    TanpuraPattern.saPa => root * 1.5,
    TanpuraPattern.saMa => root * 4 / 3,
    TanpuraPattern.saOnly => root,
  };
  final sequence = [companion, root * 2, root * 2, root];
  final gap = 60.0 / settings.tempo;
  final seed = _seed(settings.audioKey);
  var pluck = 0;

  for (var start = -4.0; start < seconds; start += gap) {
    final frequency = sequence[pluck % sequence.length];
    _addTanpuraString(
      mix,
      sampleRate,
      start,
      frequency,
      pluck % 4 == 0 ? 0.34 : 0.29,
      seed + pluck * 67,
    );
    pluck++;
  }

  var peak = 0.01;
  for (final value in mix) {
    peak = math.max(peak, value.abs());
  }
  final gain = (0.86 / peak).clamp(0.7, 3.0).toDouble();
  final dataSize = sampleCount * 2;
  final bytes = Uint8List(44 + dataSize);
  final data = ByteData.sublistView(bytes);
  _writeHeader(bytes, data, dataSize, sampleRate);
  for (var index = 0; index < sampleCount; index++) {
    final time = index / sampleRate;
    final edgeFade = math.min(
      (time / 0.08).clamp(0.0, 1.0),
      ((seconds - time) / 0.08).clamp(0.0, 1.0),
    );
    final value = (mix[index] * gain * edgeFade).clamp(-1.0, 1.0);
    data.setInt16(44 + index * 2, (value * 32767).round(), Endian.little);
  }

  final directory = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}hs_music_tanpura',
  );
  await directory.create(recursive: true);
  final file = File(
    '${directory.path}${Platform.pathSeparator}tanpura_${settings.audioKey}.wav',
  );
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

void _addTanpuraString(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double frequency,
  double amplitude,
  int seed,
) {
  final rawStart = (startSeconds * sampleRate).round();
  final firstSample = math.max(0, rawStart);
  final skippedSamples = math.max(0, -rawStart);
  final available = mix.length - firstSample;
  final duration = math.min(
    (5.2 * sampleRate).round() - skippedSamples,
    available,
  );
  if (duration <= 0) return;

  var noiseState = seed & 0x7fffffff;
  var jawariNoise = 0.0;
  for (var outputIndex = 0; outputIndex < duration; outputIndex++) {
    final noteIndex = outputIndex + skippedSamples;
    final time = noteIndex / sampleRate;
    final phase = 2 * math.pi * frequency * time;
    final envelope =
        (1 - math.exp(-time * 170)) *
        (0.82 * math.exp(-time * 0.72) + 0.18 * math.exp(-time * 0.18));
    noiseState = _nextNoise(noiseState);
    jawariNoise = jawariNoise * 0.82 + _noise(noiseState) * 0.18;
    final shimmer = 1 + math.sin(2 * math.pi * 0.43 * time) * 0.018;
    final tone =
        math.sin(phase) +
        math.sin(phase * 2.003) * 0.56 +
        math.sin(phase * 3.009) * 0.34 +
        math.sin(phase * 4.018) * 0.21 +
        math.sin(phase * 5.031) * 0.12 +
        math.sin(phase * 6.047) * 0.07;
    final bridgeBuzz = jawariNoise * math.exp(-time * 12) * 0.085;
    mix[firstSample + outputIndex] +=
        (tone * 0.43 * shimmer + bridgeBuzz) * envelope * amplitude;
  }
}

int _nextNoise(int state) {
  return (1664525 * (state & 0x7fffffff) + 1013904223) & 0x7fffffff;
}

double _noise(int state) => state / 0x7fffffff * 2 - 1;

int _seed(String value) {
  var result = 2166136261;
  for (final code in value.codeUnits) {
    result = ((result ^ code) * 16777619) & 0x7fffffff;
  }
  return result;
}

void _writeHeader(
  Uint8List bytes,
  ByteData data,
  int dataSize,
  int sampleRate,
) {
  _ascii(bytes, 0, 'RIFF');
  data.setUint32(4, 36 + dataSize, Endian.little);
  _ascii(bytes, 8, 'WAVE');
  _ascii(bytes, 12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  _ascii(bytes, 36, 'data');
  data.setUint32(40, dataSize, Endian.little);
}

void _ascii(Uint8List bytes, int offset, String value) {
  for (var index = 0; index < value.length; index++) {
    bytes[offset + index] = value.codeUnitAt(index);
  }
}
