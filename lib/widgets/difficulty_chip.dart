import 'package:flutter/material.dart';

import '../models/song.dart';
import '../theme/app_theme.dart';

class DifficultyChip extends StatelessWidget {
  const DifficultyChip({super.key, required this.difficulty});

  final SongDifficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final label = switch (difficulty) {
      SongDifficulty.beginner => 'BEGINNER',
      SongDifficulty.intermediate => 'INTERMEDIATE',
      SongDifficulty.advanced => 'ADVANCED',
    };

    final color = switch (difficulty) {
      SongDifficulty.beginner => AppColors.success,
      SongDifficulty.intermediate => AppColors.warning,
      SongDifficulty.advanced => AppColors.brightRed,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}
