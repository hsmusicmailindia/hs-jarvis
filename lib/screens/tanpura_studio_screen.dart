import 'package:flutter/material.dart';

import '../app.dart';
import '../models/tanpura_settings.dart';
import '../services/tanpura_service.dart';
import '../theme/app_theme.dart';

class TanpuraStudioScreen extends StatelessWidget {
  const TanpuraStudioScreen({super.key});

  Future<void> _toggle(BuildContext context, TanpuraService service) async {
    final result = await service.togglePlayback();
    if (!context.mounted) return;
    _message(context, result.message, result.success);
  }

  Future<void> _finish(BuildContext context, TanpuraService service) async {
    final result = await service.finishSession();
    if (!context.mounted) return;
    _message(context, result.message, result.success);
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
    final service = TanpuraScope.of(context);
    final settings = service.settings;
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _TanpuraBackground()),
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
                    const _TanpuraHeader(),
                    const SizedBox(height: 22),
                    _PlayerHero(
                      service: service,
                      onToggle: () => _toggle(context, service),
                      onFinish: () => _finish(context, service),
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(
                      title: 'Choose your Sa',
                      subtitle: 'Set the tonic that matches your voice or song',
                    ),
                    const SizedBox(height: 13),
                    _SettingsPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _InputLabel('Root note'),
                          const SizedBox(height: 10),
                          _ChoiceWrap<String>(
                            values: TanpuraSettings.rootNotes,
                            selected: settings.rootNote,
                            label: (value) => value,
                            compact: true,
                            onSelected: (value) => service.updateSettings(
                              settings.copyWith(rootNote: value),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              const Expanded(child: _InputLabel('Fine tuning')),
                              Text(
                                service.tuningLabel,
                                style: const TextStyle(
                                  color: AppColors.brightRed,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          _DeferredSlider(
                            value: settings.fineTuneCents,
                            min: -50,
                            max: 50,
                            divisions: 100,
                            onChangeEnd: (value) => service.updateSettings(
                              settings.copyWith(fineTuneCents: value),
                            ),
                          ),
                          const _ScaleEnds(
                            left: '-50 cents',
                            right: '+50 cents',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(
                      title: 'Tanpura sound',
                      subtitle:
                          'Control the strings, range and natural pluck speed',
                    ),
                    const SizedBox(height: 13),
                    _SettingsPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _InputLabel('String pattern'),
                          const SizedBox(height: 10),
                          _ChoiceWrap<TanpuraPattern>(
                            values: TanpuraPattern.values,
                            selected: settings.pattern,
                            label: (value) => value.label,
                            onSelected: (value) => service.updateSettings(
                              settings.copyWith(pattern: value),
                            ),
                          ),
                          const SizedBox(height: 22),
                          const _InputLabel('Voice range'),
                          const SizedBox(height: 10),
                          _RegisterChoices(
                            selected: settings.register,
                            onSelected: (value) => service.updateSettings(
                              settings.copyWith(register: value),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              const Expanded(child: _InputLabel('Pluck tempo')),
                              Text(
                                '${settings.tempo} BPM',
                                style: const TextStyle(
                                  color: AppColors.brightRed,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          _DeferredSlider(
                            value: settings.tempo.toDouble(),
                            min: 45,
                            max: 110,
                            divisions: 65,
                            onChangeEnd: (value) => service.updateSettings(
                              settings.copyWith(tempo: value.round()),
                            ),
                          ),
                          const _ScaleEnds(left: 'Slow', right: 'Fast'),
                          const SizedBox(height: 21),
                          Row(
                            children: [
                              const Expanded(child: _InputLabel('Volume')),
                              Text(
                                '${(settings.volume * 100).round()}%',
                                style: const TextStyle(
                                  color: AppColors.brightRed,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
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
                      title: 'Practice target',
                      subtitle:
                          'Your timer and completed sessions are saved automatically',
                    ),
                    const SizedBox(height: 13),
                    _PracticeSummary(
                      service: service,
                      onTarget: (value) => service.updateSettings(
                        settings.copyWith(targetMinutes: value),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _OfflineNotice(),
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

class _TanpuraHeader extends StatelessWidget {
  const _TanpuraHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HS MUSIC SHRUTI ENGINE',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Smart Tanpura',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 25,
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
            Icons.multitrack_audio_rounded,
            color: AppColors.brightRed,
          ),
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

  final TanpuraService service;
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
                      'CURRENT SHRUTI',
                      style: TextStyle(
                        color: Color(0xFFFFD2D5),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${settings.octaveLabel} • ${settings.pattern.label}',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${settings.rootFrequency.toStringAsFixed(1)} Hz • ${settings.pattern.stringOrder}',
                      style: const TextStyle(
                        color: Color(0xFFFFD9DB),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  service.isPlaying ? 'PLAYING' : 'READY',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          _StringVisualiser(
            active: service.isPlaying,
            tick: service.sessionSeconds,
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
                        : 'Start Tanpura',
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

class _StringVisualiser extends StatelessWidget {
  const _StringVisualiser({required this.active, required this.tick});

  final bool active;
  final int tick;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Row(
        children: List.generate(4, (index) {
          final current = active && tick % 4 == index;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 450),
                height: current ? 11 : 4,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(
                    alpha: current
                        ? 1
                        : active
                        ? 0.55
                        : 0.25,
                  ),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: current
                      ? [
                          BoxShadow(
                            color: AppColors.white.withValues(alpha: 0.45),
                            blurRadius: 13,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.child});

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

class _RegisterChoices extends StatelessWidget {
  const _RegisterChoices({required this.selected, required this.onSelected});

  final TanpuraRegister selected;
  final ValueChanged<TanpuraRegister> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: TanpuraRegister.values.map((value) {
        final active = value == selected;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            onTap: () => onSelected(value),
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
                          value.label,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          value.voiceHint,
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

class _PracticeSummary extends StatelessWidget {
  const _PracticeSummary({required this.service, required this.onTarget});

  final TanpuraService service;
  final ValueChanged<int> onTarget;

  @override
  Widget build(BuildContext context) {
    return _SettingsPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _InputLabel('Daily session target'),
          const SizedBox(height: 10),
          _ChoiceWrap<int>(
            values: const [5, 10, 15, 20],
            selected: service.settings.targetMinutes,
            label: (value) => '$value min',
            compact: true,
            onSelected: onTarget,
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  value: '${service.totalPracticeMinutes}',
                  label: 'TOTAL MIN',
                  icon: Icons.timer_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  value: '${service.completedSessions}',
                  label: 'SESSIONS',
                  icon: Icons.check_circle_outline_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brightRed, size: 20),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceWrap<T> extends StatelessWidget {
  const _ChoiceWrap({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.compact = false,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values.map((value) {
        final active = value == selected;
        return ChoiceChip(
          label: Text(label(value)),
          selected: active,
          onSelected: (_) => onSelected(value),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 7 : 10,
            vertical: compact ? 3 : 6,
          ),
          labelStyle: TextStyle(
            color: active ? AppColors.white : AppColors.textSecondary,
            fontSize: compact ? 10 : 11,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          ),
          selectedColor: AppColors.primaryRed,
          backgroundColor: AppColors.surfaceLight,
          side: BorderSide(
            color: active ? AppColors.primaryRed : AppColors.border,
          ),
          showCheckmark: false,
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
      inactiveColor: AppColors.surfaceLight,
      onChanged: (value) => setState(() => _value = value),
      onChangeEnd: widget.onChangeEnd,
    );
  }
}

class _ScaleEnds extends StatelessWidget {
  const _ScaleEnds({required this.left, required this.right});

  final String left;
  final String right;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          left,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 8),
        ),
        Text(
          right,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 8),
        ),
      ],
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
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            height: 1.4,
          ),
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
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.offline_bolt_rounded,
          color: AppColors.textSecondary,
          size: 15,
        ),
        SizedBox(width: 7),
        Flexible(
          child: Text(
            'Tanpura sound is generated privately on your device.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
        ),
      ],
    );
  }
}

class _TanpuraBackground extends StatelessWidget {
  const _TanpuraBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF140304), AppColors.black, Color(0xFF020202)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Align(
        alignment: const Alignment(1.2, -0.9),
        child: Container(
          width: 280,
          height: 280,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primaryRed.withValues(alpha: 0.055),
          ),
        ),
      ),
    );
  }
}
