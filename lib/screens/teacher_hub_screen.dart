import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../models/teacher_hub.dart';
import '../services/teacher_hub_service.dart';
import '../theme/app_theme.dart';
import '../widgets/teacher_review_queue_panel.dart';

class TeacherHubScreen extends StatefulWidget {
  const TeacherHubScreen({super.key});

  @override
  State<TeacherHubScreen> createState() => _TeacherHubScreenState();
}

class _TeacherHubScreenState extends State<TeacherHubScreen> {
  int _tab = 0;

  Future<void> _editProfile(TeacherHubService service) async {
    final result = await showModalBottomSheet<TeacherHubActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TeacherProfileSheet(service: service),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
  }

  Future<void> _addBatch(TeacherHubService service) async {
    final result = await showModalBottomSheet<TeacherHubActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BatchEditorSheet(service: service),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
  }

  Future<void> _addLesson(TeacherHubService service) async {
    if (service.batches.isEmpty) {
      _message('Create a teaching batch first.', false);
      return;
    }
    final result = await showModalBottomSheet<TeacherHubActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LessonEditorSheet(service: service),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
  }

  void _message(String text, bool success) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          backgroundColor: success ? AppColors.surfaceLight : AppColors.darkRed,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final service = TeacherHubScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _TeacherBackground()),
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
                    44,
                  ),
                  children: [
                    const _TeacherHeader(),
                    const SizedBox(height: 20),
                    _TeacherHero(
                      service: service,
                      onEdit: () => _editProfile(service),
                    ),
                    const SizedBox(height: 16),
                    _TeacherTabs(
                      selected: _tab,
                      onSelected: (value) => setState(() => _tab = value),
                    ),
                    const SizedBox(height: 22),
                    if (_tab == 0)
                      _OverviewTab(service: service)
                    else if (_tab == 1)
                      _BatchesTab(
                        service: service,
                        onAdd: () => _addBatch(service),
                      )
                    else if (_tab == 2)
                      _PlannerTab(
                        service: service,
                        onAdd: () => _addLesson(service),
                      )
                    else if (_tab == 3)
                      _AttendanceTab(
                        key: ValueKey(
                          service.batches
                              .where((batch) => batch.active)
                              .map((batch) => batch.id)
                              .join('|'),
                        ),
                        service: service,
                        onMessage: _message,
                      )
                    else
                      TeacherReviewQueuePanel(onMessage: _message),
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

class _TeacherHeader extends StatelessWidget {
  const _TeacherHeader();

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
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PHASE 4.5 • FACULTY + REVIEWS',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'HS Teacher Hub',
                style: TextStyle(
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
          child: const Icon(Icons.school_rounded, color: AppColors.brightRed),
        ),
      ],
    );
  }
}

class _TeacherHero extends StatelessWidget {
  const _TeacherHero({required this.service, required this.onEdit});

