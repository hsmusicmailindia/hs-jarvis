import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'ai_music_studio_screen.dart';
import 'guitar_ai_screen.dart';
import 'piano_ai_screen.dart';
import 'recording_studio_screen.dart';
import 'rhythm_studio_screen.dart';
import 'vocal_ai_screen.dart';
import 'song_library_screen.dart';
import 'tanpura_studio_screen.dart';
import 'voice_assessment_screen.dart';
import 'voice_coach_screen.dart';

class StudiosScreen extends StatelessWidget {
  const StudiosScreen({super.key});

  static const List<_StudioData> _studios = [
    _StudioData(
      title: 'Vocal AI',
      subtitle: 'Sur check, pitch accuracy and voice analysis',
      icon: Icons.mic_rounded,
      features: [
        'Live Sur Check',
        'Pitch Detection',
        'Voice Stability',
        'Breath Trainer',
      ],
      badge: 'POPULAR',
    ),
    _StudioData(
      title: 'AI Music Studio',
      subtitle: 'Compose and create playable musical arrangements',
      icon: Icons.auto_awesome_rounded,
      features: [
        'Original Ideas',
        'Cover Practice',
        'Playable Preview',
        'Smart Arrangement',
      ],
      badge: 'NEW',
    ),
    _StudioData(
      title: 'Voice DNA',
      subtitle: 'Discover your natural range, stability and voice type',
      icon: Icons.fingerprint_rounded,
      features: [
        'Voice Range',
        'Voice Type',
        'Pitch Stability',
        'Personal Focus',
      ],
      badge: 'NEW',
    ),
    _StudioData(
      title: 'AI Singing Coach',
      subtitle: 'Personal 7-day vocal plans with guided daily sessions',
      icon: Icons.auto_awesome_rounded,
      features: [
        'Adaptive Focus',
        'Daily Exercises',
        'Weekly Plan',
        'Performance Trends',
      ],
      badge: 'PRO',
    ),
    _StudioData(
      title: 'Song Practice',
      subtitle: 'Guided melody playback with live pitch scoring',
      icon: Icons.graphic_eq_rounded,
      features: [
        'Audio Playback',
        'Dynamic Target Notes',
        'Live Scoring',
        'Practice Report',
      ],
    ),
    _StudioData(
      title: 'Tanpura Studio',
      subtitle: 'Digital tanpura with scale and pitch controls',
      icon: Icons.multitrack_audio_rounded,
      features: ['Sa–Pa', 'Sa–Ma', 'Custom Scale', 'Fine Tuning'],
      badge: 'NEW',
    ),
    _StudioData(
      title: 'Rhythm Studio',
      subtitle: 'Tabla, taal, tempo and metronome practice',
      icon: Icons.album_rounded,
      features: [
        'Tabla Loops',
        'Taal Selection',
        'BPM Control',
        'Clap Trainer',
      ],
      badge: 'NEW',
    ),
    _StudioData(
      title: 'Guitar AI',
      subtitle: 'Tuning, chord recognition and smart practice',
      icon: Icons.music_note_rounded,
      features: ['Smart Tuner', 'Chord Trainer', 'Strumming', 'Song Practice'],
      badge: 'NEW',
    ),
    _StudioData(
      title: 'Piano AI',
      subtitle: 'Scales, chords, fingering and sight reading',
      icon: Icons.piano_rounded,
      features: [
        'Scale Practice',
        'Chord Training',
        'Fingering',
        'Sight Reading',
      ],
      badge: 'NEW',
    ),
    _StudioData(
      title: 'Recording Studio',
      subtitle: 'Record, layer and mix real voice and instruments',
      icon: Icons.mic_rounded,
      features: [
        '8 Audio Tracks',
        'Loop Recording',
        'Mixer Controls',
        'WAV Mixdown',
      ],
      badge: 'NEW',
    ),
    _StudioData(
      title: 'Studio Export',
      subtitle: 'Save and share your finished recording projects',
      icon: Icons.save_rounded,
      features: ['WAV Master', 'MP3 256 kbps', 'Phone Share', 'Project Backup'],
      badge: 'NEW',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _StudiosBackground()),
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
                        24,
                        horizontalPadding,
                        40,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          const _StudiosHeader(),
                          const SizedBox(height: 34),
                          const _FeaturedStudioCard(),
                          const SizedBox(height: 34),
                          const Text(
                            'Explore all studios',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Choose a studio and begin your AI-powered music journey.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),
                          _StudiosGrid(studios: _studios, isDesktop: isDesktop),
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

class _StudiosHeader extends StatelessWidget {
  const _StudiosHeader();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'HS MUSIC STUDIOS',
          style: TextStyle(
            color: AppColors.brightRed,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.8,
          ),
        ),
        SizedBox(height: 10),
        Text(
          'Choose your\nAI music studio',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 36,
            height: 1.04,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.1,
          ),
        ),
        SizedBox(height: 12),
        Text(
          'Practice, analyse and improve with intelligent music tools.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _FeaturedStudioCard extends StatelessWidget {
  const _FeaturedStudioCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 230),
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
            color: AppColors.primaryRed.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 570;

