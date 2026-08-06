import 'package:flutter/material.dart';

import '../app.dart';
import '../models/learning_plan.dart';
import '../models/student_profile.dart';
import '../models/voice_coach.dart';
import '../services/learning_plan_service.dart';
import '../services/progress_service.dart';
import '../services/voice_coach_service.dart';
import '../theme/app_theme.dart';
import 'session_history_screen.dart';
import 'studios_screen.dart';
import 'voice_coach_screen.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  void _openTask(BuildContext context, LearningPlanTask task) {
    final screen = switch (task.destination) {
      LearningPlanDestination.voiceCoach => const VoiceCoachScreen(),
      LearningPlanDestination.studios => const StudiosScreen(),
      LearningPlanDestination.progress => const SessionHistoryScreen(),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _editPlan(BuildContext context, LearningPlanService plan) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LearningPlanSheet(plan: plan),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = LearningPlanScope.of(context);
    final coach = VoiceCoachScope.of(context);
    final progress = ProgressScope.of(context);
    final profile = StudentAuthScope.of(context).profile;
    final course = profile?.course ?? 'Singing';
    final tasks = plan.buildTodayTasks(
      primaryFocus: coach.primaryFocus,
      course: course,
    );

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _DashboardBackground()),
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
                    44,
                  ),
                  children: [
                    _DashboardHeader(onEdit: () => _editPlan(context, plan)),
                    const SizedBox(height: 22),
                    _PlanHero(
                      profile: profile,
                      plan: plan,
                      course: course,
                      tasks: tasks,
                    ),
                    const SizedBox(height: 14),
                    _DashboardMetrics(
                      plan: plan,
                      coach: coach,
                      progress: progress,
                    ),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Today’s learning plan',
                      subtitle: 'Complete each step at your own pace',
                    ),
                    const SizedBox(height: 13),
                    _TodayPlanCard(
                      tasks: tasks,
                      plan: plan,
                      onOpen: (task) => _openTask(context, task),
                    ),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Your practice week',
                      subtitle: 'A flexible schedule built around your days',
                    ),
                    const SizedBox(height: 13),
                    _WeeklyPlanCard(plan: plan),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'AI learning insight',
                      subtitle: 'Your next improvement priority',
                    ),
                    const SizedBox(height: 13),
                    _LearningInsightCard(
                      coach: coach,
                      level: plan.settings.level,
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

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.onEdit});

  final VoidCallback onEdit;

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
                'STUDENT DASHBOARD',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'My Learning Plan',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Edit learning plan',
          onPressed: onEdit,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.primaryRed,
            foregroundColor: AppColors.white,
          ),
          icon: const Icon(Icons.tune_rounded),
        ),
      ],
    );
  }
}

class _PlanHero extends StatelessWidget {
  const _PlanHero({
    required this.profile,
    required this.plan,
    required this.course,
    required this.tasks,
  });

  final StudentProfile? profile;
  final LearningPlanService plan;
  final String course;
  final List<LearningPlanTask> tasks;

