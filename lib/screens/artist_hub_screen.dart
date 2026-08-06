import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../models/artist_hub.dart';
import '../models/artist_score.dart';
import '../models/music_project.dart';
import '../services/ai_music_studio_service.dart';
import '../services/artist_hub_service.dart';
import '../theme/app_theme.dart';
import 'ai_music_studio_screen.dart';
import 'artist_score_ai_screen.dart';

class ArtistHubScreen extends StatefulWidget {
  const ArtistHubScreen({super.key});

  @override
  State<ArtistHubScreen> createState() => _ArtistHubScreenState();
}

class _ArtistHubScreenState extends State<ArtistHubScreen> {
  Future<void> _editProfile(ArtistHubService hub) async {
    final result = await showModalBottomSheet<ArtistHubActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditArtistProfileSheet(hub: hub),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
  }

  Future<void> _toggleFeatured(ArtistHubService hub, String projectId) async {
    final result = await hub.toggleFeaturedProject(projectId);
    if (!mounted) return;
    _message(result.message, result.success);
  }

  Future<void> _togglePlayback(
    AiMusicStudioService studio,
    MusicProject project,
  ) async {
    final result = await studio.togglePlayback(project);
    if (!mounted || result.success) return;
    _message(result.message, false);
  }

  Future<void> _copyPortfolio(ArtistHubService hub) async {
    await Clipboard.setData(ClipboardData(text: hub.portfolioSummary));
    if (!mounted) return;
    _message('Artist portfolio summary copied.', true);
  }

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

  @override
  Widget build(BuildContext context) {
    final hub = ArtistHubScope.of(context);
    final studio = AiMusicStudioScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _ArtistHubBackground()),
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
                    const _ArtistHubHeader(),
                    const SizedBox(height: 22),
                    _ArtistIdentityHero(
                      hub: hub,
                      onEdit: () => _editProfile(hub),
                      onCopy: () => _copyPortfolio(hub),
                    ),
                    const SizedBox(height: 14),
                    _ArtistMetrics(hub: hub),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Career readiness',
                      subtitle: 'A clear path from practice to performance',
                    ),
                    const SizedBox(height: 13),
                    _ReadinessCard(hub: hub),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Creator portfolio',
                      subtitle: 'Feature up to three saved original creations',
                    ),
                    const SizedBox(height: 13),
                    _PortfolioCard(
                      hub: hub,
                      studio: studio,
                      onToggleFeatured: (id) => _toggleFeatured(hub, id),
                      onPlay: (project) => _togglePlayback(studio, project),
                      onCreate: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AiMusicStudioScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Artist journey',
                      subtitle: 'Your next practical career milestones',
                    ),
                    const SizedBox(height: 13),
                    _JourneyCard(milestones: hub.milestones),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Artist badges',
                      subtitle: 'Proof earned through skill, stage and growth',
                    ),
                    const SizedBox(height: 13),
                    _BadgeStrip(badges: hub.badges),
                    const SizedBox(height: 16),
                    _FullScoreCard(hub: hub),
                    const SizedBox(height: 16),
                    const _PrivacyNotice(),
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

class _ArtistHubHeader extends StatelessWidget {
  const _ArtistHubHeader();

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Row(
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
          const SizedBox(width: 12),
        ],
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PHASE 4.3 • CREATOR PLATFORM',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'HS Artist Hub',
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
                'Build your identity, portfolio and artist career path.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        const CircleAvatar(
          radius: 27,
          backgroundColor: AppColors.primaryRed,
          child: Icon(Icons.workspace_premium_rounded, color: AppColors.white),
        ),
      ],
    );
  }
}

class _ArtistIdentityHero extends StatelessWidget {
  const _ArtistIdentityHero({
    required this.hub,
    required this.onEdit,
    required this.onCopy,
  });

