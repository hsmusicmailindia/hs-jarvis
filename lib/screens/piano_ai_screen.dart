import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../models/piano_ai.dart';
import '../services/piano_ai_service.dart';
import '../theme/app_theme.dart';

class PianoAiScreen extends StatefulWidget {
  const PianoAiScreen({super.key});

  @override
  State<PianoAiScreen> createState() => _PianoAiScreenState();
}

class _PianoAiScreenState extends State<PianoAiScreen> {
  int _tab = 0;
  PianoAiService? _service;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _service = PianoAiScope.of(context);
  }

  @override
  void dispose() {
    final service = _service;
    if (service != null) unawaited(service.pauseLiveTools());
    super.dispose();
  }

  Future<void> _action(Future<PianoActionResult> action) async {
    final result = await action;
    if (!mounted) return;
    _message(result.message, result.success);
  }

  Future<void> _playKey(PianoAiService service, int midi) async {
    final result = await service.playKey(midi);
    if (!mounted || result.success) return;
    _message(result.message, false);
  }

  void _message(String text, bool success) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          backgroundColor: success ? AppColors.surfaceLight : AppColors.darkRed,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final service = PianoAiScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _PianoBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final padding = constraints.maxWidth >= 900 ? 42.0 : 20.0;
                return ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(padding, 18, padding, 48),
                  children: [
                    const _PianoHeader(),
                    const SizedBox(height: 20),
                    _SessionStrip(
                      service: service,
                      onFinish: () => _action(service.finishSession()),
                    ),
                    const SizedBox(height: 18),
                    _StudioTabs(
                      selected: _tab,
                      onSelected: (value) => setState(() => _tab = value),
                    ),
                    const SizedBox(height: 24),
                    if (_tab == 0)
                      _ScaleTab(
                        service: service,
                        onAction: _action,
                        onKey: (midi) => _playKey(service, midi),
                      )
                    else if (_tab == 1)
                      _ChordTab(
                        service: service,
                        onAction: _action,
                        onComplete: () {
                          final result = service.markChordComplete();
                          _message(result.message, result.success);
                        },
                        onKey: (midi) => _playKey(service, midi),
                      )
                    else if (_tab == 2)
                      _FingeringTab(
                        service: service,
                        onAction: _action,
                        onKey: (midi) => _playKey(service, midi),
                      )
                    else
                      _SightReadingTab(
                        service: service,
                        onAction: _action,
                        onAnswer: (answer) {
                          final result = service.submitSightAnswer(answer);
                          _message(result.message, result.success);
                        },
                        onKey: (midi) => _playKey(service, midi),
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

class _PianoHeader extends StatelessWidget {
  const _PianoHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: () => Navigator.maybePop(context),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.white,
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PHASE 4.2',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Piano AI Studio',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: AppColors.primaryRed.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.piano_rounded, color: AppColors.brightRed),
        ),
      ],
    );
  }
}

class _SessionStrip extends StatelessWidget {
  const _SessionStrip({required this.service, required this.onFinish});

  final PianoAiService service;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: service.sessionActive
                  ? AppColors.primaryRed.withValues(alpha: 0.18)
                  : AppColors.surfaceLight,
              shape: BoxShape.circle,
            ),
            child: Icon(
              service.sessionActive ? Icons.timer_rounded : Icons.play_arrow,
              color: service.sessionActive
                  ? AppColors.brightRed
                  : AppColors.textSecondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.sessionActive
                      ? 'Piano practice active'
                      : 'Play any key to begin',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${service.completedScaleCycles} scales • '
                  '${service.completedChordCount} chords • '
                  '${service.sightCorrect} notes',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
          Text(
            service.sessionTimeLabel,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (service.sessionActive) ...[
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Finish and save',
              onPressed: onFinish,
              icon: const Icon(Icons.stop_circle_rounded),
              color: AppColors.brightRed,
            ),
          ],
        ],
      ),
    );
  }
}

