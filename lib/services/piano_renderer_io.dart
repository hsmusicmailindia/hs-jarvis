import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

Future<String?> renderPianoAudio(
  List<int> midiNotes, {
  required bool simultaneous,
  required int bpm,
  required String cacheKey,
}) {
  final safeNotes = List<int>.from(midiNotes);
  return Isolate.run(
    () => _render(
      safeNotes,
      simultaneous: simultaneous,
      bpm: bpm,
      cacheKey: cacheKey,
    ),
  );
}

Future<String?> _render(
  List<int> midiNotes, {
  required bool simultaneous,
  required int bpm,
  required String cacheKey,
}) async {
  if (midiNotes.isEmpty) return null;
  final directory = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}hs_music_piano',
  );
  await directory.create(recursive: true);
  final safeKey = cacheKey.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_');
  final file = File(
    '${directory.path}${Platform.pathSeparator}piano_$safeKey.wav',
  );
  if (await file.exists() && await file.length() > 44) return file.path;

  const sampleRate = 22050;
  final spacing = simultaneous ? 0.0 : 60.0 / bpm;
  final totalSeconds = (simultaneous
      ? 2.5
      : spacing * (midiNotes.length - 1) + 2.2);
  final sampleCount = (sampleRate * totalSeconds).ceil();
  final mix = Float64List(sampleCount);
  final seed = _seed('$cacheKey-$bpm-${midiNotes.join('-')}');

  for (var index = 0; index < midiNotes.length; index++) {
    final start = simultaneous ? 0.0 : spacing * index;
    _addPianoNote(
      mix,
      sampleRate,
      start,
      midiNotes[index],
      seed + index * 97,
      amplitude: simultaneous ? 0.42 : 0.58,
    );
  }

  var peak = 0.01;
  for (final value in mix) {
    peak = math.max(peak, value.abs());
  }
  final gain = (0.88 / peak).clamp(0.3, 2.4).toDouble();
  final dataSize = sampleCount * 2;
  final bytes = Uint8List(44 + dataSize);
  final data = ByteData.sublistView(bytes);
  _writeHeader(bytes, data, dataSize, sampleRate);
  for (var index = 0; index < sampleCount; index++) {
    final time = index / sampleRate;
    final fadeOut = ((totalSeconds - time) / 0.06).clamp(0.0, 1.0);
    final value = (mix[index] * gain * fadeOut).clamp(-1.0, 1.0);
    data.setInt16(44 + index * 2, (value * 32767).round(), Endian.little);
  }
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

void _addPianoNote(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  int midi,
  int seed, {
  required double amplitude,
}) {
  final frequency = 440.0 * math.pow(2.0, (midi - 69) / 12.0);
  final start = (startSeconds * sampleRate).round();
  final duration = math.min((sampleRate * 2.35).round(), mix.length - start);
  if (duration <= 0) return;
  var noiseState = seed & 0x7fffffff;
  var filteredNoise = 0.0;

  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    final phase = 2 * math.pi * frequency * time;
    final brightness = ((84 - midi) / 36).clamp(0.18, 0.92).toDouble();
    final decayRate = 1.45 + (midi - 48).clamp(0, 48) / 42;
    final envelope =
        (1 - math.exp(-time * 105)) *
        (0.86 * math.exp(-time * decayRate) + 0.14 * math.exp(-time * 0.38));
    final tone =
        math.sin(phase) * 0.72 +
        math.sin(phase * 2.004) * 0.35 * brightness +
        math.sin(phase * 3.011) * 0.19 * brightness +
        math.sin(phase * 4.023) * 0.10 * brightness +
        math.sin(phase * 5.039) * 0.055 * brightness;
    noiseState = _nextNoise(noiseState);
    filteredNoise = filteredNoise * 0.58 + _noise(noiseState) * 0.42;
    final hammer = filteredNoise * math.exp(-time * 58) * 0.14;
    final resonance = math.sin(phase * 0.5) * math.exp(-time * 1.1) * 0.025;
    mix[start + index] += (tone * envelope + hammer + resonance) * amplitude;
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