  final ArtistHubService hub;
  final VoidCallback onEdit;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final bio = hub.profile.bio.trim().isEmpty
        ? 'Add a short artist bio to define your musical identity.'
        : hub.profile.bio.trim();
    return Container(
      padding: const EdgeInsets.all(23),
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
            color: AppColors.primaryRed.withValues(alpha: 0.26),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 76,
                height: 76,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.45),
                    width: 2,
                  ),
                ),
                child: Text(
                  hub.initials,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hub.displayName,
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
                      '${hub.profile.genre.label} • ${hub.course}',
                      style: const TextStyle(
                        color: Color(0xFFFFD4D7),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${hub.rankTitle} • ${hub.branch}',
                      style: const TextStyle(
                        color: Color(0xFFFFD4D7),
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      '${hub.artistScore}',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'ARTIST SCORE',
                      style: TextStyle(
                        color: Color(0xFFFFD4D7),
                        fontSize: 6,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            bio,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 15),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroPill(
                icon: Icons.flag_rounded,
                label: hub.profile.careerGoal.label,
              ),
              _HeroPill(
                icon: hub.profile.openToCollaboration
                    ? Icons.handshake_rounded
                    : Icons.lock_outline_rounded,
                label: hub.profile.openToCollaboration
                    ? 'Open to collaboration'
                    : 'Private creator mode',
              ),
            ],
          ),
          const SizedBox(height: 19),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onEdit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Edit profile'),
                ),
              ),
              const SizedBox(width: 9),
              IconButton.filledTonal(
                tooltip: 'Copy portfolio summary',
                onPressed: onCopy,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.white.withValues(alpha: 0.16),
                  foregroundColor: AppColors.white,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.content_copy_rounded, size: 19),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.white, size: 13),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 8,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtistMetrics extends StatelessWidget {
  const _ArtistMetrics({required this.hub});

  final ArtistHubService hub;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.count(
          crossAxisCount: constraints.maxWidth >= 720 ? 4 : 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: constraints.maxWidth >= 720 ? 1.8 : 1.45,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _MetricCard(
              icon: Icons.task_alt_rounded,
              value: '${hub.completedSessions}',
              label: 'Sessions',
            ),
            _MetricCard(
              icon: Icons.library_music_rounded,
              value: '${hub.projects.length}',
              label: 'Creations',
            ),
            _MetricCard(
              icon: Icons.local_fire_department_rounded,
              value: '${hub.currentStreak}',
              label: 'Day streak',
            ),
            _MetricCard(
              icon: Icons.verified_rounded,
              value: '${hub.verifiedActivities}',
              label: 'Verified',
            ),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: AppColors.brightRed, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  label,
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
    );
  }
}

