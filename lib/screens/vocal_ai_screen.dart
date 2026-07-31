import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../services/pitch_service.dart';
import '../theme/app_theme.dart';

class VocalAiScreen extends StatefulWidget {
  const VocalAiScreen({super.key});

  @override
  State<VocalAiScreen> createState() => _VocalAiScreenState();
}

class _VocalAiScreenState extends State<VocalAiScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
late final PitchService _pitchService;
StreamSubscription<PitchData>? _pitchSubscription;

PitchData _pitchData = const PitchData(
  frequency: 0,
  note: '--',
  accuracy: 0,
  stability: 0,
  deviation: 0,
);
  bool _isPractising = false;
  int _selectedScale = 0;
  int? _lowestMidi;
  int? _highestMidi;
  String? _lastLowestNote;
  String? _lastHighestNote;
  String? _voiceType;
  int _capturedNotes = 0;
  final List<double> _pitchClassWeights = List<double>.filled(12, 0);
  String? _detectedScale;
  double _scaleConfidence = 0;
  int _scaleSamples = 0;
  String _coachMessage = 'Start practice and sing a clear, steady note.';
  String _coachStatus = 'Ready';
  IconData _coachIcon = Icons.auto_awesome_rounded;
  Color _coachColor = AppColors.brightRed;
  String? _sustainNote;
  DateTime? _sustainStartedAt;
  double _currentSustainSeconds = 0;
  double _bestSustainSeconds = 0;

  bool _riyaazMode = false;
  int _riyaazPattern = 0;
  int _riyaazStep = 0;
  int _riyaazCorrect = 0;
  int _riyaazAttempts = 0;
  DateTime? _riyaazHoldStartedAt;
  String _riyaazFeedback = 'Choose a pattern, then start practice.';
  bool _riyaazLastCorrect = false;

  static const List<String> _riyaazPatternNames = [
    'Sa',
    'Sa Re Ga',
    'Aaroh',
    'Aaroh–Avroh',
  ];

  static const List<List<int>> _riyaazPatterns = [
    [0],
    [0, 2, 4],
    [0, 2, 4, 5, 7, 9, 11, 12],
    [0, 2, 4, 5, 7, 9, 11, 12, 11, 9, 7, 5, 4, 2, 0],
  ];

  static const List<String> _sargamNames = [
    'Sa', 'Re', 'Ga', 'Ma', 'Pa', 'Dha', 'Ni', 'Sa′',
  ];

  final List<String> _scales = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];

  @override
