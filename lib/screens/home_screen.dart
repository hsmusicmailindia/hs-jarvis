import 'package:flutter/material.dart';

import '../app.dart';
import '../models/learning_plan.dart';
import '../models/voice_coach.dart';
import '../theme/app_theme.dart';
import 'notification_center_screen.dart';
import 'guitar_ai_screen.dart';
import 'artist_hub_screen.dart';
import 'artist_score_ai_screen.dart';
import 'community_hub_screen.dart';
import 'cloud_ai_screen.dart';
import 'business_hub_screen.dart';
import 'hs_learning_screen.dart';
import 'piano_ai_screen.dart';
import 'parent_hub_screen.dart';
import 'recording_studio_screen.dart';
import 'rhythm_studio_screen.dart';
import 'stage_hub_screen.dart';
import 'student_dashboard_screen.dart';
import 'student_account_screen.dart';
import 'tanpura_studio_screen.dart';
import 'teacher_hub_screen.dart';
import 'teacher_review_screen.dart';
import 'voice_coach_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const List<_ModuleData> _modules = [
    _ModuleData(
      title: 'Vocal AI',
      subtitle: 'Sur, pitch and voice analysis',
      icon: Icons.mic_rounded,
      badge: 'START',
    ),
    _ModuleData(
      title: 'Riyaz Studio',
      subtitle: 'Alankar and daily vocal workout',
      icon: Icons.graphic_eq_rounded,
    ),
    _ModuleData(
      title: 'Tanpura',
      subtitle: 'Scale-based digital accompaniment',
      icon: Icons.multitrack_audio_rounded,
    ),
    _ModuleData(
      title: 'Rhythm Studio',
      subtitle: 'Taal, tabla and metronome practice',
      icon: Icons.album_rounded,
    ),
    _ModuleData(
      title: 'Guitar AI',
      subtitle: 'Tuning, chords and song practice',
      icon: Icons.music_note_rounded,
    ),
    _ModuleData(
      title: 'Piano AI',
      subtitle: 'Scales, chords and fingering',
      icon: Icons.piano_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'Recording Studio',
      subtitle: 'Multi-track recording, loops and mixdown',
      icon: Icons.mic_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'Studio Export',
      subtitle: 'WAV, MP3, project backup and sharing',
      icon: Icons.save_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'Artist Score AI',
      subtitle: 'Voice DNA Pro, AI coach and report card',
      icon: Icons.fingerprint_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'HS MUSIC Learning',
      subtitle: 'Courses, lessons, exercises and assignments',
      icon: Icons.school_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'HS MUSIC Community',
      subtitle: 'Leaderboard, challenges, events and competitions',
      icon: Icons.groups_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'HS MUSIC Business',
      subtitle: 'ERP, dashboards, certificates and payments',
      icon: Icons.business_center_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'HS MUSIC Cloud AI',
      subtitle: 'Login, backup, device sync and Premium',
      icon: Icons.cloud_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'Artist Hub',
      subtitle: 'Profile, portfolio and career readiness',
      icon: Icons.workspace_premium_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'Teacher Hub',
      subtitle: 'Batches, lessons and attendance',
      icon: Icons.school_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'Teacher Review',
      subtitle: 'Send practice and receive mentor feedback',
      icon: Icons.rate_review_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'Stage Hub',
      subtitle: 'BlueMoon events and performance readiness',
      icon: Icons.emoji_events_rounded,
      badge: 'NEW',
    ),
    _ModuleData(
      title: 'Parent Hub',
      subtitle: 'Family reports, goals and weekly feedback',
      icon: Icons.people_rounded,
      badge: 'NEW',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _PremiumBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 900;
                final horizontalPadding = isDesktop ? 42.0 : 20.0;

                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        18,
                        horizontalPadding,
                        120,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          const _TopHeader(),
                          const SizedBox(height: 34),
                          const _WelcomeSection(),
                          const SizedBox(height: 26),
                          const _PracticeHeroCard(),
                          const SizedBox(height: 18),
                          const _LearningPlanPreview(),
                          const SizedBox(height: 28),
                          const _SectionHeader(
                            title: 'Your progress',
                            actionText: 'View report',
                          ),
                          const SizedBox(height: 14),
                          const _ProgressSection(),
                          const SizedBox(height: 30),
                          const _SectionHeader(
                            title: 'AI music studios',
                            actionText: 'View all',
                          ),
                          const SizedBox(height: 14),
                          _ModuleGrid(modules: _modules, isDesktop: isDesktop),
                          const SizedBox(height: 30),
                          const _AiCoachCard(),
                        ]),
                      ),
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

