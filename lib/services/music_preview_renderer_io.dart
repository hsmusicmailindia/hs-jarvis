import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/music_project.dart';

Future<String?> renderMusicPreview(MusicProject project) {
  return Isolate.run(() => _renderMusicPreview(project));
}

Future<String?> _renderMusicPreview(MusicProject project) async {
  const sampleRate = 22050;
  const channels = 1;
  const bitsPerSample = 16;
  final seconds = project.durationSeconds.clamp(12, 20).toInt();
  final sampleCount = sampleRate * seconds;
  final mix = Float64List(sampleCount);

  switch (project.instrument) {
    case MusicInstrument.acousticGuitar:
      _renderAcousticGuitar(mix, sampleRate, seconds, project);
    case MusicInstrument.grandPiano:
      _renderGrandPiano(mix, sampleRate, seconds, project);
    case MusicInstrument.electricGuitar:
      _renderElectricGuitar(mix, sampleRate, seconds, project);
    case MusicInstrument.bassGuitar:
      _renderBassGuitar(mix, sampleRate, seconds, project);
    case MusicInstrument.flute:
      _renderFlute(mix, sampleRate, seconds, project);
    case MusicInstrument.violin:
      _renderViolin(mix, sampleRate, seconds, project);
    case MusicInstrument.tablaTanpura:
      _renderTablaTanpura(mix, sampleRate, seconds, project);
    case MusicInstrument.loFiKeys:
      _renderLoFiKeys(mix, sampleRate, seconds, project);
    case MusicInstrument.indianFusion:
      _renderIndianFusion(mix, sampleRate, seconds, project);
  }

  final dataSize = sampleCount * 2;
  final bytes = Uint8List(44 + dataSize);
  final data = ByteData.sublistView(bytes);
  _writeWaveHeader(
    bytes: bytes,
    data: data,
    dataSize: dataSize,
    sampleRate: sampleRate,
    channels: channels,
    bitsPerSample: bitsPerSample,
  );

  var peak = 0.01;
  for (final value in mix) {
    peak = math.max(peak, value.abs());
  }
  final gain = (0.88 / peak).clamp(0.65, 2.6).toDouble();
  for (var index = 0; index < sampleCount; index++) {
    final time = index / sampleRate;
    final fadeIn = (time / 0.28).clamp(0.0, 1.0);
    final fadeOut = ((seconds - time) / 0.7).clamp(0.0, 1.0);
    final normalized = (mix[index] * gain * fadeIn * fadeOut).clamp(-1.0, 1.0);
    data.setInt16(44 + index * 2, (normalized * 32767).round(), Endian.little);
  }

  final directory = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}hs_music_ai_creator',
  );
  await directory.create(recursive: true);
  final safeId = project.id.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_');
  final file = File(
    '${directory.path}${Platform.pathSeparator}'
    '${safeId}_engine_${project.audioEngineVersion}.wav',
  );
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

void _renderAcousticGuitar(
  Float64List mix,
  int sampleRate,
  int seconds,
  MusicProject project,
) {
  final beatSeconds = 60.0 / project.bpm;
  final chordSeconds = beatSeconds * 2;
  final progression = _progression(project);
  final seed = _stableSeed(project.id);
  var chordNumber = 0;

  for (var start = 0.0; start < seconds; start += chordSeconds) {
    final strings = _guitarChordFrequencies(
      progression[chordNumber % progression.length],
    );
    _addStrum(
      mix,
      sampleRate,
      start,
      strings,
      0.22,
      true,
      seed + chordNumber * 97,
    );
    _addPluckedString(
      mix,
      sampleRate,
      start + beatSeconds,
      strings.first,
      0.13,
      math.min(1.5, beatSeconds * 1.7),
      seed + chordNumber * 97 + 43,
    );
    _addStrum(
      mix,
      sampleRate,
      start + beatSeconds * 1.5,
      strings.sublist(2),
      0.105,
      false,
      seed + chordNumber * 97 + 61,
    );
    chordNumber++;
  }
  _addSoftRhythm(mix, sampleRate, seconds, beatSeconds, seed);
}

