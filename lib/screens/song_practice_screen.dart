import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/song.dart';
import '../models/song_practice_result.dart';
import '../services/pitch_service.dart';
import '../services/scoring_engine.dart';
import '../services/song_analysis_service.dart';
import '../theme/app_theme.dart';

class SongPracticeScreen extends StatefulWidget {
  const SongPracticeScreen({super.key, required this.song});

  final PracticeSong song;

  @override
  State<SongPracticeScreen> createState() => _SongPracticeScreenState();
}

class _SongPracticeScreenState extends State<SongPracticeScreen> {
  final AudioPlayer _player = AudioPlayer();
  final PitchService _pitchService = PitchService();
  final SongAnalysisService _analysis = SongAnalysisService();
  late final ScoringEngine _scoring = ScoringEngine(
    timeline: SongAnalysisService.timeline,
  );

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<PitchData>? _pitchSub;

  Duration _position = Duration.zero;
  Duration _duration = const Duration(seconds: 16);
  PitchData? _pitch;
  bool _loading = true;
  bool _practising = false;
  bool _scoringEnabled = true;
  String? _error;

  int _activeIndex = -1;
  int _correct = 0;
  int _missed = 0;

  SongNoteEvent? get _target => _analysis.eventAt(_position);

  @override
  void initState() {
    super.initState();
    _initialise();
  }

