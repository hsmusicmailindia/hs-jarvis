import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../models/recording_studio.dart';
import '../models/studio_export.dart';
import '../services/recording_studio_service.dart';
import '../services/studio_export_service.dart';
import '../theme/app_theme.dart';

class RecordingStudioScreen extends StatefulWidget {
  const RecordingStudioScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<RecordingStudioScreen> createState() => _RecordingStudioScreenState();
}

class _RecordingStudioScreenState extends State<RecordingStudioScreen> {
  int _tab = 0;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 3).toInt();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void _message(RecordingStudioActionResult result) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(result.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: result.success
              ? AppColors.surfaceLight
              : AppColors.darkRed,
        ),
      );
  }

  void _exportMessage(StudioExportActionResult result) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(result.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: result.success
              ? AppColors.surfaceLight
              : AppColors.darkRed,
        ),
      );
  }

  Future<void> _createProject(RecordingStudioService service) async {
    final request = await showModalBottomSheet<_ProjectRequest>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateProjectSheet(),
    );
    if (request == null) return;
    final result = await service.createProject(
      title: request.title,
      bpm: request.bpm,
      keyName: request.keyName,
    );
    _message(result);
  }

  Future<void> _startTake(RecordingStudioService service) async {
    final request = await showModalBottomSheet<_TrackRequest>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateTrackSheet(),
    );
    if (request == null) return;
    final result = await service.startRecording(
      trackName: request.name,
      type: request.type,
      loopTrack: request.loopTrack,
    );
    _message(result);
  }

  Future<void> _recordAction(RecordingStudioService service) async {
    if (service.isRecording) {
      _message(await service.stopRecording());
    } else {
      await _startTake(service);
    }
  }

  Future<void> _playAction(RecordingStudioService service) async {
    if (service.isPlaying) {
      await service.stopPlayback();
    } else {
      _message(await service.playProject());
    }
  }

  @override
  Widget build(BuildContext context) {
    final studio = RecordingStudioScope.of(context);
    final exporter = StudioExportScope.of(context);
    final project = studio.activeProject;
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _StudioBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final padding = constraints.maxWidth >= 900 ? 42.0 : 20.0;
                return ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(padding, 18, padding, 48),
                  children: [
                    _StudioHeader(exportMode: _tab == 3),
                    const SizedBox(height: 20),
                    _ProjectHero(project: project, service: studio),
                    const SizedBox(height: 16),
                    _StudioTabs(
                      selected: _tab,
                      onSelected: (value) => setState(() => _tab = value),
                    ),
                    const SizedBox(height: 22),
                    if (_tab == 0)
                      _StudioTab(
                        service: studio,
                        project: project,
                        onCreateProject: () => _createProject(studio),
                        onRecord: () => _recordAction(studio),
                        onPlay: () => _playAction(studio),
                        onMessage: _message,
                      )
                    else if (_tab == 1)
                      _MixerTab(
                        service: studio,
                        project: project,
                        onCreateProject: () => _createProject(studio),
                        onMessage: _message,
                      )
                    else if (_tab == 2)
                      _ProjectsTab(
                        service: studio,
                        onCreateProject: () => _createProject(studio),
                      )
                    else
                      _ExportTab(
                        recordingService: studio,
                        exportService: exporter,
                        project: project,
                        onCreateProject: () => _createProject(studio),
                        onMessage: _exportMessage,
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

class _StudioHeader extends StatelessWidget {
  const _StudioHeader({required this.exportMode});

  final bool exportMode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: () => Navigator.maybePop(context),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.white,
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                exportMode
                    ? 'PHASE 4.9 • STUDIO EXPORT'
                    : 'PHASE 4.8 • VIRTUAL STUDIO',
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                exportMode ? 'Studio Export' : 'Recording Studio',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: AppColors.primaryRed.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.mic_rounded, color: AppColors.brightRed),
        ),
      ],
    );
  }
}

class _ProjectHero extends StatelessWidget {
  const _ProjectHero({required this.project, required this.service});

