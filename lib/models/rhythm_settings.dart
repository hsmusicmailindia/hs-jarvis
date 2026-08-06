enum IndianTaal { teentaal, keharwa, dadra, rupak, jhaptal, ektaal }

extension IndianTaalData on IndianTaal {
  String get label => switch (this) {
    IndianTaal.teentaal => 'Teentaal',
    IndianTaal.keharwa => 'Keharwa',
    IndianTaal.dadra => 'Dadra',
    IndianTaal.rupak => 'Rupak',
    IndianTaal.jhaptal => 'Jhaptal',
    IndianTaal.ektaal => 'Ektaal',
  };

  int get matras => switch (this) {
    IndianTaal.teentaal => 16,
    IndianTaal.keharwa => 8,
    IndianTaal.dadra => 6,
    IndianTaal.rupak => 7,
    IndianTaal.jhaptal => 10,
    IndianTaal.ektaal => 12,
  };

  List<int> get vibhagSizes => switch (this) {
    IndianTaal.teentaal => const [4, 4, 4, 4],
    IndianTaal.keharwa => const [4, 4],
    IndianTaal.dadra => const [3, 3],
    IndianTaal.rupak => const [3, 2, 2],
    IndianTaal.jhaptal => const [2, 3, 2, 3],
    IndianTaal.ektaal => const [2, 2, 2, 2, 2, 2],
  };

  List<int> get taliBeats => switch (this) {
    IndianTaal.teentaal => const [0, 4, 12],
    IndianTaal.keharwa => const [0],
    IndianTaal.dadra => const [0],
    IndianTaal.rupak => const [3, 5],
    IndianTaal.jhaptal => const [0, 2, 7],
    IndianTaal.ektaal => const [0, 4, 8, 10],
  };

  List<int> get khaliBeats => switch (this) {
    IndianTaal.teentaal => const [8],
    IndianTaal.keharwa => const [4],
    IndianTaal.dadra => const [3],
    IndianTaal.rupak => const [0],
    IndianTaal.jhaptal => const [5],
    IndianTaal.ektaal => const [2, 6],
  };

  List<String> get bols => switch (this) {
    IndianTaal.teentaal => const [
      'Dha',
      'Dhin',
      'Dhin',
      'Dha',
      'Dha',
      'Dhin',
      'Dhin',
      'Dha',
      'Dha',
      'Tin',
      'Tin',
      'Ta',
      'Ta',
      'Dhin',
      'Dhin',
      'Dha',
    ],
    IndianTaal.keharwa => const [
      'Dha',
      'Ge',
      'Na',
      'Ti',
      'Na',
      'Ka',
      'Dhin',
      'Na',
    ],
    IndianTaal.dadra => const ['Dha', 'Dhin', 'Na', 'Dha', 'Tin', 'Na'],
    IndianTaal.rupak => const ['Tin', 'Tin', 'Na', 'Dhin', 'Na', 'Dhin', 'Na'],
    IndianTaal.jhaptal => const [
      'Dhi',
      'Na',
      'Dhi',
      'Dhi',
      'Na',
      'Ti',
      'Na',
      'Dhi',
      'Dhi',
      'Na',
    ],
    IndianTaal.ektaal => const [
      'Dhin',
      'Dhin',
      'Dhaage',
      'Tirakita',
      'Tu',
      'Na',
      'Kat',
      'Ta',
      'Dhaage',
      'Tirakita',
      'Dhin',
      'Na',
    ],
  };

  String get structure => vibhagSizes.join(' + ');

  String get description => switch (this) {
    IndianTaal.teentaal => 'Balanced 16-matra classical cycle',
    IndianTaal.keharwa => 'Popular 8-matra light rhythm',
    IndianTaal.dadra => 'Flowing 6-matra light-classical cycle',
    IndianTaal.rupak => 'Distinctive 7-matra cycle beginning with khali',
    IndianTaal.jhaptal => 'Dynamic 10-matra classical cycle',
    IndianTaal.ektaal => 'Detailed 12-matra classical cycle',
  };

  bool isVibhagStart(int beat) {
    var cursor = 0;
    for (final size in vibhagSizes) {
      if (beat == cursor) return true;
      cursor += size;
    }
    return false;
  }

  String beatMarker(int beat) {
    if (beat == 0 && khaliBeats.contains(0)) return 'SAM • KHALI';
    if (beat == 0) return 'SAM';
    if (khaliBeats.contains(beat)) return 'KHALI';
    if (taliBeats.contains(beat)) return 'TALI';
    return '';
  }
}

enum RhythmSoundMode { tabla, metronome, tablaAndClick }

extension RhythmSoundModeData on RhythmSoundMode {
  String get label => switch (this) {
    RhythmSoundMode.tabla => 'Tabla',
    RhythmSoundMode.metronome => 'Metronome',
    RhythmSoundMode.tablaAndClick => 'Tabla + Click',
  };

  String get hint => switch (this) {
    RhythmSoundMode.tabla => 'Natural tabla bols',
    RhythmSoundMode.metronome => 'Clear beat reference',
    RhythmSoundMode.tablaAndClick => 'Tabla with accented click',
  };
}

class RhythmSettings {
  const RhythmSettings({
    this.taal = IndianTaal.teentaal,
    this.soundMode = RhythmSoundMode.tabla,
    this.bpm = 80,
    this.volume = 0.78,
    this.targetMinutes = 10,
    this.clapTrainerEnabled = false,
  });

  final IndianTaal taal;
  final RhythmSoundMode soundMode;
  final int bpm;
  final double volume;
  final int targetMinutes;
  final bool clapTrainerEnabled;

  String get audioKey => [taal.name, soundMode.name, bpm].join('_');

  double get beatMilliseconds => 60000 / bpm;

  RhythmSettings copyWith({
    IndianTaal? taal,
    RhythmSoundMode? soundMode,
    int? bpm,
    double? volume,
    int? targetMinutes,
    bool? clapTrainerEnabled,
  }) {
    return RhythmSettings(
      taal: taal ?? this.taal,
      soundMode: soundMode ?? this.soundMode,
      bpm: bpm ?? this.bpm,
      volume: volume ?? this.volume,
      targetMinutes: targetMinutes ?? this.targetMinutes,
      clapTrainerEnabled: clapTrainerEnabled ?? this.clapTrainerEnabled,
    );
  }

  Map<String, dynamic> toMap() => {
    'taal': taal.name,
    'sound_mode': soundMode.name,
    'bpm': bpm,
    'volume': volume,
    'target_minutes': targetMinutes,
    'clap_trainer_enabled': clapTrainerEnabled,
  };

  factory RhythmSettings.fromMap(Map<String, dynamic> map) {
    return RhythmSettings(
      taal: _enumByName(IndianTaal.values, map['taal'], IndianTaal.teentaal),
      soundMode: _enumByName(
        RhythmSoundMode.values,
        map['sound_mode'],
        RhythmSoundMode.tabla,
      ),
      bpm: ((map['bpm'] as num?)?.toInt() ?? 80).clamp(40, 220).toInt(),
      volume: ((map['volume'] as num?)?.toDouble() ?? 0.78)
          .clamp(0.1, 1.0)
          .toDouble(),
      targetMinutes: ((map['target_minutes'] as num?)?.toInt() ?? 10)
          .clamp(5, 30)
          .toInt(),
      clapTrainerEnabled: map['clap_trainer_enabled'] as bool? ?? false,
    );
  }
}

T _enumByName<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

class RhythmActionResult {
  const RhythmActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
