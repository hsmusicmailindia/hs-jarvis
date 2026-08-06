import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app.dart';
import '../models/session_record.dart';
import '../services/pitch_service.dart';
import '../services/session_history_service.dart';
import 'session_history_screen.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';

part 'vocal_ai/vocal_ai_controller.dart';
part 'vocal_ai/vocal_ai_header_widgets.dart';
part 'vocal_ai/vocal_ai_riyaaz_widgets.dart';
part 'vocal_ai/vocal_ai_analysis_widgets.dart';
part 'vocal_ai/vocal_ai_detection_widgets.dart';
part 'vocal_ai/vocal_ai_progress_widgets.dart';
part 'vocal_ai/vocal_ai_shared_widgets.dart';

class VocalAiScreen extends StatefulWidget {
  const VocalAiScreen({super.key});

  @override
  State<VocalAiScreen> createState() => _VocalAiScreenState();
}

class _VocalAiScreenState extends State<VocalAiScreen>
    with SingleTickerProviderStateMixin {
  late final _VocalAiController _controller;
  bool _progressAttached = false;

  @override
  void initState() {
    super.initState();
    SessionHistoryService.instance.load();
    _controller = _VocalAiController(
      vsync: this,
      onPermissionDenied: _showPermissionMessage,
      onSessionCompleted: _showSessionSummary,
      sessionHistoryService: SessionHistoryService.instance,
    )..addListener(_refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_progressAttached) {
      _controller.attachProgressService(ProgressScope.of(context));
      _progressAttached = true;
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _showPermissionMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Microphone permission is required for Vocal AI.'),
      ),
    );
  }

  void _showSessionSummary(_VocalSessionSummary summary) {
    if (!mounted) return;
    final achievementText = summary.achievements.isEmpty
        ? ''
        : ' • ${summary.achievements.first.title} unlocked';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Session saved • Score ${summary.coachScore} • +${summary.xpEarned} XP$achievementText',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _VocalBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 900;
                final horizontalPadding = isDesktop ? 44.0 : 20.0;

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        18,
                        horizontalPadding,
                        44,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _TopBar(isPractising: c.isPractising),
                          const SizedBox(height: 30),
                          _HeroSection(
                            isDesktop: isDesktop,
                            isPractising: c.isPractising,
                            pulseController: c.pulseController,
                            onPracticeTap: c.togglePractice,
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: Text(
                              c.isPractising
                                  ? 'Practice time ${c.formattedPracticeTime}'
                                  : 'Your session timer starts with practice.',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _ScaleSelector(
                            scales: _VocalAiController.scales,
                            selectedIndex: c.selectedScale,
                            onSelected: c.selectScale,
                          ),
                          const SizedBox(height: 24),
                          _RiyaazModeCard(
                            enabled: c.riyaazMode,
                            isPractising: c.isPractising,
                            patternNames: _VocalAiController.riyaazPatternNames,
                            selectedPattern: c.riyaazPattern,
                            currentStep: c.riyaazStep,
                            totalSteps: c.activeRiyaazPattern.length,
                            targetSargam: c.targetSargam,
                            targetNote: c.targetWesternNote,
                            feedback: c.riyaazFeedback,
                            correctCount: c.riyaazCorrect,
                            attempts: c.riyaazAttempts,
                            lastCorrect: c.riyaazLastCorrect,
                            onEnabledChanged: c.isPractising
                                ? null
                                : c.setRiyaazMode,
                            onPatternChanged: c.isPractising
                                ? null
                                : c.selectRiyaazPattern,
                          ),
                          const SizedBox(height: 24),
                          _LiveAnalysisSection(
                            isDesktop: isDesktop,
                            isPractising: c.isPractising,
                            selectedScale:
                                _VocalAiController.scales[c.selectedScale],
                            pitchData: c.pitchData,
                          ),
                          const SizedBox(height: 24),
                          _VoiceRangeCard(
                            isPractising: c.isPractising,
                            lowestNote: c.isPractising && c.lowestMidi != null
                                ? c.midiToNote(c.lowestMidi!)
                                : c.lastLowestNote,
                            highestNote: c.isPractising && c.highestMidi != null
                                ? c.midiToNote(c.highestMidi!)
                                : c.lastHighestNote,
                            voiceType: c.voiceType,
                            capturedNotes: c.capturedNotes,
                          ),
                          const SizedBox(height: 24),
                          _ScaleDetectionCard(
                            isPractising: c.isPractising,
                            detectedScale: c.detectedScale,
                            confidence: c.scaleConfidence,
                            samples: c.scaleSamples,
                          ),
                          const SizedBox(height: 24),
                          _TodayProgressSection(isDesktop: isDesktop),
                          const SizedBox(height: 24),
                          _AiCoachCard(
                            isPractising: c.isPractising,
                            status: c.coachStatus,
                            message: c.coachMessage,
                            icon: c.coachIcon,
                            accentColor: c.coachColor,
                            currentSustainSeconds: c.currentSustainSeconds,
                            bestSustainSeconds: c.bestSustainSeconds,
                          ),
                          const SizedBox(height: 24),
                          const _RecentSessionsSection(),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const SessionHistoryScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.history_rounded),
                              label: const Text(
                                'View complete session history',
                              ),
                            ),
                          ),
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