  final TeacherHubService service;
  final VoidCallback onEdit;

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
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.25),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 65,
                height: 65,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.42),
                  ),
                ),
                child: Text(
                  service.initials,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${service.profile.specialization} Faculty • ${service.profile.branch}',
                      style: const TextStyle(
                        color: Color(0xFFFFD4D7),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Edit teacher profile',
                onPressed: onEdit,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.white.withValues(alpha: 0.17),
                  foregroundColor: AppColors.white,
                ),
                icon: const Icon(Icons.edit_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            service.profile.bio.trim().isEmpty
                ? 'Organise batches, lessons and attendance in one private faculty workspace.'
                : service.profile.bio.trim(),
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 11,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeroMetric(
                  value: '${service.activeBatchCount}',
                  label: 'ACTIVE BATCHES',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroMetric(
                  value: '${service.todayBatches.length}',
                  label: 'TODAY',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroMetric(
                  value: '${service.profileCompleteness}%',
                  label: 'SETUP',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFFFD4D7),
              fontSize: 6,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _TeacherTabs extends StatelessWidget {
  const _TeacherTabs({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    (Icons.dashboard_rounded, 'Overview'),
    (Icons.groups_rounded, 'Batches'),
    (Icons.event_note_rounded, 'Planner'),
    (Icons.fact_check_rounded, 'Attendance'),
    (Icons.rate_review_rounded, 'Reviews'),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final active = selected == index;
          return Padding(
            padding: EdgeInsets.only(right: index == _tabs.length - 1 ? 0 : 8),
            child: ChoiceChip(
              selected: active,
              onSelected: (_) => onSelected(index),
              avatar: Icon(
                _tabs[index].$1,
                size: 16,
                color: active ? AppColors.white : AppColors.textSecondary,
              ),
              label: Text(_tabs[index].$2),
              labelStyle: TextStyle(
                color: active ? AppColors.white : AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
              selectedColor: AppColors.primaryRed,
              backgroundColor: AppColors.surface,
              side: BorderSide(
                color: active ? AppColors.primaryRed : AppColors.border,
              ),
              showCheckmark: false,
            ),
          );
        }),
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.service});

  final TeacherHubService service;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Faculty overview',
          subtitle: 'Today’s schedule and teaching progress',
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.45,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _OverviewMetric(
              icon: Icons.people_alt_rounded,
              value: '${service.totalStudentSeats}',
              label: 'Batch seats',
            ),
            _OverviewMetric(
              icon: Icons.pending_actions_rounded,
              value: '${service.pendingLessonCount}',
              label: 'Pending lessons',
            ),
            _OverviewMetric(
              icon: Icons.task_alt_rounded,
              value: '${service.completedLessonCount}',
              label: 'Completed plans',
            ),
            _OverviewMetric(
              icon: Icons.percent_rounded,
              value: '${service.averageAttendance.round()}%',
              label: 'Avg attendance',
            ),
          ],
        ),
        const SizedBox(height: 24),
        const _SectionTitle(
          title: 'Today’s batches',
          subtitle: 'Classes scheduled for the current day',
        ),
        const SizedBox(height: 12),
        if (service.todayBatches.isEmpty)
          const _EmptyCard(
            icon: Icons.event_available_rounded,
            title: 'No batch scheduled today',
            subtitle: 'Add a batch and choose its weekly class days.',
          )
        else
          ...service.todayBatches.map(
            (batch) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _BatchTile(batch: batch, showToggle: false),
            ),
          ),
        const SizedBox(height: 15),
        const _FacultyPrivacyNotice(),
      ],
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: AppColors.brightRed, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BatchesTab extends StatelessWidget {
  const _BatchesTab({required this.service, required this.onAdd});

  final TeacherHubService service;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TitleWithAction(
          title: 'Teaching batches',
          subtitle: 'Course, branch, schedule and batch strength',
          actionLabel: 'Add batch',
          icon: Icons.add_rounded,
          onPressed: onAdd,
        ),
        const SizedBox(height: 14),
        if (service.batches.isEmpty)
          _EmptyCard(
            icon: Icons.groups_rounded,
            title: 'No teaching batch yet',
            subtitle: 'Create your first batch to start planning lessons.',
            actionLabel: 'Create batch',
            onAction: onAdd,
          )
        else
          ...service.batches.map(
            (batch) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BatchTile(
                batch: batch,
                showToggle: true,
                onToggle: () => unawaited(service.toggleBatchActive(batch.id)),
              ),
            ),
          ),
      ],
    );
  }
}

class _BatchTile extends StatelessWidget {
  const _BatchTile({
    required this.batch,
    required this.showToggle,
    this.onToggle,
  });

  final TeacherBatch batch;
  final bool showToggle;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: batch.active
                  ? AppColors.primaryRed.withValues(alpha: 0.14)
                  : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              _courseIcon(batch.course),
              color: batch.active
                  ? AppColors.brightRed
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        batch.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: batch.active
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '${batch.studentCount} students',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  '${batch.course} • ${batch.branch}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${batch.daysLabel} • ${batch.timeLabel} • ${batch.durationMinutes} min',
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (showToggle)
            Switch.adaptive(
              value: batch.active,
              onChanged: (_) => onToggle?.call(),
              activeTrackColor: AppColors.primaryRed,
            ),
        ],
      ),
    );
  }
}

class _PlannerTab extends StatelessWidget {
  const _PlannerTab({required this.service, required this.onAdd});

