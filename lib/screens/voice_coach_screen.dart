import 'package:flutter/material.dart';

import '../app.dart';
import '../models/voice_coach.dart';
import '../services/voice_coach_service.dart';
import '../theme/app_theme.dart';
import 'vocal_ai_screen.dart';

class VoiceCoachScreen extends StatelessWidget {
  const VoiceCoachScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final coach = VoiceCoachScope.of(context);

    void startSession() {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const VocalAiScreen()));
    }

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _CoachBackground()),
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
                    20,
                    horizontalPadding,
                    42,
                  ),
                  children: [
                    const _CoachHeader(),
                    const SizedBox(height: 24),
                    _CoachHero(coach: coach, onStart: startSession),
                    const SizedBox(height: 16),
                    _CoachMetricGrid(coach: coach),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Today’s guided session',
                      subtitle: 'A personal plan built from your Vocal AI data',
                    ),
                    const SizedBox(height: 13),
                    _TargetDurationCard(coach: coach),
                    const SizedBox(height: 12),
                    _ExerciseList(
                      exercises: coach.todayExercises,
                      onStart: startSession,
                    ),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'AI coach insight',
                      subtitle: 'Your most important focus right now',
                    ),
                    const SizedBox(height: 13),
                    _AdaptiveFocusCard(coach: coach),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Your 7-day vocal plan',
                      subtitle: 'Balanced training that adapts every day',
                    ),
                    const SizedBox(height: 13),
                    _WeeklyPlanList(
                      plans: coach.weeklyPlan,
                      onStart: startSession,
                    ),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Performance signals',
                      subtitle: 'Averages from all saved Vocal AI sessions',
                    ),
                    const SizedBox(height: 13),
                    _PerformanceSignalCard(signals: coach.performanceSignals),
                    const SizedBox(height: 16),
                    const _CoachPrivacyNotice(),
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

class _CoachHeader extends StatelessWidget {
  const _CoachHeader();

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Row(
      children: [
        if (canPop) ...[
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 12),
        ],
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI VOICE COACH PRO',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'Your Personal Coach',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 30,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'Daily vocal training that learns from every session.',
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
          child: Icon(Icons.auto_awesome_rounded, color: AppColors.white),
        ),
      ],
    );
  }
}

class _CoachHero extends StatelessWidget {
  const _CoachHero({required this.coach, required this.onStart});

  final VoiceCoachService coach;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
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
            color: AppColors.primaryRed.withValues(alpha: 0.28),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final readiness = _ReadinessRing(score: coach.readinessScore);
          final details = _CoachHeroDetails(coach: coach, onStart: onStart);

          if (compact) {
            return Column(
              children: [readiness, const SizedBox(height: 24), details],
            );
          }

          return Row(
            children: [
              readiness,
              const SizedBox(width: 30),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }
}

class _ReadinessRing extends StatelessWidget {
  const _ReadinessRing({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 160,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: 152,
            child: CircularProgressIndicator(
              value: score / 100,
              strokeWidth: 11,
              strokeCap: StrokeCap.round,
              backgroundColor: AppColors.white.withValues(alpha: 0.20),
              color: AppColors.white,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$score',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 42,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.8,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'READINESS',
                style: TextStyle(
                  color: Color(0xFFFFD3D6),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CoachHeroDetails extends StatelessWidget {
  const _CoachHeroDetails({required this.coach, required this.onStart});

  final VoiceCoachService coach;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TODAY’S COACH STATUS',
          style: TextStyle(
            color: Color(0xFFFFD3D6),
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          coach.todayCompleted ? 'Session completed' : coach.readinessLabel,
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          coach.todayCompleted
              ? 'Excellent work. Your next plan will adapt from today’s results.'
              : '${coach.dailyTargetMinutes} min • ${coach.primaryFocus.title} • Live AI check',
          style: const TextStyle(
            color: Color(0xFFFFD3D6),
            fontSize: 11,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: onStart,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.white,
            foregroundColor: AppColors.black,
            minimumSize: const Size(190, 50),
          ),
          icon: Icon(
            coach.todayCompleted
                ? Icons.replay_rounded
                : Icons.play_arrow_rounded,
          ),
          label: Text(
            coach.todayCompleted ? 'Practice again' : 'Start guided session',
          ),
        ),
      ],
    );
  }
}

class _CoachMetricGrid extends StatelessWidget {
  const _CoachMetricGrid({required this.coach});

  final VoiceCoachService coach;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 3 : 2;
        return GridView.count(
          crossAxisCount: columns,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: constraints.maxWidth >= 620 ? 1.7 : 1.35,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _CoachMetricCard(
              icon: Icons.calendar_month_rounded,
              value: '${coach.weeklyDaysCompleted}/${coach.weeklyGoalDays}',
              label: 'Weekly Goal',
            ),
            _CoachMetricCard(
              icon: Icons.local_fire_department_rounded,
              value: '${coach.currentStreak} days',
              label: 'Current Streak',
            ),
            _CoachMetricCard(
              icon: Icons.trending_up_rounded,
              value: coach.performanceTrendPoints == 0
                  ? '—'
                  : '${coach.performanceTrendPoints > 0 ? '+' : ''}${coach.performanceTrendPoints}',
              label: coach.performanceTrendLabel,
            ),
          ],
        );
      },
    );
  }
}

