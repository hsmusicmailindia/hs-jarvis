part of '../vocal_ai_screen.dart';

class _ScaleSelector extends StatelessWidget {
  const _ScaleSelector({
    required this.scales,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> scales;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: 'Select your scale',
            subtitle: 'Choose the base scale before starting practice.',
            icon: Icons.tune_rounded,
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: scales.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final selected = selectedIndex == index;

                return InkWell(
                  onTap: () => onSelected(index),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primaryRed
                          : AppColors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? AppColors.brightRed
                            : AppColors.border,
                      ),
                    ),
                    child: Text(
                      scales[index],
                      style: TextStyle(
                        color: selected
                            ? AppColors.white
                            : AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RiyaazModeCard extends StatelessWidget {
  const _RiyaazModeCard({
    required this.enabled,
    required this.isPractising,
    required this.patternNames,
    required this.selectedPattern,
    required this.currentStep,
    required this.totalSteps,
    required this.targetSargam,
    required this.targetNote,
    required this.feedback,
    required this.correctCount,
    required this.attempts,
    required this.lastCorrect,
    required this.onEnabledChanged,
    required this.onPatternChanged,
  });

  final bool enabled;
  final bool isPractising;
  final List<String> patternNames;
  final int selectedPattern;
  final int currentStep;
  final int totalSteps;
  final String targetSargam;
  final String targetNote;
  final String feedback;
  final int correctCount;
  final int attempts;
  final bool lastCorrect;
  final ValueChanged<bool>? onEnabledChanged;
  final ValueChanged<int>? onPatternChanged;

  @override
  Widget build(BuildContext context) {
    final score = attempts == 0 ? 0 : ((correctCount / attempts) * 100).round();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: enabled
              ? AppColors.brightRed.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.graphic_eq_rounded, color: AppColors.brightRed),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'AI RIYAAZ MODE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Switch.adaptive(
                value: enabled,
                onChanged: onEnabledChanged,
                activeTrackColor: AppColors.brightRed,
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(patternNames.length, (index) {
                final selected = selectedPattern == index;
                return ChoiceChip(
                  label: Text(patternNames[index]),
                  selected: selected,
                  onSelected: onPatternChanged == null
                      ? null
                      : (_) => onPatternChanged!(index),
                  selectedColor: AppColors.brightRed,
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                  side: BorderSide(
                    color: selected
                        ? AppColors.brightRed
                        : Colors.white.withValues(alpha: 0.08),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Text(
                    isPractising ? 'SING NOW' : 'TARGET NOTE',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    targetSargam,
                    style: TextStyle(
                      color: lastCorrect ? AppColors.success : Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    targetNote,
                    style: const TextStyle(
                      color: AppColors.brightRed,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: totalSteps == 0 ? 0 : (currentStep + 1) / totalSteps,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(99),
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.brightRed,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    feedback,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _RiyaazStat(label: 'Correct', value: '$correctCount'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _RiyaazStat(label: 'Score', value: '$score%'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _RiyaazStat(
                    label: 'Step',
                    value: '${currentStep + 1}/$totalSteps',
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            const Text(
              'Turn on to practise Sa, Sargam and Aaroh–Avroh with live note checking.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _RiyaazStat extends StatelessWidget {
  const _RiyaazStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