  final TeacherHubService service;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TitleWithAction(
          title: 'Lesson planner',
          subtitle: 'Plan focus, duration and completion for every batch',
          actionLabel: 'Add lesson',
          icon: Icons.add_task_rounded,
          onPressed: onAdd,
        ),
        const SizedBox(height: 14),
        if (service.lessonPlans.isEmpty)
          _EmptyCard(
            icon: Icons.event_note_rounded,
            title: 'No lesson plan yet',
            subtitle: 'Add a focused lesson after creating a batch.',
            actionLabel: 'Add lesson',
            onAction: onAdd,
          )
        else
          ...service.lessonPlans.map(
            (plan) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _LessonTile(
                plan: plan,
                batchName: service.batchName(plan.batchId),
                onToggle: () =>
                    unawaited(service.toggleLessonComplete(plan.id)),
              ),
            ),
          ),
      ],
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.plan,
    required this.batchName,
    required this.onToggle,
  });

  final TeacherLessonPlan plan;
  final String batchName;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: plan.completed
                    ? AppColors.primaryRed
                    : AppColors.surfaceLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                plan.completed ? Icons.check_rounded : Icons.schedule_rounded,
                color: plan.completed
                    ? AppColors.white
                    : AppColors.textSecondary,
                size: 19,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.title,
                  style: TextStyle(
                    color: plan.completed
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    decoration: plan.completed
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$batchName • ${plan.durationMinutes} min • ${_dateLabel(plan.dueDate)}',
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (plan.focus.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    plan.focus,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 9,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceTab extends StatefulWidget {
  const _AttendanceTab({
    required this.service,
    required this.onMessage,
    super.key,
  });

  final TeacherHubService service;
  final void Function(String text, bool success) onMessage;

  @override
  State<_AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<_AttendanceTab> {
  String? _batchId;
  int _present = 0;

  @override
  void initState() {
    super.initState();
    final batch = _batch;
    if (batch != null) {
      _batchId = batch.id;
      _present = batch.studentCount;
    }
  }

  TeacherBatch? get _batch {
    final active = widget.service.batches.where((batch) => batch.active);
    if (active.isEmpty) return null;
    final id = _batchId;
    if (id == null) return active.first;
    for (final batch in active) {
      if (batch.id == id) return batch;
    }
    return active.first;
  }

  void _selectBatch(String? id) {
    if (id == null) return;
    final batch = widget.service.batches.firstWhere((item) => item.id == id);
    setState(() {
      _batchId = id;
      _present = batch.studentCount;
    });
  }

  Future<void> _save() async {
    final batch = _batch;
    if (batch == null) return;
    final total = batch.studentCount <= 0 ? 1 : batch.studentCount;
    final result = await widget.service.recordAttendance(
      batchId: batch.id,
      presentCount: _present.clamp(0, total).toInt(),
      totalCount: total,
    );
    widget.onMessage(result.message, result.success);
  }

  @override
  Widget build(BuildContext context) {
    final batch = _batch;
    if (batch == null) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(
            title: 'Attendance register',
            subtitle: 'Save aggregate attendance without student identities',
          ),
          SizedBox(height: 14),
          _EmptyCard(
            icon: Icons.fact_check_rounded,
            title: 'No active batch available',
            subtitle: 'Create or activate a batch before saving attendance.',
          ),
        ],
      );
    }
    final total = batch.studentCount <= 0 ? 1 : batch.studentCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Attendance register',
          subtitle: 'Only aggregate counts are stored—no student identities',
        ),
        const SizedBox(height: 14),
        _Panel(
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                value: batch.id,
                dropdownColor: AppColors.surfaceLight,
                decoration: const InputDecoration(
                  labelText: 'Select batch',
                  prefixIcon: Icon(Icons.groups_rounded),
                ),
                items: widget.service.batches
                    .where((item) => item.active)
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.id,
                        child: Text(item.name),
                      ),
                    )
                    .toList(),
                onChanged: _selectBatch,
              ),
              const SizedBox(height: 25),
              const Text(
                'PRESENT TODAY',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: _present > 0
                        ? () => setState(() => _present--)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 100,
                    child: Text(
                      '$_present / $total',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: _present < total
                        ? () => setState(() => _present++)
                        : null,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primaryRed,
                    ),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                icon: const Icon(Icons.save_rounded),
                label: const Text('Save attendance'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'Recent records',
          subtitle: 'Latest saved attendance by batch',
        ),
        const SizedBox(height: 12),
        if (widget.service.attendanceRecords.isEmpty)
          const _EmptyCard(
            icon: Icons.history_rounded,
            title: 'No attendance saved',
            subtitle: 'Your latest attendance records will appear here.',
          )
        else
          ...widget.service.attendanceRecords
              .take(8)
              .map(
                (record) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: _Panel(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircularProgressIndicator(
                          value: record.percentage / 100,
                          strokeWidth: 6,
                          backgroundColor: AppColors.surfaceLight,
                          color: AppColors.primaryRed,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.service.batchName(record.batchId),
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_dateLabel(record.date)} • ${record.presentCount}/${record.totalCount} present',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 8,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${record.percentage.round()}%',
                          style: const TextStyle(
                            color: AppColors.brightRed,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ],
    );
  }
}

