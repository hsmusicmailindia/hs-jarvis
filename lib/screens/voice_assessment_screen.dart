import 'dart:async';

import 'package:flutter/material.dart';

import '../services/pitch_service.dart';
import '../services/voice_dna_service.dart';
import '../theme/app_theme.dart';
import 'voice_assessment_result_screen.dart';

class VoiceAssessmentScreen extends StatefulWidget {
  const VoiceAssessmentScreen({super.key});

  @override
  State<VoiceAssessmentScreen> createState() => _VoiceAssessmentScreenState();
}

class _VoiceAssessmentScreenState extends State<VoiceAssessmentScreen> {
  static const _stepSeconds = 8;

  final PitchService _pitchService = PitchService();
  final VoiceDnaService _voiceDnaService = const VoiceDnaService();
  final List<VoiceAssessmentSample> _samples = [];

  StreamSubscription<PitchData>? _subscription;
  Timer? _timer;
  PitchData? _livePitch;
  int _step = 0;
  int _secondsLeft = _stepSeconds;
  bool _running = false;
  String? _error;

  static const _instructions = <String>[
    'Hold a comfortable “Sa” steadily.',
    'Glide gently toward your lowest comfortable note.',
    'Glide gently toward your highest comfortable note.',
  ];

  @override
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
    _pitchService.dispose();
    super.dispose();
  }

  Future<void> _startAssessment() async {
    setState(() {
      _samples.clear();
      _step = 0;
      _secondsLeft = _stepSeconds;
      _error = null;
      _running = true;
    });

    final allowed = await _pitchService.requestPermission();
    if (!allowed) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = 'Microphone permission is required.';
      });
      return;
    }

    await _subscription?.cancel();
    _subscription = _pitchService.stream.listen((data) {
      if (!_running) return;
      setState(() => _livePitch = data);
      final sample = VoiceAssessmentSample.fromPitch(data);
      if (sample.isUsable) _samples.add(sample);
    });

    await _pitchService.start();
    _startStepTimer();
  }

  void _startStepTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;

      if (_secondsLeft > 1) {
        setState(() => _secondsLeft -= 1);
        return;
      }

      if (_step < _instructions.length - 1) {
        setState(() {
          _step += 1;
          _secondsLeft = _stepSeconds;
        });
      } else {
        timer.cancel();
        _finishAssessment();
      }
    });
  }

  Future<void> _finishAssessment() async {
    _running = false;
    await _pitchService.stop();

    try {
      final profile = _voiceDnaService.buildProfile(_samples);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VoiceAssessmentResultScreen(profile: profile),
        ),
      );
      if (!mounted) return;
      setState(() {
        _step = 0;
        _secondsLeft = _stepSeconds;
        _livePitch = null;
      });
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _step = 0;
        _secondsLeft = _stepSeconds;
        _livePitch = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _running
        ? ((_step * _stepSeconds) + (_stepSeconds - _secondsLeft)) /
              (_instructions.length * _stepSeconds)
        : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Voice DNA Assessment')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const Text(
              'Discover your natural voice',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Complete three short voice tests in a quiet room. Use headphones for the cleanest result.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 24),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(99),
              backgroundColor: AppColors.surfaceLight,
              color: AppColors.brightRed,
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Text(
                    _running
                        ? 'STEP ${_step + 1} OF ${_instructions.length}'
                        : 'READY',
                    style: const TextStyle(
                      color: AppColors.brightRed,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _running
                        ? _instructions[_step]
                        : 'Your assessment takes about 24 seconds.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryRed.withValues(alpha: 0.12),
                      border: Border.all(
                        color: AppColors.primaryRed.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _running
                              ? Icons.mic_rounded
                              : Icons.auto_awesome_rounded,
                          color: AppColors.brightRed,
                          size: 34,
                        ),
                        const SizedBox(height: 7),
                        Text(
                          _running ? '$_secondsLeft' : 'DNA',
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (_running)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LiveValue(
                          label: 'Note',
                          value: _livePitch?.note ?? '--',
                        ),
                        const SizedBox(width: 12),
                        _LiveValue(
                          label: 'Hz',
                          value: (_livePitch?.frequency ?? 0) > 0
                              ? _livePitch!.frequency.toStringAsFixed(1)
                              : '--',
                        ),
                      ],
                    ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _running ? null : _startAssessment,
              icon: const Icon(Icons.mic_rounded),
              label: Text(_error == null ? 'Start assessment' : 'Try again'),
            ),
            if (_running) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () async {
                  _timer?.cancel();
                  _running = false;
                  await _pitchService.stop();
                  if (!mounted) return;
                  setState(() {
                    _step = 0;
                    _secondsLeft = _stepSeconds;
                    _livePitch = null;
                  });
                },
                child: const Text('Cancel'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LiveValue extends StatelessWidget {
  const _LiveValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}
