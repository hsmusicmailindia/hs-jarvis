import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../models/parent_hub.dart';
import '../models/session_record.dart';
import '../models/stage_hub.dart';
import '../models/student_profile.dart';
import '../models/teacher_review.dart';
import '../services/parent_hub_service.dart';
import '../services/session_history_service.dart';
import '../theme/app_theme.dart';
import 'artist_score_screen.dart';
import 'student_account_screen.dart';

class ParentHubScreen extends StatefulWidget {
  const ParentHubScreen({super.key});

  @override
  State<ParentHubScreen> createState() => _ParentHubScreenState();
}

class _ParentHubScreenState extends State<ParentHubScreen> {
  int _tab = 0;

  void _message(String text, bool success) {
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

  Future<void> _editProfile(ParentHubService service) async {
    final result = await showModalBottomSheet<ParentHubActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ParentProfileSheet(service: service),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
  }

  Future<void> _addGoal(ParentHubService service) async {
    final result = await showModalBottomSheet<ParentHubActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GoalEditorSheet(service: service),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
  }

  Future<void> _addCheckIn(ParentHubService service) async {
    final result = await showModalBottomSheet<ParentHubActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CheckInSheet(service: service),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
  }

  @override
  Widget build(BuildContext context) {
    final parent = ParentHubScope.of(context);
    final profile = StudentAuthScope.of(context).profile;
    final artistScore = ArtistScoreScope.of(context);
    final teacherReviews = TeacherReviewScope.of(context);
    final stageHub = StageHubScope.of(context);
    final snapshot = _WeeklySnapshot.from(
      SessionHistoryService.instance.sessions,
      DateTime.now(),
    );

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _FamilyBackground()),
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
                    46,
                  ),
                  children: [
                    const _ParentHeader(),
                    const SizedBox(height: 20),
                    _FamilyHero(
                      student: profile,
                      parent: parent,
                      artistScore: artistScore.artistScore,
                      rank: artistScore.rankTitle,
                    ),
                    const SizedBox(height: 16),
                    _ParentTabs(
                      selected: _tab,
                      onSelected: (value) => setState(() => _tab = value),
                    ),
                    const SizedBox(height: 22),
                    if (profile == null) ...[
                      _StudentProfileNotice(
                        onOpen: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const StudentAccountScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_tab == 0)
                      _OverviewTab(
                        snapshot: snapshot,
                        parent: parent,
                        reviewed: teacherReviews.reviewed,
                        registrations: stageHub.registrations,
                        events: stageHub.events,
                        onOpenScore: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ArtistScoreScreen(),
                          ),
                        ),
                      )
                    else if (_tab == 1)
                      _WeeklyReportTab(snapshot: snapshot)
                    else if (_tab == 2)
                      _GoalsTab(
                        service: parent,
                        onAdd: parent.hasProfile
                            ? () => _addGoal(parent)
                            : () => _editProfile(parent),
                        onMessage: _message,
                      )
                    else
                      _FeedbackTab(
                        service: parent,
                        onEditProfile: () => _editProfile(parent),
                        onCheckIn: () => _addCheckIn(parent),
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

class _ParentHeader extends StatelessWidget {
  const _ParentHeader();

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
                'PHASE 4.7 • FAMILY PROGRESS',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Parent Progress Hub',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: AppColors.primaryRed.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.people_rounded, color: AppColors.brightRed),
        ),
      ],
    );
  }
}

class _FamilyHero extends StatelessWidget {
  const _FamilyHero({
    required this.student,
    required this.parent,
    required this.artistScore,
    required this.rank,
  });

