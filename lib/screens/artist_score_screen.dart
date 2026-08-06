import 'package:flutter/material.dart';

import '../app.dart';
import '../models/artist_score.dart';
import '../services/artist_score_service.dart';
import '../theme/app_theme.dart';

class ArtistScoreScreen extends StatelessWidget {
  const ArtistScoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final score = ArtistScoreScope.of(context);

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _ArtistScoreBackground()),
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
                    const _ArtistScoreHeader(),
                    const SizedBox(height: 24),
                    _ArtistScoreHero(score: score),
                    const SizedBox(height: 16),
                    _ScoreMetricGrid(score: score),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Your strengths',
                      subtitle: 'Your strongest HS MUSIC DNA traits',
                    ),
                    const SizedBox(height: 13),
                    _StrengthsCard(strengths: score.strengths),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Score pillars',
                      subtitle: 'A transparent breakdown of all 1,000 points',
                    ),
                    const SizedBox(height: 13),
                    _ScorePillarGrid(pillars: score.pillars),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Artist badges',
                      subtitle: 'Milestones that define your artist journey',
                    ),
                    const SizedBox(height: 13),
                    _ArtistBadgeGrid(badges: score.badges),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Verified activity',
                      subtitle: 'Attendance, stage, feedback and certification',
                    ),
                    const SizedBox(height: 13),
                    _VerifiedActivityCard(events: score.verifiedEvents),
                    const SizedBox(height: 16),
                    const _ScoreIntegrityNotice(),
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

class _ArtistScoreHeader extends StatelessWidget {
  const _ArtistScoreHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HS MUSIC DNA',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'Your Artist Score',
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
                'One trusted score for practice, skill, stage and growth.',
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
          child: Icon(Icons.fingerprint_rounded, color: AppColors.white),
        ),
      ],
    );
  }
}

class _ArtistScoreHero extends StatelessWidget {
  const _ArtistScoreHero({required this.score});

  final ArtistScoreService score;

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
          final ring = _ArtistScoreRing(score: score.artistScore);
          final details = _ArtistRankDetails(score: score);

          if (compact) {
            return Column(
              children: [ring, const SizedBox(height: 24), details],
            );
          }