  @override
  Widget build(BuildContext context) {
    final completion = plan.completionFor(tasks);
    final percentage = (completion * 100).round();
    return Container(
      width: double.infinity,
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
            color: AppColors.primaryRed.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 540;
          final copy = Column(
            crossAxisAlignment: compact
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              Text(
                '${plan.settings.level.label.toUpperCase()} • ${course.toUpperCase()}',
                textAlign: compact ? TextAlign.center : TextAlign.start,
                style: const TextStyle(
                  color: Color(0xFFFFD1D4),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${profile?.firstName ?? 'Artist'}’s personal path',
                textAlign: compact ? TextAlign.center : TextAlign.start,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 27,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                plan.settings.goal.label,
                textAlign: compact ? TextAlign.center : TextAlign.start,
                style: const TextStyle(
                  color: Color(0xFFFFD7D9),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${plan.settings.dailyMinutes} MIN/DAY • ${plan.weeklyPlannedDays} DAYS/WEEK',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ],
          );
          final ring = SizedBox.square(
            dimension: 112,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.square(
                  dimension: 108,
                  child: CircularProgressIndicator(
                    value: completion,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: AppColors.white.withValues(alpha: 0.17),
                    valueColor: const AlwaysStoppedAnimation(AppColors.white),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$percentage%',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'TODAY',
                      style: TextStyle(
                        color: Color(0xFFFFD1D4),
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );

          if (compact) {
            return Column(children: [ring, const SizedBox(height: 22), copy]);
          }
          return Row(
            children: [
              Expanded(child: copy),
              const SizedBox(width: 24),
              ring,
            ],
          );
        },
      ),
    );
  }
}

class _DashboardMetrics extends StatelessWidget {
  const _DashboardMetrics({
    required this.plan,
    required this.coach,
    required this.progress,
  });

  final LearningPlanService plan;
  final VoiceCoachService coach;
  final ProgressService progress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.count(
          crossAxisCount: 3,
          crossAxisSpacing: 9,
          mainAxisSpacing: 9,
          childAspectRatio: constraints.maxWidth >= 620 ? 1.65 : 0.82,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _MetricTile(
              icon: Icons.local_fire_department_rounded,
              value: '${plan.practiceStreak}',
              label: 'Day streak',
            ),
            _MetricTile(
              icon: Icons.check_circle_outline_rounded,
              value: '${plan.weeklyCompletedDays}/${plan.weeklyPlannedDays}',
              label: 'This week',
            ),
            _MetricTile(
              icon: Icons.auto_awesome_rounded,
              value: coach.readinessScore == 0
                  ? '${progress.completedSessions}'
                  : '${coach.readinessScore}%',
              label: coach.readinessScore == 0 ? 'Sessions' : 'Readiness',
            ),
          ],
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: AppColors.brightRed, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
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
            fontSize: 20,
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

class _TodayPlanCard extends StatelessWidget {
  const _TodayPlanCard({
    required this.tasks,
    required this.plan,
    required this.onOpen,
  });

  final List<LearningPlanTask> tasks;
  final LearningPlanService plan;
  final ValueChanged<LearningPlanTask> onOpen;

  IconData _iconFor(LearningPlanTask task) {
    return switch (task.destination) {
      LearningPlanDestination.voiceCoach => Icons.mic_rounded,
      LearningPlanDestination.studios => Icons.graphic_eq_rounded,
      LearningPlanDestination.progress => Icons.insights_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var index = 0; index < tasks.length; index++) ...[
            _PlanTaskRow(
              task: tasks[index],
              icon: _iconFor(tasks[index]),
              onToggle: () => plan.toggleTask(tasks[index].id),
              onOpen: () => onOpen(tasks[index]),
            ),
            if (index != tasks.length - 1)
              const Divider(height: 24, color: AppColors.border),
          ],
        ],
      ),
    );
  }
}

class _PlanTaskRow extends StatelessWidget {
  const _PlanTaskRow({
    required this.task,
    required this.icon,
    required this.onToggle,
    required this.onOpen,
  });

  final LearningPlanTask task;
  final IconData icon;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        InkWell(
          onTap: onToggle,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: task.completed
                  ? const Color(0xFF1E7A50)
                  : AppColors.primaryRed.withValues(alpha: 0.14),
              border: Border.all(
                color: task.completed
                    ? const Color(0xFF4ED3A0)
                    : AppColors.primaryRed.withValues(alpha: 0.34),
              ),
            ),
            child: Icon(
              task.completed ? Icons.check_rounded : icon,
              color: task.completed
                  ? const Color(0xFFB7F6DA)
                  : AppColors.brightRed,
              size: 20,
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
                      task.title,
                      style: TextStyle(
                        color: task.completed
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        decoration: task.completed
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                  Text(
                    '${task.minutes} min',
                    style: const TextStyle(
                      color: AppColors.brightRed,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                task.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      task.modeLabel,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: onOpen,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                    label: Text(
                      task.completed ? 'Review' : 'Open',
                      style: const TextStyle(fontSize: 9),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeeklyPlanCard extends StatelessWidget {
  const _WeeklyPlanCard({required this.plan});

  final LearningPlanService plan;

  static const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final days = plan.weeklyDays;
    final percentage = (plan.weeklyCompletionRate * 100).round();
    return Container(
      padding: const EdgeInsets.all(20),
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
              const Expanded(
                child: Text(
                  'Weekly consistency',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '$percentage%',
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${plan.weeklyCompletedDays} of ${plan.weeklyPlannedDays} planned days completed',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var index = 0; index < days.length; index++)
                _DayBubble(day: days[index], label: dayLabels[index]),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: plan.weeklyCompletionRate,
              minHeight: 8,
              backgroundColor: AppColors.surfaceLight,
              valueColor: const AlwaysStoppedAnimation(AppColors.primaryRed),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayBubble extends StatelessWidget {
  const _DayBubble({required this.day, required this.label});

  final LearningPlanDay day;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = day.completed
        ? const Color(0xFF4ED3A0)
        : day.isToday
        ? AppColors.brightRed
        : day.planned
        ? AppColors.textPrimary
        : AppColors.textSecondary;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: day.completed
                ? const Color(0xFF153E2A)
                : day.isToday
                ? AppColors.primaryRed.withValues(alpha: 0.16)
                : AppColors.surfaceLight,
            border: Border.all(
              color: day.isToday || day.completed ? color : AppColors.border,
            ),
          ),
          child: day.completed
              ? const Icon(
                  Icons.check_rounded,
                  color: Color(0xFF4ED3A0),
                  size: 17,
                )
              : Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
        ),
        const SizedBox(height: 6),
        Text(
          '${day.date.day}',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 8),
        ),
      ],
    );
  }
}

class _LearningInsightCard extends StatelessWidget {
  const _LearningInsightCard({required this.coach, required this.level});

  final VoiceCoachService coach;
  final LearningLevel level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: LinearGradient(
          colors: [
            AppColors.primaryRed.withValues(alpha: 0.18),
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.primaryRed,
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.psychology_alt_rounded,
              color: AppColors.white,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  coach.completedSessions == 0
                      ? 'Complete your first AI session'
                      : 'Focus next: ${coach.primaryFocus.title}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  coach.coachMessage,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${level.label.toUpperCase()} PATH • ${coach.readinessLabel.toUpperCase()}',
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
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

class _LearningPlanSheet extends StatefulWidget {
  const _LearningPlanSheet({required this.plan});

  final LearningPlanService plan;

  @override
  State<_LearningPlanSheet> createState() => _LearningPlanSheetState();
}

class _LearningPlanSheetState extends State<_LearningPlanSheet> {
  late LearningGoal _goal;
  late LearningLevel _level;
  late Set<int> _days;
  late int _minutes;
  bool _saving = false;

  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    final settings = widget.plan.settings;
    _goal = settings.goal;
    _level = settings.level;
    _days = settings.preferredWeekdays.toSet();
    _minutes = settings.dailyMinutes;
  }

  Future<void> _save() async {
    if (_days.isEmpty || _saving) return;
    final coach = VoiceCoachScope.of(context);
    setState(() => _saving = true);
    await widget.plan.configure(
      goal: _goal,
      level: _level,
      preferredWeekdays: _days.toList(),
      dailyMinutes: _minutes,
    );
    await coach.setDailyTargetMinutes(_minutes);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.91,
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 46,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Personalize learning plan',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Choose a goal, level and routine that feels realistic.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 22),
                const _SheetLabel('PRIMARY GOAL'),
                const SizedBox(height: 9),
                DropdownButtonFormField<LearningGoal>(
                  value: _goal,
                  dropdownColor: AppColors.surfaceLight,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  items: LearningGoal.values
                      .map(
                        (goal) => DropdownMenuItem(
                          value: goal,
                          child: Text(goal.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _goal = value);
                  },
                ),
                const SizedBox(height: 18),
                const _SheetLabel('CURRENT LEVEL'),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: LearningLevel.values
                      .map(
                        (level) => ChoiceChip(
                          label: Text(level.label),
                          selected: _level == level,
                          onSelected: (_) => setState(() => _level = level),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 18),
                const _SheetLabel('PRACTICE DAYS'),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: List.generate(7, (index) {
                    final weekday = index + 1;
                    return FilterChip(
                      label: Text(_dayLabels[index]),
                      selected: _days.contains(weekday),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _days.add(weekday);
                          } else if (_days.length > 1) {
                            _days.remove(weekday);
                          }
                        });
                      },
                    );
                  }),
                ),
                const SizedBox(height: 18),
                const _SheetLabel('DAILY TARGET'),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: LearningPlanService.dailyMinuteOptions
                      .map(
                        (minutes) => ChoiceChip(
                          label: Text('$minutes min'),
                          selected: _minutes == minutes,
                          onSelected: (_) => setState(() => _minutes = minutes),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(53),
                      backgroundColor: AppColors.primaryRed,
                    ),
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: Text(_saving ? 'Saving...' : 'Update my plan'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 8,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _DashboardBackground extends StatelessWidget {
  const _DashboardBackground();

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
      child: CustomPaint(painter: _DashboardGlowPainter()),
    );
  }
}

class _DashboardGlowPainter extends CustomPainter {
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
              center: Offset(size.width * 0.88, size.height * 0.06),
              radius: size.width * 0.75,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.06),
      size.width * 0.75,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
