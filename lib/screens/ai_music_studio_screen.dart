import 'package:flutter/material.dart';

import '../app.dart';
import '../models/music_project.dart';
import '../services/ai_music_studio_service.dart';
import '../theme/app_theme.dart';

class AiMusicStudioScreen extends StatefulWidget {
  const AiMusicStudioScreen({super.key});

  @override
  State<AiMusicStudioScreen> createState() => _AiMusicStudioScreenState();
}

class _AiMusicStudioScreenState extends State<AiMusicStudioScreen> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _resultKey = GlobalKey();

  MusicCreateMode _mode = MusicCreateMode.originalIdea;
  MusicInstrument _instrument = MusicInstrument.acousticGuitar;
  MusicSkillLevel _level = MusicSkillLevel.beginner;
  MusicMood _mood = MusicMood.uplifting;
  String _keySignature = 'C';
  double _bpm = 96;

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _generate(AiMusicStudioService service) async {
    FocusScope.of(context).unfocus();
    final result = await service.generate(
      MusicGenerationRequest(
        mode: _mode,
        title: _titleController.text,
        instrument: _instrument,
        keySignature: _keySignature,
        bpm: _bpm.round(),
        level: _level,
        mood: _mood,
        notes: _notesController.text,
      ),
    );
    if (!mounted) return;
    _showMessage(result.message, success: result.success);
    if (result.success) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      final resultContext = _resultKey.currentContext;
      if (resultContext != null) {
        await Scrollable.ensureVisible(
          resultContext,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          alignment: 0.06,
        );
      }
    }
  }

  Future<void> _togglePlayback(
    AiMusicStudioService service,
    MusicProject project,
  ) async {
    final result = await service.togglePlayback(project);
    if (!mounted || result.success) return;
    _showMessage(result.message, success: false);
  }

  Future<void> _selectProject(
    AiMusicStudioService service,
    MusicProject project,
  ) async {
    await service.selectProject(project);
    if (!mounted) return;
    final resultContext = _resultKey.currentContext;
    if (resultContext != null) {
      await Scrollable.ensureVisible(
        resultContext,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        alignment: 0.06,
      );
    }
  }

  Future<void> _deleteProject(
    AiMusicStudioService service,
    MusicProject project,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete creation?'),
        content: Text('“${project.title}” will be removed from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await service.deleteProject(project.id);
      if (mounted) _showMessage('Creation deleted.', success: true);
    }
  }

  void _showMessage(String message, {required bool success}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: success ? AppColors.surfaceLight : AppColors.darkRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final service = AiMusicStudioScope.of(context);
    final project = service.selectedProject;
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _CreatorBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth >= 900
                    ? 42.0
                    : 20.0;
                return ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    18,
                    horizontalPadding,
                    48,
                  ),
                  children: [
                    const _CreatorHeader(),
                    const SizedBox(height: 22),
                    _CreatorHero(savedCount: service.projects.length),
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      title: 'Build your arrangement',
                      subtitle:
                          'Choose the musical direction and let the creator arrange it',
                    ),
                    const SizedBox(height: 13),
                    _CreateForm(
                      titleController: _titleController,
                      notesController: _notesController,
                      mode: _mode,
                      instrument: _instrument,
                      level: _level,
                      mood: _mood,
                      keySignature: _keySignature,
                      bpm: _bpm,
                      generating: service.isGenerating,
                      onMode: (value) => setState(() => _mode = value),
                      onInstrument: (value) =>
                          setState(() => _instrument = value),
                      onLevel: (value) => setState(() => _level = value),
                      onMood: (value) => setState(() => _mood = value),
                      onKey: (value) => setState(() => _keySignature = value),
                      onBpm: (value) => setState(() => _bpm = value),
                      onGenerate: () => _generate(service),
                    ),
                    if (project != null) ...[
                      const SizedBox(height: 28),
                      Container(
                        key: _resultKey,
                        child: const _SectionHeading(
                          title: 'Your playable creation',
                          subtitle:
                              'Arrangement, chords and a generated audio preview',
                        ),
                      ),
                      const SizedBox(height: 13),
                      _GeneratedProjectCard(
                        project: project,
                        service: service,
                        onPlay: () => _togglePlayback(service, project),
                        onFavorite: () => service.toggleFavorite(project),
                        onDelete: () => _deleteProject(service, project),
                      ),
                    ],
                    const SizedBox(height: 28),
                    _SectionHeading(
                      title: 'My creations',
                      subtitle: service.projects.isEmpty
                          ? 'Your generated ideas will appear here'
                          : '${service.projects.length} arrangement${service.projects.length == 1 ? '' : 's'} saved on this device',
                    ),
                    const SizedBox(height: 13),
                    if (service.projects.isEmpty)
                      const _EmptyCreations()
                    else
                      ...service.projects.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _SavedProjectCard(
                            project: item,
                            selected: item.id == project?.id,
                            onTap: () => _selectProject(service, item),
                            onFavorite: () => service.toggleFavorite(item),
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    const _OfflineNotice(),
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

class _CreatorHeader extends StatelessWidget {
  const _CreatorHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HS MUSIC AI CREATOR',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'AI Music Studio',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: AppColors.primaryRed.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.brightRed,
          ),
        ),
      ],
    );
  }
}

