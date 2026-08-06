import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/rhythm_settings.dart';

Future<String?> renderRhythmLoop(RhythmSettings settings) {
  return Isolate.run(() => _render(settings));
}

Future<String?> _render(RhythmSettings settings) async {
  const sampleRate = 22050;
  const cycles = 4;
  final beatSeconds = 60.0 / settings.bpm;
  final totalSeconds = beatSeconds * settings.taal.matras * cycles;
  final sampleCount = (sampleRate * totalSeconds).round();
  final mix = Float64List(sampleCount);
  final seed = _seed(settings.audioKey);

  for (var cycle = 0; cycle < cycles; cycle++) {
    for (var beat = 0; beat < settings.taal.matras; beat++) {
      final startSeconds = (cycle * settings.taal.matras + beat) * beatSeconds;
      final bol = settings.taal.bols[beat];
      if (settings.soundMode != RhythmSoundMode.metronome) {
        _addTablaBol(
          mix,
          sampleRate,
          startSeconds,
          bol,
          seed + cycle * 193 + beat * 47,
        );
      }
      if (settings.soundMode != RhythmSoundMode.tabla) {
        final accent = beat == 0 || settings.taal.isVibhagStart(beat);
        _addClick(
          mix,
          sampleRate,
          startSeconds,
          accent: accent,
          seed: seed + beat * 29,
        );
      }
    }
  }

  var peak = 0.01;
  for (final value in mix) {
    peak = math.max(peak, value.abs());
  }
  final gain = (0.88 / peak).clamp(0.35, 2.8).toDouble();
  final dataSize = sampleCount * 2;
  final bytes = Uint8List(44 + dataSize);
  final data = ByteData.sublistView(bytes);
  _writeHeader(bytes, data, dataSize, sampleRate);
  for (var index = 0; index < sampleCount; index++) {
    final value = (mix[index] * gain).clamp(-1.0, 1.0);
    data.setInt16(44 + index * 2, (value * 32767).round(), Endian.little);
  }

  final directory = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}hs_music_rhythm',
  );
  await directory.create(recursive: true);
  final file = File(
    '${directory.path}${Platform.pathSeparator}rhythm_${settings.audioKey}.wav',
  );
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

void _addTablaBol(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  String bol,
  int seed,
) {
  final normalized = bol.toLowerCase();
  final hasBayan =
      normalized.contains('dha') ||
      normalized.contains('dhin') ||
      normalized == 'ge' ||
      normalized == 'dhi';
  final muted =
      normalized == 'ka' ||
      normalized == 'kat' ||
      normalized == 'ta' ||
      normalized == 'ti';

  if (hasBayan) {
    _addBayan(mix, sampleRate, startSeconds, seed, soft: normalized == 'dhi');
  }
  if (normalized != 'ge') {
    final frequency = switch (normalized) {
      'tin' || 'tu' => 390.0,
      'na' => 335.0,
      'tirakita' => 300.0,
      _ => 275.0,
    };
    _addDayan(
      mix,
      sampleRate,
      startSeconds,
      seed + 71,
      frequency: frequency,
      muted: muted,
    );
  }

  if (normalized == 'tirakita' || normalized == 'dhaage') {
    _addDayan(
      mix,
      sampleRate,
      startSeconds + 0.075,
      seed + 109,
      frequency: 320,
      muted: true,
    );
    _addDayan(
      mix,
      sampleRate,
      startSeconds + 0.145,
      seed + 137,
      frequency: 285,
      muted: true,
    );
  }
}

void _addBayan(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  int seed, {
  required bool soft,
}) {
  final length = (sampleRate * 0.72).round();
  var noiseState = seed & 0x7fffffff;
  var filteredNoise = 0.0;
  var phase = 0.0;
  for (var index = 0; index < length; index++) {
    final time = index / sampleRate;
    final frequency = 62 + 72 * math.exp(-time * 17);
    phase += 2 * math.pi * frequency / sampleRate;
    final envelope = math.exp(-time * (soft ? 7.4 : 5.6));
    noiseState = _nextNoise(noiseState);
    filteredNoise = filteredNoise * 0.72 + _noise(noiseState) * 0.28;
    final attack = filteredNoise * math.exp(-time * 55) * 0.17;
    final body =
        math.sin(phase) * 0.78 +
        math.sin(phase * 1.98) * 0.19 +
        math.sin(phase * 3.03) * 0.07;
    _addCircular(
      mix,
      ((startSeconds * sampleRate).round() + index),
      (body * envelope + attack) * (soft ? 0.48 : 0.68),
    );
  }
}

void _addDayan(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  int seed, {
  required double frequency,
  required bool muted,
}) {
  final duration = muted ? 0.19 : 0.48;
  final length = (sampleRate * duration).round();
  var noiseState = seed & 0x7fffffff;
  var phase = 0.0;
  for (var index = 0; index < length; index++) {
    final time = index / sampleRate;
    phase +=
        2 *
        math.pi *
        (frequency * (1 + 0.025 * math.exp(-time * 25))) /
        sampleRate;
    final envelope = math.exp(-time * (muted ? 22 : 10.5));
    noiseState = _nextNoise(noiseState);
    final attack = _noise(noiseState) * math.exp(-time * 72) * 0.24;
    final ring =
        math.sin(phase) * 0.57 +
        math.sin(phase * 1.51) * 0.22 +
        math.sin(phase * 2.04) * 0.16 +
        math.sin(phase * 3.12) * 0.08;
    _addCircular(
      mix,
      ((startSeconds * sampleRate).round() + index),
      (ring * envelope + attack) * (muted ? 0.46 : 0.58),
    );
  }
}

void _addClick(
  Float64List mix,
  int sampleRate,
  double startSeconds, {
  required bool accent,
  required int seed,
}) {
  final length = (sampleRate * 0.075).round();
  var noiseState = seed & 0x7fffffff;
  final frequency = accent ? 1320.0 : 930.0;
  for (var index = 0; index < length; index++) {
    final time = index / sampleRate;
    noiseState = _nextNoise(noiseState);
    final envelope = math.exp(-time * 58);
    final value =
        (math.sin(2 * math.pi * frequency * time) * 0.7 +
            _noise(noiseState) * 0.3) *
        envelope *
        (accent ? 0.48 : 0.31);
    _addCircular(mix, ((startSeconds * sampleRate).round() + index), value);
  }
}

void _addCircular(Float64List mix, int index, double value) {
  mix[index % mix.length] += value;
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
