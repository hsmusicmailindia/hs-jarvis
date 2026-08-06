import 'package:flutter/material.dart';

import '../app.dart';
import '../models/artist_score.dart';
import '../models/artist_score_ai.dart';
import '../services/artist_score_ai_service.dart';
import '../theme/app_theme.dart';
import 'artist_score_screen.dart';

class ArtistScoreAiScreen extends StatefulWidget {
  const ArtistScoreAiScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<ArtistScoreAiScreen> createState() => _ArtistScoreAiScreenState();
}

class _ArtistScoreAiScreenState extends State<ArtistScoreAiScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 4).toInt(),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _message(ArtistScoreAiActionResult result) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(result.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: result.success
              ? AppColors.surfaceLight
              : AppColors.darkRed,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final service = ArtistScoreAiScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _ArtistAiBackground()),
          SafeArea(
            child: Column(
              children: [
                _ArtistAiHeader(service: service),
                const SizedBox(height: 10),
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: AppColors.border,
                  indicatorColor: AppColors.brightRed,
                  labelColor: AppColors.textPrimary,
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                  tabs: const [
                    Tab(text: 'Artist Score'),
                    Tab(text: 'Voice DNA Pro'),
                    Tab(text: 'AI Coach'),
                    Tab(text: 'Analyzer'),
                    Tab(text: 'Report Card'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _ArtistScoreTab(service: service),
                      _VoiceDnaTab(profile: service.voiceDnaPro),
                      _CoachTab(service: service, onResult: _message),
                      _AnalyzerTab(analysis: service.performanceAnalysis),
                      _ReportCardTab(service: service, onResult: _message),
                    ],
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

class _ArtistAiHeader extends StatelessWidget {
  const _ArtistAiHeader({required this.service});

  final ArtistScoreAiService service;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Row(
        children: [
          if (canPop) ...[
            IconButton(
              onPressed: () => Navigator.maybePop(context),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.textPrimary,
              ),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: 10),
          ],
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PHASE 5 • INTELLIGENT ARTIST DEVELOPMENT',
                  style: TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.25,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'HS Artist Score AI',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 26,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.7,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: AppColors.primaryRed.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              children: [
                Text(
                  '${service.artistScore}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'OF 1000',
                  style: TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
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

class _ArtistScoreTab extends StatelessWidget {
  const _ArtistScoreTab({required this.service});

  final ArtistScoreAiService service;

  @override
  Widget build(BuildContext context) {
    final score = ArtistScoreScope.of(context);
    return _TabList(
      children: [
        _ScoreHero(service: service),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Transparent score pillars',
          subtitle: 'Automatic AI data plus institute-verified achievements',
        ),
        const SizedBox(height: 12),
        ...score.pillars.map(
          (pillar) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ScorePillarCard(pillar: pillar),
          ),
        ),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ArtistScoreScreen(),
              ),
            );
          },
          icon: const Icon(Icons.open_in_new_rounded),
          label: const Text('Open verified score records'),
        ),
      ],
    );
  }
}

class _ScoreHero extends StatelessWidget {
  const _ScoreHero({required this.service});

  final ArtistScoreAiService service;

  @override
  Widget build(BuildContext context) {
    final score = ArtistScoreScope.of(context);
    return Container(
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
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.25),
            blurRadius: 28,
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: service.artistScore / 1000,
                  strokeWidth: 9,
                  backgroundColor: AppColors.white.withValues(alpha: 0.18),
                  valueColor: const AlwaysStoppedAnimation(AppColors.white),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${service.artistScore}',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'ARTIST SCORE',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 6,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 19),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.artistRank,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${score.pointsToNextRank} points to the next artist rank',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.78),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: score.rankProgress,
                    minHeight: 7,
                    backgroundColor: AppColors.white.withValues(alpha: 0.18),
                    valueColor: const AlwaysStoppedAnimation(AppColors.white),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${score.completedSessions} sessions • ${score.totalPracticeMinutes} practice min',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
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

class _ScorePillarCard extends StatelessWidget {
  const _ScorePillarCard({required this.pillar});

  final ArtistScorePillar pillar;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                pillar.automatic
                    ? Icons.auto_awesome_rounded
                    : Icons.verified_rounded,
                color: AppColors.brightRed,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pillar.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      pillar.description,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${pillar.score}/${pillar.maximumScore}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pillar.progress,
              minHeight: 6,
              backgroundColor: AppColors.surfaceLight,
              valueColor: const AlwaysStoppedAnimation(AppColors.primaryRed),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceDnaTab extends StatelessWidget {
  const _VoiceDnaTab({required this.profile});

  final VoiceDnaProProfile profile;

  @override
  Widget build(BuildContext context) {
    return _TabList(
      children: [
        _ProfileHero(profile: profile),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Voice DNA signals',
          subtitle: 'Your evolving profile from completed Vocal AI sessions',
        ),
        const SizedBox(height: 12),
        _MetricGrid(
          metrics: [
            _MetricData(
              'Sur Accuracy',
              '${profile.surAccuracy.round()}%',
              Icons.gps_fixed_rounded,
            ),
            _MetricData(
              'Stability',
              '${profile.voiceStability.round()}%',
              Icons.waves_rounded,
            ),
            _MetricData(
              'Best Sustain',
              '${profile.breathSustain.toStringAsFixed(1)}s',
              Icons.air_rounded,
            ),
            _MetricData(
              'Coach Score',
              '${profile.coachScore.round()}',
              Icons.psychology_rounded,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _Panel(
          child: Column(
            children: [
              _DetailRow(
                label: 'Primary strength',
                value: profile.primaryStrength,
              ),
              const Divider(color: AppColors.border, height: 22),
              _DetailRow(
                label: 'Current growth focus',
                value: profile.growthFocus,
              ),
              const Divider(color: AppColors.border, height: 22),
              _DetailRow(
                label: 'Data reliability',
                value: '${profile.dataConfidence}%',
              ),
            ],
          ),
        ),
        if (!profile.hasBaseline) ...[
          const SizedBox(height: 14),
          const _EmptyHint(
            icon: Icons.mic_rounded,
            text:
                'Complete a Vocal AI session to map your real voice range and performance signals.',
          ),
        ],
      ],
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.profile});

  final VoiceDnaProProfile profile;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      accent: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed,
                  borderRadius: BorderRadius.circular(19),
                ),
                child: const Icon(
                  Icons.fingerprint_rounded,
                  color: AppColors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.voiceType,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile.profileLevel,
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              _ConfidenceRing(value: profile.dataConfidence),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _ProfileValue(
                  label: 'VOCAL RANGE',
                  value: profile.vocalRange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ProfileValue(
                  label: 'PRIMARY SCALE',
                  value: profile.primaryScale,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ProfileValue(
                  label: 'SESSIONS',
                  value: '${profile.sessionsAnalysed}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CoachTab extends StatelessWidget {
  const _CoachTab({required this.service, required this.onResult});

  final ArtistScoreAiService service;
  final ValueChanged<ArtistScoreAiActionResult> onResult;

  @override
  Widget build(BuildContext context) {
    final coach = service.coachPrescription;
    final plan = service.currentPracticePlan;
    return _TabList(
      children: [
        _CoachPrescriptionCard(coach: coach),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'AI Practice Generator',
          subtitle:
              'A focused riyaaz plan generated from your latest vocal data',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ArtistScoreAiService.practiceMinuteOptions.map((minutes) {
            return ChoiceChip(
              label: Text('$minutes min'),
              selected: service.preferredPracticeMinutes == minutes,
              onSelected: (_) async {
                onResult(await service.generatePracticePlan(minutes: minutes));
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 13),
        _PlanHeader(plan: plan),
        const SizedBox(height: 10),
        ...plan.exercises.indexed.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ExerciseCard(index: entry.$1 + 1, exercise: entry.$2),
          ),
        ),
        const SizedBox(height: 3),
        FilledButton.icon(
          onPressed: () async {
            onResult(await service.generatePracticePlan());
          },
          icon: const Icon(Icons.auto_awesome_rounded),
          label: const Text('Regenerate from latest performance'),
        ),
      ],
    );
  }
}

class _CoachPrescriptionCard extends StatelessWidget {
  const _CoachPrescriptionCard({required this.coach});

  final AiCoachPrescription coach;

  @override
  Widget build(BuildContext context) {
    final progress = coach.targetValue <= 0
        ? 0.0
        : (coach.currentValue / coach.targetValue).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(27),
        gradient: LinearGradient(
          colors: [
            AppColors.primaryRed.withValues(alpha: 0.26),
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.primaryRed,
                child: Icon(Icons.psychology_rounded, color: AppColors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI VOCAL COACH',
                      style: TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      coach.headline,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            coach.message,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'NEXT MILESTONE • ${coach.nextMilestone}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 9,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppColors.surfaceLight,
              valueColor: const AlwaysStoppedAnimation(AppColors.primaryRed),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanHeader extends StatelessWidget {
  const _PlanHeader({required this.plan});

  final AiPracticePlan plan;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      accent: true,
      child: Row(
        children: [
          const Icon(Icons.route_rounded, color: AppColors.brightRed, size: 30),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  plan.reason,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${plan.totalMinutes} min',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                plan.difficulty,
                style: const TextStyle(color: AppColors.brightRed, fontSize: 8),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.index, required this.exercise});

  final int index;
  final AiPracticeExercise exercise;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primaryRed.withValues(alpha: 0.16),
            child: Text(
              '$index',
              style: const TextStyle(
                color: AppColors.brightRed,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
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
                          fontSize: 12,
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
                  exercise.instruction,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'TARGET • ${exercise.target}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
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

class _AnalyzerTab extends StatelessWidget {
  const _AnalyzerTab({required this.analysis});

  final PerformanceAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    return _TabList(
      children: [
        _AnalysisHero(analysis: analysis),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Performance Analyzer',
          subtitle:
              'Latest five analysed sessions compared with the previous five',
        ),
        const SizedBox(height: 12),
        ...analysis.metrics.map(
          (metric) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _AnalysisMetricCard(metric: metric),
          ),
        ),
        const SizedBox(height: 4),
        _Panel(
          child: _DetailRow(
            label: 'Best analysed performance',
            value: analysis.bestSessionTitle,
          ),
        ),
      ],
    );
  }
}

class _AnalysisHero extends StatelessWidget {
  const _AnalysisHero({required this.analysis});

  final PerformanceAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      accent: true,
      child: Row(
        children: [
          _BigScore(value: analysis.readinessScore, label: 'READINESS'),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  analysis.readinessLabel,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${analysis.overallTrend.label} • ${analysis.recentSessionCount} recent sessions',
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 11),
                Text(
                  '${analysis.consistencyScore}% performance consistency',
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
    );
  }
}

class _AnalysisMetricCard extends StatelessWidget {
  const _AnalysisMetricCard({required this.metric});

  final PerformanceMetricAnalysis metric;

  @override
  Widget build(BuildContext context) {
    final improving = metric.trend == ArtistAiTrend.improving;
    final declining = metric.trend == ArtistAiTrend.declining;
    final color = improving
        ? const Color(0xFF57D68D)
        : declining
        ? AppColors.brightRed
        : AppColors.textSecondary;
    final deltaPrefix = metric.delta > 0 ? '+' : '';
    return _Panel(
      child: Row(
        children: [
          Icon(
            improving
                ? Icons.trending_up_rounded
                : declining
                ? Icons.trending_down_rounded
                : Icons.trending_flat_rounded,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metric.label,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  metric.trend.label,
                  style: TextStyle(color: color, fontSize: 8),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${metric.currentValue.toStringAsFixed(1)}${metric.unit}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                '$deltaPrefix${metric.delta.toStringAsFixed(1)}${metric.unit}',
                style: TextStyle(color: color, fontSize: 8),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReportCardTab extends StatelessWidget {
  const _ReportCardTab({required this.service, required this.onResult});

  final ArtistScoreAiService service;
  final ValueChanged<ArtistScoreAiActionResult> onResult;

  @override
  Widget build(BuildContext context) {
    final report = service.latestReportCard;
    return _TabList(
      children: [
        _ReportHero(report: report),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Singing Report Card',
          subtitle:
              'Skill-wise grades with personalised teacher-style feedback',
        ),
        const SizedBox(height: 12),
        ...report.metrics.map(
          (metric) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ReportMetricCard(metric: metric),
          ),
        ),
        const SizedBox(height: 4),
        _Panel(
          accent: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI COACH SUMMARY',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                report.summary,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 11),
              Text(
                report.recommendation,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () async {
            onResult(await service.generateReportCard());
          },
          icon: const Icon(Icons.assessment_rounded),
          label: const Text('Generate & save fresh report card'),
        ),
        if (service.savedReportCards.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            '${service.savedReportCards.length} report card${service.savedReportCards.length == 1 ? '' : 's'} saved securely',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
        ],
      ],
    );
  }
}

class _ReportHero extends StatelessWidget {
  const _ReportHero({required this.report});

  final SingingReportCard report;

  @override
  Widget build(BuildContext context) {
    final date = report.generatedAt.toLocal();
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.42)),
        gradient: LinearGradient(
          colors: [
            AppColors.primaryRed.withValues(alpha: 0.22),
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 86,
            height: 86,
            decoration: const BoxDecoration(
              color: AppColors.primaryRed,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  report.overallGrade,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '${report.overallScore}/100',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 17),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.artistRank,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${report.sessionsReviewed} sessions • ${report.practiceMinutes} practice min',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Generated ${date.day}/${date.month}/${date.year}',
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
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

class _ReportMetricCard extends StatelessWidget {
  const _ReportMetricCard({required this.metric});

  final SingingReportMetric metric;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              metric.grade,
              style: const TextStyle(
                color: AppColors.brightRed,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        metric.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '${metric.score}/100',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  metric.feedback,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                    height: 1.35,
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

class _MetricData {
  const _MetricData(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.metrics});

  final List<_MetricData> metrics;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.85,
      children: metrics
          .map(
            (metric) => _Panel(
              child: Row(
                children: [
                  Icon(metric.icon, color: AppColors.brightRed, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          metric.value,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          metric.label,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _ConfidenceRing extends StatelessWidget {
  const _ConfidenceRing({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 54,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: value / 100,
            strokeWidth: 5,
            backgroundColor: AppColors.surfaceLight,
            valueColor: const AlwaysStoppedAnimation(AppColors.brightRed),
          ),
          Text(
            '$value%',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileValue extends StatelessWidget {
  const _ProfileValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 7,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _BigScore extends StatelessWidget {
  const _BigScore({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 91,
      height: 91,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: value / 100,
            strokeWidth: 8,
            backgroundColor: AppColors.surfaceLight,
            valueColor: const AlwaysStoppedAnimation(AppColors.primaryRed),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$value',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 6,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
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
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 9,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Icon(icon, color: AppColors.brightRed),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.accent = false});

  final Widget child;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: accent
              ? AppColors.primaryRed.withValues(alpha: 0.38)
              : AppColors.border,
        ),
      ),
      child: child,
    );
  }
}

class _TabList extends StatelessWidget {
  const _TabList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
      children: children,
    );
  }
}

class _ArtistAiBackground extends StatelessWidget {
  const _ArtistAiBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF110306), AppColors.black, Color(0xFF020202)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SizedBox.expand(),
    );
  }
}