void _renderGrandPiano(
  Float64List mix,
  int sampleRate,
  int seconds,
  MusicProject project,
) {
  final beatSeconds = 60.0 / project.bpm;
  final chordSeconds = beatSeconds * 2;
  final progression = _progression(project);
  final seed = _stableSeed(project.id);
  var chordNumber = 0;

  for (var start = 0.0; start < seconds; start += chordSeconds) {
    final chord = _triadFrequencies(
      progression[chordNumber % progression.length],
      3,
    );
    final voicing = [
      chord.first / 2,
      chord.first,
      chord[1],
      chord[2],
      chord.first * 2,
    ];
    for (var note = 0; note < voicing.length; note++) {
      _addPianoNote(
        mix,
        sampleRate,
        start + note * 0.012,
        voicing[note],
        note == 0 ? 0.15 : 0.115,
        3.2,
        seed + chordNumber * 83 + note * 19,
      );
    }
    _addPianoNote(
      mix,
      sampleRate,
      start + beatSeconds,
      chord[(chordNumber + 1) % chord.length] * 2,
      0.09,
      1.5,
      seed + chordNumber * 83 + 71,
    );
    chordNumber++;
  }
  _addSoftRhythm(mix, sampleRate, seconds, beatSeconds, seed, level: 0.55);
}

void _renderElectricGuitar(
  Float64List mix,
  int sampleRate,
  int seconds,
  MusicProject project,
) {
  final track = Float64List(mix.length);
  final beatSeconds = 60.0 / project.bpm;
  final chordSeconds = beatSeconds * 2;
  final progression = _progression(project);
  final seed = _stableSeed(project.id);
  var chordNumber = 0;

  for (var start = 0.0; start < seconds; start += chordSeconds) {
    final strings = _guitarChordFrequencies(
      progression[chordNumber % progression.length],
    ).sublist(0, 5);
    _addStrum(
      track,
      sampleRate,
      start,
      strings,
      0.27,
      true,
      seed + chordNumber * 107,
      sustain: 2.8,
    );
    _addStrum(
      track,
      sampleRate,
      start + beatSeconds,
      strings.sublist(1),
      0.15,
      true,
      seed + chordNumber * 107 + 53,
      sustain: 1.7,
    );
    chordNumber++;
  }
  for (var index = 0; index < mix.length; index++) {
    final driven = track[index] * 2.5;
    mix[index] += driven / (1 + driven.abs() * 0.72) * 0.62;
  }
  _addRockRhythm(mix, sampleRate, seconds, beatSeconds, seed);
}

void _renderBassGuitar(
  Float64List mix,
  int sampleRate,
  int seconds,
  MusicProject project,
) {
  final beatSeconds = 60.0 / project.bpm;
  final progression = _progression(project);
  final seed = _stableSeed(project.id);
  var beat = 0;

  for (var start = 0.0; start < seconds; start += beatSeconds) {
    final chord = progression[(beat ~/ 2) % progression.length];
    final root = _bassRootFrequency(chord);
    final frequency = switch (beat % 4) {
      1 => root * 1.5,
      3 => root * 2,
      _ => root,
    };
    _addBassNote(
      mix,
      sampleRate,
      start,
      frequency,
      beat.isEven ? 0.34 : 0.25,
      math.min(beatSeconds * 1.25, 1.25),
      seed + beat * 41,
    );
    beat++;
  }
  _addRockRhythm(mix, sampleRate, seconds, beatSeconds, seed, level: 0.55);
}

void _renderFlute(
  Float64List mix,
  int sampleRate,
  int seconds,
  MusicProject project,
) {
  final beatSeconds = 60.0 / project.bpm;
  final progression = _progression(project);
  final seed = _stableSeed(project.id);
  var noteNumber = 0;

  for (var start = 0.0; start < seconds; start += beatSeconds) {
    final chord = _triadFrequencies(
      progression[(noteNumber ~/ 2) % progression.length],
      4,
    );
    final pattern = [0, 1, 2, 1, 2, 0, 1, 2];
    final frequency = chord[pattern[noteNumber % pattern.length]];
    _addFluteNote(
      mix,
      sampleRate,
      start,
      frequency,
      0.31,
      beatSeconds * 0.92,
      seed + noteNumber * 31,
    );
    noteNumber++;
  }
  _addDrone(mix, sampleRate, seconds, project.keySignature, 0.026, seed);
}