class _TeacherProfileSheet extends StatefulWidget {
  const _TeacherProfileSheet({required this.service});

  final TeacherHubService service;

  @override
  State<_TeacherProfileSheet> createState() => _TeacherProfileSheetState();
}

class _TeacherProfileSheetState extends State<_TeacherProfileSheet> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late String _specialization;
  late String _branch;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.service.profile;
    _name = TextEditingController(text: profile.teacherName);
    _bio = TextEditingController(text: profile.bio);
    _specialization = profile.specialization;
    _branch = profile.branch;
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.updateProfile(
      teacherName: _name.text,
      specialization: _specialization,
      branch: _branch,
      bio: _bio.text,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Teacher profile',
      children: [
        TextField(
          controller: _name,
          maxLength: 50,
          decoration: const InputDecoration(
            labelText: 'Teacher name',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _specialization,
          decoration: const InputDecoration(
            labelText: 'Specialization',
            prefixIcon: Icon(Icons.music_note_rounded),
          ),
          items: teacherCourseOptions
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _specialization = value);
          },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          value: _branch,
          decoration: const InputDecoration(
            labelText: 'Primary branch',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          items: teacherBranchOptions
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _branch = value);
          },
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _bio,
          maxLength: 180,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Teaching bio',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 16),
        _SaveButton(
          saving: _saving,
          label: 'Save teacher profile',
          onPressed: _save,
        ),
      ],
    );
  }
}

class _BatchEditorSheet extends StatefulWidget {
  const _BatchEditorSheet({required this.service});

  final TeacherHubService service;

  @override
  State<_BatchEditorSheet> createState() => _BatchEditorSheetState();
}

class _BatchEditorSheetState extends State<_BatchEditorSheet> {
  final _name = TextEditingController();
  String _course = 'Singing';
  String _branch = 'Preetam Nagar';
  final Set<int> _days = {2, 4, 6};
  TimeOfDay _time = const TimeOfDay(hour: 17, minute: 0);
  int _duration = 60;
  int _students = 6;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _selectTime() async {
    final value = await showTimePicker(context: context, initialTime: _time);
    if (value != null && mounted) setState(() => _time = value);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.createBatch(
      name: _name.text,
      course: _course,
      branch: _branch,
      weekdays: _days.toList(),
      startMinutes: _time.hour * 60 + _time.minute,
      durationMinutes: _duration,
      studentCount: _students,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Add teaching batch',
      children: [
        TextField(
          controller: _name,
          maxLength: 50,
          decoration: const InputDecoration(
            labelText: 'Batch name',
            hintText: 'Example: Beginners Singing 5 PM',
            prefixIcon: Icon(Icons.groups_outlined),
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _course,
          decoration: const InputDecoration(labelText: 'Course'),
          items: teacherCourseOptions
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _course = value);
          },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          value: _branch,
          decoration: const InputDecoration(labelText: 'Branch'),
          items: teacherBranchOptions
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _branch = value);
          },
        ),
        const SizedBox(height: 18),
        const _SheetLabel('CLASS DAYS'),
        const SizedBox(height: 9),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: List.generate(7, (index) {
            final day = index + 1;
            return FilterChip(
              selected: _days.contains(day),
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _days.add(day);
                  } else {
                    _days.remove(day);
                  }
                });
              },
              label: Text(teacherWeekdayLabels[index]),
            );
          }),
        ),
        const SizedBox(height: 18),
        ListTile(
          onTap: _selectTime,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(
            Icons.schedule_rounded,
            color: AppColors.brightRed,
          ),
          title: const Text(
            'Class time',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          trailing: Text(
            _time.format(context),
            style: const TextStyle(
              color: AppColors.brightRed,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _StepperRow(
          label: 'Duration',
          value: '$_duration min',
          onMinus: _duration > 30
              ? () => setState(() => _duration -= 15)
              : null,
          onPlus: _duration < 180
              ? () => setState(() => _duration += 15)
              : null,
        ),
        const SizedBox(height: 10),
        _StepperRow(
          label: 'Batch strength',
          value: '$_students students',
          onMinus: _students > 0 ? () => setState(() => _students--) : null,
          onPlus: _students < 100 ? () => setState(() => _students++) : null,
        ),
        const SizedBox(height: 18),
        _SaveButton(saving: _saving, label: 'Create batch', onPressed: _save),
      ],
    );
  }
}