void initState() {
  super.initState();

  _pitchService = PitchService();
_pitchSubscription = _pitchService.stream.listen((data) {
  if (!mounted) return;

  setState(() {
    _pitchData = data;
    if (_isPractising) {
      _captureVoiceRange(data);
      _updateAiCoach(data);
      if (_riyaazMode) _updateRiyaaz(data);
    }
  });
});
  _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
void dispose() {
  _pitchSubscription?.cancel();
  _pitchService.dispose();
  _pulseController.dispose();
  super.dispose();
}

  void _captureVoiceRange(PitchData data) {
    if (data.note == '--' || data.frequency <= 0 || data.accuracy < 35) return;

    final midi = _noteToMidi(data.note);
    if (midi == null) return;

    _lowestMidi = _lowestMidi == null ? midi : math.min(_lowestMidi!, midi);
    _highestMidi = _highestMidi == null ? midi : math.max(_highestMidi!, midi);
    _capturedNotes++;
    _captureScaleSample(midi, data);
  }



  void _updateAiCoach(PitchData data) {
    final hasPitch = data.note != '--' && data.frequency > 0;
    if (!hasPitch || data.accuracy < 20) {
      _resetCurrentSustain();
      _coachStatus = 'Listening';
      _coachMessage = 'Sing a clear note closer to the microphone.';
      _coachIcon = Icons.hearing_rounded;
      _coachColor = AppColors.textSecondary;
      return;
    }

    final cents = data.deviation;
    final absCents = cents.abs();
    final isSteady = absCents <= 8 && data.stability >= 60;

    if (isSteady) {
      if (_sustainNote != data.note || _sustainStartedAt == null) {
        _sustainNote = data.note;
        _sustainStartedAt = DateTime.now();
        _currentSustainSeconds = 0;
      } else {
        _currentSustainSeconds = DateTime.now()
                .difference(_sustainStartedAt!)
                .inMilliseconds /
            1000.0;
        _bestSustainSeconds = math.max(
          _bestSustainSeconds,
          _currentSustainSeconds,
        );
      }

      _coachStatus = absCents <= 5 ? 'Perfect Sur' : 'Almost Perfect';
      _coachMessage = _currentSustainSeconds >= 4
          ? 'Excellent sustain! Keep the airflow smooth.'
          : 'Hold ${data.note} steadily for ${math.max(0, 4 - _currentSustainSeconds).ceil()} more sec.';
      _coachIcon = Icons.check_circle_rounded;
      _coachColor = AppColors.success;
      return;
    }

    _resetCurrentSustain();

    if (cents < -8) {
      _coachStatus = 'Pitch Low';
      _coachMessage = 'Raise your pitch slightly. You are ${absCents.round()} cents flat.';
      _coachIcon = Icons.arrow_upward_rounded;
      _coachColor = AppColors.warning;
    } else if (cents > 8) {
      _coachStatus = 'Pitch High';
      _coachMessage = 'Lower your pitch slightly. You are ${absCents.round()} cents sharp.';
      _coachIcon = Icons.arrow_downward_rounded;
      _coachColor = AppColors.warning;
    } else if (data.stability < 60) {
      _coachStatus = 'Unstable Voice';
      _coachMessage = 'Keep the note steady and avoid shaking the pitch.';
      _coachIcon = Icons.waves_rounded;
      _coachColor = AppColors.warning;
    } else {
      _coachStatus = 'Keep Singing';
      _coachMessage = 'Good attempt. Centre the note and hold it steadily.';
      _coachIcon = Icons.multiline_chart_rounded;
      _coachColor = AppColors.brightRed;
    }
  }

  void _resetCurrentSustain() {
    _sustainNote = null;
    _sustainStartedAt = null;
    _currentSustainSeconds = 0;
  }

  int get _selectedTonicPitchClass => _selectedScale % 12;

  List<int> get _activeRiyaazPattern => _riyaazPatterns[_riyaazPattern];

  int get _targetPitchClass =>
      (_selectedTonicPitchClass + _activeRiyaazPattern[_riyaazStep]) % 12;

  String get _targetSargam {
    final interval = _activeRiyaazPattern[_riyaazStep] % 12;
    const intervals = [0, 2, 4, 5, 7, 9, 11];
    final index = intervals.indexOf(interval);
    if (_activeRiyaazPattern[_riyaazStep] == 12) return 'Sa′';
    return index >= 0 ? _sargamNames[index] : 'Note';
  }

  String get _targetWesternNote {
    const names = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
    return names[_targetPitchClass];
  }

  void _resetRiyaazSession() {
    _riyaazStep = 0;
    _riyaazCorrect = 0;
    _riyaazAttempts = 0;
    _riyaazHoldStartedAt = null;
    _riyaazFeedback = 'Sing $_targetSargam ($_targetWesternNote).';
    _riyaazLastCorrect = false;
  }

  void _updateRiyaaz(PitchData data) {
    if (data.note == '--' || data.frequency <= 0 || data.accuracy < 25) {
      _riyaazHoldStartedAt = null;
      _riyaazFeedback = 'Sing $_targetSargam ($_targetWesternNote) clearly.';
      _riyaazLastCorrect = false;
      return;
    }

    final midi = _noteToMidi(data.note);
    if (midi == null) return;
    final detectedPitchClass = ((midi % 12) + 12) % 12;
    final correctNote = detectedPitchClass == _targetPitchClass;
    final centred = data.deviation.abs() <= 28;
    final steady = data.stability >= 30;

    if (correctNote && centred && steady) {
      _riyaazHoldStartedAt ??= DateTime.now();
      final heldMs = DateTime.now().difference(_riyaazHoldStartedAt!).inMilliseconds;
      _riyaazFeedback = heldMs < 550
          ? 'Correct note — hold it steadily…'
          : 'Excellent! Moving to the next note.';
      _riyaazLastCorrect = true;

      if (heldMs >= 550) {
        _riyaazCorrect++;
        _riyaazAttempts++;
        _riyaazStep = (_riyaazStep + 1) % _activeRiyaazPattern.length;
        _riyaazHoldStartedAt = null;
        _riyaazFeedback = 'Now sing $_targetSargam ($_targetWesternNote).';
      }
      return;
    }

    _riyaazHoldStartedAt = null;
    _riyaazLastCorrect = false;
    if (!correctNote) {
      _riyaazFeedback = 'Target: $_targetSargam ($_targetWesternNote). You sang ${data.note}.';
    } else if (data.deviation < -28) {
      _riyaazFeedback = 'Correct note, but slightly flat. Raise the pitch.';
    } else if (data.deviation > 28) {
      _riyaazFeedback = 'Correct note, but slightly sharp. Lower the pitch.';
    } else {
      _riyaazFeedback = 'Correct note — keep it steadier.';
    }
  }

  void _captureScaleSample(int midi, PitchData data) {
    if (data.accuracy < 40 || data.stability < 25) return;

    final pitchClass = ((midi % 12) + 12) % 12;
    final qualityWeight =
        ((data.accuracy / 100.0) * 0.65 + (data.stability / 100.0) * 0.35)
            .clamp(0.1, 1.0)
            .toDouble();

    _pitchClassWeights[pitchClass] += qualityWeight;
    _scaleSamples++;

    if (_scaleSamples >= 8 && _scaleSamples % 3 == 0) {
      final result = _analyseScale();
      _detectedScale = result.$1;
      _scaleConfidence = result.$2;
    }
  }

  (String?, double) _analyseScale() {
    final total = _pitchClassWeights.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0 || _scaleSamples < 8) return (null, 0);

    const majorProfile = <double>[
      6.35, 2.23, 3.48, 2.33, 4.38, 4.09,
      2.52, 5.19, 2.39, 3.66, 2.29, 2.88,
    ];
    const minorProfile = <double>[
      6.33, 2.68, 3.52, 5.38, 2.60, 3.53,
      2.54, 4.75, 3.98, 2.69, 3.34, 3.17,
    ];
    const names = <String>[
      'C', 'C#', 'D', 'D#', 'E', 'F',
      'F#', 'G', 'G#', 'A', 'A#', 'B',
    ];

    final normalized = _pitchClassWeights.map((value) => value / total).toList();
    final candidates = <({String name, double score})>[];

    for (var tonic = 0; tonic < 12; tonic++) {
      candidates.add((
        name: '${names[tonic]} Major',
        score: _profileScore(normalized, majorProfile, tonic),
      ));
      candidates.add((
        name: '${names[tonic]} Minor',
        score: _profileScore(normalized, minorProfile, tonic),
      ));
    }

    candidates.sort((a, b) => b.score.compareTo(a.score));
    final best = candidates.first;
    final second = candidates[1];
    final separation = (best.score - second.score).clamp(0.0, 1.0);
    final sampleStrength = (_scaleSamples / 30.0).clamp(0.0, 1.0);
    final confidence =
        ((0.55 + separation * 2.5) * sampleStrength * 100).clamp(0.0, 99.0);

    return (best.name, confidence.toDouble());
  }

  double _profileScore(
    List<double> observed,
    List<double> profile,
    int tonic,
  ) {
    var dot = 0.0;
    var observedMagnitude = 0.0;
    var profileMagnitude = 0.0;

    for (var pitchClass = 0; pitchClass < 12; pitchClass++) {
      final profileIndex = (pitchClass - tonic + 12) % 12;
      final observedValue = observed[pitchClass];
      final profileValue = profile[profileIndex];
      dot += observedValue * profileValue;
      observedMagnitude += observedValue * observedValue;
      profileMagnitude += profileValue * profileValue;
    }

    if (observedMagnitude == 0 || profileMagnitude == 0) return 0;
    return dot / math.sqrt(observedMagnitude * profileMagnitude);
  }

  void _finishScaleSession() {
    final result = _analyseScale();
    _detectedScale = result.$1;
    _scaleConfidence = result.$2;
  }

  int? _noteToMidi(String note) {
    final match = RegExp(r'^([A-Ga-g])([#♯b♭]?)(-?\d+)$').firstMatch(note.trim());
    if (match == null) return null;

    final name = '${match.group(1)!.toUpperCase()}${match.group(2)!}'
        .replaceAll('♯', '#')
        .replaceAll('♭', 'b');
    final octave = int.tryParse(match.group(3)!);
    if (octave == null) return null;

    const semitones = <String, int>{
      'C': 0, 'C#': 1, 'Db': 1, 'D': 2, 'D#': 3, 'Eb': 3,
      'E': 4, 'F': 5, 'F#': 6, 'Gb': 6, 'G': 7, 'G#': 8,
      'Ab': 8, 'A': 9, 'A#': 10, 'Bb': 10, 'B': 11,
    };

    final semitone = semitones[name];
    if (semitone == null) return null;
    return (octave + 1) * 12 + semitone;
  }

  String _midiToNote(int midi) {
    const names = <String>['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
    final name = names[midi % 12];
    final octave = (midi ~/ 12) - 1;
    return '$name$octave';
  }

  String _estimateVoiceType(int low, int high) {
    final centre = (low + high) / 2;
    if (centre < 49) return 'Bass';
    if (centre < 56) return 'Baritone';
    if (centre < 63) return 'Tenor';
    if (centre < 68) return 'Alto';
    if (centre < 73) return 'Mezzo-Soprano';
    return 'Soprano';
  }

  void _finishRangeSession() {
    if (_lowestMidi == null || _highestMidi == null || _capturedNotes < 5) {
      _lastLowestNote = null;
      _lastHighestNote = null;
      _voiceType = null;
      return;
    }

    _lastLowestNote = _midiToNote(_lowestMidi!);
    _lastHighestNote = _midiToNote(_highestMidi!);
    _voiceType = _estimateVoiceType(_lowestMidi!, _highestMidi!);
  }

  Future<void> _togglePractice() async {
  print("Button Pressed");
  if (_isPractising) {
    await _pitchService.stop();

    if (!mounted) return;

    setState(() {
      _finishRangeSession();
      _finishScaleSession();
      _isPractising = false;
    });

    _pulseController.stop();
    _pulseController.reset();
    return;
  }

  final permissionGranted = await _pitchService.requestPermission();

  if (!mounted) return;

  if (!permissionGranted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Microphone permission is required for Vocal AI.',
        ),
      ),
    );
    return;
  }

  await _pitchService.start();

  if (!mounted) return;

  setState(() {
    _lowestMidi = null;
    _highestMidi = null;
    _lastLowestNote = null;
    _lastHighestNote = null;
    _voiceType = null;
    _capturedNotes = 0;
    _pitchClassWeights.fillRange(0, _pitchClassWeights.length, 0);
    _detectedScale = null;
    _scaleConfidence = 0;
    _scaleSamples = 0;
    _coachMessage = 'Sing a clear note and keep it near the centre.';
    _coachStatus = 'Listening';
    _coachIcon = Icons.hearing_rounded;
    _coachColor = AppColors.brightRed;
    _sustainNote = null;
    _sustainStartedAt = null;
    _currentSustainSeconds = 0;
    _bestSustainSeconds = 0;
    if (_riyaazMode) _resetRiyaazSession();
    _isPractising = true;
  });

  _pulseController.repeat(reverse: true);
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(
            child: _VocalBackground(),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 900;
                final horizontalPadding = isDesktop ? 44.0 : 20.0;

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        18,
                        horizontalPadding,
                        44,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate(
                          [
                            _TopBar(
                              isPractising: _isPractising,
                            ),
                            const SizedBox(height: 30),
                            _HeroSection(
                              isDesktop: isDesktop,
                              isPractising: _isPractising,
                              pulseController: _pulseController,
                              onPracticeTap: _togglePractice,
                            ),
                            const SizedBox(height: 24),
                            _ScaleSelector(
                              scales: _scales,
                              selectedIndex: _selectedScale,
                              onSelected: (index) {
                                setState(() {
                                  _selectedScale = index;
                                });
                              },
                            ),
                            const SizedBox(height: 24),
                            _RiyaazModeCard(
                              enabled: _riyaazMode,
                              isPractising: _isPractising,
                              patternNames: _riyaazPatternNames,
                              selectedPattern: _riyaazPattern,
                              currentStep: _riyaazStep,
                              totalSteps: _activeRiyaazPattern.length,
                              targetSargam: _targetSargam,
                              targetNote: _targetWesternNote,
                              feedback: _riyaazFeedback,
                              correctCount: _riyaazCorrect,
                              attempts: _riyaazAttempts,
                              lastCorrect: _riyaazLastCorrect,
                              onEnabledChanged: _isPractising
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _riyaazMode = value;
                                        if (value) _resetRiyaazSession();
                                      });
                                    },
                              onPatternChanged: _isPractising
                                  ? null
                                  : (index) {
                                      setState(() {
                                        _riyaazPattern = index;
                                        _resetRiyaazSession();
                                      });
                                    },
                            ),
                            const SizedBox(height: 24),
                            _LiveAnalysisSection(
  isDesktop: isDesktop,
  isPractising: _isPractising,
  selectedScale: _scales[_selectedScale],
  pitchData: _pitchData,
),
                            const SizedBox(height: 24),
                            _VoiceRangeCard(
                              isPractising: _isPractising,
                              lowestNote: _isPractising && _lowestMidi != null
                                  ? _midiToNote(_lowestMidi!)
                                  : _lastLowestNote,
                              highestNote: _isPractising && _highestMidi != null
                                  ? _midiToNote(_highestMidi!)
                                  : _lastHighestNote,
                              voiceType: _voiceType,
                              capturedNotes: _capturedNotes,
                            ),
                            const SizedBox(height: 24),
                            _ScaleDetectionCard(
                              isPractising: _isPractising,
                              detectedScale: _detectedScale,
                              confidence: _scaleConfidence,
                              samples: _scaleSamples,
                            ),
                            const SizedBox(height: 24),
                            _TodayProgressSection(
                              isDesktop: isDesktop,
                            ),
                            const SizedBox(height: 24),
                            _AiCoachCard(
                              isPractising: _isPractising,
                              status: _coachStatus,
                              message: _coachMessage,
                              icon: _coachIcon,
                              accentColor: _coachColor,
                              currentSustainSeconds: _currentSustainSeconds,
                              bestSustainSeconds: _bestSustainSeconds,
                            ),
                            const SizedBox(height: 24),
                            const _RecentSessionsSection(),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.isPractising,
  });

  final bool isPractising;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.border,
            ),
          ),
          child: IconButton(
            onPressed: () {
              Navigator.maybePop(context);
            },
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VOCAL AI',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.7,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Live Sur Analysis',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: isPractising
                ? AppColors.primaryRed.withValues(alpha: 0.16)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: isPractising
                  ? AppColors.brightRed.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isPractising
                      ? AppColors.brightRed
                      : AppColors.textSecondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                isPractising ? 'LIVE' : 'READY',
                style: TextStyle(
                  color: isPractising
                      ? AppColors.brightRed
                      : AppColors.textSecondary,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.isDesktop,
    required this.isPractising,
    required this.pulseController,
    required this.onPracticeTap,
  });

  final bool isDesktop;
  final bool isPractising;
  final AnimationController pulseController;
  final VoidCallback onPracticeTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isDesktop ? 34 : 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF2A090B),
            Color(0xFF160607),
            Color(0xFF0E0E0E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.primaryRed.withValues(alpha: 0.32),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.13),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: isDesktop
          ? Row(
              children: [
                Expanded(
                  child: _HeroText(
                    isPractising: isPractising,
                    onPracticeTap: onPracticeTap,
                  ),
                ),
                const SizedBox(width: 40),
                _LiveMicOrb(
                  isPractising: isPractising,
                  controller: pulseController,
                  size: 220,
                ),
              ],
            )
          : Column(
              children: [
                _HeroText(
                  isPractising: isPractising,
                  onPracticeTap: onPracticeTap,
                ),
                const SizedBox(height: 30),
                _LiveMicOrb(
                  isPractising: isPractising,
                  controller: pulseController,
                  size: 190,
                ),
              ],
            ),
    );
  }
}

