part of '../vocal_ai_screen.dart';

class _TopBar extends StatelessWidget {
  const _TopBar({required this.isPractising});

  final bool isPractising;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: IconButton(
            onPressed: () {
              Navigator.maybePop(context);
            },
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VOCAL AI',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.7,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Live Sur Analysis',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isPractising
                ? AppColors.primaryRed.withValues(alpha: 0.16)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: isPractising
                  ? AppColors.brightRed.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isPractising
                      ? AppColors.brightRed
                      : AppColors.textSecondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                isPractising ? 'LIVE' : 'READY',
                style: TextStyle(
                  color: isPractising
                      ? AppColors.brightRed
                      : AppColors.textSecondary,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.isDesktop,
    required this.isPractising,
    required this.pulseController,
    required this.onPracticeTap,
  });

  final bool isDesktop;
  final bool isPractising;
  final AnimationController pulseController;
  final VoidCallback onPracticeTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isDesktop ? 34 : 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: [Color(0xFF2A090B), Color(0xFF160607), Color(0xFF0E0E0E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.32)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.13),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: isDesktop
          ? Row(
              children: [
                Expanded(
                  child: _HeroText(
                    isPractising: isPractising,
                    onPracticeTap: onPracticeTap,
                  ),
                ),
                const SizedBox(width: 40),
                _LiveMicOrb(
                  isPractising: isPractising,
                  controller: pulseController,
                  size: 220,
                ),
              ],
            )
          : Column(
              children: [
                _HeroText(
                  isPractising: isPractising,
                  onPracticeTap: onPracticeTap,
                ),
                const SizedBox(height: 30),
                _LiveMicOrb(
                  isPractising: isPractising,
                  controller: pulseController,
                  size: 190,
                ),
              ],
            ),
    );
  }
}

class _HeroText extends StatelessWidget {
  const _HeroText({required this.isPractising, required this.onPracticeTap});

  final bool isPractising;
  final VoidCallback onPracticeTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TRAIN YOUR VOICE',
          style: TextStyle(
            color: AppColors.brightRed,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Sing with precision.\nImprove every note.',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 34,
            height: 1.05,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'HS MUSIC AI will analyse your pitch, sur accuracy, voice stability and practice performance.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 26),
        FilledButton.icon(
          onPressed: onPracticeTap,
          style: FilledButton.styleFrom(
            backgroundColor: isPractising
                ? AppColors.white
                : AppColors.primaryRed,
            foregroundColor: isPractising ? AppColors.black : AppColors.white,
            minimumSize: const Size(190, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
          ),
          icon: Icon(isPractising ? Icons.stop_rounded : Icons.mic_rounded),
          label: Text(
            isPractising ? 'Stop Practice' : 'Start Practice',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

class _LiveMicOrb extends StatelessWidget {
  const _LiveMicOrb({
    required this.isPractising,
    required this.controller,
    required this.size,
  });

  final bool isPractising;
  final AnimationController controller;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (!isPractising) {
      return _MicOrbBody(size: size, glowStrength: 0.18, isPractising: false);
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final scale = 1 + controller.value * 0.045;
        final glow = 0.18 + controller.value * 0.22;

        return Transform.scale(
          scale: scale,
          child: _MicOrbBody(
            size: size,
            glowStrength: glow,
            isPractising: true,
          ),
        );
      },
    );
  }
}

class _MicOrbBody extends StatelessWidget {
  const _MicOrbBody({
    required this.size,
    required this.glowStrength,
    required this.isPractising,
  });

  final double size;
  final double glowStrength;
  final bool isPractising;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.brightRed.withValues(alpha: isPractising ? 0.95 : 0.42),
            AppColors.primaryRed.withValues(alpha: 0.38),
            const Color(0xFF1A0506),
          ],
        ),
        border: Border.all(
          color: AppColors.brightRed.withValues(alpha: 0.45),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: glowStrength),
            blurRadius: 52,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size * 0.68),
            painter: _WavePainter(active: isPractising),
          ),
          Container(
            width: size * 0.36,
            height: size * 0.36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.black.withValues(alpha: 0.76),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.16),
              ),
            ),
            child: Icon(
              isPractising ? Icons.graphic_eq_rounded : Icons.mic_rounded,
              color: AppColors.white,
              size: size * 0.18,
            ),
          ),
        ],
      ),
    );
  }
}
