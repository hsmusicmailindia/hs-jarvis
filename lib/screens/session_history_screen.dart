import 'package:flutter/material.dart';

import '../models/session_record.dart';
import '../services/session_history_service.dart';
import '../theme/app_theme.dart';

class SessionHistoryScreen extends StatefulWidget {
  const SessionHistoryScreen({super.key});

  @override
  State<SessionHistoryScreen> createState() => _SessionHistoryScreenState();
}

class _SessionHistoryScreenState extends State<SessionHistoryScreen> {
  final _service = SessionHistoryService.instance;
  final _searchController = TextEditingController();
  SessionHistorySort _sort = SessionHistorySort.newest;
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _service.addListener(_refresh);
    _service.load();
  }

  @override
  void dispose() {
    _service.removeListener(_refresh);
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final sessions = _service.query(
      search: _searchController.text,
      favoritesOnly: _favoritesOnly,
      sort: _sort,
    );

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        foregroundColor: Colors.white,
        title: const Text('Session History'),
        actions: [
          IconButton(
            tooltip: _favoritesOnly ? 'Show all' : 'Favorites only',
            onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
            icon: Icon(
              _favoritesOnly ? Icons.star_rounded : Icons.star_border_rounded,
            ),
          ),
        ],
      ),
      body: !_service.isLoaded
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search scale, voice type or session',
                      hintStyle: const TextStyle(
                        color: AppColors.textSecondary,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: PopupMenuButton<SessionHistorySort>(
                        initialValue: _sort,
                        tooltip: 'Sort sessions',
                        onSelected: (value) => setState(() => _sort = value),
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: SessionHistorySort.newest,
                            child: Text('Newest first'),
                          ),
                          PopupMenuItem(
                            value: SessionHistorySort.oldest,
                            child: Text('Oldest first'),
                          ),
                          PopupMenuItem(
                            value: SessionHistorySort.highestScore,
                            child: Text('Highest score'),
                          ),
                          PopupMenuItem(
                            value: SessionHistorySort.longest,
                            child: Text('Longest session'),
                          ),
                        ],
                        icon: const Icon(Icons.sort_rounded),
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.06),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                _SummaryStrip(service: _service),
                Expanded(
                  child: sessions.isEmpty
                      ? const _EmptyHistory()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                          itemCount: sessions.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) => _SessionCard(
                            record: sessions[index],
                            onFavorite: () =>
                                _service.toggleFavorite(sessions[index].id),
                            onDelete: () => _confirmDelete(sessions[index]),
                            onOpen: () => _openDetails(sessions[index]),
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Future<void> _confirmDelete(SessionRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete session?'),
        content: Text('This will permanently delete “${record.title}”.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _service.delete(record.id);
  }

  void _openDetails(SessionRecord record) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151515),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => _SessionDetails(record: record),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.service});
  final SessionHistoryService service;

  @override
  Widget build(BuildContext context) {
    final minutes = (service.totalPracticeSeconds / 60).round();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Row(
        children: [
          _SummaryItem(label: 'Sessions', value: '${service.totalSessions}'),
          const SizedBox(width: 10),
          _SummaryItem(label: 'Minutes', value: '$minutes'),
          const SizedBox(width: 10),
          _SummaryItem(
            label: 'Avg score',
            value: service.averageCoachScore.round().toString(),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.record,
    required this.onFavorite,
    required this.onDelete,
    required this.onOpen,
  });
  final SessionRecord record;
  final VoidCallback onFavorite;
  final VoidCallback onDelete;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: 0.055),
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.brightRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: AppColors.brightRed,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(record.completedAt),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onFavorite,
                  icon: Icon(
                    record.isFavorite
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                  ),
                  color: record.isFavorite
                      ? Colors.amber
                      : AppColors.textSecondary,
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  color: AppColors.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _Metric(label: 'Score', value: '${record.coachScore}'),
                _Metric(label: 'Duration', value: record.formattedDuration),
                _Metric(label: 'XP', value: '+${record.xpEarned}'),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    ),
  );
}

class _SessionDetails extends StatelessWidget {
  const _SessionDetails({required this.record});
  final SessionRecord record;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            record.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _DetailChip('Coach score', '${record.coachScore}/100'),
              _DetailChip('Duration', record.formattedDuration),
              _DetailChip('XP earned', '+${record.xpEarned}'),
              _DetailChip('Accuracy', '${record.averageAccuracy.round()}%'),
              _DetailChip('Stability', '${record.averageStability.round()}%'),
              _DetailChip(
                'Best sustain',
                '${record.bestSustainSeconds.toStringAsFixed(1)} sec',
              ),
              _DetailChip('Voice range', record.voiceRange),
              _DetailChip('Voice type', record.voiceType ?? 'Not detected'),
              _DetailChip(
                'Detected scale',
                record.detectedScale ?? 'Not detected',
              ),
              _DetailChip('Exercises', '${record.completedExercises}'),
            ],
          ),
        ],
      ),
    ),
  );
}

class _DetailChip extends StatelessWidget {
  const _DetailChip(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    ),
  );
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.history_rounded, size: 56, color: AppColors.textSecondary),
          SizedBox(height: 14),
          Text(
            'No sessions found',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Complete a Vocal AI practice session to create your first report.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    ),
  );
}

String _formatDate(DateTime date) {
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
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';
  return '${date.day} ${months[date.month - 1]} ${date.year} • $hour:$minute $period';
}