  final StudentProfile? student;
  final ParentHubService parent;
  final int artistScore;
  final String rank;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF5B0212), AppColors.primaryRed, Color(0xFF220006)],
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
          const Text(
            'MUSIC GROWTH, TOGETHER',
            style: TextStyle(
              color: Color(0xFFFFD4D7),
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            student?.fullName ?? 'Your HS MUSIC Artist',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            student == null
                ? 'Create a student profile to personalise reports'
                : '${student!.course} • ${student!.branch}',
            style: const TextStyle(color: Color(0xFFFFD4D7), fontSize: 10),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeroMetric(value: '$artistScore', label: 'ARTIST SCORE'),
              const SizedBox(width: 8),
              _HeroMetric(
                value: '${parent.activeGoalCount}',
                label: 'OPEN GOALS',
              ),
              const SizedBox(width: 8),
              _HeroMetric(
                value: '${parent.parentFeedbackPoints}',
                label: 'PARENT PTS',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            rank,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.white.withValues(alpha: 0.18)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFFFD4D7),
                fontSize: 6,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParentTabs extends StatelessWidget {
  const _ParentTabs({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    (Icons.home_rounded, 'Overview'),
    (Icons.insights_rounded, 'Report'),
    (Icons.flag_rounded, 'Goals'),
    (Icons.rate_review_rounded, 'Feedback'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_tabs.length, (index) {
        final active = selected == index;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == _tabs.length - 1 ? 0 : 6),
            child: InkWell(
              onTap: () => onSelected(index),
              borderRadius: BorderRadius.circular(15),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: active ? AppColors.primaryRed : AppColors.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: active ? AppColors.primaryRed : AppColors.border,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      _tabs[index].$1,
                      size: 17,
                      color: active ? AppColors.white : AppColors.textSecondary,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _tabs[index].$2,
                      style: TextStyle(
                        color: active
                            ? AppColors.white
                            : AppColors.textSecondary,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _StudentProfileNotice extends StatelessWidget {
  const _StudentProfileNotice({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          const Icon(Icons.person_add_rounded, color: AppColors.brightRed),
          const SizedBox(width: 11),
          const Expanded(
            child: Text(
              'Create the student profile to show the correct name, course and branch in family reports.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ),
          TextButton(onPressed: onOpen, child: const Text('Open')),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.snapshot,
    required this.parent,
    required this.reviewed,
    required this.registrations,
    required this.events,
    required this.onOpenScore,
  });

  final _WeeklySnapshot snapshot;
  final ParentHubService parent;
  final List<TeacherReviewSubmission> reviewed;
  final List<StageRegistration> registrations;
  final List<StageHubEvent> events;
  final VoidCallback onOpenScore;

  @override
  Widget build(BuildContext context) {
    final latestReview = reviewed.isEmpty ? null : reviewed.first;
    final liveRegistrations = registrations
        .where((item) => item.status != StageRegistrationStatus.cancelled)
        .toList();
    final latestRegistration = liveRegistrations.isEmpty
        ? null
        : liveRegistrations.first;
    StageHubEvent? stageEvent;
    if (latestRegistration != null) {
      for (final event in events) {
        if (event.id == latestRegistration.eventId) stageEvent = event;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'This week at a glance',
          subtitle: 'Live practice, coaching and performance progress',
        ),
        const SizedBox(height: 13),
        LayoutBuilder(
          builder: (context, constraints) {
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MetricTile(
                  width: (constraints.maxWidth - 10) / 2,
                  icon: Icons.music_note_rounded,
                  value: '${snapshot.sessions.length}',
                  label: 'Practice sessions',
                ),
                _MetricTile(
                  width: (constraints.maxWidth - 10) / 2,
                  icon: Icons.schedule_rounded,
                  value: '${snapshot.practiceMinutes} min',
                  label: 'Practice time',
                ),
                _MetricTile(
                  width: (constraints.maxWidth - 10) / 2,
                  icon: Icons.auto_awesome_rounded,
                  value: snapshot.averageScore == 0
                      ? '—'
                      : '${snapshot.averageScore.round()}%',
                  label: 'Average AI score',
                ),
                _MetricTile(
                  width: (constraints.maxWidth - 10) / 2,
                  icon: Icons.check_circle_rounded,
                  value: '${parent.completedGoalCount}',
                  label: 'Goals completed',
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        _ScoreLinkCard(onOpen: onOpenScore),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Teacher update',
          subtitle: 'Latest verified mentor guidance',
        ),
        const SizedBox(height: 12),
        if (latestReview == null)
          const _EmptyCard(
            icon: Icons.school_rounded,
            title: 'No teacher feedback yet',
            subtitle: 'Published Teacher Reviews will appear here.',
          )
        else
          _TeacherUpdateCard(review: latestReview),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Stage journey',
          subtitle: 'Current event and performance readiness',
        ),
        const SizedBox(height: 12),
        if (latestRegistration == null || stageEvent == null)
          const _EmptyCard(
            icon: Icons.mic_none_rounded,
            title: 'No active stage journey',
            subtitle: 'Stage Hub registrations will appear here.',
          )
        else
          _StageUpdateCard(event: stageEvent, registration: latestRegistration),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Recent practice',
          subtitle: 'Latest sessions completed by the student',
        ),
        const SizedBox(height: 12),
        if (snapshot.recentSessions.isEmpty)
          const _EmptyCard(
            icon: Icons.history_rounded,
            title: 'No practice session saved',
            subtitle: 'Completed studio sessions will appear here.',
          )
        else
          ...snapshot.recentSessions.map(
            (session) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _SessionTile(session: session),
            ),
          ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.width,
    required this.icon,
    required this.value,
    required this.label,
  });

  final double width;
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.brightRed, size: 21),
            const SizedBox(height: 11),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreLinkCard extends StatelessWidget {
  const _ScoreLinkCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: AppColors.brightRed,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transparent Artist Score',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'See practice, AI, teacher, stage and family points.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 9),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onOpen,
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
        ],
      ),
    );
  }
}

class _TeacherUpdateCard extends StatelessWidget {
  const _TeacherUpdateCard({required this.review});

  final TeacherReviewSubmission review;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school_rounded, color: AppColors.brightRed),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  review.sessionTitle,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${review.teacherAverage.toStringAsFixed(1)}/5',
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            review.teacherFeedback,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.45,
            ),
          ),
          if (review.nextFocus.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                'NEXT FOCUS • ${review.nextFocus}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StageUpdateCard extends StatelessWidget {
  const _StageUpdateCard({required this.event, required this.registration});

  final StageHubEvent event;
  final StageRegistration registration;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mic_rounded, color: AppColors.brightRed),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  event.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                registration.status.label,
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${registration.performanceTitle} • ${_dateLabel(event.date)}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: registration.preparationProgress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceLight,
              color: AppColors.primaryRed,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            '${registration.preparationPercent}% stage ready',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 8),
          ),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session});

  final SessionRecord session;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.music_note_rounded,
              color: AppColors.brightRed,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${session.moduleName} • ${session.formattedDuration} • ${_dateLabel(session.completedAt)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
          Text(
            session.coachScore == 0 ? '—' : '${session.coachScore}%',
            style: const TextStyle(
              color: AppColors.brightRed,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyReportTab extends StatelessWidget {
  const _WeeklyReportTab({required this.snapshot});

  final _WeeklySnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Weekly practice report',
          subtitle: 'Monday to Sunday activity from saved sessions',
        ),
        const SizedBox(height: 13),
        _Panel(
          child: Column(
            children: List.generate(7, (index) {
              final seconds = snapshot.daySeconds[index];
              final value = snapshot.maxDaySeconds == 0
                  ? 0.0
                  : seconds / snapshot.maxDaySeconds;
              return Padding(
                padding: EdgeInsets.only(bottom: index == 6 ? 0 : 13),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text(
                        _weekdayLabels[index],
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 9,
                          backgroundColor: AppColors.surfaceLight,
                          color: seconds > 0
                              ? AppColors.primaryRed
                              : AppColors.border,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    SizedBox(
                      width: 43,
                      child: Text(
                        '${(seconds / 60).round()} min',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Studio breakdown',
          subtitle: 'Practice time completed in each module',
        ),
        const SizedBox(height: 12),
        if (snapshot.moduleSeconds.isEmpty)
          const _EmptyCard(
            icon: Icons.bar_chart_rounded,
            title: 'No studio activity this week',
            subtitle: 'Complete a practice session to build this report.',
          )
        else
          _Panel(
            child: Column(
              children: snapshot.moduleSeconds.entries.map((entry) {
                final share = snapshot.totalSeconds == 0
                    ? 0.0
                    : entry.value / snapshot.totalSeconds;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.key,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${(entry.value / 60).round()} min',
                            style: const TextStyle(
                              color: AppColors.brightRed,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: share,
                          minHeight: 7,
                          backgroundColor: AppColors.surfaceLight,
                          color: AppColors.primaryRed,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        const SizedBox(height: 22),
        _FamilyInsightCard(snapshot: snapshot),
      ],
    );
  }
}

class _FamilyInsightCard extends StatelessWidget {
  const _FamilyInsightCard({required this.snapshot});

  final _WeeklySnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    String title;
    String message;
    if (snapshot.sessions.isEmpty) {
      title = 'A gentle restart';
      message =
          'Encourage one short, pressure-free practice session today to rebuild momentum.';
    } else if (snapshot.practiceMinutes < 45) {
      title = 'Consistency is building';
      message =
          'A few more short sessions can create a stronger routine without making practice feel heavy.';
    } else if (snapshot.averageScore >= 80) {
      title = 'Excellent musical week';
      message =
          'Practice consistency and AI performance are both strong. Celebrate the effort, not only the score.';
    } else {
      title = 'Healthy progress';
      message =
          'The student is practising regularly. Use the teacher’s next focus for the coming week.';
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome_rounded, color: AppColors.brightRed),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    height: 1.45,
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

class _GoalsTab extends StatelessWidget {
  const _GoalsTab({
    required this.service,
    required this.onAdd,
    required this.onMessage,
  });

  final ParentHubService service;
  final VoidCallback onAdd;
  final void Function(String text, bool success) onMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TitleWithAction(
          title: 'Family support goals',
          subtitle: 'Simple actions that help music learning at home',
          actionLabel: service.hasProfile ? 'Add goal' : 'Set up',
          onPressed: onAdd,
        ),
        const SizedBox(height: 13),
        if (service.goals.isEmpty)
          _EmptyCard(
            icon: Icons.flag_rounded,
            title: 'No family goal yet',
            subtitle:
                'Add a small goal such as three practice sessions or lyrics revision.',
            actionLabel: service.hasProfile
                ? 'Add first goal'
                : 'Set up parent',
            onAction: onAdd,
          )
        else
          ...service.goals.map(
            (goal) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _GoalTile(
                goal: goal,
                onToggle: () => unawaited(service.toggleGoal(goal.id)),
                onDelete: () async {
                  await service.removeGoal(goal.id);
                  onMessage('Family support goal removed.', true);
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _GoalTile extends StatelessWidget {
  const _GoalTile({
    required this.goal,
    required this.onToggle,
    required this.onDelete,
  });

  final ParentSupportGoal goal;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Checkbox(
            value: goal.completed,
            onChanged: (_) => onToggle(),
            activeColor: AppColors.primaryRed,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goal.title,
                  style: TextStyle(
                    color: goal.completed
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    decoration: goal.completed
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  goal.completed
                      ? 'Completed'
                      : 'Target • ${_dateLabel(goal.dueDate)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove goal',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 19),
          ),
        ],
      ),
    );
  }
}

class _FeedbackTab extends StatelessWidget {
  const _FeedbackTab({
    required this.service,
    required this.onEditProfile,
    required this.onCheckIn,
  });

  final ParentHubService service;
  final VoidCallback onEditProfile;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final profile = service.profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Parent profile',
          subtitle: 'Private family identity used for weekly observations',
        ),
        const SizedBox(height: 12),
        if (profile == null)
          _EmptyCard(
            icon: Icons.people_rounded,
            title: 'Set up a parent or guardian',
            subtitle:
                'Only the name and relation are saved. Phone and email are not collected.',
            actionLabel: 'Set up profile',
            onAction: onEditProfile,
          )
        else
          _ParentProfileCard(profile: profile, onEdit: onEditProfile),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Weekly family check-in',
          subtitle: 'Share effort, confidence and consistency once per week',
        ),
        const SizedBox(height: 12),
        _CheckInCallout(
          enabled: service.canSubmitThisWeek,
          hasProfile: service.hasProfile,
          onPressed: service.hasProfile ? onCheckIn : onEditProfile,
        ),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Family observations',
          subtitle: 'Previous weekly check-ins and awarded points',
        ),
        const SizedBox(height: 12),
        if (service.checkIns.isEmpty)
          const _EmptyCard(
            icon: Icons.rate_review_rounded,
            title: 'No family check-in yet',
            subtitle: 'The first weekly observation will appear here.',
          )
        else
          ...service.checkIns.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CheckInHistoryCard(item: item),
            ),
          ),
      ],
    );
  }
}

class _ParentProfileCard extends StatelessWidget {
  const _ParentProfileCard({required this.profile, required this.onEdit});

  final ParentHubProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: AppColors.primaryRed.withValues(alpha: 0.14),
            child: Text(
              _initials(profile.parentName),
              style: const TextStyle(
                color: AppColors.brightRed,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.parentName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  profile.relation.label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onEdit, child: const Text('Edit')),
        ],
      ),
    );
  }
}

class _CheckInCallout extends StatelessWidget {
  const _CheckInCallout({
    required this.enabled,
    required this.hasProfile,
    required this.onPressed,
  });

  final bool enabled;
  final bool hasProfile;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: enabled
            ? AppColors.primaryRed.withValues(alpha: 0.12)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: enabled
              ? AppColors.primaryRed.withValues(alpha: 0.32)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.favorite_rounded : Icons.check_circle_rounded,
            color: enabled ? AppColors.brightRed : const Color(0xFF73E6A2),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              !hasProfile
                  ? 'Set up the parent profile before the first check-in.'
                  : enabled
                  ? 'This week’s family observation is ready.'
                  : 'This week’s family observation is complete.',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ),
          if (enabled || !hasProfile)
            FilledButton.tonal(
              onPressed: onPressed,
              child: Text(hasProfile ? 'Check in' : 'Set up'),
            ),
        ],
      ),
    );
  }
}