class _CoachMetricCard extends StatelessWidget {
  const _CoachMetricCard({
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brightRed, size: 23),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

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

class _TargetDurationCard extends StatelessWidget {
  const _TargetDurationCard({required this.coach});

  final VoiceCoachService coach;

  @override
  Widget build(BuildContext context) {
    final learningPlan = LearningPlanScope.of(context);

    Future<void> updateTarget(int minutes) async {
      await coach.setDailyTargetMinutes(minutes);
      final settings = learningPlan.settings;
      await learningPlan.configure(
        goal: settings.goal,
        level: settings.level,
        preferredWeekdays: settings.preferredWeekdays,
        dailyMinutes: minutes,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DAILY TARGET',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: VoiceCoachService.dailyTargetOptions.map((minutes) {
              final selected = coach.dailyTargetMinutes == minutes;
              return ChoiceChip(
                selected: selected,
                onSelected: (_) => updateTarget(minutes),
                selectedColor: AppColors.primaryRed,
                backgroundColor: AppColors.surfaceLight,
                side: BorderSide(
                  color: selected ? AppColors.brightRed : AppColors.border,
                ),
                label: Text('$minutes min'),
                labelStyle: TextStyle(
                  color: selected ? AppColors.white : AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ExerciseList extends StatelessWidget {
  const _ExerciseList({required this.exercises, required this.onStart});

  final List<VoiceCoachExercise> exercises;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(exercises.length, (index) {
        final exercise = exercises[index];
        return Padding(
          padding: EdgeInsets.only(
            bottom: index == exercises.length - 1 ? 0 : 10,
          ),
          child: _ExerciseCard(
            number: index + 1,
            exercise: exercise,
            onStart: onStart,
          ),
        );
      }),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    required this.number,
    required this.exercise,
    required this.onStart,
  });

  final int number;
  final VoiceCoachExercise exercise;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: onStart,
        borderRadius: BorderRadius.circular(23),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '$number',
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            exercise.title,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Text(
                          '${exercise.minutes} min',
                          style: const TextStyle(
                            color: AppColors.brightRed,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      exercise.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      exercise.modeLabel,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.play_circle_fill_rounded,
                color: AppColors.brightRed,
                size: 29,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdaptiveFocusCard extends StatelessWidget {
  const _AdaptiveFocusCard({required this.coach});

  final VoiceCoachService coach;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 51,
                height: 51,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  _focusIcon(coach.primaryFocus),
                  color: AppColors.brightRed,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PRIMARY FOCUS',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      coach.primaryFocus.title,
                      style: const TextStyle(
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
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Text(
                  'ADAPTIVE',
                  style: TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            coach.coachMessage,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.brightRed,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Current strength: ${coach.strongestFocus.title}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyPlanList extends StatelessWidget {
  const _WeeklyPlanList({required this.plans, required this.onStart});

  final List<VoiceCoachDayPlan> plans;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(plans.length, (index) {
          final plan = plans[index];
          return Column(
            children: [
              _PlanDayTile(plan: plan, onStart: onStart),
              if (index != plans.length - 1)
                const Divider(height: 1, color: AppColors.border),
            ],
          );
        }),
      ),
    );
  }
}

class _PlanDayTile extends StatelessWidget {
  const _PlanDayTile({required this.plan, required this.onStart});

  final VoiceCoachDayPlan plan;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: plan.isToday ? onStart : null,
      child: Container(
        color: plan.isToday
            ? AppColors.primaryRed.withValues(alpha: 0.08)
            : Colors.transparent,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: plan.completed
                    ? AppColors.primaryRed
                    : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(15),
                border: plan.isToday
                    ? Border.all(color: AppColors.brightRed)
                    : null,
              ),
              child: plan.completed
                  ? const Icon(Icons.check_rounded, color: AppColors.white)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _weekday(plan.date),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 7,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '${plan.date.day}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          plan.title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (plan.isToday) ...[
                        const SizedBox(width: 7),
                        const Text(
                          'TODAY',
                          style: TextStyle(
                            color: AppColors.brightRed,
                            fontSize: 7,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${plan.focus.title} • ${plan.targetMinutes} min',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              plan.completed
                  ? Icons.verified_rounded
                  : plan.isToday
                  ? Icons.play_circle_fill_rounded
                  : Icons.lock_clock_rounded,
              color: plan.completed || plan.isToday
                  ? AppColors.brightRed
                  : AppColors.textSecondary,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class _PerformanceSignalCard extends StatelessWidget {
  const _PerformanceSignalCard({required this.signals});

  final List<VoiceCoachSignal> signals;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(signals.length, (index) {
          final signal = signals[index];
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == signals.length - 1 ? 0 : 18,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        signal.label,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      signal.detail,
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: signal.value / 100,
                    minHeight: 7,
                    backgroundColor: AppColors.surfaceLight,
                    color: AppColors.brightRed,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _CoachPrivacyNotice extends StatelessWidget {
  const _CoachPrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.26)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded, color: AppColors.brightRed),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your coach plan is created on-device from your saved practice results. More sessions make the guidance more personal.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachBackground extends StatelessWidget {
  const _CoachBackground();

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
      child: CustomPaint(painter: _CoachGlowPainter()),
    );
  }
}

class _CoachGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              AppColors.primaryRed.withValues(alpha: 0.14),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.84, size.height * 0.09),
              radius: size.width * 0.72,
            ),
          );

    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.09),
      size.width * 0.72,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

IconData _focusIcon(VoiceCoachFocus focus) {
  return switch (focus) {
    VoiceCoachFocus.surAccuracy => Icons.track_changes_rounded,
    VoiceCoachFocus.voiceStability => Icons.show_chart_rounded,
    VoiceCoachFocus.breathControl => Icons.air_rounded,
    VoiceCoachFocus.vocalRange => Icons.swap_vert_rounded,
    VoiceCoachFocus.expression => Icons.music_note_rounded,
    VoiceCoachFocus.consistency => Icons.local_fire_department_rounded,
  };
}

String _weekday(DateTime date) {
  const labels = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
  return labels[date.weekday - 1];
}
