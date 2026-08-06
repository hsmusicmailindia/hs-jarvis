import 'package:flutter/material.dart';

import '../models/coach_plan.dart';
import '../services/ai_coach_service.dart';
import '../theme/app_theme.dart';
import 'coach_session_screen.dart';

class AiCoachScreen extends StatefulWidget {
  const AiCoachScreen({super.key});

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  final AiCoachService _service = const AiCoachService();

  final Set<int> _completedDays = {};

  String _level = 'Beginner';
  String _goal = 'Overall improvement';
  int _dailyMinutes = 15;

  CoachPlan? _plan;

  int _xp = 0;
  int _streak = 0;
  int _coachScore = 0;

  static const _levels = [
    'Beginner',
    'Intermediate',
    'Advanced',
  ];

  static const _goals = [
    'Overall improvement',
    'Pitch accuracy',
    'High notes',
    'Breath control',
    'Voice stability',
  ];

  void _generatePlan() {
    setState(() {
      _completedDays.clear();

      _xp = 0;
      _streak = 0;
      _coachScore = 0;

      _plan = _service.buildPlan(
        level: _level,
        goal: _goal,
        dailyMinutes: _dailyMinutes,
      );
    });
  }

  Future<void> _openSession(CoachDayPlan day) async {
    final completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CoachSessionScreen(day: day),
      ),
    );

    if (completed == true && mounted) {
      setState(() {
        _completedDays.add(day.dayNumber);

        _xp += 100;

        _streak++;

        _coachScore =
            ((_completedDays.length /
                        (_plan?.days.length ?? 1)) *
                    100)
                .round();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text("AI Singing Coach"),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [

            _dashboard(),

            const SizedBox(height: 22),

            if (plan == null)
              _setupCard()
            else ...[
              _planHeader(plan),

              const SizedBox(height: 24),

              const Text(
                "Today's Training",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 15),

              ...plan.days.map(_dayCard),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dashboard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [
            AppColors.brightRed,
            AppColors.darkRed,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Text(
            "HS MUSIC AI",
            style: TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            "Your Personal Singing Coach",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 18),

          Row(
            children: [

              Expanded(
                child: _statCard(
                  "Coach Score",
                  "$_coachScore%",
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _statCard(
                  "XP",
                  "$_xp",
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _statCard(
                  "Streak",
                  "$_streak 🔥",
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [

          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 22,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
    Widget _setupCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Text(
            "Create Your AI Plan",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            "Current Level",
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 10),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _levels.map((level) {

              return ChoiceChip(
                label: Text(level),
                selected: _level == level,
                onSelected: (_) {
                  setState(() {
                    _level = level;
                  });
                },
              );

            }).toList(),
          ),

          const SizedBox(height: 22),

          const Text(
            "Primary Goal",
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            initialValue: _goal,

            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surfaceLight,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
            ),

            items: _goals
                .map(
                  (goal) => DropdownMenuItem(
                    value: goal,
                    child: Text(goal),
                  ),
                )
                .toList(),

            onChanged: (value) {

              if (value == null) return;

              setState(() {
                _goal = value;
              });

            },
          ),

          const SizedBox(height: 22),

          Row(
            children: [

              const Expanded(
                child: Text(
                  "Daily Practice",
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),

              Text(
                "$_dailyMinutes min",
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),

          Slider(
            value: _dailyMinutes.toDouble(),
            min: 10,
            max: 30,
            divisions: 4,

            label: "$_dailyMinutes",

            onChanged: (value) {

              setState(() {
                _dailyMinutes = value.round();
              });

            },
          ),

          const SizedBox(height: 15),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _generatePlan,

              icon: const Icon(
                Icons.auto_awesome,
              ),

              label: const Text(
                "Generate AI Plan",
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _planHeader(CoachPlan plan) {

    final progress =
        (_completedDays.length / plan.days.length);

    return Container(
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),

        gradient: const LinearGradient(
          colors: [
            AppColors.brightRed,
            AppColors.darkRed,
          ],
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Text(
            "YOUR 7-DAY PLAN",
            style: TextStyle(
              letterSpacing: 2,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            plan.goal,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            plan.summary,
          ),

          const SizedBox(height: 18),

          ClipRRect(
            borderRadius: BorderRadius.circular(50),

            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor:
                  Colors.white.withValues(alpha: .20),
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            "${_completedDays.length}/${plan.days.length} Days Completed",
            style: const TextStyle(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
    Widget _dayCard(CoachDayPlan day) {
    final completed = _completedDays.contains(day.dayNumber);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _openSession(day),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: completed
                  ? AppColors.success
                  : AppColors.border,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .15),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [

              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: completed
                      ? AppColors.success.withValues(alpha: .15)
                      : AppColors.primaryRed.withValues(alpha: .15),
                ),
                alignment: Alignment.center,
                child: completed
                    ? const Icon(
                        Icons.check,
                        color: AppColors.success,
                      )
                    : Text(
                        "${day.dayNumber}",
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.brightRed,
                        ),
                      ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [

                    Text(
                      day.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      day.focus,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [

                        const Icon(
                          Icons.fitness_center,
                          size: 16,
                          color: AppColors.brightRed,
                        ),

                        const SizedBox(width: 5),

                        Text(
                          "${day.exercises.length} Exercises",
                          style: const TextStyle(
                            color: AppColors.brightRed,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const Spacer(),

                        const Icon(
                          Icons.schedule,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),

                        const SizedBox(width: 5),

                        Text(
                          "${(day.totalSeconds / 60).ceil()} min",
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              CircleAvatar(
                radius: 18,
                backgroundColor:
                    AppColors.primaryRed.withValues(alpha: .12),
                child: const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppColors.brightRed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.textSecondary,
      ),
    );
  }
}