import 'package:flutter/material.dart';

import '../app.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import 'artist_score_ai_screen.dart';
import 'home_screen.dart';
import 'studios_screen.dart';
import 'voice_coach_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  void _changeScreen(int index) {
    if (_selectedIndex == index) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      const HomeScreen(),
      const VoiceCoachScreen(),
      const StudiosScreen(),
      const _ProgressDashboardScreen(),
      const ArtistScoreAiScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.black,
      body: IndexedStack(index: _selectedIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _changeScreen,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.graphic_eq_outlined),
            selectedIcon: Icon(Icons.graphic_eq_rounded),
            label: 'Studios',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.fingerprint_outlined),
            selectedIcon: Icon(Icons.fingerprint_rounded),
            label: 'Artist',
          ),
        ],
      ),
    );
  }
}

class _ProgressDashboardScreen extends StatelessWidget {
  const _ProgressDashboardScreen();

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    final week = progress.currentWeekProgress;
    final achievements = progress.achievements;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF090909), AppColors.black, Color(0xFF020202)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth >= 900 ? 42.0 : 20.0;

            return ListView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                20,
                horizontalPadding,
                36,
              ),
              children: [
                const _ProgressHeader(),
                const SizedBox(height: 24),
                _ArtistLevelCard(progress: progress),
                const SizedBox(height: 20),
                _ProgressMetricGrid(progress: progress),
                const SizedBox(height: 28),
                const _ProgressSectionTitle(
                  title: 'This week',
                  subtitle: 'Your daily vocal practice activity',
                ),
                const SizedBox(height: 14),
                _WeeklyProgressCard(days: week),
                const SizedBox(height: 28),
                const _ProgressSectionTitle(
                  title: 'Achievements',
                  subtitle: 'Milestones earned through consistent practice',
                ),
                const SizedBox(height: 14),
                _AchievementGrid(achievements: achievements),
                const SizedBox(height: 28),
                const _ProgressSectionTitle(
                  title: 'Recent sessions',
                  subtitle: 'Your latest completed AI training sessions',
                ),
                const SizedBox(height: 14),
                _RecentSessionsCard(sessions: progress.practiceHistory),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PROGRESS',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'Your Artist Journey',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 30,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.7,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'Track practice, XP, streaks and AI coach performance.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 16),
        CircleAvatar(
          radius: 27,
          backgroundColor: AppColors.primaryRed,
          child: Icon(Icons.insights_rounded, color: AppColors.white),
        ),
      ],
    );
  }
}

class _ArtistLevelCard extends StatelessWidget {
  const _ArtistLevelCard({required this.progress});

  final ProgressService progress;