class _LessonEditorSheet extends StatefulWidget {
  const _LessonEditorSheet({required this.service});

  final TeacherHubService service;

  @override
  State<_LessonEditorSheet> createState() => _LessonEditorSheetState();
}

class _LessonEditorSheetState extends State<_LessonEditorSheet> {
  final _title = TextEditingController();
  final _focus = TextEditingController();
  late String _batchId;
  int _duration = 60;
  DateTime _dueDate = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _batchId = widget.service.batches.first.id;
  }

  @override
  void dispose() {
    _title.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (value != null && mounted) setState(() => _dueDate = value);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.createLessonPlan(
      batchId: _batchId,
      title: _title.text,
      focus: _focus.text,
      durationMinutes: _duration,
      dueDate: _dueDate,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Add lesson plan',
      children: [
        DropdownButtonFormField<String>(
          value: _batchId,
          decoration: const InputDecoration(
            labelText: 'Teaching batch',
            prefixIcon: Icon(Icons.groups_rounded),
          ),
          items: widget.service.batches
              .map(
                (batch) =>
                    DropdownMenuItem(value: batch.id, child: Text(batch.name)),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _batchId = value);
          },
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _title,
          maxLength: 70,
          decoration: const InputDecoration(
            labelText: 'Lesson title',
            hintText: 'Example: Breath and Sur Control',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _focus,
          maxLength: 180,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Teaching focus / notes',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          onTap: _selectDate,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(
            Icons.calendar_today_rounded,
            color: AppColors.brightRed,
          ),
          title: const Text(
            'Lesson date',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          trailing: Text(
            _dateLabel(_dueDate),
            style: const TextStyle(
              color: AppColors.brightRed,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _StepperRow(
          label: 'Lesson duration',
          value: '$_duration min',
          onMinus: _duration > 15
              ? () => setState(() => _duration -= 15)
              : null,
          onPlus: _duration < 180
              ? () => setState(() => _duration += 15)
              : null,
        ),
        const SizedBox(height: 18),
        _SaveButton(
          saving: _saving,
          label: 'Save lesson plan',
          onPressed: _save,
        ),
      ],
    );
  }
}

class _EditorShell extends StatelessWidget {
  const _EditorShell({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        padding: const EdgeInsets.fromLTRB(20, 13, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    this.onMinus,
    this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onMinus,
            icon: const Icon(Icons.remove_rounded),
          ),
          IconButton.filled(
            onPressed: onPlus,
            style: IconButton.styleFrom(backgroundColor: AppColors.primaryRed),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.saving,
    required this.label,
    required this.onPressed,
  });

  final bool saving;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: saving ? null : onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      icon: saving
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.save_rounded),
      label: Text(saving ? 'Saving…' : label),
    );
  }
}

class _TitleWithAction extends StatelessWidget {
  const _TitleWithAction({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.icon,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _SectionTitle(title: title, subtitle: subtitle),
        ),
        const SizedBox(width: 10),
        FilledButton.tonalIcon(
          onPressed: onPressed,
          icon: Icon(icon, size: 16),
          label: Text(actionLabel, style: const TextStyle(fontSize: 9)),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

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
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 9),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.brightRed),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 15),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(18)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 8,
        fontWeight: FontWeight.w900,
        letterSpacing: 1,
      ),
    );
  }
}

class _FacultyPrivacyNotice extends StatelessWidget {
  const _FacultyPrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.shield_outlined, color: AppColors.textSecondary, size: 17),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'Teacher Hub stores batch counts and plans only. Student names, phone numbers and personal identities are not stored here.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 8,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _TeacherBackground extends StatelessWidget {
  const _TeacherBackground();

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
      child: CustomPaint(painter: _TeacherGlowPainter()),
    );
  }
}

class _TeacherGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              AppColors.primaryRed.withValues(alpha: 0.13),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.84, size.height * 0.07),
              radius: size.width * 0.72,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.07),
      size.width * 0.72,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

IconData _courseIcon(String course) => switch (course) {
  'Guitar' => Icons.music_note_rounded,
  'Piano' => Icons.piano_rounded,
  'Dance' => Icons.directions_run_rounded,
  'Multiple Courses' => Icons.grid_view_rounded,
  _ => Icons.mic_rounded,
};

String _dateLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
