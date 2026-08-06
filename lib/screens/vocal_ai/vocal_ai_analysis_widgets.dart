part of '../vocal_ai_screen.dart';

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
            return _AnalysisCard(data: cards[index], active: isPractising);
          },
        ),
        const SizedBox(height: 16),
        _PitchMeter(active: isPractising, pitchData: pitchData),
      ],
    );
  }
}

class _AnalysisCard extends StatelessWidget {
  const _AnalysisCard({required this.data, required this.active});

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
            child: Icon(data.icon, color: AppColors.brightRed, size: 21),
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
              color: active ? AppColors.textPrimary : AppColors.textSecondary,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            data.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
        ],
      ),
    );
  }
}

class _PitchMeter extends StatelessWidget {
  const _PitchMeter({required this.active, required this.pitchData});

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
              border: Border.all(color: statusColor.withValues(alpha: 0.32)),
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
                      alignment: Alignment(active ? meterOffset : -1.0, -0.62),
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
