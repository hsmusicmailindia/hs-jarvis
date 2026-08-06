part of '../vocal_ai_screen.dart';

class _TodayProgressSection extends StatelessWidget {
  const _TodayProgressSection({required this.isDesktop});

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
            child: Icon(icon, color: AppColors.brightRed),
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
    final sustainProgress = (currentSustainSeconds / 4.0)
        .clamp(0.0, 1.0)
        .toDouble();

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [accentColor.withValues(alpha: 0.22), AppColors.surface],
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
          BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 18),
        ],
      ),
      child: Icon(icon, color: AppColors.white),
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
            child: Icon(icon, color: AppColors.brightRed),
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
              border: Border.all(color: AppColors.primaryRed, width: 2),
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
