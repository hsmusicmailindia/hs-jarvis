import 'dart:async';

import 'package:flutter/material.dart';

import '../models/coach_plan.dart';
import '../theme/app_theme.dart';

class CoachSessionScreen extends StatefulWidget {
  const CoachSessionScreen({
    super.key,
    required this.day,
  });

  final CoachDayPlan day;

  @override
  State<CoachSessionScreen> createState() => _CoachSessionScreenState();
}

class _CoachSessionScreenState extends State<CoachSessionScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _pulseController;

  int _exerciseIndex = 0;
  int _secondsLeft = 0;
  bool _running = false;
  bool _completed = false;

  int _sessionXp = 0;
  int _sessionScore = 0;

  CoachExercise get _exercise => widget.day.exercises[_exerciseIndex];

  @override
  void initState() {
    super.initState();

    _secondsLeft = _exercise.durationSeconds;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      lowerBound: 0.92,
      upperBound: 1.06,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    if (_completed) return;

    if (_running) {
      _pauseTimer();
      return;
    }

    setState(() => _running = true);
    _pulseController.repeat(reverse: true);

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) return;

        if (_secondsLeft > 1) {
          setState(() {
            _secondsLeft -= 1;
          });
        } else {
          timer.cancel();
          _completeCurrentExercise();
        }
      },
    );
  }

  void _pauseTimer() {
    _timer?.cancel();
    _pulseController.stop();

    setState(() {
      _running = false;
    });
  }

  void _completeCurrentExercise() {
    _timer?.cancel();
    _pulseController.stop();

    final totalSeconds = _exercise.durationSeconds;
    final completedSeconds = totalSeconds - _secondsLeft;

    final completionRatio = totalSeconds == 0
        ? 1.0
        : (completedSeconds / totalSeconds).clamp(0.0, 1.0);

    final earnedScore = completionRatio >= 0.85
        ? 95
        : completionRatio >= 0.60
            ? 82
            : 70;

    setState(() {
      _sessionXp += 25;
      _sessionScore += earnedScore;
    });

    _nextExercise();
  }

  void _nextExercise() {
    _timer?.cancel();
    _pulseController.stop();

    if (_exerciseIndex < widget.day.exercises.length - 1) {
      setState(() {
        _exerciseIndex += 1;
        _secondsLeft = _exercise.durationSeconds;
        _running = false;
      });
    } else {
      final exerciseCount = widget.day.exercises.length;

      setState(() {
        _secondsLeft = 0;
        _running = false;
        _completed = true;
        _sessionXp += 50;

        if (exerciseCount > 0) {
          _sessionScore = (_sessionScore / exerciseCount).round();
        }

        if (_sessionScore <= 0) {
          _sessionScore = 85;
        }
      });
    }
  }

  void _skipExercise() {
    if (_completed) return;

    setState(() {
      _sessionXp += 10;
      _sessionScore += 70;
    });

    _nextExercise();
  }

  String _formatSeconds(int value) {
    final minutes = value ~/ 60;
    final seconds = value % 60;

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  double get _exerciseProgress {
    if (_completed) return 1;

    final duration = _exercise.durationSeconds;

    if (duration <= 0) return 1;

    return (1 - (_secondsLeft / duration)).clamp(0.0, 1.0);
  }

  double get _sessionProgress {
    if (_completed) return 1;

    final exerciseProgress = _exerciseProgress;

    return ((_exerciseIndex + exerciseProgress) /
            widget.day.exercises.length)
        .clamp(0.0, 1.0);
  }

  String get _coachMessage {
    if (_completed) {
      return 'Excellent work. Your daily consistency is building stronger vocal control.';
    }

    if (_running) {
      if (_exerciseProgress < 0.33) {
        return 'Stay relaxed. Focus on a clean and comfortable sound.';
      }

      if (_exerciseProgress < 0.70) {
        return 'Good work. Keep your breath support steady.';
      }

      return 'Almost complete. Maintain control until the final second.';
    }

    return 'Read the instruction carefully, stay relaxed and begin when ready.';
  }

  String get _exerciseStatus {
    if (_completed) return 'SESSION COMPLETE';
    if (_running) return 'EXERCISE ACTIVE';
    if (_secondsLeft < _exercise.durationSeconds) return 'PAUSED';
    return 'READY TO BEGIN';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        title: Text('Day ${widget.day.dayNumber} Session'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _completed
              ? _completionView()
              : _practiceView(),
        ),
      ),
    );
  }

  Widget _practiceView() {
    return ListView(
      key: const ValueKey('practice'),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
      children: [
        _topProgressCard(),
        const SizedBox(height: 18),
        _exerciseCard(),
        const SizedBox(height: 18),
        _coachTipCard(),
        const SizedBox(height: 18),
        _controlButtons(),
      ],
    );
  }

  Widget _topProgressCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [
            AppColors.brightRed,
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
              const Expanded(
                child: Text(
                  'HS MUSIC AI COACH',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.7,
                  ),
                ),
              ),
              _miniStat(
                icon: Icons.bolt_rounded,
                label: '$_sessionXp XP',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            widget.day.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              height: 1.05,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.day.focus,
            style: const TextStyle(
              color: Color(0xFFFFD3D5),
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _sessionProgress,
              minHeight: 9,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Exercise ${_exerciseIndex + 1} of ${widget.day.exercises.length}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _exerciseCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: _running
                  ? AppColors.success.withValues(alpha: 0.14)
                  : AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              _exerciseStatus,
              style: TextStyle(
                color:
                    _running ? AppColors.success : AppColors.brightRed,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Icon(
            _iconFor(_exercise.iconName),
            size: 48,
            color: AppColors.brightRed,
          ),
          const SizedBox(height: 16),
          Text(
            _exercise.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 25,
              height: 1.1,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _exercise.instruction,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 28),
          ScaleTransition(
            scale: _pulseController,
            child: SizedBox(
              width: 178,
              height: 178,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 178,
                    height: 178,
                    child: CircularProgressIndicator(
                      value: _exerciseProgress,
                      strokeWidth: 10,
                      backgroundColor: AppColors.surfaceLight,
                      color: AppColors.brightRed,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryRed.withValues(alpha: 0.10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _formatSeconds(_secondsLeft),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _running ? 'KEEP GOING' : 'TIME LEFT',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _detailBox(
                  icon: Icons.timer_outlined,
                  value:
                      '${(_exercise.durationSeconds / 60).ceil()} min',
                  label: 'Duration',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _detailBox(
                  icon: Icons.track_changes_rounded,
                  value: '${(_exerciseProgress * 100).round()}%',
                  label: 'Progress',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _detailBox(
                  icon: Icons.bolt_rounded,
                  value: '+25',
                  label: 'XP reward',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _coachTipCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.psychology_rounded,
              color: AppColors.brightRed,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Coach Tip',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _coachMessage,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _controlButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _toggleTimer,
            icon: Icon(
              _running
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
            ),
            label: Text(
              _running
                  ? 'Pause exercise'
                  : _secondsLeft < _exercise.durationSeconds
                      ? 'Resume exercise'
                      : 'Start exercise',
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _skipExercise,
                icon: const Icon(Icons.skip_next_rounded),
                label: const Text('Skip'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _completeCurrentExercise,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Complete'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _completionView() {
    return ListView(
      key: const ValueKey('complete'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: const LinearGradient(
              colors: [
                AppColors.brightRed,
                AppColors.darkRed,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  size: 52,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Session Complete',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Day ${widget.day.dayNumber} training completed successfully.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFFFD3D5),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              const Text(
                'SESSION RESULT',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '$_sessionScore',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 58,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'AI COACH SCORE',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _resultStat(
                      icon: Icons.bolt_rounded,
                      value: '$_sessionXp',
                      label: 'XP earned',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _resultStat(
                      icon: Icons.fitness_center_rounded,
                      value: '${widget.day.exercises.length}',
                      label: 'Exercises',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _resultStat(
                      icon: Icons.timer_rounded,
                      value:
                          '${(widget.day.totalSeconds / 60).ceil()}m',
                      label: 'Practice',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Excellent work. Continue your daily training to improve pitch control, breath support and vocal stability.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.check_rounded),
          label: const Text('Finish session'),
        ),
      ],
    );
  }

  Widget _miniStat({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 15,
            color: Colors.white,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailBox({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 13,
        horizontal: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 18,
            color: AppColors.brightRed,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultStat({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 15,
        horizontal: 7,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.brightRed,
            size: 21,
          ),
          const SizedBox(height: 7),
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
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String name) {
    return switch (name) {
      'target' => Icons.track_changes_rounded,
      'stairs' => Icons.stairs_rounded,
      'hearing' => Icons.hearing_rounded,
      'air' => Icons.air_rounded,
      'arrow' => Icons.trending_up_rounded,
      'spark' => Icons.auto_awesome_rounded,
      'range' => Icons.multiline_chart_rounded,
      'breath' => Icons.self_improvement_rounded,
      'timer' => Icons.timer_outlined,
      'phrase' => Icons.record_voice_over_rounded,
      _ => Icons.waves_rounded,
    };
  }
}