  Future<void> _initialise() async {
    try {
      final duration = await _player.setAsset(widget.song.audioAsset);
      if (duration != null) _duration = duration;
      _positionSub = _player.positionStream.listen(_onPosition);
      _stateSub = _player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed && _practising) {
          _finishPractice();
        }
      });
      _pitchSub = _pitchService.stream.listen(_onPitch);
    } catch (e) {
      _error = 'Audio load nahi hua: $e';
    }
    if (mounted) setState(() => _loading = false);
  }

  void _onPosition(Duration value) {
    if (!mounted) return;
    final newIndex = _analysis.eventIndexAt(value);
    if (_practising && _activeIndex >= 0 && newIndex != _activeIndex) {
      _finaliseSegment(_activeIndex);
    }
    _activeIndex = newIndex;
    setState(() => _position = value);
  }

  void _onPitch(PitchData pitch) {
    if (!mounted) return;
    _pitch = pitch;
    if (_practising &&
        _scoringEnabled &&
        _target != null &&
        pitch.frequency > 0) {
      final index = _analysis.eventIndexAt(_position);
      if (index >= 0) {
        _scoring.addSample(
          segmentIndex: index,
          position: _position,
          frequency: pitch.frequency,
          detectorAccuracy: pitch.accuracy,
          stability: pitch.stability,
          analysis: _analysis,
        );
      }
    }
    setState(() {});
  }

  void _finaliseSegment(int index) {
    if (index < 0 || index >= SongAnalysisService.timeline.length) return;
    _scoring.finalizeSegment(index);
    _correct = _scoring.correctCompleted;
    _missed = _scoring.missedCompleted;
  }

  void _recalculateCounts() {
    _correct = _scoring.correctCompleted;
    _missed = _scoring.missedCompleted;
  }

  Future<void> _startPractice() async {
    if (_loading || _error != null) return;

    final mode = await _showHeadphoneCheck();
    if (mode == null || !mounted) return;

    _scoringEnabled = mode;
    _scoring.reset();
    _correct = 0;
    _missed = 0;
    _activeIndex = 0;
    await _player.seek(Duration.zero);
    final allowed = await _pitchService.requestPermission();
    if (!allowed) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission allow karein.')),
        );
      }
      return;
    }
    await _pitchService.start();
    if (!mounted) return;
    setState(() {
      _practising = true;
      _position = Duration.zero;
    });
    await _player.play();
  }

  Future<bool?> _showHeadphoneCheck() {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.headphones_rounded, color: AppColors.brightRed),
            SizedBox(width: 10),
            Expanded(child: Text('Accurate scoring check')),
          ],
        ),
        content: const Text(
          'Phone speaker ki guide tone microphone me capture ho sakti hai. '
          'Verified score ke liye wired ya Bluetooth headphones zaroor use karein.',
          style: TextStyle(height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Practice without score'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Headphones connected'),
          ),
        ],
      ),
    );
  }

  Future<void> _togglePause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
    if (mounted) setState(() {});
  }

  Future<void> _finishPractice() async {
    if (!_practising) return;
    if (_activeIndex >= 0) _finaliseSegment(_activeIndex);
    await _player.pause();
    await _pitchService.stop();
    if (!mounted) return;
    setState(() => _practising = false);

    if (!_scoringEnabled) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const _UnscoredResultSheet(),
      );
      return;
    }

    final result = _scoring.buildResult();
    _correct = result.correctNotes;
    _missed = result.missedNotes;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ResultSheet(result: result),
    );
  }

  double get _liveAccuracy {
    if (!_scoringEnabled) return 0;
    final target = _target;
    final pitch = _pitch;
    if (target == null || pitch == null) return 0;
    return _analysis.liveAccuracy(
      sungFrequency: pitch.frequency,
      targetNote: target.note,
    );
  }

  String get _feedback {
    final target = _target;
    final pitch = _pitch;
    if (!_practising)
      return 'Headphones lagakar verified practice start karein.';
    if (!_scoringEnabled)
      return 'Practice-only mode: live score save nahi hoga.';
    if (target == null || pitch == null || pitch.frequency <= 0) {
      return 'Target note suniye aur clear voice me repeat karein.';
    }
    final cents = _analysis.centsDifference(
      sungFrequency: pitch.frequency,
      targetNote: target.note,
    );
    if (cents.abs() <= 20) return 'Perfect pitch — note hold rakhein.';
    if (cents < 0) return 'Pitch low hai — voice thodi upar le jaiye.';
    return 'Pitch high hai — voice thodi neeche layein.';
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _stateSub?.cancel();
    _pitchSub?.cancel();
    _player.dispose();
    unawaited(_pitchService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _duration.inMilliseconds == 0
        ? 0.0
        : (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
    final target = _target?.note ?? '--';
    final sung = _pitch?.note ?? '--';
    _recalculateCounts();

    return Scaffold(
      appBar: AppBar(title: Text(widget.song.title)),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!, textAlign: TextAlign.center),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  _HeroCard(practising: _practising, song: widget.song),
                  if (_practising) ...[
                    const SizedBox(height: 10),
                    _ScoringModeBanner(enabled: _scoringEnabled),
                  ],
                  const SizedBox(height: 18),
                  _TimelineCard(
                    progress: progress,
                    position: _position,
                    duration: _duration,
                    target: target,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(label: 'TARGET', value: target),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricCard(label: 'YOU SANG', value: sung),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          label: 'ACCURACY',
                          value: _scoringEnabled
                              ? '${_liveAccuracy.round()}%'
                              : 'OFF',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricCard(
                          label: 'CORRECT / MISSED',
                          value: _scoringEnabled
                              ? '$_correct / $_missed'
                              : '-- / --',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _CoachCard(message: _feedback),
                  const SizedBox(height: 18),
                  if (!_practising)
                    FilledButton.icon(
                      onPressed: _startPractice,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start Song Practice'),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _togglePause,
                            icon: Icon(
                              _player.playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(_player.playing ? 'Pause' : 'Resume'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _finishPractice,
                            icon: const Icon(Icons.stop_rounded),
                            label: const Text('Finish'),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    'Best result ke liye earphones use karein, taaki guide tone microphone me capture na ho.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.practising, required this.song});
  final bool practising;
  final PracticeSong song;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [
            AppColors.brightRed,
            AppColors.primaryRed,
            AppColors.darkRed,
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.library_music_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  practising
                      ? 'Live analysis running'
                      : '${song.scale} • ${song.difficultyLabel}',
                  style: const TextStyle(
                    color: Color(0xFFFFD5D7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (practising)
            const Icon(Icons.graphic_eq_rounded, color: Colors.white),
        ],
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({
    required this.progress,
    required this.position,
    required this.duration,
    required this.target,
  });
  final double progress;
  final Duration position;
  final Duration duration;
  final String target;

  String _time(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Melody timeline',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Text(
                'Target $target',
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: AppColors.border,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                _time(position),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const Spacer(),
              Text(
                _time(duration),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

class _CoachCard extends StatelessWidget {
  const _CoachCard({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.primaryRed.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.35)),
    ),
    child: Row(
      children: [
        const Icon(Icons.auto_awesome_rounded, color: AppColors.brightRed),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ScoringModeBanner extends StatelessWidget {
  const _ScoringModeBanner({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: enabled
            ? Colors.green.withValues(alpha: 0.10)
            : Colors.orange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: enabled
              ? Colors.green.withValues(alpha: 0.35)
              : Colors.orange.withValues(alpha: 0.38),
        ),
      ),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.verified_rounded : Icons.warning_amber_rounded,
            size: 19,
            color: enabled ? Colors.green : Colors.orange,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              enabled
                  ? 'Verified scoring mode • headphones confirmed'
                  : 'Practice-only mode • score disabled',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnscoredResultSheet extends StatelessWidget {
  const _UnscoredResultSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        22,
        18,
        22,
        22 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 22),
          const Icon(
            Icons.headphones_rounded,
            color: AppColors.brightRed,
            size: 48,
          ),
          const SizedBox(height: 14),
          const Text(
            'Practice Completed',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          const Text(
            'Is attempt ka score generate nahi kiya gaya, kyunki practice '
            'without headphones mode me chalayi gayi thi. Accurate result ke '
            'liye headphones connect karke dobara try karein.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultSheet extends StatelessWidget {
  const _ResultSheet({required this.result});
  final SongPracticeResult result;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        22,
        18,
        22,
        22 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Practice Report',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            '${result.overallScore.round()}%',
            style: const TextStyle(
              color: AppColors.brightRed,
              fontSize: 46,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            'Grade ${result.grade} • confidence ${result.confidenceScore.round()}%',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _ResultItem(
                  label: 'Pitch',
                  value: '${result.averageAccuracy.round()}%',
                ),
              ),
              Expanded(
                child: _ResultItem(
                  label: 'Stability',
                  value: '${result.stabilityScore.round()}%',
                ),
              ),
              Expanded(
                child: _ResultItem(
                  label: 'Sustain',
                  value: '${result.sustainScore.round()}%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ResultItem(
                  label: 'Correct',
                  value: '${result.correctNotes}',
                ),
              ),
              Expanded(
                child: _ResultItem(
                  label: 'Missed',
                  value: '${result.missedNotes}',
                ),
              ),
              Expanded(
                child: _ResultItem(label: 'Best note', value: result.bestNote),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ResultItem(
                  label: 'Needs work',
                  value: result.weakestNote,
                ),
              ),
              Expanded(
                child: _ResultItem(label: 'Grade', value: result.grade),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultItem extends StatelessWidget {
  const _ResultItem({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 5),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.black,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    ),
  );
}