class _CreatorHero extends StatelessWidget {
  const _CreatorHero({required this.savedCount});

  final int savedCount;

  @override
  Widget build(BuildContext context) {
    return Container(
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
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TURN AN IDEA INTO MUSIC',
            style: TextStyle(
              color: Color(0xFFFFD1D4),
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 11),
          const Text(
            'Your personal\narrangement studio',
            style: TextStyle(
              color: AppColors.white,
              fontSize: 29,
              height: 1.04,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 11),
          const Text(
            'Create a chord progression, song structure and a realistic instrument backing preview in seconds.',
            style: TextStyle(
              color: Color(0xFFFFE0E2),
              fontSize: 12,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              const _HeroPill(
                icon: Icons.offline_bolt_rounded,
                text: 'ON-DEVICE',
              ),
              const _HeroPill(
                icon: Icons.play_circle_rounded,
                text: 'PLAYABLE',
              ),
              const _HeroPill(
                icon: Icons.graphic_eq_rounded,
                text: '9 INSTRUMENTS',
              ),
              _HeroPill(
                icon: Icons.library_music_rounded,
                text: '$savedCount SAVED',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreateForm extends StatelessWidget {
  const _CreateForm({
    required this.titleController,
    required this.notesController,
    required this.mode,
    required this.instrument,
    required this.level,
    required this.mood,
    required this.keySignature,
    required this.bpm,
    required this.generating,
    required this.onMode,
    required this.onInstrument,
    required this.onLevel,
    required this.onMood,
    required this.onKey,
    required this.onBpm,
    required this.onGenerate,
  });

  final TextEditingController titleController;
  final TextEditingController notesController;
  final MusicCreateMode mode;
  final MusicInstrument instrument;
  final MusicSkillLevel level;
  final MusicMood mood;
  final String keySignature;
  final double bpm;
  final bool generating;
  final ValueChanged<MusicCreateMode> onMode;
  final ValueChanged<MusicInstrument> onInstrument;
  final ValueChanged<MusicSkillLevel> onLevel;
  final ValueChanged<MusicMood> onMood;
  final ValueChanged<String> onKey;
  final ValueChanged<double> onBpm;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ModeSelector(value: mode, onChanged: onMode),
          const SizedBox(height: 20),
          _InputLabel(text: mode.promptLabel),
          const SizedBox(height: 8),
          TextField(
            controller: titleController,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: _inputDecoration(
              hint: mode == MusicCreateMode.originalIdea
                  ? 'e.g. My First Original'
                  : 'e.g. A song I want to practise',
              icon: Icons.music_note_rounded,
            ),
          ),
          const SizedBox(height: 20),
          const _InputLabel(text: 'Main instrument'),
          const SizedBox(height: 9),
          _ChoiceWrap<MusicInstrument>(
            values: MusicInstrument.values,
            selected: instrument,
            label: (value) => value.label,
            onSelected: onInstrument,
          ),
          const SizedBox(height: 20),
          const _InputLabel(text: 'Key signature'),
          const SizedBox(height: 9),
          _ChoiceWrap<String>(
            values: AiMusicStudioService.keyOptions,
            selected: keySignature,
            label: (value) => value,
            onSelected: onKey,
            compact: true,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(child: _InputLabel(text: 'Tempo')),
              Text(
                '${bpm.round()} BPM',
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          Slider(
            value: bpm,
            min: 50,
            max: 180,
            divisions: 26,
            activeColor: AppColors.primaryRed,
            inactiveColor: AppColors.surfaceLight,
            onChanged: onBpm,
          ),
          const SizedBox(height: 11),
          const _InputLabel(text: 'Skill level'),
          const SizedBox(height: 9),
          _ChoiceWrap<MusicSkillLevel>(
            values: MusicSkillLevel.values,
            selected: level,
            label: (value) => value.label,
            onSelected: onLevel,
          ),
          const SizedBox(height: 20),
          const _InputLabel(text: 'Mood & style'),
          const SizedBox(height: 9),
          _ChoiceWrap<MusicMood>(
            values: MusicMood.values,
            selected: mood,
            label: (value) => value.label,
            onSelected: onMood,
          ),
          const SizedBox(height: 20),
          const _InputLabel(text: 'Creative notes (optional)'),
          const SizedBox(height: 8),
          TextField(
            controller: notesController,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: _inputDecoration(
              hint: 'Describe the feel, story or practice challenge...',
              icon: Icons.edit_note_rounded,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: generating ? null : onGenerate,
              icon: generating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome_rounded),
              label: Text(
                generating
                    ? 'Creating arrangement...'
                    : 'Generate playable music',
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
      prefixIcon: Icon(icon, color: AppColors.brightRed),
      filled: true,
      fillColor: AppColors.surfaceLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: AppColors.primaryRed),
      ),
    );
  }
}

class _GeneratedProjectCard extends StatelessWidget {
  const _GeneratedProjectCard({
    required this.project,
    required this.service,
    required this.onPlay,
    required this.onFavorite,
    required this.onDelete,
  });

  final MusicProject project;
  final AiMusicStudioService service;
  final VoidCallback onPlay;
  final VoidCallback onFavorite;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final playing = service.isProjectPlaying(project);
    final isLoaded = service.isProjectLoaded(project);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.38)),
        gradient: LinearGradient(
          colors: [
            AppColors.primaryRed.withValues(alpha: 0.12),
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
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
                  color: AppColors.primaryRed,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.graphic_eq_rounded,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(width: 13),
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
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${project.instrument.label} • ${project.keySignature} • ${project.bpm} BPM',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: project.isFavorite
                    ? 'Remove favorite'
                    : 'Add favorite',
                onPressed: onFavorite,
                icon: Icon(
                  project.isFavorite
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: project.isFavorite
                      ? AppColors.warning
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const _InputLabel(text: 'AI chord progression'),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: project.chordProgression
                .asMap()
                .entries
                .map(
                  (entry) => Container(
                    width: 54,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: entry.key == 0
                          ? AppColors.primaryRed
                          : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: entry.key == 0
                            ? AppColors.primaryRed
                            : AppColors.border,
                      ),
                    ),
                    child: Text(
                      entry.value,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 20),
          const _InputLabel(text: 'Song arrangement'),
          const SizedBox(height: 9),
          ...project.sections.map(
            (section) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.brightRed,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${section.name} • ${section.bars} bars',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          section.direction,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 8,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.black.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton.filled(
                      tooltip: playing ? 'Pause preview' : 'Play preview',
                      onPressed: onPlay,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primaryRed,
                        foregroundColor: AppColors.white,
                      ),
                      icon: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Slider(
                        value: isLoaded ? service.playbackProgress : 0,
                        onChanged: isLoaded ? service.seekTo : null,
                        activeColor: AppColors.primaryRed,
                        inactiveColor: AppColors.surfaceLight,
                      ),
                    ),
                    Text(
                      isLoaded
                          ? _durationLabel(service.position)
                          : project.durationLabel,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _ProjectTag(text: project.mode.label),
                    const SizedBox(width: 7),
                    _ProjectTag(text: project.mood.label),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Delete creation',
                      onPressed: onDelete,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _durationLabel(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

class _SavedProjectCard extends StatelessWidget {
  const _SavedProjectCard({
    required this.project,
    required this.selected,
    required this.onTap,
    required this.onFavorite,
  });

  final MusicProject project;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(21),
        child: Ink(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryRed.withValues(alpha: 0.10)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(
              color: selected
                  ? AppColors.primaryRed.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _instrumentIcon(project.instrument),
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
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${project.keySignature} • ${project.bpm} BPM • ${project.mood.label}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: project.isFavorite
                    ? 'Remove favorite'
                    : 'Add favorite',
                onPressed: onFavorite,
                icon: Icon(
                  project.isFavorite
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: project.isFavorite
                      ? AppColors.warning
                      : AppColors.textSecondary,
                  size: 20,
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.value, required this.onChanged});

  final MusicCreateMode value;
  final ValueChanged<MusicCreateMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.black,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: MusicCreateMode.values.map((mode) {
          final selected = value == mode;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(mode),
              borderRadius: BorderRadius.circular(13),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryRed : Colors.transparent,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Text(
                  mode.label,
                  style: TextStyle(
                    color: selected ? AppColors.white : AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ChoiceWrap<T> extends StatelessWidget {
  const _ChoiceWrap({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.compact = false,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values.map((value) {
        final active = selected == value;
        return ChoiceChip(
          label: Text(label(value)),
          selected: active,
          onSelected: (_) => onSelected(value),
          showCheckmark: false,
          visualDensity: compact
              ? VisualDensity.compact
              : VisualDensity.standard,
          backgroundColor: AppColors.surfaceLight,
          selectedColor: AppColors.primaryRed,
          side: BorderSide(
            color: active ? AppColors.primaryRed : AppColors.border,
          ),
          labelStyle: TextStyle(
            color: active ? AppColors.white : AppColors.textSecondary,
            fontSize: compact ? 9 : 10,
            fontWeight: FontWeight.w700,
          ),
        );
      }).toList(),
    );
  }
}

class _EmptyCreations extends StatelessWidget {
  const _EmptyCreations();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.library_music_outlined,
            color: AppColors.textSecondary,
            size: 34,
          ),
          SizedBox(height: 10),
          Text(
            'Create your first arrangement',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'It will be saved automatically for your next practice.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
        ],
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          color: AppColors.textSecondary,
          size: 16,
        ),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'Music projects and audio previews are generated privately on this device. Project settings are included in your HS MUSIC backup.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
        ),
      ],
    );
  }
}

class _InputLabel extends StatelessWidget {
  const _InputLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 8,
        fontWeight: FontWeight.w900,
        letterSpacing: 1,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 8,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectTag extends StatelessWidget {
  const _ProjectTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 7,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _CreatorBackground extends StatelessWidget {
  const _CreatorBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF120405), AppColors.black, Color(0xFF020202)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Align(
        alignment: const Alignment(1.15, -0.9),
        child: Container(
          width: 250,
          height: 250,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primaryRed.withValues(alpha: 0.06),
          ),
        ),
      ),
    );
  }
}

IconData _instrumentIcon(MusicInstrument instrument) {
  return switch (instrument) {
    MusicInstrument.acousticGuitar => Icons.music_note_rounded,
    MusicInstrument.grandPiano => Icons.piano_rounded,
    MusicInstrument.electricGuitar => Icons.electric_bolt_rounded,
    MusicInstrument.bassGuitar => Icons.graphic_eq_rounded,
    MusicInstrument.flute => Icons.air_rounded,
    MusicInstrument.violin => Icons.queue_music_rounded,
    MusicInstrument.tablaTanpura => Icons.album_rounded,
    MusicInstrument.loFiKeys => Icons.headphones_rounded,
    MusicInstrument.indianFusion => Icons.multitrack_audio_rounded,
  };
}