          return Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'FEATURED STUDIO',
                      style: TextStyle(
                        color: Color(0xFFFFD0D3),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'AI Music Studio Creator',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Turn an original idea or cover into a playable arrangement.',
                      style: TextStyle(
                        color: Color(0xFFFFD5D7),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AiMusicStudioScreen(),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.black,
                        minimumSize: const Size(165, 50),
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Open AI Creator'),
                    ),
                  ],
                ),
              ),
              if (!compact)
                const Padding(
                  padding: EdgeInsets.only(left: 24),
                  child: Icon(
                    Icons.library_music_rounded,
                    size: 110,
                    color: AppColors.white,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StudiosGrid extends StatelessWidget {
  const _StudiosGrid({required this.studios, required this.isDesktop});

  final List<_StudioData> studios;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = isDesktop ? 3 : 2;

        return GridView.builder(
          itemCount: studios.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: isDesktop ? 1.18 : 0.56,
          ),
          itemBuilder: (context, index) {
            return _StudioCard(data: studios[index]);
          },
        );
      },
    );
  }
}

class _StudioCard extends StatelessWidget {
  const _StudioCard({required this.data});

  final _StudioData data;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (data.title == 'Vocal AI') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const VocalAiScreen()),
          );
        } else if (data.title == 'Voice DNA') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const VoiceAssessmentScreen(),
            ),
          );
        } else if (data.title == 'AI Singing Coach') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const VoiceCoachScreen()),
          );
        } else if (data.title == 'Song Practice') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SongLibraryScreen()),
          );
        } else if (data.title == 'AI Music Studio') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AiMusicStudioScreen(),
            ),
          );
        } else if (data.title == 'Tanpura Studio') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const TanpuraStudioScreen(),
            ),
          );
        } else if (data.title == 'Rhythm Studio') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const RhythmStudioScreen()),
          );
        } else if (data.title == 'Guitar AI') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const GuitarAiScreen()),
          );
        } else if (data.title == 'Piano AI') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const PianoAiScreen()),
          );
        } else if (data.title == 'Recording Studio') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RecordingStudioScreen(),
            ),
          );
        } else if (data.title == 'Studio Export') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RecordingStudioScreen(initialTab: 3),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(26),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.primaryRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Icon(data.icon, color: AppColors.brightRed),
                ),
                const Spacer(),
                if (data.badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryRed.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      data.badge!,
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              data.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              data.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: data.features
                      .map(
                        (feature) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: AppColors.brightRed,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  feature,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            const Row(
              children: [
                Text(
                  'Open studio',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Spacer(),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.brightRed,
                  size: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StudiosBackground extends StatelessWidget {
  const _StudiosBackground();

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
      child: CustomPaint(painter: _StudiosGlowPainter()),
    );
  }
}

class _StudiosGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              AppColors.primaryRed.withValues(alpha: 0.12),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.85, size.height * 0.08),
              radius: size.width * 0.7,
            ),
          );

    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.08),
      size.width * 0.7,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StudioData {
  const _StudioData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.features,
    this.badge,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> features;
  final String? badge;
}