void _renderViolin(
  Float64List mix,
  int sampleRate,
  int seconds,
  MusicProject project,
) {
  final beatSeconds = 60.0 / project.bpm;
  final chordSeconds = beatSeconds * 2;
  final progression = _progression(project);
  final seed = _stableSeed(project.id);
  var chordNumber = 0;

  for (var start = 0.0; start < seconds; start += chordSeconds) {
    final chord = _triadFrequencies(
      progression[chordNumber % progression.length],
      4,
    );
    _addViolinNote(
      mix,
      sampleRate,
      start,
      chord.first,
      0.2,
      chordSeconds * 0.98,
      seed + chordNumber * 67,
    );
    _addViolinNote(
      mix,
      sampleRate,
      start + 0.035,
      chord[2],
      0.13,
      chordSeconds * 0.95,
      seed + chordNumber * 67 + 23,
    );
    _addViolinNote(
      mix,
      sampleRate,
      start + beatSeconds,
      chord[1] * 2,
      0.18,
      beatSeconds * 0.92,
      seed + chordNumber * 67 + 47,
    );
    chordNumber++;
  }
}

void _renderTablaTanpura(
  Float64List mix,
  int sampleRate,
  int seconds,
  MusicProject project,
) {
  final beatSeconds = 60.0 / project.bpm;
  final seed = _stableSeed(project.id);
  _addDrone(mix, sampleRate, seconds, project.keySignature, 0.11, seed);
  _addTablaPattern(mix, sampleRate, seconds, beatSeconds, seed, 0.34);
}

void _renderLoFiKeys(
  Float64List mix,
  int sampleRate,
  int seconds,
  MusicProject project,
) {
  final beatSeconds = 60.0 / project.bpm;
  final chordSeconds = beatSeconds * 2;
  final progression = _progression(project);
  final seed = _stableSeed(project.id);
  var chordNumber = 0;

  for (var start = 0.0; start < seconds; start += chordSeconds) {
    final chord = _triadFrequencies(
      progression[chordNumber % progression.length],
      3,
    );
    for (var note = 0; note < chord.length; note++) {
      _addElectricPianoNote(
        mix,
        sampleRate,
        start + note * 0.025,
        chord[note],
        0.2,
        chordSeconds * 1.25,
        seed + chordNumber * 73 + note * 11,
      );
    }
    _addElectricPianoNote(
      mix,
      sampleRate,
      start + beatSeconds,
      chord[(chordNumber + 1) % chord.length] * 2,
      0.1,
      beatSeconds,
      seed + chordNumber * 73 + 59,
    );
    chordNumber++;
  }
  _addVinylTexture(mix, sampleRate, seed);
  _addSoftRhythm(mix, sampleRate, seconds, beatSeconds, seed, level: 0.42);
}

void _renderIndianFusion(
  Float64List mix,
  int sampleRate,
  int seconds,
  MusicProject project,
) {
  final beatSeconds = 60.0 / project.bpm;
  final progression = _progression(project);
  final seed = _stableSeed(project.id);
  _addDrone(mix, sampleRate, seconds, project.keySignature, 0.075, seed);
  _addTablaPattern(mix, sampleRate, seconds, beatSeconds, seed, 0.23);
  var noteNumber = 0;

  for (var start = 0.0; start < seconds; start += beatSeconds / 2) {
    final chord = _triadFrequencies(
      progression[(noteNumber ~/ 4) % progression.length],
      4,
    );
    final pattern = [0, 1, 2, 1, 0, 2, 1, 2];
    _addSitarNote(
      mix,
      sampleRate,
      start,
      chord[pattern[noteNumber % pattern.length]],
      noteNumber.isEven ? 0.21 : 0.14,
      math.min(1.4, beatSeconds * 1.5),
      seed + noteNumber * 29,
    );
    noteNumber++;
  }
}