class _StudioTabs extends StatelessWidget {
  const _StudioTabs({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    (Icons.stairs_rounded, 'Scales'),
    (Icons.grid_view_rounded, 'Chords'),
    (Icons.pan_tool_alt_rounded, 'Fingering'),
    (Icons.music_note_rounded, 'Sight Read'),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final active = selected == index;
          return Padding(
            padding: EdgeInsets.only(right: index == _tabs.length - 1 ? 0 : 8),
            child: ChoiceChip(
              selected: active,
              onSelected: (_) => onSelected(index),
              avatar: Icon(
                _tabs[index].$1,
                size: 16,
                color: active ? AppColors.white : AppColors.textSecondary,
              ),
              label: Text(_tabs[index].$2),
              labelStyle: TextStyle(
                color: active ? AppColors.white : AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
              selectedColor: AppColors.primaryRed,
              backgroundColor: AppColors.surface,
              side: BorderSide(
                color: active ? AppColors.primaryRed : AppColors.border,
              ),
              showCheckmark: false,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            ),
          );
        }),
      ),
    );
  }
}

class _ScaleTab extends StatelessWidget {
  const _ScaleTab({
    required this.service,
    required this.onAction,
    required this.onKey,
  });

  final PianoAiService service;
  final Future<void> Function(Future<PianoActionResult>) onAction;
  final ValueChanged<int> onKey;