          return Row(
            children: [
              ring,
              const SizedBox(width: 30),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }
}

class _ArtistScoreRing extends StatelessWidget {
  const _ArtistScoreRing({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 164,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: 156,
            child: CircularProgressIndicator(
              value: (score / 1000).clamp(0.0, 1.0).toDouble(),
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
                'OUT OF 1000',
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

class _ArtistRankDetails extends StatelessWidget {
  const _ArtistRankDetails({required this.score});

  final ArtistScoreService score;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CURRENT RANK',
                    style: TextStyle(
                      color: Color(0xFFFFD3D6),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    score.rankTitle,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                'LEVEL ${score.levelNumber}',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: score.rankProgress,
            minHeight: 9,
            backgroundColor: AppColors.white.withValues(alpha: 0.22),
            color: AppColors.white,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          score.artistScore >= 1000
              ? 'Maximum HS Artist Score achieved'
              : '${score.pointsToNextRank} points to the next rank',
          style: const TextStyle(
            color: Color(0xFFFFD3D6),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ScoreMetricGrid extends StatelessWidget {
  const _ScoreMetricGrid({required this.score});

  final ArtistScoreService score;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 760;
        return GridView.count(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: desktop ? 1.7 : 0.82,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _ScoreMetricCard(
              icon: Icons.local_fire_department_rounded,
              value: '${score.currentStreak}',
              label: 'Current Streak',
            ),
            _ScoreMetricCard(
              icon: Icons.auto_awesome_rounded,
              value: '${score.automaticScore}',
              label: 'AI Points',
            ),
            _ScoreMetricCard(
              icon: Icons.verified_rounded,
              value: '${score.verifiedScore}',
              label: 'Verified',
            ),
          ],
        );
      },
    );
  }
}

class _ScoreMetricCard extends StatelessWidget {
  const _ScoreMetricCard({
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
                  fontSize: 22,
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

class _StrengthsCard extends StatelessWidget {
  const _StrengthsCard({required this.strengths});

  final List<String> strengths;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: strengths.isEmpty
          ? const Row(
              children: [
                Icon(Icons.insights_rounded, color: AppColors.brightRed),
                SizedBox(width: 13),
                Expanded(
                  child: Text(
                    'Complete an AI practice session to reveal your first strength.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            )
          : Wrap(
              spacing: 9,
              runSpacing: 9,
              children: strengths
                  .map(
                    (strength) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryRed.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: AppColors.primaryRed.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.bolt_rounded,
                            color: AppColors.brightRed,
                            size: 17,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            strength,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class _ScorePillarGrid extends StatelessWidget {
  const _ScorePillarGrid({required this.pillars});

  final List<ArtistScorePillar> pillars;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 800;
        return GridView.builder(
          itemCount: pillars.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: desktop ? 2 : 1,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: desktop ? 2.55 : 1.75,
          ),
          itemBuilder: (context, index) =>
              _ScorePillarCard(pillar: pillars[index]),
        );
      },
    );
  }
}

class _ScorePillarCard extends StatelessWidget {
  const _ScorePillarCard({required this.pillar});

  final ArtistScorePillar pillar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _pillarIcon(pillar.iconName),
                  color: AppColors.brightRed,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  pillar.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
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
          Text(
            pillar.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.35,
            ),
          ),
          const Spacer(),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pillar.progress,
              minHeight: 7,
              backgroundColor: AppColors.surfaceLight,
              color: AppColors.brightRed,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            pillar.automatic ? 'AI CALCULATED' : 'HS MUSIC VERIFIED',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtistBadgeGrid extends StatelessWidget {
  const _ArtistBadgeGrid({required this.badges});

  final List<ArtistScoreBadge> badges;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 850;
        return GridView.builder(
          itemCount: badges.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: desktop ? 4 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: desktop ? 1.0 : 0.72,
          ),
          itemBuilder: (context, index) =>
              _ArtistBadgeCard(badge: badges[index]),
        );
      },
    );
  }
}

class _ArtistBadgeCard extends StatelessWidget {
  const _ArtistBadgeCard({required this.badge});

  final ArtistScoreBadge badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: badge.unlocked
              ? AppColors.primaryRed.withValues(alpha: 0.65)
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
              color: badge.unlocked
                  ? AppColors.primaryRed.withValues(alpha: 0.16)
                  : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              badge.unlocked
                  ? _badgeIcon(badge.iconName)
                  : Icons.lock_outline_rounded,
              color: badge.unlocked
                  ? AppColors.brightRed
                  : AppColors.textSecondary,
            ),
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
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            badge.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            badge.unlocked ? 'UNLOCKED' : 'LOCKED',
            style: TextStyle(
              color: badge.unlocked
                  ? AppColors.brightRed
                  : AppColors.textSecondary,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedActivityCard extends StatelessWidget {
  const _VerifiedActivityCard({required this.events});

  final List<ArtistScoreEvent> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.verified_outlined, color: AppColors.brightRed),
            SizedBox(width: 13),
            Expanded(
              child: Text(
                'No verified activity yet. HS MUSIC will add attendance, homework, BlueMoon, stage, feedback and certification points after verification.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final visibleEvents = events.take(5).toList();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(visibleEvents.length, (index) {
          final event = visibleEvents[index];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(17),
                child: Row(
                  children: [
                    Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: AppColors.primaryRed.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: AppColors.brightRed,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_formatDate(event.verifiedAt)} • ${event.verifiedBy}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '+${event.points}',
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              if (index != visibleEvents.length - 1)
                const Divider(height: 1, color: AppColors.border),
            ],
          );
        }),
      ),
    );
  }
}

class _ScoreIntegrityNotice extends StatelessWidget {
  const _ScoreIntegrityNotice();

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
          Icon(Icons.shield_outlined, color: AppColors.brightRed),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Score Integrity',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  '450 points come from real AI practice data. The remaining 550 points require HS MUSIC verification.',
                  style: TextStyle(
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

class _ArtistScoreBackground extends StatelessWidget {
  const _ArtistScoreBackground();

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
      child: CustomPaint(painter: _ArtistScoreGlowPainter()),
    );
  }
}

class _ArtistScoreGlowPainter extends CustomPainter {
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
              center: Offset(size.width * 0.85, size.height * 0.10),
              radius: size.width * 0.72,
            ),
          );

    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.10),
      size.width * 0.72,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

IconData _pillarIcon(String name) {
  return switch (name) {
    'practice' => Icons.local_fire_department_rounded,
    'ai' => Icons.auto_awesome_rounded,
    'attendance' => Icons.fact_check_rounded,
    'stage' => Icons.mic_external_on_rounded,
    'feedback' => Icons.reviews_rounded,
    'learning' => Icons.school_rounded,
    _ => Icons.stars_rounded,
  };
}

IconData _badgeIcon(String name) {
  return switch (name) {
    'first' => Icons.play_arrow_rounded,
    'vocal' => Icons.graphic_eq_rounded,
    'streak' => Icons.local_fire_department_rounded,
    'bluemoon' => Icons.nightlight_round,
    'stage' => Icons.mic_external_on_rounded,
    'original' => Icons.edit_note_rounded,
    'recording' => Icons.album_rounded,
    'certificate' => Icons.workspace_premium_rounded,
    _ => Icons.stars_rounded,
  };
}

String _formatDate(DateTime value) {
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
  return '${value.day} ${months[value.month - 1]} ${value.year}';
}