  final RecordingStudioProject? project;
  final RecordingStudioService service;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF50020E), AppColors.primaryRed, Color(0xFF210005)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.24),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            service.isRecording
                ? '● RECORDING ${_duration(service.recordingElapsed.inMilliseconds)}'
                : 'ON-DEVICE PRODUCTION',
            style: const TextStyle(
              color: Color(0xFFFFD5D8),
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            project?.title ?? 'Create your first recording project',
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            project == null
                ? 'Record real voice and instruments in separate tracks.'
                : '${project!.bpm} BPM • ${project!.keyName} • '
                      '${project!.tracks.length}/8 tracks • '
                      '${_duration(project!.durationMs)}',
            style: const TextStyle(color: Color(0xFFFFD8DA), fontSize: 13),
          ),
          const SizedBox(height: 18),
          const Row(
            children: [
              _HeroPill(icon: Icons.mic_rounded, text: 'PCM WAV'),
              SizedBox(width: 8),
              _HeroPill(icon: Icons.graphic_eq_rounded, text: '44.1 kHz'),
              SizedBox(width: 8),
              _HeroPill(icon: Icons.headphones_rounded, text: 'Overdub'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.white, size: 14),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudioTabs extends StatelessWidget {
  const _StudioTabs({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const labels = ['Studio', 'Mixer', 'Projects', 'Export'];
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final active = index == selected;
          return Expanded(
            child: InkWell(
              onTap: () => onSelected(index),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: active ? AppColors.primaryRed : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  labels[index],
                  style: TextStyle(
                    color: active ? AppColors.white : AppColors.textSecondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _StudioTab extends StatelessWidget {
  const _StudioTab({
    required this.service,
    required this.project,
    required this.onCreateProject,
    required this.onRecord,
    required this.onPlay,
    required this.onMessage,
  });

  final RecordingStudioService service;
  final RecordingStudioProject? project;
  final VoidCallback onCreateProject;
  final VoidCallback onRecord;
  final VoidCallback onPlay;
  final ValueChanged<RecordingStudioActionResult> onMessage;

  @override
  Widget build(BuildContext context) {
    if (project == null) {
      return _EmptyProject(onCreate: onCreateProject);
    }
    return Column(
      children: [
        _TransportPanel(service: service, onRecord: onRecord, onPlay: onPlay),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: _panelDecoration(),
          child: Row(
            children: [
              const Icon(Icons.headphones_rounded, color: AppColors.warning),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Use wired headphones during loop recording to prevent the backing tracks from entering the microphone.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionTitle(title: 'TRACKS', trailing: '${project!.tracks.length}/8'),
        const SizedBox(height: 11),
        if (project!.tracks.isEmpty)
          const _NoTracks()
        else
          ...project!.tracks.asMap().entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: _TrackCard(
                number: entry.key + 1,
                track: entry.value,
                service: service,
              ),
            ),
          ),
      ],
    );
  }
}

class _TransportPanel extends StatelessWidget {
  const _TransportPanel({
    required this.service,
    required this.onRecord,
    required this.onPlay,
  });

  final RecordingStudioService service;
  final VoidCallback onRecord;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: _panelDecoration(),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TransportButton(
                icon: service.isPlaying
                    ? Icons.stop_rounded
                    : Icons.play_arrow_rounded,
                label: service.isPlaying ? 'Stop' : 'Play',
                onTap: service.isRecording ? null : onPlay,
              ),
              const SizedBox(width: 20),
              InkWell(
                onTap: onRecord,
                borderRadius: BorderRadius.circular(99),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: service.isRecording
                        ? AppColors.white
                        : AppColors.primaryRed,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryRed.withValues(alpha: 0.35),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: Icon(
                    service.isRecording
                        ? Icons.stop_rounded
                        : Icons.mic_rounded,
                    color: service.isRecording
                        ? AppColors.primaryRed
                        : AppColors.white,
                    size: 33,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              _TransportButton(
                icon: Icons.stop_rounded,
                label: 'Reset',
                onTap: service.isPlaying ? () => service.stopPlayback() : null,
              ),
            ],
          ),
          const SizedBox(height: 18),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: service.loopRecordingEnabled,
            activeTrackColor: AppColors.primaryRed,
            onChanged: service.isRecording
                ? null
                : service.setLoopRecordingEnabled,
            secondary: const Icon(
              Icons.loop_rounded,
              color: AppColors.brightRed,
            ),
            title: const Text(
              'Loop recording / overdub',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: const Text(
              'Play existing tracks while recording a new take',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Opacity(
        opacity: onTap == null ? 0.35 : 1,
        child: SizedBox(
          width: 62,
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackCard extends StatelessWidget {
  const _TrackCard({
    required this.number,
    required this.track,
    required this.service,
  });

  final int number;
  final RecordingStudioTrack track;
  final RecordingStudioService service;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _panelDecoration(),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: AppColors.brightRed,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${track.type.label} • ${_duration(track.durationMs)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 8),
                const _MiniWave(),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Column(
            children: [
              Row(
                children: [
                  _TrackToggle(
                    text: 'M',
                    active: track.muted,
                    onTap: () =>
                        service.updateTrack(track.id, muted: !track.muted),
                  ),
                  const SizedBox(width: 5),
                  _TrackToggle(
                    text: 'S',
                    active: track.solo,
                    onTap: () =>
                        service.updateTrack(track.id, solo: !track.solo),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'Delete track',
                onPressed: service.isRecording
                    ? null
                    : () => service.removeTrack(track.id),
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniWave extends StatelessWidget {
  const _MiniWave();

  @override
  Widget build(BuildContext context) {
    const bars = [4.0, 10.0, 7.0, 15.0, 9.0, 12.0, 6.0, 14.0, 8.0, 5.0];
    return SizedBox(
      height: 15,
      child: Row(
        children: bars
            .map(
              (height) => Container(
                width: 3,
                height: height,
                margin: const EdgeInsets.only(right: 3),
                decoration: BoxDecoration(
                  color: AppColors.brightRed.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _TrackToggle extends StatelessWidget {
  const _TrackToggle({
    required this.text,
    required this.active,
    required this.onTap,
  });

  final String text;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 29,
        height: 29,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primaryRed : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? AppColors.primaryRed : AppColors.border,
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _MixerTab extends StatelessWidget {
  const _MixerTab({
    required this.service,
    required this.project,
    required this.onCreateProject,
    required this.onMessage,
  });

  final RecordingStudioService service;
  final RecordingStudioProject? project;
  final VoidCallback onCreateProject;
  final ValueChanged<RecordingStudioActionResult> onMessage;

  @override
  Widget build(BuildContext context) {
    if (project == null) return _EmptyProject(onCreate: onCreateProject);
    return Column(
      children: [
        if (project!.tracks.isEmpty)
          const _NoTracks()
        else
          ...project!.tracks.map(
            (track) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _MixerStrip(track: track, service: service),
            ),
          ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [
                AppColors.primaryRed.withValues(alpha: 0.19),
                AppColors.surface,
              ],
            ),
            border: Border.all(
              color: AppColors.primaryRed.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.graphic_eq_rounded, color: AppColors.brightRed),
                  SizedBox(width: 10),
                  Text(
                    'STEREO MIXDOWN',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${project!.audibleTrackCount} active tracks • '
                '${_duration(project!.durationMs)} • PCM WAV',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: service.isMixing || project!.tracks.isEmpty
                          ? null
                          : () async =>
                                onMessage(await service.createMixdown()),
                      icon: service.isMixing
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(
                        service.isMixing ? 'Mixing…' : 'Create WAV mix',
                      ),
                    ),
                  ),
                  if (project!.mixdownPath != null) ...[
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      tooltip: 'Preview mixdown',
                      onPressed: () async =>
                          onMessage(await service.toggleMixdownPlayback()),
                      icon: Icon(
                        service.isMixdownPlaying
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                      ),
                    ),
                  ],
                ],
              ),
              if (project!.mixdownPath != null) ...[
                const SizedBox(height: 11),
                const Text(
                  'Mixdown ready on this device. Export/share arrives in locked Phase 4.9.',
                  style: TextStyle(
                    color: AppColors.success,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MixerStrip extends StatelessWidget {
  const _MixerStrip({required this.track, required this.service});

  final RecordingStudioTrack track;
  final RecordingStudioService service;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  track.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
              _TrackToggle(
                text: 'M',
                active: track.muted,
                onTap: () => service.updateTrack(track.id, muted: !track.muted),
              ),
              const SizedBox(width: 6),
              _TrackToggle(
                text: 'S',
                active: track.solo,
                onTap: () => service.updateTrack(track.id, solo: !track.solo),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _MixerSlider(
            label: 'VOLUME',
            valueText: '${(track.volume * 100).round()}%',
            value: track.volume,
            min: 0,
            max: 1,
            onChanged: (value) => service.updateTrack(track.id, volume: value),
          ),
          _MixerSlider(
            label: 'PAN',
            valueText: track.pan.abs() < 0.04
                ? 'C'
                : track.pan < 0
                ? 'L${(track.pan.abs() * 100).round()}'
                : 'R${(track.pan * 100).round()}',
            value: track.pan,
            min: -1,
            max: 1,
            onChanged: (value) => service.updateTrack(track.id, pan: value),
          ),
          SwitchListTile.adaptive(
            value: track.loopEnabled,
            onChanged: (value) =>
                service.updateTrack(track.id, loopEnabled: value),
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeTrackColor: AppColors.primaryRed,
            title: const Text(
              'Loop this track',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MixerSlider extends StatelessWidget {
  const _MixerSlider({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            activeColor: AppColors.primaryRed,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 39,
          child: Text(
            valueText,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProjectsTab extends StatelessWidget {
  const _ProjectsTab({required this.service, required this.onCreateProject});

  final RecordingStudioService service;
  final VoidCallback onCreateProject;

  Future<void> _confirmDelete(
    BuildContext context,
    RecordingStudioProject project,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete recording project?'),
        content: Text(
          '“${project.title}” and its local audio tracks will be permanently removed.',
        ),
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
    if (confirmed == true) await service.deleteProject(project.id);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: service.isRecording ? null : onCreateProject,
            icon: const Icon(Icons.add_rounded),
            label: const Text('New recording project'),
          ),
        ),
        const SizedBox(height: 18),
        if (service.projects.isEmpty)
          const _NoProjects()
        else
          ...service.projects.map(
            (project) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: InkWell(
                onTap: () => service.selectProject(project.id),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: service.activeProject?.id == project.id
                          ? AppColors.primaryRed
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          color: AppColors.primaryRed.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.library_music_rounded,
                          color: AppColors.brightRed,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              project.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${project.tracks.length} tracks • '
                              '${project.bpm} BPM • ${_duration(project.durationMs)}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (service.activeProject?.id == project.id)
                        const Icon(
                          Icons.check_rounded,
                          color: AppColors.success,
                        ),
                      IconButton(
                        onPressed: () => _confirmDelete(context, project),
                        icon: const Icon(Icons.delete_outline_rounded),
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ExportTab extends StatelessWidget {
  const _ExportTab({
    required this.recordingService,
    required this.exportService,
    required this.project,
    required this.onCreateProject,
    required this.onMessage,
  });

  final RecordingStudioService recordingService;
  final StudioExportService exportService;
  final RecordingStudioProject? project;
  final VoidCallback onCreateProject;
  final ValueChanged<StudioExportActionResult> onMessage;

  Future<void> _runExport(StudioExportFormat format) async {
    final result = switch (format) {
      StudioExportFormat.wav => await exportService.exportWav(),
      StudioExportFormat.mp3 => await exportService.exportMp3(),
      StudioExportFormat.projectBundle =>
        await exportService.saveProjectBundle(),
    };
    onMessage(result);
  }

  @override
  Widget build(BuildContext context) {
    if (project == null) return _EmptyProject(onCreate: onCreateProject);
    final disabled = recordingService.isRecording || exportService.isBusy;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(21),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: const LinearGradient(
              colors: [Color(0xFF4A020C), AppColors.primaryRed],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PHASE 4.9 • STUDIO EXPORT',
                style: TextStyle(
                  color: Color(0xFFFFD3D6),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your music, ready to release',
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '${project!.title} • ${project!.tracks.length} tracks • '
                '${_duration(project!.durationMs)}',
                style: const TextStyle(color: Color(0xFFFFD9DB), fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _ExportFormatCard(
          format: StudioExportFormat.wav,
          icon: Icons.graphic_eq_rounded,
          badge: 'LOSSLESS',
          detail: '16-bit stereo • 44.1 kHz • best for mastering',
          busy: exportService.busyFormat == StudioExportFormat.wav,
          onTap: disabled ? null : () => _runExport(StudioExportFormat.wav),
        ),
        const SizedBox(height: 11),
        _ExportFormatCard(
          format: StudioExportFormat.mp3,
          icon: Icons.music_note_rounded,
          badge: '256 KBPS',
          detail: 'Small high-quality file • easy to send and upload',
          busy: exportService.busyFormat == StudioExportFormat.mp3,
          onTap: disabled ? null : () => _runExport(StudioExportFormat.mp3),
        ),
        const SizedBox(height: 11),
        _ExportFormatCard(
          format: StudioExportFormat.projectBundle,
          icon: Icons.library_music_rounded,
          badge: 'FULL BACKUP',
          detail: 'Project settings, metadata, mixdown and every WAV track',
          busy: exportService.busyFormat == StudioExportFormat.projectBundle,
          onTap: disabled
              ? null
              : () => _runExport(StudioExportFormat.projectBundle),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: const Row(
            children: [
              Icon(Icons.save_rounded, color: AppColors.success, size: 21),
              SizedBox(width: 11),
              Expanded(
                child: Text(
                  'Exports are saved privately on this device. Use Share to send them to Files, Drive, WhatsApp or another app.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _SectionTitle(
          title: 'RECENT EXPORTS',
          trailing: '${exportService.exports.length}',
        ),
        const SizedBox(height: 11),
        if (exportService.exports.isEmpty)
          const _NoExports()
        else
          ...exportService.exports
              .take(10)
              .map(
                (record) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ExportRecordCard(
                    record: record,
                    service: exportService,
                    onMessage: onMessage,
                  ),
                ),
              ),
      ],
    );
  }
}

class _ExportFormatCard extends StatelessWidget {
  const _ExportFormatCard({
    required this.format,
    required this.icon,
    required this.badge,
    required this.detail,
    required this.busy,
    required this.onTap,
  });

  final StudioExportFormat format;
  final IconData icon;
  final String badge;
  final String detail;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _panelDecoration(),
      child: Row(
        children: [
          Container(
            width: 49,
            height: 49,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppColors.brightRed),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      format.label,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryRed.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          color: AppColors.brightRed,
                          fontSize: 7,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  detail,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Create ${format.label}',
            onPressed: onTap,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primaryRed,
              foregroundColor: AppColors.white,
            ),
            icon: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : const Icon(Icons.save_rounded),
          ),
        ],
      ),
    );
  }
}

class _ExportRecordCard extends StatelessWidget {
  const _ExportRecordCard({
    required this.record,
    required this.service,
    required this.onMessage,
  });

  final StudioExportRecord record;
  final StudioExportService service;
  final ValueChanged<StudioExportActionResult> onMessage;

  Future<void> _share(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    onMessage(await service.shareExport(record, sharePositionOrigin: origin));
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete exported file?'),
        content: Text('${record.fileName} will be removed from this device.'),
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
    if (confirmed == true) await service.deleteExport(record.id);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _panelDecoration(),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              record.format == StudioExportFormat.projectBundle
                  ? 'HS'
                  : record.format.label,
              style: const TextStyle(
                color: AppColors.brightRed,
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${record.sizeLabel} • ${_exportDate(record.createdAt)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Share export',
            onPressed: () => _share(context),
            color: AppColors.brightRed,
            icon: const Icon(Icons.send_rounded),
          ),
          IconButton(
            tooltip: 'Delete export',
            onPressed: () => _delete(context),
            color: AppColors.textSecondary,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _NoExports extends StatelessWidget {
  const _NoExports();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(23),
      decoration: _panelDecoration(),
      child: const Column(
        children: [
          Icon(
            Icons.upload_file_rounded,
            color: AppColors.textSecondary,
            size: 34,
          ),
          SizedBox(height: 10),
          Text(
            'Create a WAV, MP3 or full project backup. Your recent exports will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _EmptyProject extends StatelessWidget {
  const _EmptyProject({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: _panelDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.library_music_rounded,
            color: AppColors.brightRed,
            size: 44,
          ),
          const SizedBox(height: 14),
          const Text(
            'Start a multi-track project',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Choose the song tempo and key, then record voice or real instruments one track at a time.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create project'),
          ),
        ],
      ),
    );
  }
}

class _NoTracks extends StatelessWidget {
  const _NoTracks();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _panelDecoration(),
      child: const Column(
        children: [
          Icon(Icons.mic_rounded, color: AppColors.textSecondary, size: 34),
          SizedBox(height: 10),
          Text(
            'No tracks yet. Tap the red record button for your first take.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _NoProjects extends StatelessWidget {
  const _NoProjects();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(30),
      child: Text(
        'Your recording projects will appear here.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
        Text(
          trailing,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CreateProjectSheet extends StatefulWidget {
  const _CreateProjectSheet();

  @override
  State<_CreateProjectSheet> createState() => _CreateProjectSheetState();
}

class _CreateProjectSheetState extends State<_CreateProjectSheet> {
  final _title = TextEditingController();
  final _bpm = TextEditingController(text: '90');
  String _keyName = 'C';

  @override
  void dispose() {
    _title.dispose();
    _bpm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const keys = [
      'C',
      'C#',
      'D',
      'D#',
      'E',
      'F',
      'F#',
      'G',
      'G#',
      'A',
      'A#',
      'B',
    ];
    return _SheetShell(
      title: 'New recording project',
      child: Column(
        children: [
          TextField(
            controller: _title,
            autofocus: true,
            maxLength: 70,
            decoration: const InputDecoration(
              labelText: 'Project name',
              hintText: 'My original song',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _bpm,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Tempo (BPM)'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _keyName,
                  decoration: const InputDecoration(labelText: 'Key'),
                  items: keys
                      .map(
                        (item) =>
                            DropdownMenuItem(value: item, child: Text(item)),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _keyName = value ?? 'C'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  _ProjectRequest(
                    title: _title.text,
                    bpm: int.tryParse(_bpm.text) ?? 90,
                    keyName: _keyName,
                  ),
                );
              },
              child: const Text('Create project'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateTrackSheet extends StatefulWidget {
  const _CreateTrackSheet();

  @override
  State<_CreateTrackSheet> createState() => _CreateTrackSheetState();
}

class _CreateTrackSheetState extends State<_CreateTrackSheet> {
  final _name = TextEditingController(text: 'Lead Vocal');
  RecordingTrackType _type = RecordingTrackType.vocal;
  bool _loopTrack = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'Record a new track',
      child: Column(
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 50,
            decoration: const InputDecoration(labelText: 'Track name'),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<RecordingTrackType>(
            value: _type,
            decoration: const InputDecoration(labelText: 'Track type'),
            items: RecordingTrackType.values
                .map(
                  (item) =>
                      DropdownMenuItem(value: item, child: Text(item.label)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _type = value ?? RecordingTrackType.vocal),
          ),
          const SizedBox(height: 7),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _loopTrack,
            activeTrackColor: AppColors.primaryRed,
            onChanged: (value) => setState(() => _loopTrack = value),
            title: const Text('Loop this take'),
            subtitle: const Text(
              'Repeat it until the longest project track ends',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.pop(
                context,
                _TrackRequest(
                  name: _name.text,
                  type: _type,
                  loopTrack: _loopTrack,
                ),
              ),
              icon: const Icon(Icons.mic_rounded),
              label: const Text('Start recording'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetShell extends StatelessWidget {
  const _SheetShell({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 15, 22, 28),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 19),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StudioBackground extends StatelessWidget {
  const _StudioBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topRight,
          radius: 1.2,
          colors: [Color(0xFF230308), AppColors.black, AppColors.black],
        ),
      ),
      child: const SizedBox.expand(),
    );
  }
}

BoxDecoration _panelDecoration() => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(22),
  border: Border.all(color: AppColors.border),
);

String _duration(int milliseconds) {
  final totalSeconds = (milliseconds / 1000).floor();
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

String _exportDate(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day}/${local.month}/${local.year} • $hour:$minute';
}

class _ProjectRequest {
  const _ProjectRequest({
    required this.title,
    required this.bpm,
    required this.keyName,
  });

  final String title;
  final int bpm;
  final String keyName;
}

class _TrackRequest {
  const _TrackRequest({
    required this.name,
    required this.type,
    required this.loopTrack,
  });

  final String name;
  final RecordingTrackType type;
  final bool loopTrack;
}
