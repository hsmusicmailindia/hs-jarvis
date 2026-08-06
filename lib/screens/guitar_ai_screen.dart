import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../models/guitar_ai.dart';
import '../services/guitar_ai_service.dart';
import '../theme/app_theme.dart';

class GuitarAiScreen extends StatefulWidget {
  const GuitarAiScreen({super.key});

  @override
  State<GuitarAiScreen> createState() => _GuitarAiScreenState();
}

class _GuitarAiScreenState extends State<GuitarAiScreen> {
  int _tab = 0;
  GuitarAiService? _service;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _service = GuitarAiScope.of(context);
  }

  @override
  void dispose() {
    final service = _service;
    if (service != null) unawaited(service.pauseLiveTools());
    super.dispose();
  }

  Future<void> _toggleTuner(GuitarAiService service) async {
    final result = await service.toggleTuner();
    if (!mounted) return;
    _message(result.message, result.success);
  }

  Future<void> _finish(GuitarAiService service) async {
    final result = await service.finishSession();
    if (!mounted) return;
    _message(result.message, result.success);
  }

  void _completeChord(GuitarAiService service) {
    final result = service.markChordComplete();
    _message(result.message, result.success);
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
    final service = GuitarAiScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _GuitarBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final padding = constraints.maxWidth >= 900 ? 42.0 : 20.0;
                return ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(padding, 18, padding, 48),
                  children: [
                    const _GuitarHeader(),
                    const SizedBox(height: 20),
                    _SessionStrip(
                      service: service,
                      onFinish: () => _finish(service),
                    ),
                    const SizedBox(height: 18),
                    _StudioTabs(
                      selected: _tab,
                      onSelected: (value) => setState(() => _tab = value),
                    ),
                    const SizedBox(height: 24),
                    if (_tab == 0)
                      _TunerTab(
                        service: service,
                        onToggle: () => _toggleTuner(service),
                      )
                    else if (_tab == 1)
                      _ChordTab(
                        service: service,
                        onComplete: () => _completeChord(service),
                      )
                    else if (_tab == 2)
                      _StrummingTab(service: service)
                    else
                      _SongPracticeTab(service: service),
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

class _GuitarHeader extends StatelessWidget {
  const _GuitarHeader();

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
                'PHASE 4.1',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Guitar AI Studio',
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
          child: const Icon(
            Icons.music_note_rounded,
            color: AppColors.brightRed,
          ),
        ),
      ],
    );
  }
}

class _SessionStrip extends StatelessWidget {
  const _SessionStrip({required this.service, required this.onFinish});

  final GuitarAiService service;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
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
                      ? 'Guitar practice active'
                      : 'Practice starts with any tool',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${service.tunedStringCount} strings • ${service.completedChordCount} chords',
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