class _HeroText extends StatelessWidget {
  const _HeroText({
    required this.isPractising,
    required this.onPracticeTap,
  });

  final bool isPractising;
  final VoidCallback onPracticeTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TRAIN YOUR VOICE',
          style: TextStyle(
            color: AppColors.brightRed,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Sing with precision.\nImprove every note.',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 34,
            height: 1.05,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'HS MUSIC AI will analyse your pitch, sur accuracy, voice stability and practice performance.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 26),
        FilledButton.icon(
          onPressed: onPracticeTap,
          style: FilledButton.styleFrom(
            backgroundColor:
                isPractising ? AppColors.white : AppColors.primaryRed,
            foregroundColor:
                isPractising ? AppColors.black : AppColors.white,
            minimumSize: const Size(190, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
          ),
          icon: Icon(
            isPractising
                ? Icons.stop_rounded
                : Icons.mic_rounded,
          ),
          label: Text(
            isPractising
                ? 'Stop Practice'
                : 'Start Practice',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _LiveMicOrb extends StatelessWidget {
  const _LiveMicOrb({
    required this.isPractising,
    required this.controller,
    required this.size,
  });

  final bool isPractising;
  final AnimationController controller;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (!isPractising) {
      return _MicOrbBody(
        size: size,
        glowStrength: 0.18,
        isPractising: false,
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final scale = 1 + controller.value * 0.045;
        final glow = 0.18 + controller.value * 0.22;

        return Transform.scale(
          scale: scale,
          child: _MicOrbBody(
            size: size,
            glowStrength: glow,
            isPractising: true,
          ),
        );
      },
    );
  }
}

class _MicOrbBody extends StatelessWidget {
  const _MicOrbBody({
    required this.size,
    required this.glowStrength,
    required this.isPractising,
  });

  final double size;
  final double glowStrength;
  final bool isPractising;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.brightRed.withValues(
              alpha: isPractising ? 0.95 : 0.42,
            ),
            AppColors.primaryRed.withValues(alpha: 0.38),
            const Color(0xFF1A0506),
          ],
        ),
        border: Border.all(
          color: AppColors.brightRed.withValues(alpha: 0.45),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(
              alpha: glowStrength,
            ),
            blurRadius: 52,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size * 0.68),
            painter: _WavePainter(
              active: isPractising,
            ),
          ),
          Container(
            width: size * 0.36,
            height: size * 0.36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.black.withValues(alpha: 0.76),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.16),
              ),
            ),
            child: Icon(
              isPractising
                  ? Icons.graphic_eq_rounded
                  : Icons.mic_rounded,
              color: AppColors.white,
              size: size * 0.18,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScaleSelector extends StatelessWidget {
  const _ScaleSelector({
    required this.scales,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> scales;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: 'Select your scale',
            subtitle: 'Choose the base scale before starting practice.',
            icon: Icons.tune_rounded,
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: scales.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final selected = selectedIndex == index;

                return InkWell(
                  onTap: () => onSelected(index),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primaryRed
                          : AppColors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? AppColors.brightRed
                            : AppColors.border,
                      ),
                    ),
                    child: Text(
                      scales[index],
                      style: TextStyle(
                        color: selected
                            ? AppColors.white
                            : AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RiyaazModeCard extends StatelessWidget {
  const _RiyaazModeCard({
    required this.enabled,
    required this.isPractising,
    required this.patternNames,
    required this.selectedPattern,
    required this.currentStep,
    required this.totalSteps,
    required this.targetSargam,
    required this.targetNote,
    required this.feedback,
    required this.correctCount,
    required this.attempts,
    required this.lastCorrect,
    required this.onEnabledChanged,
    required this.onPatternChanged,
  });

  final bool enabled;
  final bool isPractising;
  final List<String> patternNames;
  final int selectedPattern;
  final int currentStep;
  final int totalSteps;
  final String targetSargam;
  final String targetNote;
  final String feedback;
  final int correctCount;
  final int attempts;
  final bool lastCorrect;
  final ValueChanged<bool>? onEnabledChanged;
  final ValueChanged<int>? onPatternChanged;

  @override
  Widget build(BuildContext context) {
    final score = attempts == 0 ? 0 : ((correctCount / attempts) * 100).round();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: enabled
              ? AppColors.brightRed.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.graphic_eq_rounded, color: AppColors.brightRed),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'AI RIYAAZ MODE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Switch.adaptive(
                value: enabled,
                onChanged: onEnabledChanged,
                activeTrackColor: AppColors.brightRed,
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(patternNames.length, (index) {
                final selected = selectedPattern == index;
                return ChoiceChip(
                  label: Text(patternNames[index]),
                  selected: selected,
                  onSelected: onPatternChanged == null
                      ? null
                      : (_) => onPatternChanged!(index),
                  selectedColor: AppColors.brightRed,
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                  side: BorderSide(
                    color: selected
                        ? AppColors.brightRed
                        : Colors.white.withValues(alpha: 0.08),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Text(
                    isPractising ? 'SING NOW' : 'TARGET NOTE',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    targetSargam,
                    style: TextStyle(
                      color: lastCorrect ? AppColors.success : Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    targetNote,
                    style: const TextStyle(
                      color: AppColors.brightRed,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: totalSteps == 0 ? 0 : (currentStep + 1) / totalSteps,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(99),
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    valueColor: const AlwaysStoppedAnimation(AppColors.brightRed),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    feedback,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _RiyaazStat(label: 'Correct', value: '$correctCount')),
                const SizedBox(width: 10),
                Expanded(child: _RiyaazStat(label: 'Score', value: '$score%')),
                const SizedBox(width: 10),
                Expanded(child: _RiyaazStat(label: 'Step', value: '${currentStep + 1}/$totalSteps')),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            const Text(
              'Turn on to practise Sa, Sargam and Aaroh–Avroh with live note checking.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _RiyaazStat extends StatelessWidget {
  const _RiyaazStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _LiveAnalysisSection extends StatelessWidget {
  

  final bool isDesktop;
  final bool isPractising;
  final String selectedScale;
  final PitchData pitchData;
const _LiveAnalysisSection({
    required this.isDesktop,
    required this.isPractising,
    required this.selectedScale,
    required this.pitchData,
  });
  @override
  Widget build(BuildContext context) {
    final cards = [
      _AnalysisData(
        title: 'Current Note',
        value: pitchData.note,
        subtitle: selectedScale,
        icon: Icons.music_note_rounded,
      ),
      _AnalysisData(
        title: 'Pitch Accuracy',
        value: '${pitchData.accuracy.toStringAsFixed(0)}%',
        subtitle: 'Live Accuracy',
        icon: Icons.track_changes_rounded,
      ),
      _AnalysisData(
        title: 'Voice Stability',
        value: '${pitchData.stability.toStringAsFixed(0)}%',
        subtitle: 'Voice Stability',
        icon: Icons.show_chart_rounded,
      ),
      _AnalysisData(
        title: 'Frequency',
        value: '${pitchData.frequency.toStringAsFixed(1)} Hz',
        subtitle: 'Live Frequency',
        icon: Icons.graphic_eq_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(
          title: 'Live voice analysis',
          subtitle: 'Real-time vocal performance overview.',
        ),
        const SizedBox(height: 16),
        GridView.builder(
          itemCount: cards.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isDesktop ? 4 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: isDesktop ? 1.18 : 0.92,
          ),
          itemBuilder: (context, index) {
            return _AnalysisCard(
              data: cards[index],
              active: isPractising,
            );
          },
        ),
        const SizedBox(height: 16),
        _PitchMeter(
          active: isPractising,
          pitchData: pitchData,
        ),
      ],
    );
  }
}

class _AnalysisCard extends StatelessWidget {
  const _AnalysisCard({
    required this.data,
    required this.active,
  });

  final _AnalysisData data;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              data.icon,
              color: AppColors.brightRed,
              size: 21,
            ),
          ),
          const Spacer(),
          Text(
            data.title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            data.value,
            style: TextStyle(
              color: active
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            data.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}

class _PitchMeter extends StatelessWidget {
  const _PitchMeter({
    required this.active,
    required this.pitchData,
  });

  final bool active;
  final PitchData pitchData;

  @override
  Widget build(BuildContext context) {
    final cents = pitchData.deviation.clamp(-50.0, 50.0).toDouble();
    final absoluteCents = cents.abs();

    final String status;
    final String centsText;
    final IconData statusIcon;
    final Color statusColor;

    if (!active || pitchData.note == '--') {
      status = 'Ready';
      centsText = 'Start singing';
      statusIcon = Icons.mic_none_rounded;
      statusColor = AppColors.textSecondary;
    } else if (absoluteCents <= 5) {
      status = 'Perfect';
      centsText = '${cents.round()} cents';
      statusIcon = Icons.check_circle_rounded;
      statusColor = AppColors.success;
    } else if (cents < 0) {
      status = 'Flat';
      centsText = '${cents.round()} cents';
      statusIcon = Icons.arrow_downward_rounded;
      statusColor = AppColors.warning;
    } else {
      status = 'Sharp';
      centsText = '+${cents.round()} cents';
      statusIcon = Icons.arrow_upward_rounded;
      statusColor = AppColors.warning;
    }

    final meterOffset = (cents / 50.0).clamp(-1.0, 1.0).toDouble();

    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: 'Professional Sur Meter',
            subtitle: 'Keep your pitch within ±5 cents of the centre.',
            icon: Icons.speed_rounded,
          ),
          const SizedBox(height: 20),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: statusColor.withValues(alpha: 0.32),
              ),
            ),
            child: Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        centsText,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (active && pitchData.note != '--')
                  Text(
                    pitchData.note,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              return SizedBox(
                height: 92,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      height: 12,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF6A1015),
                            AppColors.primaryRed,
                            AppColors.white,
                            AppColors.primaryRed,
                            Color(0xFF6A1015),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: Container(
                        width: 3,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    AnimatedAlign(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment(
                        active ? meterOffset : -1.0,
                        -0.62,
                      ),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: active && pitchData.note != '--' ? 1 : 0,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: statusColor.withValues(alpha: 0.30),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.black,
                          ),
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 0,
                      bottom: 0,
                      child: Text(
                        '-50¢  FLAT',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Positioned(
                      bottom: 0,
                      child: Text(
                        '0¢  PERFECT',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: Text(
                        'SHARP  +50¢',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}


class _VoiceRangeCard extends StatelessWidget {
  const _VoiceRangeCard({
    required this.isPractising,
    required this.lowestNote,
    required this.highestNote,
    required this.voiceType,
    required this.capturedNotes,
  });

  final bool isPractising;
  final String? lowestNote;
  final String? highestNote;
  final String? voiceType;
  final int capturedNotes;

  @override
  Widget build(BuildContext context) {
    final hasRange = lowestNote != null && highestNote != null;
    final status = isPractising
        ? 'Listening to your vocal range…'
        : hasRange
            ? 'Session range detected'
            : 'Complete a practice session to detect your range.';

    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: 'Voice Range Detection',
            subtitle: 'Sing from comfortable low notes to comfortable high notes.',
            icon: Icons.multiline_chart_rounded,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _RangeValue(
                  label: 'Lowest Note',
                  value: lowestNote ?? '--',
                  icon: Icons.arrow_downward_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RangeValue(
                  label: 'Highest Note',
                  value: highestNote ?? '--',
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.primaryRed.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.record_voice_over_rounded, color: AppColors.brightRed),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimated Voice Type',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        voiceType ?? (isPractising ? 'Analysing…' : '--'),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isPractising)
                  Text(
                    '$capturedNotes samples',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            status,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeValue extends StatelessWidget {
  const _RangeValue({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brightRed, size: 20),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}


class _ScaleDetectionCard extends StatelessWidget {
  const _ScaleDetectionCard({
    required this.isPractising,
    required this.detectedScale,
    required this.confidence,
    required this.samples,
  });

  final bool isPractising;
  final String? detectedScale;
  final double confidence;
  final int samples;

  @override
  Widget build(BuildContext context) {
    final hasEnoughNotes = samples >= 8 && detectedScale != null;
    final statusText = hasEnoughNotes
        ? detectedScale!
        : isPractising
            ? 'Sing 8–10 clear notes'
            : 'Start a practice session';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: hasEnoughNotes
              ? AppColors.brightRed.withValues(alpha: 0.42)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: AppColors.brightRed),
              SizedBox(width: 10),
              Text(
                'INTELLIGENT SCALE DETECTION',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            statusText,
            style: TextStyle(
              color: hasEnoughNotes
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
              fontSize: hasEnoughNotes ? 28 : 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          if (hasEnoughNotes) ...[
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      value: (confidence / 100).clamp(0.0, 1.0),
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.brightRed,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${confidence.round()}%',
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isPractising
                  ? 'Live estimate • $samples valid samples'
                  : 'Session result • $samples valid samples',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ] else
            Text(
              '$samples/8 valid samples captured',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}

class _TodayProgressSection extends StatelessWidget {
  const _TodayProgressSection({
    required this.isDesktop,
  });

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(
          title: 'Today’s practice',
          subtitle: 'Your daily vocal training progress.',
        ),
        const SizedBox(height: 16),
        isDesktop
            ? const Row(
                children: [
                  Expanded(
                    child: _ProgressCard(
                      title: 'Daily Goal',
                      value: '12 / 20 min',
                      progress: 0.60,
                      icon: Icons.timer_rounded,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _ProgressCard(
                      title: 'Practice Streak',
                      value: '7 days',
                      progress: 0.78,
                      icon: Icons.local_fire_department_rounded,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _ProgressCard(
                      title: 'Average Score',
                      value: '86 / 100',
                      progress: 0.86,
                      icon: Icons.workspace_premium_rounded,
                    ),
                  ),
                ],
              )
            : const Column(
                children: [
                  _ProgressCard(
                    title: 'Daily Goal',
                    value: '12 / 20 min',
                    progress: 0.60,
                    icon: Icons.timer_rounded,
                  ),
                  SizedBox(height: 12),
                  _ProgressCard(
                    title: 'Practice Streak',
                    value: '7 days',
                    progress: 0.78,
                    icon: Icons.local_fire_department_rounded,
                  ),
                  SizedBox(height: 12),
                  _ProgressCard(
                    title: 'Average Score',
                    value: '86 / 100',
                    progress: 0.86,
                    icon: Icons.workspace_premium_rounded,
                  ),
                ],
              ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.title,
    required this.value,
    required this.progress,
    required this.icon,
  });

  final String title;
  final String value;
  final double progress;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              color: AppColors.brightRed,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: AppColors.black,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primaryRed,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AiCoachCard extends StatelessWidget {
  const _AiCoachCard({
    required this.isPractising,
    required this.status,
    required this.message,
    required this.icon,
    required this.accentColor,
    required this.currentSustainSeconds,
    required this.bestSustainSeconds,
  });

  final bool isPractising;
  final String status;
  final String message;
  final IconData icon;
  final Color accentColor;
  final double currentSustainSeconds;
  final double bestSustainSeconds;

  @override
  Widget build(BuildContext context) {
    final sustainProgress = (currentSustainSeconds / 4.0).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [
            accentColor.withValues(alpha: 0.22),
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: accentColor.withValues(alpha: 0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CoachIcon(icon: icon, color: accentColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HS MUSIC AI Coach',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: Text(
                        status,
                        key: ValueKey(status),
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      message,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _CoachMetric(
                  label: 'Current Sustain',
                  value: '${currentSustainSeconds.toStringAsFixed(1)} sec',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _CoachMetric(
                  label: 'Best Sustain',
                  value: '${bestSustainSeconds.toStringAsFixed(1)} sec',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: isPractising ? sustainProgress : 0,
              minHeight: 7,
              backgroundColor: AppColors.black,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Target: hold one accurate and stable note for 4 seconds.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachMetric extends StatelessWidget {
  const _CoachMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.46),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachIcon extends StatelessWidget {
  const _CoachIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.25),
            blurRadius: 18,
          ),
        ],
      ),
      child: Icon(
        icon,
        color: AppColors.white,
      ),
    );
  }
}

class _RecentSessionsSection extends StatelessWidget {
  const _RecentSessionsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(
          title: 'Recent sessions',
          subtitle: 'Your latest Vocal AI practice reports.',
        ),
        const SizedBox(height: 16),
        const _SessionTile(
          title: 'Basic Sur Practice',
          date: 'Today • 12 minutes',
          score: '92',
          icon: Icons.mic_rounded,
        ),
        const SizedBox(height: 10),
        const _SessionTile(
          title: 'Sa Re Ga Ma Exercise',
          date: 'Yesterday • 18 minutes',
          score: '86',
          icon: Icons.music_note_rounded,
        ),
        const SizedBox(height: 10),
        const _SessionTile(
          title: 'Voice Stability Training',
          date: '28 July • 15 minutes',
          score: '81',
          icon: Icons.graphic_eq_rounded,
        ),
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.title,
    required this.date,
    required this.score,
    required this.icon,
  });

  final String title;
  final String date;
  final String score;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              icon,
              color: AppColors.brightRed,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  date,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryRed,
                width: 2,
              ),
            ),
            child: Text(
              score,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: AppColors.primaryRed.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: AppColors.brightRed,
            size: 21,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: child,
    );
  }
}

class _VocalBackground extends StatelessWidget {
  const _VocalBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF090909),
            AppColors.black,
            Color(0xFF020202),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: CustomPaint(
        painter: _VocalGlowPainter(),
      ),
    );
  }
}

class _VocalGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final topGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.primaryRed.withValues(alpha: 0.15),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.86, size.height * 0.04),
          radius: size.width * 0.7,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.86, size.height * 0.04),
      size.width * 0.7,
      topGlow,
    );

    final bottomGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.darkRed.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.12, size.height * 0.76),
          radius: size.width * 0.6,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.76),
      size.width * 0.6,
      bottomGlow,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WavePainter extends CustomPainter {
  const _WavePainter({
    required this.active,
  });

  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.white.withValues(
        alpha: active ? 0.42 : 0.16,
      )
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final centreY = size.height / 2;
    const waves = 5;

    for (int wave = 0; wave < waves; wave++) {
      final path = Path();
      final amplitude =
          active ? 12.0 + wave * 4 : 4.0 + wave * 2;

      for (double x = 0; x <= size.width; x += 2) {
        final y = centreY +
            math.sin(
                  (x / size.width * math.pi * 4) +
                      wave * 0.7,
                ) *
                amplitude;

        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.active != active;
  }
}

class _AnalysisData {
  const _AnalysisData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
}