void _addStrum(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  List<double> frequencies,
  double amplitude,
  bool downStroke,
  int seed, {
  double sustain = 2.35,
}) {
  final ordered = downStroke
      ? frequencies
      : frequencies.reversed.toList(growable: false);
  const stringDelay = 0.018;
  for (var index = 0; index < ordered.length; index++) {
    _addPluckedString(
      mix,
      sampleRate,
      startSeconds + index * stringDelay,
      ordered[index],
      amplitude * (1 - index * 0.035),
      sustain,
      seed + index * 17,
    );
  }
}

void _addPluckedString(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double frequency,
  double amplitude,
  double sustainSeconds,
  int seed,
) {
  final startSample = (startSeconds * sampleRate).round();
  if (startSample >= mix.length) return;
  final delayLength = (sampleRate / frequency).round().clamp(8, 1024).toInt();
  final delayLine = Float64List(delayLength);
  var state = seed & 0x7fffffff;
  var previousNoise = 0.0;
  for (var index = 0; index < delayLength; index++) {
    state = _nextNoise(state);
    final noise = _noiseValue(state);
    previousNoise = previousNoise * 0.42 + noise * 0.58;
    delayLine[index] = previousNoise;
  }

  final duration = math.min(
    (sustainSeconds * sampleRate).round(),
    mix.length - startSample,
  );
  final decay = (0.9977 + frequency / 800000).clamp(0.9977, 0.9992);
  var cursor = 0;
  var previousOutput = 0.0;
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    final current = delayLine[cursor];
    final next = delayLine[(cursor + 1) % delayLength];
    delayLine[cursor] = (current + next) * 0.5 * decay;
    cursor = (cursor + 1) % delayLength;
    final pickAttack = math.exp(-time * 75);
    final body =
        math.sin(2 * math.pi * frequency * time) * math.exp(-time * 2.2) * 0.09;
    final softened = previousOutput * 0.16 + current * 0.84;
    previousOutput = softened;
    mix[startSample + index] +=
        (softened + body + current * pickAttack * 0.12) * amplitude;
  }
}

void _addPianoNote(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double frequency,
  double amplitude,
  double sustainSeconds,
  int seed,
) {
  final start = (startSeconds * sampleRate).round();
  if (start >= mix.length) return;
  final duration = math.min(
    (sustainSeconds * sampleRate).round(),
    mix.length - start,
  );
  var noiseState = seed;
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    final phase = 2 * math.pi * frequency * time;
    final envelope =
        (1 - math.exp(-time * 220)) *
        (0.84 * math.exp(-time * (1.1 + frequency / 900)) +
            0.16 * math.exp(-time * 0.32));
    noiseState = _nextNoise(noiseState);
    final hammer = _noiseValue(noiseState) * math.exp(-time * 95) * 0.055;
    final tone =
        math.sin(phase) +
        math.sin(phase * 2.006) * 0.42 +
        math.sin(phase * 3.014) * 0.19 +
        math.sin(phase * 4.03) * 0.08;
    mix[start + index] += (tone * 0.58 + hammer) * envelope * amplitude;
  }
}

void _addElectricPianoNote(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double frequency,
  double amplitude,
  double sustainSeconds,
  int seed,
) {
  final start = (startSeconds * sampleRate).round();
  if (start >= mix.length) return;
  final duration = math.min(
    (sustainSeconds * sampleRate).round(),
    mix.length - start,
  );
  final phaseOffset = (seed % 360) * math.pi / 180;
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    final phase = 2 * math.pi * frequency * time;
    final envelope =
        (1 - math.exp(-time * 150)) *
        (0.76 * math.exp(-time * 1.25) + 0.24 * math.exp(-time * 0.3));
    final tremolo = 0.92 + math.sin(2 * math.pi * 4.7 * time) * 0.08;
    final tine =
        math.sin(phase) +
        math.sin(phase * 2.01 + phaseOffset) * 0.38 +
        math.sin(phase * 4.03) * 0.14;
    mix[start + index] += tine * 0.67 * envelope * tremolo * amplitude;
  }
}