  @override
  Widget build(BuildContext context) {
    final settings = service.settings;
    final highlighted = service.isScalePlaying
        ? {service.activeScaleMidi}
        : settings.scaleMidi.toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          eyebrow: 'SCALE PRACTICE',
          title: 'Learn every note in order',
          subtitle: 'Choose a root and scale, then follow the guided keyboard.',
        ),
        const SizedBox(height: 17),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('ROOT NOTE'),
              const SizedBox(height: 10),
              _RootPicker(
                selected: settings.rootIndex,
                onSelected: (value) => unawaited(service.selectRoot(value)),
              ),
              const SizedBox(height: 20),
              const _FieldLabel('SCALE TYPE'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PianoScaleType.values.map((type) {
                  return _OptionChip(
                    label: type.label,
                    selected: settings.scaleType == type,
                    onTap: () => unawaited(service.selectScaleType(type)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              _TempoControl(service: service),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      settings.scaleName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _StatusPill(
                    text: service.isScalePlaying
                        ? pianoNoteName(service.activeScaleMidi)
                        : '${settings.bpm} BPM',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                settings.scaleType.formula,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: List.generate(settings.scaleNotes.length, (index) {
                  final active =
                      service.isScalePlaying &&
                      index == service.currentScaleStep;
                  return _NoteBadge(
                    text: settings.scaleNotes[index],
                    active: active,
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _PianoKeyboard(highlighted: highlighted, onKey: onKey),
        const SizedBox(height: 16),
        _PrimaryButton(
          icon: service.isScalePlaying
              ? Icons.stop_rounded
              : Icons.play_arrow_rounded,
          label: service.isScalePlaying
              ? 'Stop Scale Guide'
              : 'Start Scale Guide',
          busy: service.isPreparing,
          onPressed: () => onAction(service.toggleScaleGuide()),
        ),
      ],
    );
  }
}

class _ChordTab extends StatelessWidget {
  const _ChordTab({
    required this.service,
    required this.onAction,
    required this.onComplete,
    required this.onKey,
  });

  final PianoAiService service;
  final Future<void> Function(Future<PianoActionResult>) onAction;
  final VoidCallback onComplete;
  final ValueChanged<int> onKey;

  @override
  Widget build(BuildContext context) {
    final chord = service.selectedChord;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          eyebrow: 'CHORD TRAINING',
          title: 'Build clean piano chords',
          subtitle: 'See the notes and suggested right-hand fingers together.',
        ),
        const SizedBox(height: 17),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('CHOOSE CHORD'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PianoChord.library.map((item) {
                  return _OptionChip(
                    label: item.name,
                    selected: item.id == chord.id,
                    onTap: () => unawaited(service.selectChord(item.id)),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      chord.fullName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _StatusPill(text: chord.level),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                chord.formula,
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: List.generate(chord.fingers.length, (index) {
                  return Expanded(
                    child: _FingerCard(
                      note: chord.noteNames[index],
                      finger: chord.fingers[index],
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _PianoKeyboard(highlighted: chord.midiNotes.toSet(), onKey: onKey),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _PrimaryButton(
                icon: Icons.volume_up_rounded,
                label: 'Play Chord',
                busy: service.isPreparing,
                onPressed: () => onAction(service.playChord()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onComplete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.white,
                  side: const BorderSide(color: AppColors.primaryRed),
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Mark Complete'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FingeringTab extends StatelessWidget {
  const _FingeringTab({
    required this.service,
    required this.onAction,
    required this.onKey,
  });

  final PianoAiService service;
  final Future<void> Function(Future<PianoActionResult>) onAction;
  final ValueChanged<int> onKey;

  @override
  Widget build(BuildContext context) {
    final exercise = service.selectedFingering;
    final notes = service.settings.fingeringMidi;
    final highlighted = service.isFingeringPlaying
        ? {service.activeFingeringMidi}
        : notes.toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          eyebrow: 'FINGERING COACH',
          title: 'Train smooth hand movement',
          subtitle: 'Follow each note and finger number at your chosen tempo.',
        ),
        const SizedBox(height: 17),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('EXERCISE'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PianoFingeringExercise.exercises.map((item) {
                  return _OptionChip(
                    label: item.name,
                    selected: item.id == exercise.id,
                    onTap: () => unawaited(service.selectFingering(item.id)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              const _FieldLabel('ROOT NOTE'),
              const SizedBox(height: 10),
              _RootPicker(
                selected: service.settings.rootIndex,
                onSelected: (value) => unawaited(service.selectRoot(value)),
              ),
              const SizedBox(height: 20),
              _TempoControl(service: service),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      exercise.name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _StatusPill(
                    text: service.isFingeringPlaying
                        ? 'Finger ${service.activeFinger}'
                        : exercise.hand,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                exercise.tip,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 15),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(notes.length, (index) {
                    final active =
                        service.isFingeringPlaying &&
                        index == service.currentFingeringStep;
                    return Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: _FingerStep(
                        note: pianoNoteName(notes[index], includeOctave: false),
                        finger: exercise.fingers[index],
                        active: active,
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _PianoKeyboard(highlighted: highlighted, onKey: onKey),
        const SizedBox(height: 16),
        _PrimaryButton(
          icon: service.isFingeringPlaying
              ? Icons.stop_rounded
              : Icons.play_arrow_rounded,
          label: service.isFingeringPlaying
              ? 'Stop Fingering Guide'
              : 'Start Guided Fingering',
          busy: service.isPreparing,
          onPressed: () => onAction(service.toggleFingeringGuide()),
        ),
      ],
    );
  }
}

class _SightReadingTab extends StatelessWidget {
  const _SightReadingTab({
    required this.service,
    required this.onAction,
    required this.onAnswer,
    required this.onKey,
  });

  final PianoAiService service;
  final Future<void> Function(Future<PianoActionResult>) onAction;
  final ValueChanged<String> onAnswer;
  final ValueChanged<int> onKey;

  @override
  Widget build(BuildContext context) {
    final note = service.sightNote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          eyebrow: 'SIGHT READING',
          title: 'Read notes faster',
          subtitle: 'Identify the note on the staff before using Listen.',
        ),
        const SizedBox(height: 17),
        _Panel(
          child: Column(
            children: [
              Row(
                children: [
                  _ScoreBox(value: '${service.sightCorrect}', label: 'CORRECT'),
                  const SizedBox(width: 8),
                  _ScoreBox(
                    value: '${service.sightAccuracy.round()}%',
                    label: 'ACCURACY',
                  ),
                  const SizedBox(width: 8),
                  _ScoreBox(
                    value: '${service.sightAttempts}',
                    label: 'ATTEMPTS',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                height: 190,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F5EC),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: CustomPaint(
                  painter: _MusicStaffPainter(note.midi),
                  child: const SizedBox.expand(),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                service.sightFeedback ?? 'Which note is this?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: service.sightFeedback?.startsWith('Correct') == true
                      ? const Color(0xFF71D99A)
                      : AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: const ['C', 'D', 'E', 'F', 'G', 'A', 'B']
                    .map(
                      (name) => SizedBox(
                        width: 44,
                        height: 44,
                        child: FilledButton(
                          onPressed: () => onAnswer(name),
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: AppColors.surfaceLight,
                            foregroundColor: AppColors.white,
                          ),
                          child: Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: service.isPreparing
                    ? null
                    : () => onAction(service.playSightNote()),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.white,
                  side: const BorderSide(color: AppColors.primaryRed),
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.hearing_rounded),
                label: Text(service.isPreparing ? 'Preparing…' : 'Listen'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _PianoKeyboard(highlighted: {note.midi}, onKey: onKey),
      ],
    );
  }
}

class _PianoKeyboard extends StatelessWidget {
  const _PianoKeyboard({required this.highlighted, required this.onKey});

  final Set<int> highlighted;
  final ValueChanged<int> onKey;

  static const _whiteNotes = [
    60,
    62,
    64,
    65,
    67,
    69,
    71,
    72,
    74,
    76,
    77,
    79,
    81,
    83,
  ];
  static const _blackNotes = [
    (61, 0),
    (63, 1),
    (66, 3),
    (68, 4),
    (70, 5),
    (73, 7),
    (75, 8),
    (78, 10),
    (80, 11),
    (82, 12),
  ];

  @override
  Widget build(BuildContext context) {
    const whiteWidth = 48.0;
    const keyboardWidth = whiteWidth * 14;
    return _Panel(
      padding: const EdgeInsets.fromLTRB(13, 13, 13, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.swipe_rounded, size: 15, color: AppColors.brightRed),
              SizedBox(width: 7),
              Text(
                '2-OCTAVE PIANO • TAP ANY KEY',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: keyboardWidth,
              height: 174,
              child: Stack(
                children: [
                  Row(
                    children: _whiteNotes.map((midi) {
                      final active = highlighted.contains(midi);
                      return GestureDetector(
                        onTap: () => onKey(midi),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: whiteWidth,
                          height: 174,
                          alignment: Alignment.bottomCenter,
                          padding: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFFFFCED1)
                                : const Color(0xFFF4F1E9),
                            border: Border.all(color: const Color(0xFF3A3A3A)),
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(7),
                            ),
                          ),
                          child: Text(
                            pianoNoteName(midi),
                            style: TextStyle(
                              color: active
                                  ? AppColors.primaryRed
                                  : const Color(0xFF353535),
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  for (final item in _blackNotes)
                    Positioned(
                      left: (item.$2 + 1) * whiteWidth - 15,
                      top: 0,
                      child: GestureDetector(
                        onTap: () => onKey(item.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: 30,
                          height: 105,
                          alignment: Alignment.bottomCenter,
                          padding: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: highlighted.contains(item.$1)
                                ? AppColors.primaryRed
                                : const Color(0xFF151515),
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(6),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black54,
                                blurRadius: 5,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            pianoNoteName(item.$1, includeOctave: false),
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 7,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TempoControl extends StatelessWidget {
  const _TempoControl({required this.service});

  final PianoAiService service;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: _FieldLabel('TEMPO')),
            Text(
              '${service.settings.bpm} BPM',
              style: const TextStyle(
                color: AppColors.brightRed,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        Slider(
          value: service.settings.bpm.toDouble(),
          min: 40,
          max: 180,
          divisions: 28,
          activeColor: AppColors.primaryRed,
          inactiveColor: AppColors.surfaceLight,
          onChanged: (value) => unawaited(service.setBpm(value.round())),
        ),
      ],
    );
  }
}

class _RootPicker extends StatelessWidget {
  const _RootPicker({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: List.generate(pianoNoteNames.length, (index) {
        return _OptionChip(
          label: pianoNoteNames[index],
          selected: index == selected,
          onTap: () => onSelected(index),
        );
      }),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: AppColors.brightRed,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(18)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 8,
        fontWeight: FontWeight.w900,
        letterSpacing: 1,
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryRed
              : AppColors.surfaceLight.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primaryRed : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.white : AppColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.brightRed,
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _NoteBadge extends StatelessWidget {
  const _NoteBadge({required this.text, required this.active});

  final String text;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? AppColors.primaryRed : AppColors.surfaceLight,
        shape: BoxShape.circle,
        border: Border.all(
          color: active ? AppColors.brightRed : AppColors.border,
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _FingerCard extends StatelessWidget {
  const _FingerCard({required this.note, required this.finger});

  final String note;
  final int finger;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            note,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Finger $finger',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 8),
          ),
        ],
      ),
    );
  }
}

class _FingerStep extends StatelessWidget {
  const _FingerStep({
    required this.note,
    required this.finger,
    required this.active,
  });

  final String note;
  final int finger;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 53,
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        color: active ? AppColors.primaryRed : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: active ? AppColors.brightRed : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Text(
            note,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$finger',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreBox extends StatelessWidget {
  const _ScoreBox({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 7,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.icon,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryRed,
        foregroundColor: AppColors.white,
        disabledBackgroundColor: AppColors.surfaceLight,
        minimumSize: const Size.fromHeight(52),
      ),
      icon: busy
          ? const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon),
      label: Text(busy ? 'Preparing piano…' : label),
    );
  }
}

class _MusicStaffPainter extends CustomPainter {
  const _MusicStaffPainter(this.midi);

  final int midi;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF272727)
      ..strokeWidth = 1.5;
    final notePaint = Paint()..color = AppColors.primaryRed;
    const spacing = 18.0;
    final left = size.width * 0.18;
    final right = size.width * 0.88;
    final bottom = size.height * 0.68;

    for (var index = 0; index < 5; index++) {
      final y = bottom - index * spacing;
      canvas.drawLine(Offset(left, y), Offset(right, y), linePaint);
    }

    final clef = TextPainter(
      text: const TextSpan(
        text: '𝄞',
        style: TextStyle(color: Color(0xFF202020), fontSize: 67),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    clef.paint(canvas, Offset(left + 4, bottom - spacing * 4.7));

    final step = switch (midi) {
      60 => -3,
      62 => -2,
      64 => -1,
      65 => 0,
      67 => 1,
      69 => 2,
      71 => 3,
      72 => 4,
      74 => 5,
      76 => 6,
      77 => 7,
      79 => 8,
      81 => 9,
      83 => 10,
      _ => 0,
    };
    final center = Offset(size.width * 0.62, bottom - step * spacing / 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.18);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 25, height: 17),
      notePaint,
    );
    canvas.restore();
    canvas.drawLine(
      Offset(center.dx + 11, center.dy),
      Offset(center.dx + 11, center.dy - 56),
      notePaint..strokeWidth = 4,
    );
    if (step <= -2) {
      canvas.drawLine(
        Offset(center.dx - 18, center.dy),
        Offset(center.dx + 18, center.dy),
        linePaint,
      );
    }
    if (step >= 10) {
      canvas.drawLine(
        Offset(center.dx - 18, center.dy),
        Offset(center.dx + 18, center.dy),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MusicStaffPainter oldDelegate) {
    return oldDelegate.midi != midi;
  }
}

class _PianoBackground extends StatelessWidget {
  const _PianoBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF090909), AppColors.black, Color(0xFF020202)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: CustomPaint(painter: _PianoGlowPainter()),
    );
  }
}

class _PianoGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              AppColors.primaryRed.withValues(alpha: 0.13),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.82, size.height * 0.07),
              radius: size.width * 0.72,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.07),
      size.width * 0.72,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