class _LearningPlanPreview extends StatelessWidget {
  const _LearningPlanPreview();

  @override
  Widget build(BuildContext context) {
    final plan = LearningPlanScope.of(context);
    final coach = VoiceCoachScope.of(context);
    final profile = StudentAuthScope.of(context).profile;
    final tasks = plan.buildTodayTasks(
      primaryFocus: coach.primaryFocus,
      course: profile?.course ?? 'Singing',
    );
    final completion = plan.completionFor(tasks);
    final completedTasks = tasks.where((task) => task.completed).length;

    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.30)),
        gradient: LinearGradient(
          colors: [
            AppColors.primaryRed.withValues(alpha: 0.13),
            AppColors.surface,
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
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.route_rounded, color: AppColors.white),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MY LEARNING PLAN',
                      style: TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      plan.settings.goal.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$completedTasks/${tasks.length}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: completion,
              minHeight: 8,
              backgroundColor: AppColors.surfaceLight,
              valueColor: const AlwaysStoppedAnimation(AppColors.primaryRed),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${plan.settings.dailyMinutes} min today • ${plan.weeklyPlannedDays} planned days',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                  ),
                ),
              ),
              Tooltip(
                message: 'Learning dashboard',
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const StudentDashboardScreen(),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text(
                    'Open dashboard',
                    style: TextStyle(fontSize: 9),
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

class _TopHeader extends StatelessWidget {
  const _TopHeader();

  @override
  Widget build(BuildContext context) {
    final auth = StudentAuthScope.of(context);
    final notifications = NotificationScope.of(context);
    final profile = auth.profile;

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [
                AppColors.brightRed,
                AppColors.primaryRed,
                AppColors.darkRed,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Icon(
            Icons.graphic_eq_rounded,
            color: AppColors.white,
            size: 28,
          ),
        ),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HS MUSIC',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'ARTIFICIAL INTELLIGENCE',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Notifications',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationCenterScreen(),
                  ),
                );
              },
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
              ),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
            if (notifications.unreadCount > 0)
              Positioned(
                right: -3,
                top: -5,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 19,
                    minHeight: 19,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: AppColors.brightRed,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AppColors.black, width: 2),
                  ),
                  child: Text(
                    notifications.unreadCount > 9
                        ? '9+'
                        : '${notifications.unreadCount}',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Student account',
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const StudentAccountScreen(),
                ),
              );
            },
            customBorder: const CircleBorder(),
            child: Container(
              width: 43,
              height: 43,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryRed,
                border: Border.all(
                  color: AppColors.white.withValues(alpha: 0.12),
                  width: 2,
                ),
              ),
              child: profile == null
                  ? const Icon(Icons.person_rounded, color: AppColors.white)
                  : Text(
                      profile.initials,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WelcomeSection extends StatelessWidget {
  const _WelcomeSection();

  @override
  Widget build(BuildContext context) {
    final profile = StudentAuthScope.of(context).profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Good evening, ${profile?.firstName ?? 'Artist'}',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
        ),
        const SizedBox(height: 7),
        const Text(
          'Ready to make\nmusic today?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 36,
            height: 1.04,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.2,
          ),
        ),
      ],
    );
  }
}

class _PracticeHeroCard extends StatelessWidget {
  const _PracticeHeroCard();

  @override
  Widget build(BuildContext context) {
    final coach = VoiceCoachScope.of(context);

    return Container(
      constraints: const BoxConstraints(minHeight: 245),
      padding: const EdgeInsets.all(25),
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
          final compact = constraints.maxWidth < 560;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'TODAY’S AI PRACTICE',
                      style: TextStyle(
                        color: Color(0xFFFFD1D4),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      coach.primaryFocus.title,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 29,
                        height: 1.05,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${coach.dailyTargetMinutes} min • Personal plan • AI check',
                      style: const TextStyle(
                        color: Color(0xFFFFD7D9),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 23),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const VoiceCoachScreen(),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.black,
                        minimumSize: const Size(165, 50),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start practice'),
                    ),
                  ],
                ),
              ),
              if (!compact)
                const Padding(
                  padding: EdgeInsets.only(left: 20),
                  child: _WaveIllustration(),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _WaveIllustration extends StatelessWidget {
  const _WaveIllustration();

  @override
  Widget build(BuildContext context) {
    const heights = [35.0, 62.0, 92.0, 68.0, 42.0];

    return SizedBox(
      width: 125,
      height: 130,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: heights
            .map(
              (height) => Container(
                width: 9,
                height: height,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.actionText});

  final String title;
  final String actionText;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextButton(onPressed: () {}, child: Text(actionText)),
      ],
    );
  }
}

