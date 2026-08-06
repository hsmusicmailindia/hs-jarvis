import 'package:flutter/material.dart';

import '../models/song.dart';
import '../repositories/song_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/song_card.dart';
import 'song_details_screen.dart';

class SongLibraryScreen extends StatefulWidget {
  const SongLibraryScreen({super.key});

  @override
  State<SongLibraryScreen> createState() => _SongLibraryScreenState();
}

class _SongLibraryScreenState extends State<SongLibraryScreen> {
  final _repository = const SongRepository();
  final _searchController = TextEditingController();
  SongDifficulty? _selectedDifficulty;
  String _query = '';

  List<PracticeSong> get _songs {
    final query = _query.trim().toLowerCase();
    return _repository.getAll().where((song) {
      final difficultyMatches =
          _selectedDifficulty == null || song.difficulty == _selectedDifficulty;
      final queryMatches =
          query.isEmpty ||
          song.title.toLowerCase().contains(query) ||
          song.subtitle.toLowerCase().contains(query) ||
          song.scale.toLowerCase().contains(query);
      return difficultyMatches && queryMatches;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final songs = _songs;
    return Scaffold(
      appBar: AppBar(title: const Text('Song Practice')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const Text(
              'Practice Library',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose an exercise, review its focus and start live pitch scoring.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search practice exercises...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _selectedDifficulty == null,
                    onTap: () => setState(() => _selectedDifficulty = null),
                  ),
                  const SizedBox(width: 8),
                  ...SongDifficulty.values.map(
                    (difficulty) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterChip(
                        label: switch (difficulty) {
                          SongDifficulty.beginner => 'Beginner',
                          SongDifficulty.intermediate => 'Intermediate',
                          SongDifficulty.advanced => 'Advanced',
                        },
                        selected: _selectedDifficulty == difficulty,
                        onTap: () =>
                            setState(() => _selectedDifficulty = difficulty),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              '${songs.length} ${songs.length == 1 ? 'exercise' : 'exercises'}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (songs.isEmpty)
              const _EmptyState()
            else
              ...songs.map(
                (song) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SongCard(
                    song: song,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SongDetailsScreen(song: song),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primaryRed,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primaryRed : AppColors.border,
      ),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textSecondary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 42,
            color: AppColors.textSecondary,
          ),
          SizedBox(height: 12),
          Text(
            'No matching exercises',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 6),
          Text(
            'Search ya filter change karke dobara try karein.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