class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({required this.hub});

  final ArtistHubService hub;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 92,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.square(
                      dimension: 86,
                      child: CircularProgressIndicator(
                        value: hub.readinessScore / 100,
                        strokeWidth: 8,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AppColors.surfaceLight,
                        color: AppColors.primaryRed,
                      ),
                    ),
                    Text(
                      '${hub.readinessScore}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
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
                    const Text(
                      'ARTIST READINESS',
                      style: TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hub.readinessLabel,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      hub.profile.careerGoal.description,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...hub.readinessPillars.map(
            (pillar) => Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pillar.title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        pillar.detail,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 8,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${pillar.score}/${pillar.maximum}',
                        style: const TextStyle(
                          color: AppColors.brightRed,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: pillar.progress,
                      minHeight: 7,
                      backgroundColor: AppColors.surfaceLight,
                      color: AppColors.primaryRed,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PortfolioCard extends StatelessWidget {
  const _PortfolioCard({
    required this.hub,
    required this.studio,
    required this.onToggleFeatured,
    required this.onPlay,
    required this.onCreate,
  });

  final ArtistHubService hub;
  final AiMusicStudioService studio;
  final ValueChanged<String> onToggleFeatured;
  final ValueChanged<MusicProject> onPlay;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    if (hub.projects.isEmpty) {
      return _Panel(
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.primaryRed.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.library_music_rounded,
                color: AppColors.brightRed,
              ),
            ),
            const SizedBox(height: 13),
            const Text(
              'Your portfolio is ready for its first creation',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Create original music in AI Music Studio, then feature it here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Create music'),
            ),
          ],
        ),
      );
    }

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${hub.featuredProjects.length}/3 featured creations',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Create new'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...hub.projects.take(6).map((project) {
            final featured = hub.isFeatured(project.id);
            final playing = studio.isProjectPlaying(project);
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: featured
                      ? AppColors.primaryRed.withValues(alpha: 0.12)
                      : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: featured ? AppColors.primaryRed : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    IconButton.filled(
                      tooltip: playing ? 'Pause' : 'Play',
                      onPressed: () => onPlay(project),
                      style: IconButton.styleFrom(
                        backgroundColor: featured
                            ? AppColors.primaryRed
                            : AppColors.black,
                        foregroundColor: AppColors.white,
                      ),
                      icon: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            project.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${project.instrument.label} • ${project.keySignature} • ${project.durationLabel}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: featured ? 'Remove featured' : 'Feature',
                      onPressed: () => onToggleFeatured(project.id),
                      color: featured
                          ? AppColors.brightRed
                          : AppColors.textSecondary,
                      icon: Icon(
                        featured
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({required this.milestones});

  final List<ArtistJourneyMilestone> milestones;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        children: List.generate(milestones.length, (index) {
          final milestone = milestones[index];
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == milestones.length - 1 ? 0 : 18,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: milestone.completed
                        ? AppColors.primaryRed
                        : AppColors.surfaceLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    milestone.completed
                        ? Icons.check_rounded
                        : Icons.flag_outlined,
                    color: milestone.completed
                        ? AppColors.white
                        : AppColors.textSecondary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        milestone.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        milestone.description,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 8,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: milestone.progress,
                          minHeight: 5,
                          backgroundColor: AppColors.surfaceLight,
                          color: milestone.completed
                              ? AppColors.primaryRed
                              : AppColors.brightRed,
                        ),
                      ),
                    ],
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

class _BadgeStrip extends StatelessWidget {
  const _BadgeStrip({required this.badges});

  final List<ArtistScoreBadge> badges;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 155,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: badges.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final badge = badges[index];
          return Container(
            width: 138,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: badge.unlocked ? AppColors.primaryRed : AppColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _badgeIcon(badge.iconName),
                  color: badge.unlocked
                      ? AppColors.brightRed
                      : AppColors.textSecondary,
                  size: 27,
                ),
                const Spacer(),
                Text(
                  badge.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: badge.unlocked
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  badge.unlocked ? 'UNLOCKED' : 'LOCKED',
                  style: TextStyle(
                    color: badge.unlocked
                        ? AppColors.brightRed
                        : AppColors.textSecondary,
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  IconData _badgeIcon(String name) => switch (name) {
    'vocal' => Icons.mic_rounded,
    'streak' => Icons.local_fire_department_rounded,
    'bluemoon' => Icons.nightlight_round,
    'stage' => Icons.theater_comedy_rounded,
    'original' => Icons.edit_note_rounded,
    'recording' => Icons.album_rounded,
    'certificate' => Icons.workspace_premium_rounded,
    _ => Icons.star_rounded,
  };
}

class _FullScoreCard extends StatelessWidget {
  const _FullScoreCard({required this.hub});

  final ArtistHubService hub;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Container(
            width: 51,
            height: 51,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.fingerprint_rounded,
              color: AppColors.brightRed,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${hub.artistScore}/1000 • ${hub.rankTitle}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Open the transparent score breakdown and verified records.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Open full Artist Score',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ArtistScoreAiScreen(),
                ),
              );
            },
            color: AppColors.brightRed,
            icon: const Icon(Icons.arrow_forward_rounded),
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
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(18)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.shield_outlined, color: AppColors.textSecondary, size: 17),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'Your Artist Hub stays private on your device. Collaboration status does not publish contact details.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 8,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _EditArtistProfileSheet extends StatefulWidget {
  const _EditArtistProfileSheet({required this.hub});

  final ArtistHubService hub;

  @override
  State<_EditArtistProfileSheet> createState() =>
      _EditArtistProfileSheetState();
}

class _EditArtistProfileSheetState extends State<_EditArtistProfileSheet> {
  late final TextEditingController _stageNameController;
  late final TextEditingController _bioController;
  late ArtistGenre _genre;
  late ArtistCareerGoal _goal;
  late bool _collaboration;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.hub.profile;
    _stageNameController = TextEditingController(text: profile.stageName);
    _bioController = TextEditingController(text: profile.bio);
    _genre = profile.genre;
    _goal = profile.careerGoal;
    _collaboration = profile.openToCollaboration;
  }

  @override
  void dispose() {
    _stageNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.hub.updateProfile(
      stageName: _stageNameController.text,
      bio: _bioController.text,
      genre: _genre,
      careerGoal: _goal,
      openToCollaboration: _collaboration,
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
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(20, 13, 20, 22),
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
            const Text(
              'Edit artist identity',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your student account name stays unchanged.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 9),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _stageNameController,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Stage name (optional)',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bioController,
              maxLength: 180,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Artist bio',
                hintText: 'Describe your music, voice or performance style.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<ArtistGenre>(
              value: _genre,
              decoration: const InputDecoration(
                labelText: 'Primary genre',
                prefixIcon: Icon(Icons.album_outlined),
              ),
              items: ArtistGenre.values
                  .map(
                    (genre) => DropdownMenuItem(
                      value: genre,
                      child: Text(genre.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _genre = value);
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<ArtistCareerGoal>(
              value: _goal,
              decoration: const InputDecoration(
                labelText: 'Career goal',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: ArtistCareerGoal.values
                  .map(
                    (goal) =>
                        DropdownMenuItem(value: goal, child: Text(goal.label)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _goal = value);
              },
            ),
            const SizedBox(height: 14),
            SwitchListTile.adaptive(
              value: _collaboration,
              onChanged: (value) => setState(() => _collaboration = value),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              activeTrackColor: AppColors.primaryRed,
              title: const Text(
                'Open to collaboration',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: const Text(
                'Only shows a status badge; your contact remains private.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 8),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(_saving ? 'Saving…' : 'Save artist profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtistHubBackground extends StatelessWidget {
  const _ArtistHubBackground();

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
      child: CustomPaint(painter: _ArtistHubGlowPainter()),
    );
  }
}

class _ArtistHubGlowPainter extends CustomPainter {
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
