import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app.dart';
import '../models/rhythm_settings.dart';
import '../services/rhythm_service.dart';
import '../theme/app_theme.dart';

class RhythmStudioScreen extends StatelessWidget {
  const RhythmStudioScreen({super.key});

  Future<void> _toggle(BuildContext context, RhythmService service) async {
    final result = await service.togglePlayback();
    if (!context.mounted) return;
    _message(context, result.message, result.success);
  }

  Future<void> _finish(BuildContext context, RhythmService service) async {
    final result = await service.finishSession();
    if (!context.mounted) return;
    _message(context, result.message, result.success);
  }

  void _tap(BuildContext context, RhythmService service) {
    final result = service.registerTap();
    if (!result.success) _message(context, result.message, false);
  }

  void _message(BuildContext context, String text, bool success) {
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
    final service = RhythmScope.of(context);
    final settings = service.settings;
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _RhythmBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth >= 900
                    ? 42.0
                    : 20.0;
                return ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    18,
                    horizontalPadding,
                    48,
                  ),
                  children: [
                    const _RhythmHeader(),
                    const SizedBox(height: 22),
                    _PlayerHero(
                      service: service,
                      onToggle: () => _toggle(context, service),
                      onFinish: () => _finish(context, service),
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(
                      title: 'Taal visualizer',
                      subtitle: 'Follow every matra, bol, sam, tali and khali',
                    ),
                    const SizedBox(height: 13),
                    _Panel(
                      child: _BeatGrid(
                        taal: settings.taal,
                        activeBeat: service.currentBeat,
                        playing: service.isPlaying,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(
                      title: 'Choose your taal',
                      subtitle: 'Six essential Indian rhythm cycles',
                    ),
                    const SizedBox(height: 13),
                    _TaalSelector(
                      selected: settings.taal,
                      onSelected: (value) => service.updateSettings(
                        settings.copyWith(taal: value),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(
                      title: 'Rhythm controls',
                      subtitle: 'Set tempo, sound and playback level',
                    ),
                    const SizedBox(height: 13),
                    _Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(child: _InputLabel('Tempo')),
                              Text(
                                '${settings.bpm} BPM',
                                style: const TextStyle(
                                  color: AppColors.brightRed,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          _DeferredSlider(
                            value: settings.bpm.toDouble(),
                            min: 40,
                            max: 220,
                            divisions: 180,
                            onChangeEnd: (value) => service.updateSettings(
                              settings.copyWith(bpm: value.round()),
                            ),
                          ),
                          _QuickTempo(
                            selected: settings.bpm,
                            onSelected: (value) => service.updateSettings(
                              settings.copyWith(bpm: value),
                            ),
                          ),
                          const SizedBox(height: 24),
                          const _InputLabel('Sound'),
                          const SizedBox(height: 10),
                          _SoundModeSelector(
                            selected: settings.soundMode,
                            onSelected: (value) => service.updateSettings(
                              settings.copyWith(soundMode: value),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              const Expanded(child: _InputLabel('Volume')),
                              Text(
                                '${(settings.volume * 100).round()}%',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          _DeferredSlider(
                            value: settings.volume,
                            min: 0.1,
                            max: 1,
                            divisions: 18,
                            onChangeEnd: (value) => service.updateSettings(
                              settings.copyWith(volume: value),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(
                      title: 'Tap Trainer',
                      subtitle: 'Tap with the matra and build rhythm accuracy',
                    ),
                    const SizedBox(height: 13),
                    _TapTrainer(
                      service: service,
                      onToggle: (value) => service.updateSettings(
                        settings.copyWith(clapTrainerEnabled: value),
                      ),
                      onTap: () => _tap(context, service),
                    ),
                    const SizedBox(height: 28),
                    _PracticeSummary(
                      service: service,
                      onTarget: (value) => service.updateSettings(
                        settings.copyWith(targetMinutes: value),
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

class _RhythmHeader extends StatelessWidget {
  const _RhythmHeader();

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
                'PHASE 4.0',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'AI Rhythm & Taal Studio',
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
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: AppColors.primaryRed.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.album_rounded, color: AppColors.brightRed),
        ),
      ],
    );
  }
}

class _PlayerHero extends StatelessWidget {
  const _PlayerHero({
    required this.service,
    required this.onToggle,
    required this.onFinish,
  });

  final RhythmService service;
  final VoidCallback onToggle;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final settings = service.settings;
    return Container(
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [
            AppColors.brightRed,
            AppColors.primaryRed,
            AppColors.darkRed,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.27),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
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
                      'CURRENT CYCLE',
                      style: TextStyle(
                        color: Color(0xFFFFD2D5),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${settings.taal.label} • ${settings.taal.matras} Matras',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${settings.bpm} BPM • ${settings.soundMode.label}',
                      style: const TextStyle(
                        color: Color(0xFFFFD9DB),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(label: service.isPlaying ? 'PLAYING' : 'READY'),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.32),
                  ),
                ),
                child: Text(
                  '${service.currentBeat + 1}',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.currentBol,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      service.currentMarker.isEmpty
                          ? 'MATRA ${service.currentBeat + 1}'
                          : service.currentMarker,
                      style: const TextStyle(
                        color: Color(0xFFFFD1D4),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: service.sessionProgress,
              minHeight: 7,
              backgroundColor: AppColors.white.withValues(alpha: 0.18),
              valueColor: const AlwaysStoppedAnimation(AppColors.white),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                service.sessionTimeLabel,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                '${settings.targetMinutes}:00 TARGET',
                style: const TextStyle(
                  color: Color(0xFFFFD7D9),
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: service.isPreparing ? null : onToggle,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                  ),
                  icon: service.isPreparing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          service.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                  label: Text(
                    service.isPreparing
                        ? 'Preparing'
                        : service.isPlaying
                        ? 'Pause'
                        : 'Start Rhythm',
                  ),
                ),
              ),
              if (service.sessionSeconds > 0) ...[
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: 'Finish and save session',
                  onPressed: onFinish,
                  style: IconButton.styleFrom(
                    foregroundColor: AppColors.white,
                    backgroundColor: AppColors.white.withValues(alpha: 0.16),
                    minimumSize: const Size(54, 54),
                  ),
                  icon: const Icon(Icons.stop_rounded),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BeatGrid extends StatelessWidget {
  const _BeatGrid({
    required this.taal,
    required this.activeBeat,
    required this.playing,
  });

  final IndianTaal taal;
  final int activeBeat;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 8 : 4;
        const spacing = 8.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: List.generate(taal.matras, (index) {
            final active = playing && index == activeBeat;
            final marker = taal.beatMarker(index);
            return AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              width: width,
              height: 84,
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primaryRed
                    : taal.isVibhagStart(index)
                    ? AppColors.primaryRed.withValues(alpha: 0.11)
                    : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: active ? AppColors.brightRed : AppColors.border,
                ),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: AppColors.primaryRed.withValues(alpha: 0.35),
                          blurRadius: 13,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: active ? AppColors.white : AppColors.textSecondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    child: Text(
                      taal.bols[index],
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    marker,
                    maxLines: 1,
                    style: TextStyle(
                      color: active
                          ? const Color(0xFFFFD7D9)
                          : AppColors.brightRed,
                      fontSize: 6,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            );
          }),
        );
      },
    );
  }
}

class _TaalSelector extends StatelessWidget {
  const _TaalSelector({required this.selected, required this.onSelected});

  final IndianTaal selected;
  final ValueChanged<IndianTaal> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 650 ? 3 : 2;
        const gap = 10.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: IndianTaal.values.map((taal) {
            final active = taal == selected;
            return InkWell(
              onTap: () => onSelected(taal),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: width,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.primaryRed.withValues(alpha: 0.16)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: active ? AppColors.primaryRed : AppColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            taal.label,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (active)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.brightRed,
                            size: 17,
                          ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${taal.matras} matras • ${taal.structure}',
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      taal.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _SoundModeSelector extends StatelessWidget {
  const _SoundModeSelector({required this.selected, required this.onSelected});

  final RhythmSoundMode selected;
  final ValueChanged<RhythmSoundMode> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: RhythmSoundMode.values.map((mode) {
        final active = mode == selected;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            onTap: () => onSelected(mode),
            borderRadius: BorderRadius.circular(17),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primaryRed.withValues(alpha: 0.16)
                    : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: active ? AppColors.primaryRed : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    active
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: active
                        ? AppColors.brightRed
                        : AppColors.textSecondary,
                    size: 19,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mode.label,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          mode.hint,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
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

class _TapTrainer extends StatelessWidget {
  const _TapTrainer({
    required this.service,
    required this.onToggle,
    required this.onTap,
  });

  final RhythmService service;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = service.settings.clapTrainerEnabled;
    return _Panel(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.touch_app_rounded,
                  color: AppColors.brightRed,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Timing practice',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Tap on every beat you hear',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(value: enabled, onChanged: onToggle),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 22),
            GestureDetector(
              onTap: onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 110),
                width: 128,
                height: 128,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.brightRed, AppColors.darkRed],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryRed.withValues(alpha: 0.32),
                      blurRadius: 24,
                    ),
                  ],
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.pan_tool_alt_rounded, color: AppColors.white),
                    SizedBox(height: 6),
                    Text(
                      'TAP',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 17),
            Text(
              service.tapFeedback ??
                  (service.isPlaying
                      ? 'Feel the pulse and tap'
                      : 'Start rhythm to begin'),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(value: '${service.tapCount}', label: 'TAPS'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(
                    value: '${service.tapAccuracy.round()}%',
                    label: 'TIMING',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PracticeSummary extends StatelessWidget {
  const _PracticeSummary({required this.service, required this.onTarget});

  final RhythmService service;
  final ValueChanged<int> onTarget;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _InputLabel('Daily session target'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [5, 10, 15, 20].map((value) {
              final active = service.settings.targetMinutes == value;
              return ChoiceChip(
                selected: active,
                onSelected: (_) => onTarget(value),
                label: Text('$value min'),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  value: '${service.completedSessions}',
                  label: 'SESSIONS',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStat(
                  value: '${service.totalPracticeMinutes}',
                  label: 'TOTAL MIN',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStat(
                  value: '${service.settings.taal.matras}',
                  label: 'MATRAS',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickTempo extends StatelessWidget {
  const _QuickTempo({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [60, 80, 100, 120].map((value) {
        return ChoiceChip(
          selected: selected == value,
          onSelected: (_) => onSelected(value),
          label: Text('$value'),
        );
      }).toList(),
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

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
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
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 7,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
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
        borderRadius: BorderRadius.circular(26),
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

class _InputLabel extends StatelessWidget {
  const _InputLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 11,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _RhythmBackground extends StatelessWidget {
  const _RhythmBackground();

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
      child: CustomPaint(painter: _RhythmGlowPainter()),
    );
  }
}

class _RhythmGlowPainter extends CustomPainter {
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
              center: Offset(size.width * 0.85, size.height * 0.08),
              radius: math.max(size.width, 320.0) * 0.68,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.08),
      math.max(size.width, 320.0) * 0.68,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