void _addBassNote(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double frequency,
  double amplitude,
  double sustainSeconds,
  int seed,
) {
  final start = (startSeconds * sampleRate).round();
  if (start >= mix.length) return;
  final duration = math.min(
    (sustainSeconds * sampleRate).round(),
    mix.length - start,
  );
  var noiseState = seed;
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    final phase = 2 * math.pi * frequency * time;
    final envelope = (1 - math.exp(-time * 170)) * math.exp(-time * 1.7);
    noiseState = _nextNoise(noiseState);
    final finger = _noiseValue(noiseState) * math.exp(-time * 80) * 0.07;
    final tone =
        math.sin(phase) +
        math.sin(phase * 2) * 0.34 +
        math.sin(phase * 3) * 0.1;
    mix[start + index] += (tone * 0.76 + finger) * envelope * amplitude;
  }
}

void _addFluteNote(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double frequency,
  double amplitude,
  double durationSeconds,
  int seed,
) {
  final start = (startSeconds * sampleRate).round();
  if (start >= mix.length) return;
  final duration = math.min(
    (durationSeconds * sampleRate).round(),
    mix.length - start,
  );
  var noiseState = seed;
  var breath = 0.0;
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    final releaseTime = (duration - index) / sampleRate;
    final envelope =
        math.min(1.0, time / 0.075) * math.min(1.0, releaseTime / 0.12);
    final vibrato = math.sin(2 * math.pi * 5.1 * time) * 0.012;
    final phase = 2 * math.pi * frequency * time + vibrato;
    noiseState = _nextNoise(noiseState);
    breath = breath * 0.88 + _noiseValue(noiseState) * 0.12;
    final tone =
        math.sin(phase) +
        math.sin(phase * 2) * 0.19 +
        math.sin(phase * 3) * 0.055 +
        breath * 0.045;
    mix[start + index] += tone * 0.78 * envelope * amplitude;
  }
}

void _addViolinNote(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double frequency,
  double amplitude,
  double durationSeconds,
  int seed,
) {
  final start = (startSeconds * sampleRate).round();
  if (start >= mix.length) return;
  final duration = math.min(
    (durationSeconds * sampleRate).round(),
    mix.length - start,
  );
  var noiseState = seed;
  var bowNoise = 0.0;
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    final releaseTime = (duration - index) / sampleRate;
    final envelope =
        math.min(1.0, time / 0.11) * math.min(1.0, releaseTime / 0.14);
    final vibrato = math.sin(2 * math.pi * 5.7 * time) * 0.026;
    final phase = 2 * math.pi * frequency * time + vibrato;
    var tone = 0.0;
    for (var harmonic = 1; harmonic <= 7; harmonic++) {
      tone += math.sin(phase * harmonic) / harmonic;
    }
    noiseState = _nextNoise(noiseState);
    bowNoise = bowNoise * 0.93 + _noiseValue(noiseState) * 0.07;
    mix[start + index] +=
        (tone * 0.52 + bowNoise * 0.028) * envelope * amplitude;
  }
}

void _addSitarNote(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double frequency,
  double amplitude,
  double sustainSeconds,
  int seed,
) {
  final start = (startSeconds * sampleRate).round();
  if (start >= mix.length) return;
  final duration = math.min(
    (sustainSeconds * sampleRate).round(),
    mix.length - start,
  );
  var noiseState = seed;
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    final phase = 2 * math.pi * frequency * time;
    final envelope = (1 - math.exp(-time * 240)) * math.exp(-time * 2.15);
    noiseState = _nextNoise(noiseState);
    final jawari = _noiseValue(noiseState) * math.exp(-time * 28) * 0.055;
    final tone =
        math.sin(phase) +
        math.sin(phase * 2.003) * 0.52 +
        math.sin(phase * 3.01) * 0.31 +
        math.sin(phase * 4.02) * 0.16 +
        math.sin(phase * 5.04) * 0.08;
    mix[start + index] += (tone * 0.48 + jawari) * envelope * amplitude;
  }
}

void _addTablaPattern(
  Float64List mix,
  int sampleRate,
  int seconds,
  double beatSeconds,
  int seed,
  double level,
) {
  var beat = 0;
  for (var start = 0.0; start < seconds; start += beatSeconds / 2) {
    final strong = beat % 4 == 0;
    _addTablaHit(
      mix,
      sampleRate,
      start,
      bayan: strong || beat % 8 == 6,
      amplitude: level * (strong ? 1 : 0.72),
      seed: seed + beat * 37,
    );
    beat++;
  }
}