class _ProgressSection extends StatelessWidget {
  const _ProgressSection();

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    final artist = ArtistScoreScope.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 850 ? 4 : 2;

        return GridView.count(
          crossAxisCount: columns,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: constraints.maxWidth >= 850 ? 1.8 : 1.32,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _MetricCard(
              label: 'Artist Score',
              value: '${artist.artistScore}/1000',
              icon: Icons.fingerprint_rounded,
            ),
            _MetricCard(
              label: 'Current streak',
              value: '${progress.currentStreak} days',
              icon: Icons.local_fire_department_rounded,
            ),
            _MetricCard(
              label: 'Practice time',
              value: '${progress.totalPracticeMinutes} min',
              icon: Icons.timer_outlined,
            ),
            _MetricCard(
              label: 'Average sur',
              value: '${artist.averageAccuracy.round()}%',
              icon: Icons.track_changes_rounded,
            ),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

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
                  fontSize: 21,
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

class _ModuleGrid extends StatelessWidget {
  const _ModuleGrid({required this.modules, required this.isDesktop});

  final List<_ModuleData> modules;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = isDesktop ? 3 : 2;

        return GridView.builder(
          itemCount: modules.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 13,
            mainAxisSpacing: 13,
            childAspectRatio: isDesktop ? 1.45 : 0.93,
          ),
          itemBuilder: (context, index) {
            return _ModuleCard(data: modules[index]);
          },
        );
      },
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.data});

  final _ModuleData data;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: data.title == 'Tanpura'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TanpuraStudioScreen(),
                ),
              );
            }
          : data.title == 'Rhythm Studio'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RhythmStudioScreen(),
                ),
              );
            }
          : data.title == 'Guitar AI'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const GuitarAiScreen()),
              );
            }
          : data.title == 'Piano AI'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PianoAiScreen()),
              );
            }
          : data.title == 'Recording Studio'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RecordingStudioScreen(),
                ),
              );
            }
          : data.title == 'Studio Export'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RecordingStudioScreen(initialTab: 3),
                ),
              );
            }
          : data.title == 'Artist Hub'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ArtistHubScreen(),
                ),
              );
            }
          : data.title == 'Artist Score AI'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ArtistScoreAiScreen(),
                ),
              );
            }
          : data.title == 'HS MUSIC Learning'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HsLearningScreen(),
                ),
              );
            }
          : data.title == 'HS MUSIC Community'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CommunityHubScreen(),
                ),
              );
            }
          : data.title == 'HS MUSIC Business'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BusinessHubScreen(),
                ),
              );
            }
          : data.title == 'HS MUSIC Cloud AI'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CloudAiScreen()),
              );
            }
          : data.title == 'Teacher Hub'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TeacherHubScreen(),
                ),
              );
            }
          : data.title == 'Teacher Review'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TeacherReviewScreen(),
                ),
              );
            }
          : data.title == 'Stage Hub'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StageHubScreen()),
              );
            }
          : data.title == 'Parent Hub'
          ? () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ParentHubScreen(),
                ),
              );
            }
          : null,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(data.icon, color: AppColors.brightRed),
                ),
                const Spacer(),
                if (data.badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryRed.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      data.badge!,
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              data.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              data.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiCoachCard extends StatelessWidget {
  const _AiCoachCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 55,
            height: 55,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryRed.withValues(alpha: 0.15),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.brightRed,
            ),
          ),
          const SizedBox(width: 15),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HS AI Coach',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Your sur accuracy improved by 8% this week.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 16,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _PremiumNavigationBar extends StatelessWidget {
  const _PremiumNavigationBar();

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: 0,
      onDestinationSelected: (_) {},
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
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profile',
        ),
      ],
    );
  }
}

class _PremiumBackground extends StatelessWidget {
  const _PremiumBackground();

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
      child: CustomPaint(painter: _BackgroundGlowPainter()),
    );
  }
}

class _BackgroundGlowPainter extends CustomPainter {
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
              center: Offset(size.width * 0.88, size.height * 0.06),
              radius: size.width * 0.72,
            ),
          );

    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.06),
      size.width * 0.72,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ModuleData {
  const _ModuleData({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.badge,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String? badge;
}