  @override
  Widget build(BuildContext context) {
    final completedPercentage = (progress.levelProgress * 100).round();

    return Container(
      padding: const EdgeInsets.all(23),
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
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.25),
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
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.white,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CURRENT ARTIST LEVEL',
                      style: TextStyle(
                        color: Color(0xFFFFD2D5),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      progress.currentLevel,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 23,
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
                  color: AppColors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'LV ${progress.currentLevelNumber}',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Text(
                '${progress.totalXp} XP',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                '$completedPercentage%',
                style: const TextStyle(
                  color: Color(0xFFFFD2D5),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress.levelProgress,
              minHeight: 9,
              backgroundColor: AppColors.white.withValues(alpha: 0.22),
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            progress.xpRequiredForNextLevel == 0
                ? 'Highest artist level achieved'
                : '${progress.xpRequiredForNextLevel} XP required for the next level',
            style: const TextStyle(
              color: Color(0xFFFFD2D5),
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressMetricGrid extends StatelessWidget {
  const _ProgressMetricGrid({required this.progress});

  final ProgressService progress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 850;

        return GridView.count(
          crossAxisCount: desktop ? 4 : 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: desktop ? 1.65 : 1.25,
          children: [
            _ProgressMetricCard(
              icon: Icons.local_fire_department_rounded,
              value: '${progress.currentStreak}',
              label: 'Day streak',
            ),
            _ProgressMetricCard(
              icon: Icons.timer_outlined,
              value: '${progress.totalPracticeMinutes}m',
              label: 'Total practice',
            ),
            _ProgressMetricCard(
              icon: Icons.verified_rounded,
              value: '${progress.completedSessions}',
              label: 'Sessions',
            ),
            _ProgressMetricCard(
              icon: Icons.psychology_rounded,
              value: '${progress.coachScore}',
              label: 'Coach score',
            ),
          ],
        );
      },
    );
  }
}

class _ProgressMetricCard extends StatelessWidget {
  const _ProgressMetricCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: AppColors.brightRed, size: 25),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressSectionTitle extends StatelessWidget {
  const _ProgressSectionTitle({required this.title, required this.subtitle});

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
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _WeeklyProgressCard extends StatelessWidget {
  const _WeeklyProgressCard({required this.days});

  final List<WeeklyPracticeDay> days;

  @override
  Widget build(BuildContext context) {
    final highestSeconds = days.fold<int>(
      0,
      (highest, day) =>
          day.practiceSeconds > highest ? day.practiceSeconds : highest,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.border),
      ),
      child: SizedBox(
        height: 190,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(days.length, (index) {
            final day = days[index];
            final barRatio = highestSeconds == 0
                ? 0.08
                : (day.practiceSeconds / highestSeconds)
                      .clamp(0.08, 1.0)
                      .toDouble();

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      day.practiceMinutes > 0 ? '${day.practiceMinutes}m' : '0',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: barRatio,
                          child: Container(
                            width: 26,
                            decoration: BoxDecoration(
                              color: day.practiced
                                  ? AppColors.brightRed
                                  : AppColors.surfaceLight,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      _dayName(day.date.weekday),
                      style: TextStyle(
                        color: day.practiced
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  String _dayName(int weekday) {
    return switch (weekday) {
      1 => 'M',
      2 => 'T',
      3 => 'W',
      4 => 'T',
      5 => 'F',
      6 => 'S',
      _ => 'S',
    };
  }
}

class _AchievementGrid extends StatelessWidget {
  const _AchievementGrid({required this.achievements});

  final List<AchievementData> achievements;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 850;

        return GridView.builder(
          itemCount: achievements.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: desktop ? 4 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: desktop ? 1.18 : 0.9,
          ),
          itemBuilder: (context, index) {
            return _AchievementCard(achievement: achievements[index]);
          },
        );
      },
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.achievement});

  final AchievementData achievement;

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.unlocked;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: unlocked
              ? AppColors.primaryRed.withValues(alpha: 0.7)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 47,
            height: 47,
            decoration: BoxDecoration(
              color: unlocked
                  ? AppColors.primaryRed.withValues(alpha: 0.16)
                  : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              unlocked
                  ? _achievementIcon(achievement.iconName)
                  : Icons.lock_outline_rounded,
              color: unlocked ? AppColors.brightRed : AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          Text(
            achievement.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: unlocked ? AppColors.textPrimary : AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            achievement.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            unlocked ? 'UNLOCKED' : 'LOCKED',
            style: TextStyle(
              color: unlocked ? AppColors.brightRed : AppColors.textSecondary,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  IconData _achievementIcon(String name) {
    return switch (name) {
      'play' => Icons.play_arrow_rounded,
      'fire' => Icons.local_fire_department_rounded,
      'calendar' => Icons.calendar_month_rounded,
      'award' => Icons.workspace_premium_rounded,
      'timer' => Icons.timer_outlined,
      'trophy' => Icons.emoji_events_rounded,
      'star' => Icons.star_rounded,
      'bolt' => Icons.bolt_rounded,
      _ => Icons.auto_awesome_rounded,
    };
  }
}

class _RecentSessionsCard extends StatelessWidget {
  const _RecentSessionsCard({required this.sessions});

  final List<PracticeSessionRecord> sessions;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          children: [
            Icon(Icons.history_rounded, color: AppColors.brightRed, size: 38),
            SizedBox(height: 13),
            Text(
              'No completed sessions yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: 7),
            Text(
              'Complete an AI Coach session and your result will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }

    final visibleSessions = sessions.take(5).toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(visibleSessions.length, (index) {
          final session = visibleSessions[index];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(17),
                child: Row(
                  children: [
                    Container(
                      width: 47,
                      height: 47,
                      decoration: BoxDecoration(
                        color: AppColors.primaryRed.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.mic_rounded,
                        color: AppColors.brightRed,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.sessionTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${session.moduleName} • '
                            '${session.practiceMinutes} min • '
                            '${session.xpEarned} XP',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      children: [
                        Text(
                          '${session.coachScore}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Text(
                          'SCORE',
                          style: TextStyle(
                            color: AppColors.brightRed,
                            fontSize: 7,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (index != visibleSessions.length - 1)
                const Divider(height: 1, color: AppColors.border),
            ],
          );
        }),
      ),
    );
  }
}