void _addTablaHit(
  Float64List mix,
  int sampleRate,
  double startSeconds, {
  required bool bayan,
  required double amplitude,
  required int seed,
}) {
  final start = (startSeconds * sampleRate).round();
  if (start >= mix.length) return;
  final durationSeconds = bayan ? 0.7 : 0.42;
  final duration = math.min(
    (durationSeconds * sampleRate).round(),
    mix.length - start,
  );
  var noiseState = seed;
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    noiseState = _nextNoise(noiseState);
    final attackNoise = _noiseValue(noiseState) * math.exp(-time * 95) * 0.12;
    final tone = bayan
        ? math.sin(2 * math.pi * (92 - time * 34) * time) *
              math.exp(-time * 5.2)
        : (math.sin(2 * math.pi * 188 * time) * math.exp(-time * 9) +
              math.sin(2 * math.pi * 312 * time) * math.exp(-time * 13) * 0.42 +
              math.sin(2 * math.pi * 522 * time) * math.exp(-time * 17) * 0.2);
    mix[start + index] += (tone + attackNoise) * amplitude;
  }
}

void _addDrone(
  Float64List mix,
  int sampleRate,
  int seconds,
  String keySignature,
  double amplitude,
  int seed,
) {
  final root = _chordDetails(keySignature).root;
  final rootFrequency = _midiFrequency(48 + root);
  var pluck = 0;
  for (var start = 0.0; start < seconds; start += 2.0) {
    final frequency = pluck.isEven ? rootFrequency : rootFrequency * 1.5;
    _addSitarNote(
      mix,
      sampleRate,
      start,
      frequency,
      amplitude,
      3.2,
      seed + pluck * 71,
    );
    _addSitarNote(
      mix,
      sampleRate,
      start + 0.055,
      rootFrequency * 2,
      amplitude * 0.48,
      2.6,
      seed + pluck * 71 + 29,
    );
    pluck++;
  }
}

void _addSoftRhythm(
  Float64List mix,
  int sampleRate,
  int seconds,
  double beatSeconds,
  int seed, {
  double level = 1,
}) {
  var beat = 0;
  for (var start = 0.0; start < seconds; start += beatSeconds) {
    _addKick(mix, sampleRate, start, (beat.isEven ? 0.075 : 0.045) * level);
    final shakerStart = start + beatSeconds / 2;
    final startSample = (shakerStart * sampleRate).round();
    final length = math.min(
      (0.045 * sampleRate).round(),
      mix.length - startSample,
    );
    var noiseState = (seed + beat * 131) & 0x7fffffff;
    for (var index = 0; index < length; index++) {
      noiseState = _nextNoise(noiseState);
      final envelope = math.exp(-index / sampleRate * 85);
      mix[startSample + index] +=
          _noiseValue(noiseState) * envelope * 0.018 * level;
    }
    beat++;
  }
}

void _addRockRhythm(
  Float64List mix,
  int sampleRate,
  int seconds,
  double beatSeconds,
  int seed, {
  double level = 1,
}) {
  var beat = 0;
  for (var start = 0.0; start < seconds; start += beatSeconds) {
    _addKick(mix, sampleRate, start, 0.12 * level);
    if (beat.isOdd) {
      _addSnare(mix, sampleRate, start, 0.095 * level, seed + beat * 89);
    }
    beat++;
  }
}

void _addKick(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double amplitude,
) {
  final start = (startSeconds * sampleRate).round();
  if (start >= mix.length) return;
  final duration = math.min((0.18 * sampleRate).round(), mix.length - start);
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    final envelope = math.exp(-time * 28);
    final phase = 2 * math.pi * (72 - time * 105) * time;
    mix[start + index] += math.sin(phase) * envelope * amplitude;
  }
}

void _addSnare(
  Float64List mix,
  int sampleRate,
  double startSeconds,
  double amplitude,
  int seed,
) {
  final start = (startSeconds * sampleRate).round();
  if (start >= mix.length) return;
  final duration = math.min((0.16 * sampleRate).round(), mix.length - start);
  var noiseState = seed;
  for (var index = 0; index < duration; index++) {
    final time = index / sampleRate;
    noiseState = _nextNoise(noiseState);
    final envelope = math.exp(-time * 25);
    final wire = _noiseValue(noiseState) * 0.82;
    final body = math.sin(2 * math.pi * 185 * time) * 0.18;
    mix[start + index] += (wire + body) * envelope * amplitude;
  }
}