class _CheckInHistoryCard extends StatelessWidget {
  const _CheckInHistoryCard({required this.item});

  final ParentWeeklyCheckIn item;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.parentName} • ${item.relation.label}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '+${item.pointsAwarded} pts',
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${item.averageRating.toStringAsFixed(1)}/5 • ${_dateLabel(item.submittedAt)}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 8),
          ),
          const SizedBox(height: 11),
          Text(
            item.note,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ParentProfileSheet extends StatefulWidget {
  const _ParentProfileSheet({required this.service});

  final ParentHubService service;

  @override
  State<_ParentProfileSheet> createState() => _ParentProfileSheetState();
}

class _ParentProfileSheetState extends State<_ParentProfileSheet> {
  late final TextEditingController _name;
  late ParentRelation _relation;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.service.profile?.parentName);
    _relation = widget.service.profile?.relation ?? ParentRelation.mother;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.saveProfile(
      parentName: _name.text,
      relation: _relation,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Parent profile',
      children: [
        TextField(
          controller: _name,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Parent / guardian name',
            prefixIcon: Icon(Icons.person_rounded),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<ParentRelation>(
          value: _relation,
          decoration: const InputDecoration(labelText: 'Relation'),
          items: ParentRelation.values
              .map(
                (item) =>
                    DropdownMenuItem(value: item, child: Text(item.label)),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _relation = value);
          },
        ),
        const SizedBox(height: 12),
        const Text(
          'Privacy: phone number and email are not collected in Parent Hub.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 9,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 20),
        _SaveButton(
          saving: _saving,
          label: 'Save parent profile',
          icon: Icons.save_rounded,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _GoalEditorSheet extends StatefulWidget {
  const _GoalEditorSheet({required this.service});

  final ParentHubService service;

  @override
  State<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<_GoalEditorSheet> {
  final _title = TextEditingController();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (value != null && mounted) setState(() => _dueDate = value);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.addGoal(
      title: _title.text,
      dueDate: _dueDate,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Add family goal',
      children: [
        TextField(
          controller: _title,
          maxLength: 100,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Support goal',
            hintText: 'Example: Complete three short practice sessions',
            prefixIcon: Icon(Icons.flag_rounded),
          ),
        ),
        const SizedBox(height: 12),
        _PickerTile(
          icon: Icons.calendar_today_rounded,
          label: 'Target • ${_dateLabel(_dueDate)}',
          onTap: _pickDate,
        ),
        const SizedBox(height: 20),
        _SaveButton(
          saving: _saving,
          label: 'Add family goal',
          icon: Icons.add_rounded,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _CheckInSheet extends StatefulWidget {
  const _CheckInSheet({required this.service});

  final ParentHubService service;

  @override
  State<_CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends State<_CheckInSheet> {
  final _note = TextEditingController();
  int _effort = 3;
  int _confidence = 3;
  int _consistency = 3;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.submitWeeklyCheckIn(
      effortRating: _effort,
      confidenceRating: _confidence,
      consistencyRating: _consistency,
      note: _note.text,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Weekly family check-in',
      children: [
        _RatingRow(
          label: 'Practice effort',
          value: _effort,
          onChanged: (value) => setState(() => _effort = value),
        ),
        const SizedBox(height: 14),
        _RatingRow(
          label: 'Musical confidence',
          value: _confidence,
          onChanged: (value) => setState(() => _confidence = value),
        ),
        const SizedBox(height: 14),
        _RatingRow(
          label: 'Practice consistency',
          value: _consistency,
          onChanged: (value) => setState(() => _consistency = value),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _note,
          maxLength: 240,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Family observation',
            hintText: 'Share a positive change or area needing support',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 18),
        _SaveButton(
          saving: _saving,
          label: 'Submit weekly check-in',
          icon: Icons.favorite_rounded,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label • $value/5',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: List.generate(5, (index) {
            final rating = index + 1;
            return Expanded(
              child: IconButton(
                onPressed: () => onChanged(rating),
                icon: Icon(
                  rating <= value
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: rating <= value
                      ? AppColors.brightRed
                      : AppColors.textSecondary,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _EditorShell extends StatelessWidget {
  const _EditorShell({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        padding: const EdgeInsets.fromLTRB(20, 13, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.brightRed, size: 18),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.saving,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final bool saving;
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: saving ? null : onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      icon: saving
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon),
      label: Text(saving ? 'Saving…' : label),
    );
  }
}

class _TitleWithAction extends StatelessWidget {
  const _TitleWithAction({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _SectionTitle(title: title, subtitle: subtitle),
        ),
        const SizedBox(width: 9),
        FilledButton.tonalIcon(
          onPressed: onPressed,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: Text(actionLabel, style: const TextStyle(fontSize: 9)),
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
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.textSecondary),
          const SizedBox(height: 11),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 13),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
          ],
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
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _FamilyBackground extends StatelessWidget {
  const _FamilyBackground();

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
      child: CustomPaint(painter: _FamilyGlowPainter()),
    );
  }
}

class _FamilyGlowPainter extends CustomPainter {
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
              center: Offset(size.width * 0.84, size.height * 0.07),
              radius: size.width * 0.72,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.07),
      size.width * 0.72,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WeeklySnapshot {
  const _WeeklySnapshot({
    required this.sessions,
    required this.recentSessions,
    required this.daySeconds,
    required this.moduleSeconds,
    required this.totalSeconds,
    required this.averageScore,
  });

  final List<SessionRecord> sessions;
  final List<SessionRecord> recentSessions;
  final List<int> daySeconds;
  final Map<String, int> moduleSeconds;
  final int totalSeconds;
  final double averageScore;

  int get practiceMinutes => (totalSeconds / 60).round();
  int get maxDaySeconds =>
      daySeconds.fold(0, (largest, value) => value > largest ? value : largest);

  factory _WeeklySnapshot.from(List<SessionRecord> all, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final end = monday.add(const Duration(days: 7));
    final sessions =
        all
            .where(
              (item) =>
                  !item.completedAt.isBefore(monday) &&
                  item.completedAt.isBefore(end),
            )
            .toList()
          ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    final daySeconds = List<int>.filled(7, 0);
    final moduleSeconds = <String, int>{};
    var totalSeconds = 0;
    var scoredTotal = 0;
    var scoredCount = 0;
    for (final session in sessions) {
      final dayIndex = session.completedAt.weekday - 1;
      daySeconds[dayIndex] += session.practiceSeconds;
      moduleSeconds.update(
        session.moduleName,
        (value) => value + session.practiceSeconds,
        ifAbsent: () => session.practiceSeconds,
      );
      totalSeconds += session.practiceSeconds;
      if (session.coachScore > 0) {
        scoredTotal += session.coachScore;
        scoredCount++;
      }
    }
    final sortedModules = moduleSeconds.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final recent = all.toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return _WeeklySnapshot(
      sessions: sessions,
      recentSessions: recent.take(3).toList(),
      daySeconds: daySeconds,
      moduleSeconds: Map.fromEntries(sortedModules),
      totalSeconds: totalSeconds,
      averageScore: scoredCount == 0 ? 0 : scoredTotal / scoredCount,
    );
  }
}

const _weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _dateLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'P';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