  static const _items = [
    ('Tuner', Icons.tune_rounded),
    ('Chords', Icons.grid_view_rounded),
    ('Strum', Icons.waves_rounded),
    ('Songs', Icons.queue_music_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_items.length, (index) {
        final active = selected == index;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == _items.length - 1 ? 0 : 7),
            child: InkWell(
              onTap: () => onSelected(index),
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: active ? AppColors.primaryRed : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: active ? AppColors.primaryRed : AppColors.border,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      _items[index].$2,
                      color: active ? AppColors.white : AppColors.textSecondary,
                      size: 18,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _items[index].$1,
                      style: TextStyle(
                        color: active
                            ? AppColors.white
                            : AppColors.textSecondary,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _TunerTab extends StatelessWidget {
  const _TunerTab({required this.service, required this.onToggle});

  final GuitarAiService service;
  final VoidCallback onToggle;

  Color get _statusColor {
    if (service.isInTune) return AppColors.success;
    if (service.hasSignal) return AppColors.warning;
    return AppColors.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(23),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(
              colors: [Color(0xFF251012), AppColors.surface, Color(0xFF090909)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: service.isInTune
                  ? AppColors.success.withValues(alpha: 0.65)
                  : AppColors.primaryRed.withValues(alpha: 0.38),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const _Eyebrow('SMART GUITAR TUNER'),
                  const Spacer(),
                  _LivePill(active: service.tunerActive),
                ],
              ),
              const SizedBox(height: 26),
              Text(
                service.targetNote,
                style: TextStyle(
                  color: _statusColor,
                  fontSize: 66,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                service.hasSignal
                    ? '${service.pitch.frequency.toStringAsFixed(1)} Hz'
                    : '${service.targetFrequency.toStringAsFixed(2)} Hz target',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 25),
              _TuningMeter(
                deviation: service.displayDeviation,
                active: service.hasSignal,
                inTune: service.isInTune,
              ),
              const SizedBox(height: 14),
              Text(
                service.tuningStatus,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _statusColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                service.hasSignal
                    ? '${service.centsDeviation >= 0 ? '+' : ''}${service.centsDeviation.toStringAsFixed(1)} cents'
                    : 'Play one string at a time in a quiet room',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                ),
              ),
              const SizedBox(height: 23),
              FilledButton.icon(
                onPressed: onToggle,
                icon: Icon(
                  service.tunerActive ? Icons.stop_rounded : Icons.mic_rounded,
                ),
                label: Text(
                  service.tunerActive ? 'Stop Listening' : 'Start Smart Tuner',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const _SectionTitle(
          title: 'Choose string',
          subtitle: 'Use automatic detection or select a string manually',
        ),
        const SizedBox(height: 12),
        _Panel(
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Auto String Detection',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'AI selects the nearest guitar string',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: service.settings.autoString,
                    onChanged: service.setAutoString,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: List.generate(6, (index) {
                  final active = service.targetStringIndex == index;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: index == 5 ? 0 : 6),
                      child: InkWell(
                        onTap: () => service.selectString(index),
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primaryRed
                                : AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: active
                                  ? AppColors.brightRed
                                  : AppColors.border,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                service.tuning.notes[index].replaceAll(
                                  RegExp(r'\d'),
                                  '',
                                ),
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${6 - index}',
                                style: TextStyle(
                                  color: active
                                      ? const Color(0xFFFFD6D8)
                                      : AppColors.textSecondary,
                                  fontSize: 7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const _SectionTitle(
          title: 'Tuning presets',
          subtitle: 'Standard, alternate and Indian-fusion tunings',
        ),
        const SizedBox(height: 12),
        _TuningPresetList(service: service),
      ],
    );
  }
}

class _TuningMeter extends StatelessWidget {
  const _TuningMeter({
    required this.deviation,
    required this.active,
    required this.inTune,
  });

  final double deviation;
  final bool active;
  final bool inTune;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 42,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final position = ((deviation + 50) / 100)
                  .clamp(0.0, 1.0)
                  .toDouble();
              return Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    top: 18,
                    bottom: 18,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.warning,
                            AppColors.success,
                            AppColors.warning,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: constraints.maxWidth * position - 10,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 90),
                      width: 20,
                      height: 38,
                      decoration: BoxDecoration(
                        color: active
                            ? inTune
                                  ? AppColors.success
                                  : AppColors.white
                            : AppColors.textSecondary,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: AppColors.white.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 10,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    bottom: 0,
                    child: Text(
                      'FLAT',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 7,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: Text(
                      'SHARP',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 7,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TuningPresetList extends StatelessWidget {
  const _TuningPresetList({required this.service});

  final GuitarAiService service;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: GuitarTuning.presets.map((tuning) {
        final active = tuning.id == service.settings.tuningId;
        return Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: InkWell(
            onTap: () => service.selectTuning(tuning.id),
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primaryRed.withValues(alpha: 0.15)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? AppColors.primaryRed : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tuning.label,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tuning.shortLabel,
                          style: const TextStyle(
                            color: AppColors.brightRed,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tuning.description,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    active ? Icons.check_circle_rounded : Icons.chevron_right,
                    color: active
                        ? AppColors.brightRed
                        : AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ChordTab extends StatelessWidget {
  const _ChordTab({required this.service, required this.onComplete});

  final GuitarAiService service;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final chord = service.selectedChord;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Chord Trainer',
          subtitle: 'Learn essential open chords and clean finger placement',
        ),
        const SizedBox(height: 13),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: GuitarChord.library.map((item) {
            final active = item.id == chord.id;
            return ChoiceChip(
              selected: active,
              onSelected: (_) => service.selectChord(item.id),
              label: Text(item.name),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        _Panel(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 590;
              final diagram = SizedBox(
                width: wide ? 250 : double.infinity,
                height: 285,
                child: CustomPaint(painter: _ChordDiagramPainter(chord)),
              );
              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Eyebrow('CURRENT CHORD'),
                  const SizedBox(height: 8),
                  Text(
                    chord.fullName,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  _Tag(label: chord.difficulty),
                  const SizedBox(height: 17),
                  Text(
                    chord.tip,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onComplete,
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Mark Chord Complete'),
                    ),
                  ),
                ],
              );
              if (wide) {
                return Row(
                  children: [
                    diagram,
                    const SizedBox(width: 24),
                    Expanded(child: details),
                  ],
                );
              }
              return Column(
                children: [diagram, const SizedBox(height: 18), details],
              );
            },
          ),
        ),
        const SizedBox(height: 22),
        _StatsRow(
          values: [
            ('${service.completedChordCount}', 'THIS SESSION'),
            ('8', 'CHORD LIBRARY'),
            ('${service.completedSessions}', 'SAVED SESSIONS'),
          ],
        ),
      ],
    );
  }
}

class _ChordDiagramPainter extends CustomPainter {
  const _ChordDiagramPainter(this.chord);

  final GuitarChord chord;

  @override
  void paint(Canvas canvas, Size size) {
    final left = size.width * 0.14;
    final right = size.width * 0.86;
    const top = 54.0;
    final bottom = size.height - 24;
    final stringGap = (right - left) / 5;
    final fretGap = (bottom - top) / 4;
    final linePaint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.75)
      ..strokeWidth = 1.4;
    final nutPaint = Paint()
      ..color = AppColors.textPrimary
      ..strokeWidth = 5;

    for (var string = 0; string < 6; string++) {
      final x = left + stringGap * string;
      canvas.drawLine(Offset(x, top), Offset(x, bottom), linePaint);
    }
    for (var fret = 0; fret <= 4; fret++) {
      final y = top + fretGap * fret;
      canvas.drawLine(
        Offset(left, y),
        Offset(right, y),
        fret == 0 ? nutPaint : linePaint,
      );
    }

    for (var string = 0; string < 6; string++) {
      final fret = chord.frets[string];
      final x = left + stringGap * string;
      if (fret > 0) {
        final y = top + fretGap * (fret - 0.5);
        canvas.drawCircle(
          Offset(x, y),
          12,
          Paint()..color = AppColors.primaryRed,
        );
        _text(canvas, '$fret', Offset(x, y), AppColors.white, 10);
      } else {
        _text(
          canvas,
          fret == 0 ? 'O' : '×',
          Offset(x, 28),
          fret == 0 ? AppColors.success : AppColors.textSecondary,
          13,
        );
      }
    }
  }

  void _text(
    Canvas canvas,
    String value,
    Offset center,
    Color color,
    double size,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _ChordDiagramPainter oldDelegate) =>
      oldDelegate.chord.id != chord.id;
}

class _StrummingTab extends StatelessWidget {
  const _StrummingTab({required this.service});

  final GuitarAiService service;

  @override
  Widget build(BuildContext context) {
    final pattern = service.strummingPattern;
    final playing = service.isStrumming && !service.isSongMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Strumming Trainer',
          subtitle: 'Build steady down-up movement with a guided pulse',
        ),
        const SizedBox(height: 13),
        _Panel(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Eyebrow('CURRENT PATTERN'),
                        const SizedBox(height: 6),
                        Text(
                          pattern.name,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Tag(label: pattern.level),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: List.generate(pattern.strokes.length, (index) {
                  final active = playing && service.currentStrumStep == index;
                  final stroke = pattern.strokes[index];
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: index == 7 ? 0 : 5),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 100),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primaryRed
                              : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: active
                                ? AppColors.brightRed
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              stroke,
                              style: TextStyle(
                                color: stroke == '-'
                                    ? AppColors.textSecondary
                                    : AppColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              pattern.count[index],
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    playing ? service.currentStroke : 'READY',
                    style: const TextStyle(
                      color: AppColors.brightRed,
                      fontSize: 35,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (playing) ...[
                    const SizedBox(width: 12),
                    Icon(
                      service.currentStroke == 'U'
                          ? Icons.arrow_upward_rounded
                          : service.currentStroke == 'D'
                          ? Icons.arrow_downward_rounded
                          : Icons.remove_rounded,
                      color: AppColors.brightRed,
                      size: 30,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: service.toggleStrumming,
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(playing ? 'Pause Strumming' : 'Start Strumming'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const _SectionTitle(
          title: 'Pattern & tempo',
          subtitle: 'Choose a groove and practise slowly first',
        ),
        const SizedBox(height: 12),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: StrummingPattern.patterns.map((item) {
                  return ChoiceChip(
                    selected: item.id == pattern.id,
                    onSelected: (_) => service.selectStrummingPattern(item.id),
                    label: Text(item.name),
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(child: _Eyebrow('TEMPO')),
                  Text(
                    '${service.settings.strummingBpm} BPM',
                    style: const TextStyle(
                      color: AppColors.brightRed,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              _DeferredSlider(
                value: service.settings.strummingBpm.toDouble(),
                min: 40,
                max: 180,
                divisions: 140,
                onChangeEnd: (value) => service.setStrummingBpm(value.round()),
              ),
              Wrap(
                spacing: 8,
                children: [60, 80, 100, 120].map((bpm) {
                  return ActionChip(
                    onPressed: () => service.setStrummingBpm(bpm),
                    label: Text('$bpm'),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _StatsRow(
          values: [
            ('${service.strummingCycles}', 'CYCLES'),
            ('${service.settings.strummingBpm}', 'BPM'),
            ('${service.totalPracticeMinutes}', 'TOTAL MIN'),
          ],
        ),
      ],
    );
  }
}

class _SongPracticeTab extends StatelessWidget {
  const _SongPracticeTab({required this.service});

  final GuitarAiService service;

  @override
  Widget build(BuildContext context) {
    final song = service.selectedSong;
    final playing = service.isStrumming && service.isSongMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Guitar Song Practice',
          subtitle: 'Practise chord changes inside complete musical loops',
        ),
        const SizedBox(height: 13),
        Column(
          children: GuitarSongExercise.exercises.map((item) {
            final active = item.id == song.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: InkWell(
                onTap: () => service.selectSong(item.id),
                borderRadius: BorderRadius.circular(22),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primaryRed.withValues(alpha: 0.15)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: active ? AppColors.primaryRed : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 47,
                        height: 47,
                        decoration: BoxDecoration(
                          color: AppColors.primaryRed.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.queue_music_rounded,
                          color: AppColors.brightRed,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.chords.join('  •  '),
                              style: const TextStyle(
                                color: AppColors.brightRed,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${item.bpm} BPM • ${item.difficulty}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (active)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.brightRed,
                        ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              colors: [
                AppColors.brightRed,
                AppColors.primaryRed,
                AppColors.darkRed,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'NOW PRACTISING',
                          style: TextStyle(
                            color: Color(0xFFFFD5D8),
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          song.title,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Tag(label: '${song.bpm} BPM', light: true),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: List.generate(song.chords.length, (index) {
                  final active =
                      playing && service.currentSongChordIndex == index;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: index == song.chords.length - 1 ? 0 : 8,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.white
                              : AppColors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          song.chords[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: active ? AppColors.black : AppColors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),
              Text(
                'Pattern: ${StrummingPattern.byId(song.patternId).name}',
                style: const TextStyle(
                  color: Color(0xFFFFD7D9),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: service.toggleSongPractice,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                  ),
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(playing ? 'Pause Song Loop' : 'Start Song Loop'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _StatsRow(
          values: [
            ('${service.strummingCycles}', 'SONG CYCLES'),
            ('${service.completedSessions}', 'SESSIONS'),
            ('${service.totalPracticeMinutes}', 'TOTAL MIN'),
          ],
        ),
      ],
    );
  }
}

class _DeferredSlider extends StatefulWidget {
  const _DeferredSlider({
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChangeEnd,
  });

  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChangeEnd;

  @override
  State<_DeferredSlider> createState() => _DeferredSliderState();
}

class _DeferredSliderState extends State<_DeferredSlider> {
  late double _value = widget.value;

  @override
  void didUpdateWidget(covariant _DeferredSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _value = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    return Slider(
      value: _value.clamp(widget.min, widget.max).toDouble(),
      min: widget.min,
      max: widget.max,
      divisions: widget.divisions,
      activeColor: AppColors.primaryRed,
      inactiveColor: AppColors.border,
      onChanged: (value) => setState(() => _value = value),
      onChangeEnd: widget.onChangeEnd,
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.values});

  final List<(String, String)> values;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(values.length, (index) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == values.length - 1 ? 0 : 9),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 7),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Text(
                    values[index].$1,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    values[index].$2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 7,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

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
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.brightRed,
        fontSize: 9,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.light = false});

  final String label;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: light
            ? AppColors.white.withValues(alpha: 0.16)
            : AppColors.primaryRed.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: light ? AppColors.white : AppColors.brightRed,
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: active
            ? AppColors.primaryRed.withValues(alpha: 0.20)
            : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        active ? 'LISTENING' : 'READY',
        style: TextStyle(
          color: active ? AppColors.brightRed : AppColors.textSecondary,
          fontSize: 7,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _GuitarBackground extends StatelessWidget {
  const _GuitarBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF090909), AppColors.black, Color(0xFF020202)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