void _addVinylTexture(Float64List mix, int sampleRate, int seed) {
  var state = seed;
  var rumble = 0.0;
  for (var index = 0; index < mix.length; index++) {
    state = _nextNoise(state);
    rumble = rumble * 0.985 + _noiseValue(state) * 0.015;
    final crackle = state % 12007 == 0 ? _noiseValue(state) * 0.08 : 0.0;
    mix[index] += rumble * 0.012 + crackle;
  }
}

List<String> _progression(MusicProject project) {
  return project.chordProgression.isEmpty
      ? const ['C', 'G', 'Am', 'F']
      : project.chordProgression;
}

List<double> _guitarChordFrequencies(String chord) {
  final details = _chordDetails(chord);
  final rootMidi = 40 + ((details.root - 4 + 12) % 12);
  final third = details.minor ? 3 : 4;
  final midiNotes = [
    rootMidi,
    rootMidi + 7,
    rootMidi + 12,
    rootMidi + 12 + third,
    rootMidi + 19,
    rootMidi + 24,
  ];
  return midiNotes.map(_midiFrequency).toList(growable: false);
}

List<double> _triadFrequencies(String chord, int octave) {
  final details = _chordDetails(chord);
  final rootMidi = (octave + 1) * 12 + details.root;
  final intervals = [0, details.minor ? 3 : 4, 7];
  return intervals
      .map((interval) => _midiFrequency(rootMidi + interval))
      .toList(growable: false);
}

double _bassRootFrequency(String chord) {
  final root = _chordDetails(chord).root;
  final midi = 28 + ((root - 4 + 12) % 12);
  return _midiFrequency(midi);
}

({int root, bool minor}) _chordDetails(String chord) {
  const noteIndexes = <String, int>{
    'C': 0,
    'C#': 1,
    'DB': 1,
    'D': 2,
    'D#': 3,
    'EB': 3,
    'E': 4,
    'F': 5,
    'F#': 6,
    'GB': 6,
    'G': 7,
    'G#': 8,
    'AB': 8,
    'A': 9,
    'A#': 10,
    'BB': 10,
    'B': 11,
  };
  final normalized = chord.toUpperCase();
  final rootName =
      normalized.length > 1 && (normalized[1] == '#' || normalized[1] == 'B')
      ? normalized.substring(0, 2)
      : normalized.substring(0, 1);
  return (root: noteIndexes[rootName] ?? 0, minor: chord.endsWith('m'));
}

double _midiFrequency(int midi) {
  return 440.0 * math.pow(2.0, (midi - 69) / 12.0);
}

int _nextNoise(int state) {
  return (1664525 * (state & 0x7fffffff) + 1013904223) & 0x7fffffff;
}

double _noiseValue(int state) => state / 0x7fffffff * 2 - 1;

int _stableSeed(String value) {
  var seed = 2166136261;
  for (final code in value.codeUnits) {
    seed = ((seed ^ code) * 16777619) & 0x7fffffff;
  }
  return seed;
}

void _writeWaveHeader({
  required Uint8List bytes,
  required ByteData data,
  required int dataSize,
  required int sampleRate,
  required int channels,
  required int bitsPerSample,
}) {
  _writeAscii(bytes, 0, 'RIFF');
  data.setUint32(4, 36 + dataSize, Endian.little);
  _writeAscii(bytes, 8, 'WAVE');
  _writeAscii(bytes, 12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, channels, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * channels * bitsPerSample ~/ 8, Endian.little);
  data.setUint16(32, channels * bitsPerSample ~/ 8, Endian.little);
  data.setUint16(34, bitsPerSample, Endian.little);
  _writeAscii(bytes, 36, 'data');
  data.setUint32(40, dataSize, Endian.little);
}

void _writeAscii(Uint8List bytes, int offset, String text) {
  for (var index = 0; index < text.length; index++) {
    bytes[offset + index] = text.codeUnitAt(index);
  }
}
