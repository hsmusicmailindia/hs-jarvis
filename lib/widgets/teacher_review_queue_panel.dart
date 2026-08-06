import 'package:flutter/material.dart';

import '../app.dart';
import '../models/teacher_review.dart';
import '../services/teacher_review_service.dart';
import '../theme/app_theme.dart';

class TeacherReviewQueuePanel extends StatelessWidget {
  const TeacherReviewQueuePanel({required this.onMessage, super.key});

  final void Function(String text, bool success) onMessage;

  Future<void> _openReview(
    BuildContext context,
    TeacherReviewService service,
    TeacherReviewSubmission submission,
  ) async {
    final result = await showModalBottomSheet<TeacherReviewActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _TeacherReviewEditor(service: service, submission: submission),
    );
    if (result != null) onMessage(result.message, result.success);
  }

  @override
  Widget build(BuildContext context) {
    final service = TeacherReviewScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: _QueueTitle(
                title: 'Teacher review queue',
                subtitle: 'Rate practice and publish clear mentor feedback',
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.primaryRed.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${service.pendingCount} PENDING',
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        if (service.pending.isEmpty)
          const _QueueEmpty(
            icon: Icons.task_alt_rounded,
            title: 'No pending student review',
            subtitle: 'New student session submissions will appear here.',
          )
        else
          ...service.pending.map(
            (submission) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _QueueCard(
                submission: submission,
                pending: true,
                onReview: () => _openReview(context, service, submission),
              ),
            ),
          ),
        if (service.reviewed.isNotEmpty) ...[
          const SizedBox(height: 22),
          const _QueueTitle(
            title: 'Published feedback',
            subtitle: 'Recently completed mentor reviews',
          ),
          const SizedBox(height: 12),
          ...service.reviewed
              .take(10)
              .map(
                (submission) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _QueueCard(
                    submission: submission,
                    pending: false,
                    onReview: () => _openReview(context, service, submission),
                  ),
                ),
              ),
        ],
        const SizedBox(height: 14),
        const _PrivacyNotice(),
      ],
    );
  }
}

class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.submission,
    required this.pending,
    required this.onReview,
  });

  final TeacherReviewSubmission submission;
  final bool pending;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return _QueuePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 47,
                height: 47,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  _initials(submission.studentName),
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 13,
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
                      submission.studentName,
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
                      '${submission.course} • ${submission.branch}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      submission.sessionTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    pending
                        ? 'AI ${submission.coachScore}'
                        : '${submission.teacherAverage.toStringAsFixed(1)} / 5',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    pending ? 'AI SCORE' : 'TEACHER RATING',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 6,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (submission.studentNote.isNotEmpty) ...[
            const SizedBox(height: 13),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                'Student note • ${submission.studentNote}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                  height: 1.4,
                ),
              ),
            ),
          ],
          if (!pending && submission.teacherFeedback.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              submission.teacherFeedback,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 9,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${submission.moduleName} • ${submission.formattedDuration}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: onReview,
                icon: Icon(
                  pending
                      ? Icons.rate_review_rounded
                      : Icons.visibility_rounded,
                  size: 16,
                ),
                label: Text(
                  pending ? 'Review' : 'View',
                  style: const TextStyle(fontSize: 9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeacherReviewEditor extends StatefulWidget {
  const _TeacherReviewEditor({required this.service, required this.submission});

  final TeacherReviewService service;
  final TeacherReviewSubmission submission;

  @override
  State<_TeacherReviewEditor> createState() => _TeacherReviewEditorState();
}

class _TeacherReviewEditorState extends State<_TeacherReviewEditor> {
  late int _sur;
  late int _timing;
  late int _expression;
  late int _consistency;
  late final TextEditingController _feedback;
  late final TextEditingController _focus;
  bool _saving = false;

  bool get _readOnly => widget.submission.isReviewed;

  @override
  void initState() {
    super.initState();
    final item = widget.submission;
    _sur = item.isReviewed ? item.surRating : 3;
    _timing = item.isReviewed ? item.timingRating : 3;
    _expression = item.isReviewed ? item.expressionRating : 3;
    _consistency = item.isReviewed ? item.consistencyRating : 3;
    _feedback = TextEditingController(text: item.teacherFeedback);
    _focus = TextEditingController(text: item.nextFocus);
  }

  @override
  void dispose() {
    _feedback.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.saveTeacherReview(
      submissionId: widget.submission.id,
      surRating: _sur,
      timingRating: _timing,
      expressionRating: _expression,
      consistencyRating: _consistency,
      teacherFeedback: _feedback.text,
      nextFocus: _focus.text,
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
    final item = widget.submission;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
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
              _readOnly ? 'Published review' : 'Review student practice',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              '${item.studentName} • ${item.sessionTitle}',
              style: const TextStyle(
                color: AppColors.brightRed,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            _SessionMetrics(submission: item),
            if (item.studentNote.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Student note: ${item.studentNote}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 20),
            const _SheetLabel('TEACHER RATINGS'),
            const SizedBox(height: 10),
            _RatingControl(
              label: 'Sur accuracy',
              value: _sur,
              enabled: !_readOnly,
              onChanged: (value) => setState(() => _sur = value),
            ),
            const SizedBox(height: 8),
            _RatingControl(
              label: 'Timing',
              value: _timing,
              enabled: !_readOnly,
              onChanged: (value) => setState(() => _timing = value),
            ),
            const SizedBox(height: 8),
            _RatingControl(
              label: 'Expression',
              value: _expression,
              enabled: !_readOnly,
              onChanged: (value) => setState(() => _expression = value),
            ),
            const SizedBox(height: 8),
            _RatingControl(
              label: 'Consistency',
              value: _consistency,
              enabled: !_readOnly,
              onChanged: (value) => setState(() => _consistency = value),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _feedback,
              readOnly: _readOnly,
              maxLength: 300,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Teacher feedback',
                hintText: 'What was strong and what should improve?',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _focus,
              readOnly: _readOnly,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Next practice focus',
                hintText: 'Example: Slow alankar at 70 BPM',
              ),
            ),
            const SizedBox(height: 16),
            if (_readOnly)
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Close'),
              )
            else
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.publish_rounded),
                label: Text(_saving ? 'Publishing…' : 'Publish review'),
              ),
          ],
        ),
      ),
    );
  }
}

class _SessionMetrics extends StatelessWidget {
  const _SessionMetrics({required this.submission});

  final TeacherReviewSubmission submission;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Metric(value: '${submission.coachScore}', label: 'AI SCORE'),
        const SizedBox(width: 8),
        _Metric(value: submission.formattedDuration, label: 'DURATION'),
        const SizedBox(width: 8),
        _Metric(value: submission.moduleName, label: 'MODULE'),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 6,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingControl extends StatelessWidget {
  const _RatingControl({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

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
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            onPressed: enabled && value > 1 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          const Icon(Icons.star_rounded, color: Colors.amber, size: 17),
          SizedBox(
            width: 27,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          IconButton(
            onPressed: enabled && value < 5 ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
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
        letterSpacing: 1.1,
      ),
    );
  }
}

class _QueueTitle extends StatelessWidget {
  const _QueueTitle({required this.title, required this.subtitle});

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
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _QueueEmpty extends StatelessWidget {
  const _QueueEmpty({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _QueuePanel(
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppColors.textSecondary),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.shield_outlined, color: AppColors.brightRed, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Review data stores the student display name and session metrics only. Phone, email and audio files are not included.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 9,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QueuePanel extends StatelessWidget {
  const _QueuePanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'HS';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
