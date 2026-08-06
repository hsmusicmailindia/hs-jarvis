part of '../vocal_ai_screen.dart';

class _VoiceRangeCard extends StatelessWidget {
  const _VoiceRangeCard({
    required this.isPractising,
    required this.lowestNote,
    required this.highestNote,
    required this.voiceType,
    required this.capturedNotes,
  });

  final bool isPractising;
  final String? lowestNote;
  final String? highestNote;
  final String? voiceType;
  final int capturedNotes;

  @override
  Widget build(BuildContext context) {
    final hasRange = lowestNote != null && highestNote != null;
    final status = isPractising
        ? 'Listening to your vocal range…'
        : hasRange
        ? 'Session range detected'
        : 'Complete a practice session to detect your range.';

    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: 'Voice Range Detection',
            subtitle:
                'Sing from comfortable low notes to comfortable high notes.',
            icon: Icons.multiline_chart_rounded,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _RangeValue(
                  label: 'Lowest Note',
                  value: lowestNote ?? '--',
                  icon: Icons.arrow_downward_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RangeValue(
                  label: 'Highest Note',
                  value: highestNote ?? '--',
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.primaryRed.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.record_voice_over_rounded,
                  color: AppColors.brightRed,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimated Voice Type',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        voiceType ?? (isPractising ? 'Analysing…' : '--'),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isPractising)
                  Text(
                    '$capturedNotes samples',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            status,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeValue extends StatelessWidget {
  const _RangeValue({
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brightRed, size: 20),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScaleDetectionCard extends StatelessWidget {
  const _ScaleDetectionCard({
    required this.isPractising,
    required this.detectedScale,
    required this.confidence,
    required this.samples,
  });

  final bool isPractising;
  final String? detectedScale;
  final double confidence;
  final int samples;

  @override
  Widget build(BuildContext context) {
    final hasEnoughNotes = samples >= 8 && detectedScale != null;
    final statusText = hasEnoughNotes
        ? detectedScale!
        : isPractising
        ? 'Sing 8–10 clear notes'
        : 'Start a practice session';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: hasEnoughNotes
              ? AppColors.brightRed.withValues(alpha: 0.42)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: AppColors.brightRed),
              SizedBox(width: 10),
              Text(
                'INTELLIGENT SCALE DETECTION',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            statusText,
            style: TextStyle(
              color: hasEnoughNotes
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
              fontSize: hasEnoughNotes ? 28 : 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          if (hasEnoughNotes) ...[
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      value: (confidence / 100).clamp(0.0, 1.0).toDouble(),
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.brightRed,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${confidence.round()}%',
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isPractising
                  ? 'Live estimate • $samples valid samples'
                  : 'Session result • $samples valid samples',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ] else
            Text(
              '$samples/8 valid samples captured',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}
