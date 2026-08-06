import 'package:flutter/material.dart';

import '../app.dart';
import '../models/community.dart';
import '../models/stage_hub.dart';
import '../models/student_profile.dart';
import '../services/community_hub_service.dart';
import '../theme/app_theme.dart';
import 'stage_hub_screen.dart';

class CommunityHubScreen extends StatefulWidget {
  const CommunityHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<CommunityHubScreen> createState() => _CommunityHubScreenState();
}

class _CommunityHubScreenState extends State<CommunityHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  CommunityLeaderboardPeriod _period = CommunityLeaderboardPeriod.weekly;
  CommunityLeaderboardScope _scope = CommunityLeaderboardScope.allArtists;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 4).toInt(),
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _message(CommunityActionResult result) {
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

  void _openStageHub() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const StageHubScreen()));
  }

  Future<void> _submitCompetition(
    CommunityHubService service,
    CommunityCompetition competition,
  ) async {
    final result = await showModalBottomSheet<CommunityActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CompetitionSubmissionSheet(
        service: service,
        competition: competition,
      ),
    );
    if (result != null) _message(result);
  }

  @override
  Widget build(BuildContext context) {
    final service = CommunityHubScope.of(context);
    final profile = StudentAuthScope.of(context).profile;
    final currentRank = service.currentUserRank(
      period: _period,
      scope: _scope,
      profile: profile,
    );

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _CommunityBackground()),
          SafeArea(
            child: Column(
              children: [
                _CommunityHeader(currentRank: currentRank),
                const SizedBox(height: 10),
                _CommunityHero(service: service, rank: currentRank),
                const SizedBox(height: 12),
                TabBar(
                  controller: _tabs,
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
                    Tab(text: 'Leaderboard'),
                    Tab(text: 'Challenges'),
                    Tab(text: 'Events'),
                    Tab(text: 'BlueMoon'),
                    Tab(text: 'Competitions'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      _LeaderboardTab(
                        service: service,
                        profile: profile,
                        period: _period,
                        scope: _scope,
                        onPeriodChanged: (value) =>
                            setState(() => _period = value),
                        onScopeChanged: (value) =>
                            setState(() => _scope = value),
                      ),
                      _ChallengesTab(
                        service: service,
                        onAction: (challenge) async {
                          final progress = service.progressFor(challenge.id);
                          final result = progress == null
                              ? await service.joinChallenge(challenge.id)
                              : await service.claimChallengeReward(
                                  challenge.id,
                                );
                          _message(result);
                        },
                      ),
                      _EventsTab(service: service, onOpenStage: _openStageHub),
                      _BlueMoonTab(
                        service: service,
                        onOpenStage: _openStageHub,
                      ),
                      _CompetitionsTab(
                        service: service,
                        onJoin: (competition) async {
                          _message(
                            await service.joinCompetition(competition.id),
                          );
                        },
                        onSubmit: (competition) =>
                            _submitCompetition(service, competition),
                      ),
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

class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({required this.currentRank});

  final int currentRank;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 18, 0),
      child: Row(
        children: [
          IconButton.filledTonal(
            onPressed: () => Navigator.maybePop(context),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.white,
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PHASE 7 • CONNECT. CREATE. PERFORM.',
                  style: TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.15,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'HS MUSIC Community',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primaryRed.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              '#$currentRank',
              style: const TextStyle(
                color: AppColors.brightRed,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommunityHero extends StatelessWidget {
  const _CommunityHero({required this.service, required this.rank});

  final CommunityHubService service;
  final int rank;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF5A0011), AppColors.primaryRed, Color(0xFF210006)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.22),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR ARTIST COMMUNITY',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Learn together. Rise together.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              _HeroMetric(value: '#$rank', label: 'YOUR RANK'),
              const SizedBox(width: 7),
              _HeroMetric(
                value: '${service.joinedChallengeCount}',
                label: 'CHALLENGES',
              ),
              const SizedBox(width: 7),
              _HeroMetric(
                value: '${service.communityEvents.length}',
                label: 'LIVE EVENTS',
              ),
              const SizedBox(width: 7),
              _HeroMetric(
                value: '${service.communityScore}',
                label: 'COMMUNITY',
              ),
            ],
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
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 6,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardTab extends StatelessWidget {
  const _LeaderboardTab({
    required this.service,
    required this.profile,
    required this.period,
    required this.scope,
    required this.onPeriodChanged,
    required this.onScopeChanged,
  });

  final CommunityHubService service;
  final StudentProfile? profile;
  final CommunityLeaderboardPeriod period;
  final CommunityLeaderboardScope scope;
  final ValueChanged<CommunityLeaderboardPeriod> onPeriodChanged;
  final ValueChanged<CommunityLeaderboardScope> onScopeChanged;

  @override
  Widget build(BuildContext context) {
    final rankings = service.leaderboard(
      period: period,
      scope: scope,
      profile: profile,
    );
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        const _SectionIntro(
          eyebrow: 'VERIFIED ARTIST RANKING',
          title: 'Community Leaderboard',
          description:
              'Rankings combine Artist Score, practice momentum and learning progress.',
        ),
        const SizedBox(height: 14),
        _ChoiceRow<CommunityLeaderboardPeriod>(
          values: CommunityLeaderboardPeriod.values,
          selected: period,
          label: (value) => value.label,
          onSelected: onPeriodChanged,
        ),
        const SizedBox(height: 9),
        _ChoiceRow<CommunityLeaderboardScope>(
          values: CommunityLeaderboardScope.values,
          selected: scope,
          label: (value) => value.label,
          onSelected: onScopeChanged,
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: Column(
            children: [
              for (var index = 0; index < rankings.length; index++) ...[
                _LeaderboardRow(item: rankings[index], period: period),
                if (index != rankings.length - 1)
                  const Divider(color: AppColors.border, height: 1),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _InfoNote(
          icon: Icons.cloud_sync_rounded,
          text:
              'Verified device ranking is ready now. Cross-device live ranking connects with Phase 9 Cloud AI.',
        ),
      ],
    );
  }
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: values
            .map(
              (value) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label(value)),
                  selected: selected == value,
                  onSelected: (_) => onSelected(value),
                  selectedColor: AppColors.primaryRed,
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  labelStyle: TextStyle(
                    color: selected == value
                        ? AppColors.white
                        : AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                  showCheckmark: false,
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.item, required this.period});

  final RankedCommunityArtist item;
  final CommunityLeaderboardPeriod period;

  @override
  Widget build(BuildContext context) {
    final artist = item.artist;
    final medalColor = switch (item.rank) {
      1 => const Color(0xFFFFD166),
      2 => const Color(0xFFC8D1DC),
      3 => const Color(0xFFD78A55),
      _ => AppColors.textSecondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
      decoration: artist.isCurrentUser
          ? BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            )
          : null,
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '#${item.rank}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: medalColor,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 9),
          CircleAvatar(
            radius: 20,
            backgroundColor: artist.isCurrentUser
                ? AppColors.primaryRed
                : AppColors.surfaceLight,
            child: Text(
              _initials(artist.displayName),
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        artist.isCurrentUser
                            ? '${artist.displayName} • YOU'
                            : artist.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${artist.course} • ${artist.branch} • ${artist.streak} day streak',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.points}',
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                period == CommunityLeaderboardPeriod.allTime ? 'SCORE' : 'XP',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 7,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChallengesTab extends StatelessWidget {
  const _ChallengesTab({required this.service, required this.onAction});

  final CommunityHubService service;
  final Future<void> Function(CommunityChallenge challenge) onAction;

  @override
  Widget build(BuildContext context) {
    final challenges = [...service.challenges]
      ..sort((first, second) {
        if (first.featured != second.featured) return first.featured ? -1 : 1;
        return first.endsAt.compareTo(second.endsAt);
      });
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        _SectionIntro(
          eyebrow: 'BUILD MOMENTUM',
          title: 'Community Challenges',
          description:
              '${service.completedChallengeCount} completed • ${service.joinedChallengeCount} joined',
        ),
        const SizedBox(height: 14),
        for (final challenge in challenges) ...[
          _ChallengeCard(
            challenge: challenge,
            service: service,
            onAction: () => onAction(challenge),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    required this.challenge,
    required this.service,
    required this.onAction,
  });

  final CommunityChallenge challenge;
  final CommunityHubService service;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final joined = service.progressFor(challenge.id);
    final value = service.currentValueFor(challenge);
    final completion = service.completionFor(challenge);
    final claimed = joined?.rewardAwarded == true;
    final canClaim = service.canClaim(challenge);
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: challenge.featured
              ? AppColors.primaryRed.withValues(alpha: 0.55)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _challengeIcon(challenge.category),
                  color: AppColors.brightRed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.category.label.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      challenge.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              _MiniBadge(text: '+${challenge.rewardPoints}'),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            challenge.description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: completion,
                    minHeight: 7,
                    backgroundColor: AppColors.surfaceLight,
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.primaryRed,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Text(
                '$value/${challenge.target}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ends ${_dateLabel(challenge.endsAt)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ),
              if (claimed)
                const _StatusPill(text: 'COMPLETED', color: Color(0xFF44C980))
              else
                SizedBox(
                  height: 34,
                  child: FilledButton(
                    onPressed: joined == null || canClaim ? onAction : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryRed,
                      foregroundColor: AppColors.white,
                      disabledBackgroundColor: AppColors.surfaceLight,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text(
                      joined == null
                          ? 'Join'
                          : canClaim
                          ? 'Claim reward'
                          : 'In progress',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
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

class _EventsTab extends StatelessWidget {
  const _EventsTab({required this.service, required this.onOpenStage});

  final CommunityHubService service;
  final VoidCallback onOpenStage;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        const _SectionIntro(
          eyebrow: 'REAL STAGE OPPORTUNITIES',
          title: 'HS MUSIC Events',
          description:
              'Discover showcases, performance days, open mics and competitions.',
        ),
        const SizedBox(height: 14),
        if (service.communityEvents.isEmpty) ...[
          _EmptyEventPanel(onOpenStage: onOpenStage),
          const SizedBox(height: 16),
        ] else ...[
          for (final event in service.communityEvents) ...[
            _CommunityEventCard(
              event: event,
              service: service,
              onOpenStage: onOpenStage,
            ),
            const SizedBox(height: 12),
          ],
        ],
        const _SectionTitle(title: 'Community event formats'),
        const SizedBox(height: 10),
        const _EventFormatCard(
          icon: Icons.auto_awesome_rounded,
          title: 'BlueMoon Showcase',
          description: 'HS MUSIC’s flagship student stage and artist journey.',
        ),
        const SizedBox(height: 9),
        const _EventFormatCard(
          icon: Icons.mic_rounded,
          title: 'Performance Day & Open Mic',
          description:
              'Low-pressure stages to build confidence and experience.',
        ),
        const SizedBox(height: 9),
        const _EventFormatCard(
          icon: Icons.emoji_events_rounded,
          title: 'Competitions',
          description:
              'Structured opportunities with verified results and rewards.',
        ),
      ],
    );
  }
}

class _CommunityEventCard extends StatelessWidget {
  const _CommunityEventCard({
    required this.event,
    required this.service,
    required this.onOpenStage,
  });

  final StageHubEvent event;
  final CommunityHubService service;
  final VoidCallback onOpenStage;

  @override
  Widget build(BuildContext context) {
    final registration = service.registrationForEvent(event.id);
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _panelDecoration(
        border: event.type == StageEventType.blueMoon
            ? AppColors.primaryRed.withValues(alpha: 0.55)
            : AppColors.border,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_eventIcon(event.type), color: AppColors.brightRed),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.type.label.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      event.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              if (registration != null)
                _StatusPill(
                  text: registration.status.label.toUpperCase(),
                  color: AppColors.brightRed,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${_dateLabel(event.date)} • ${event.venue}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${event.branch} • ${service.registeredCountForEvent(event.id)}/${event.maxSlots} slots',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
          if (event.description.isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(
              event.description,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 13),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onOpenStage,
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: Text(
                registration == null ? 'View & register' : 'Open plan',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyEventPanel extends StatelessWidget {
  const _EmptyEventPanel({required this.onOpenStage});

  final VoidCallback onOpenStage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _panelDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.event_available_rounded,
            color: AppColors.brightRed,
            size: 36,
          ),
          const SizedBox(height: 11),
          const Text(
            'Event announcements coming soon',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Official events created in Stage Hub appear here automatically.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onOpenStage,
            icon: const Icon(Icons.emoji_events_rounded),
            label: const Text('Open Stage Hub'),
          ),
        ],
      ),
    );
  }
}

class _BlueMoonTab extends StatelessWidget {
  const _BlueMoonTab({required this.service, required this.onOpenStage});

  final CommunityHubService service;
  final VoidCallback onOpenStage;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        Container(
          padding: const EdgeInsets.all(21),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: const LinearGradient(
              colors: [Color(0xFF26003F), Color(0xFF7A0B62), Color(0xFFB31332)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: Colors.white),
                  SizedBox(width: 9),
                  Text(
                    'BLUEMOON INTEGRATION',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              const Text(
                'From classroom practice\nto a real spotlight.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  height: 1.08,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  _BlueMoonMetric(
                    value: '${service.blueMoonEvents.length}',
                    label: 'OPEN',
                  ),
                  const SizedBox(width: 8),
                  _BlueMoonMetric(
                    value: '${service.blueMoonRegistrations.length}',
                    label: 'ENTRIES',
                  ),
                  const SizedBox(width: 8),
                  _BlueMoonMetric(
                    value: '${service.blueMoonPerformedCount}',
                    label: 'PERFORMED',
                  ),
                  const SizedBox(width: 8),
                  _BlueMoonMetric(
                    value: '${service.stageArtistPoints}',
                    label: 'POINTS',
                  ),
                ],
              ),
              const SizedBox(height: 15),
              FilledButton.icon(
                onPressed: onOpenStage,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF690A52),
                ),
                icon: const Icon(Icons.rocket_launch_rounded),
                label: const Text('Open BlueMoon Stage Hub'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const _SectionTitle(title: 'Your BlueMoon journey'),
        const SizedBox(height: 10),
        const _JourneyStep(
          number: '01',
          title: 'Register',
          description: 'Choose an official BlueMoon event and performance.',
        ),
        const _JourneyStep(
          number: '02',
          title: 'Prepare',
          description: 'Lock song, track, notes and rehearsal checklist.',
        ),
        const _JourneyStep(
          number: '03',
          title: 'Shortlist',
          description: 'HS MUSIC stage team reviews performance readiness.',
        ),
        const _JourneyStep(
          number: '04',
          title: 'Perform',
          description: 'Take the real stage and complete your performance.',
        ),
        const _JourneyStep(
          number: '05',
          title: 'Verified artist proof',
          description: 'Performance updates Artist Score and stage portfolio.',
          last: true,
        ),
        if (service.blueMoonEvents.isNotEmpty) ...[
          const SizedBox(height: 16),
          const _SectionTitle(title: 'Open BlueMoon events'),
          const SizedBox(height: 10),
          for (final event in service.blueMoonEvents)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CommunityEventCard(
                event: event,
                service: service,
                onOpenStage: onOpenStage,
              ),
            ),
        ],
      ],
    );
  }
}

class _BlueMoonMetric extends StatelessWidget {
  const _BlueMoonMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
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

class _JourneyStep extends StatelessWidget {
  const _JourneyStep({
    required this.number,
    required this.title,
    required this.description,
    this.last = false,
  });

  final String number;
  final String title;
  final String description;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primaryRed,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                number,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (!last) Container(width: 2, height: 37, color: AppColors.border),
          ],
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CompetitionsTab extends StatelessWidget {
  const _CompetitionsTab({
    required this.service,
    required this.onJoin,
    required this.onSubmit,
  });

  final CommunityHubService service;
  final Future<void> Function(CommunityCompetition competition) onJoin;
  final Future<void> Function(CommunityCompetition competition) onSubmit;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        _SectionIntro(
          eyebrow: 'SHOW YOUR ARTISTRY',
          title: 'HS MUSIC Competitions',
          description:
              '${service.joinedCompetitionCount} joined • ${service.submittedCompetitionCount} submitted',
        ),
        const SizedBox(height: 14),
        for (final competition in service.competitions) ...[
          _CompetitionCard(
            competition: competition,
            entry: service.entryFor(competition.id),
            onJoin: () => onJoin(competition),
            onSubmit: () => onSubmit(competition),
          ),
          const SizedBox(height: 12),
        ],
        const _InfoNote(
          icon: Icons.verified_rounded,
          text:
              'Finalist and winner rewards are added only after HS MUSIC team verification.',
        ),
      ],
    );
  }
}

class _CompetitionCard extends StatelessWidget {
  const _CompetitionCard({
    required this.competition,
    required this.entry,
    required this.onJoin,
    required this.onSubmit,
  });

  final CommunityCompetition competition;
  final CommunityCompetitionEntry? entry;
  final VoidCallback onJoin;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final submitted =
        entry != null && entry!.status != CommunityCompetitionStatus.joined;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: competition.featured
              ? AppColors.primaryRed.withValues(alpha: 0.55)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _competitionIcon(competition.category),
                  color: AppColors.brightRed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      competition.category.label.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      competition.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              if (entry != null)
                _StatusPill(
                  text: entry!.status.label.toUpperCase(),
                  color: entry!.status == CommunityCompetitionStatus.winner
                      ? const Color(0xFFFFD166)
                      : AppColors.brightRed,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            competition.description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.42,
            ),
          ),
          const SizedBox(height: 11),
          _DetailLine(
            icon: Icons.card_giftcard_rounded,
            text: competition.prizeLabel,
          ),
          _DetailLine(
            icon: Icons.event_rounded,
            text:
                'Register by ${_dateLabel(competition.registrationDeadline)} • Submit by ${_dateLabel(competition.submissionDeadline)}',
          ),
          _DetailLine(
            icon: Icons.groups_rounded,
            text: 'Maximum ${competition.maxEntries} entries',
          ),
          const SizedBox(height: 8),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            dense: true,
            title: const Text(
              'Rules',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
            iconColor: AppColors.brightRed,
            collapsedIconColor: AppColors.textSecondary,
            children: competition.rules
                .map(
                  (rule) => Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '• ',
                          style: TextStyle(color: AppColors.brightRed),
                        ),
                        Expanded(
                          child: Text(
                            rule,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: submitted ? null : (entry == null ? onJoin : onSubmit),
              icon: Icon(
                entry == null
                    ? Icons.person_add_alt_1_rounded
                    : Icons.upload_rounded,
                size: 17,
              ),
              label: Text(
                entry == null
                    ? 'Join competition'
                    : submitted
                    ? 'Entry submitted'
                    : 'Submit entry',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompetitionSubmissionSheet extends StatefulWidget {
  const _CompetitionSubmissionSheet({
    required this.service,
    required this.competition,
  });

  final CommunityHubService service;
  final CommunityCompetition competition;

  @override
  State<_CompetitionSubmissionSheet> createState() =>
      _CompetitionSubmissionSheetState();
}

class _CompetitionSubmissionSheetState
    extends State<_CompetitionSubmissionSheet> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final result = await widget.service.submitCompetition(
      competitionId: widget.competition.id,
      title: _title.text,
      note: _note.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result.success) Navigator.pop(context, result);
    if (!result.success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SUBMIT COMPETITION ENTRY',
              style: TextStyle(
                color: AppColors.brightRed,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              widget.competition.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 17),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Performance / submission title',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              maxLines: 4,
              maxLength: 240,
              decoration: const InputDecoration(
                labelText: 'Submission note',
                hintText:
                    'Mention recording, collaborators or special details.',
              ),
            ),
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: _busy ? null : _submit,
                icon: _busy
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_rounded),
                label: const Text('Submit for review'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionIntro extends StatelessWidget {
  const _SectionIntro({
    required this.eyebrow,
    required this.title,
    required this.description,
  });

  final String eyebrow;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: AppColors.brightRed,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 5),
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
          description,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _EventFormatCard extends StatelessWidget {
  const _EventFormatCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _panelDecoration(),
      child: Row(
        children: [
          Icon(icon, color: AppColors.brightRed, size: 23),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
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

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.brightRed, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 9,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brightRed, size: 15),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 9,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.brightRed,
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 7,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _CommunityBackground extends StatelessWidget {
  const _CommunityBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.black),
      child: Stack(
        children: [
          Positioned(
            right: -110,
            top: 80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryRed.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            left: -90,
            bottom: 80,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF670E86).withValues(alpha: 0.08),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _panelDecoration({Color border = AppColors.border}) {
  return BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(22),
    border: Border.all(color: border),
  );
}

IconData _challengeIcon(CommunityChallengeCategory category) =>
    switch (category) {
      CommunityChallengeCategory.practice => Icons.timer_rounded,
      CommunityChallengeCategory.learning => Icons.school_rounded,
      CommunityChallengeCategory.creativity => Icons.auto_awesome_rounded,
      CommunityChallengeCategory.performance => Icons.mic_rounded,
      CommunityChallengeCategory.community => Icons.groups_rounded,
    };

IconData _competitionIcon(CommunityCompetitionCategory category) =>
    switch (category) {
      CommunityCompetitionCategory.vocal => Icons.mic_rounded,
      CommunityCompetitionCategory.instrumental => Icons.piano_rounded,
      CommunityCompetitionCategory.dance => Icons.directions_run_rounded,
      CommunityCompetitionCategory.original => Icons.auto_awesome_rounded,
    };

IconData _eventIcon(StageEventType type) => switch (type) {
  StageEventType.blueMoon => Icons.auto_awesome_rounded,
  StageEventType.performanceDay => Icons.mic_rounded,
  StageEventType.openMic => Icons.record_voice_over_rounded,
  StageEventType.competition => Icons.emoji_events_rounded,
};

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

String _initials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((item) => item.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'HS';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  final first = parts.first.substring(0, 1);
  final last = parts.last.replaceAll('.', '');
  return '$first${last.isEmpty ? '' : last.substring(0, 1)}'.toUpperCase();
}
