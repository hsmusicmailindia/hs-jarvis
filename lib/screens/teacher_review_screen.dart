import 'package:flutter/material.dart';

import '../app.dart';
import '../models/session_record.dart';
import '../models/student_profile.dart';
import '../models/teacher_review.dart';
import '../services/session_history_service.dart';
import '../services/teacher_review_service.dart';
import '../theme/app_theme.dart';
import 'student_account_screen.dart';

class TeacherReviewScreen extends StatefulWidget {
  const TeacherReviewScreen({super.key});

  @override
  State<TeacherReviewScreen> createState() => _TeacherReviewScreenState();
}

class _TeacherReviewScreenState extends State<TeacherReviewScreen> {
  int _tab = 0;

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

  Future<void> _submit(
    TeacherReviewService service,
    SessionRecord session,
  ) async {
    final profile = StudentAuthScope.of(context).profile;
    final result = await showModalBottomSheet<TeacherReviewActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _SubmitSheet(service: service, session: session, profile: profile),
    );
    if (!mounted || result == null) return;
    _message(result.message, result.success);
    if (result.success) setState(() => _tab = 0);
  }

  @override
  Widget build(BuildContext context) {
    final service = TeacherReviewScope.of(context);
    final profile = StudentAuthScope.of(context).profile;
    final sessions = SessionHistoryService.instance.sessions;

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _ReviewBackground()),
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
                    const _ReviewHeader(),
                    const SizedBox(height: 20),
                    _ReviewHero(service: service),
                    const SizedBox(height: 16),
                    _ReviewTabs(
                      selected: _tab,
                      onSelected: (value) => setState(() => _tab = value),
                    ),
                    const SizedBox(height: 22),
                    if (profile == null) ...[
                      _AccountNotice(
                        onOpen: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const StudentAccountScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_tab == 0)
                      _MyReviewsTab(service: service, onMessage: _message)
                    else
                      _SendSessionTab(
                        service: service,
                        sessions: sessions,
                        onSubmit: (session) => _submit(service, session),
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

class _ReviewHeader extends StatelessWidget {
  const _ReviewHeader();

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
                'PHASE 4.5 • MENTOR FEEDBACK',
                style: TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Teacher Review',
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
          child: const Icon(
            Icons.rate_review_rounded,
            color: AppColors.brightRed,
          ),
        ),
      ],
    );
  }
}

class _ReviewHero extends StatelessWidget {
  const _ReviewHero({required this.service});

  final TeacherReviewService service;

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
          const Row(
            children: [
              Icon(Icons.connect_without_contact_rounded, color: Colors.white),
              SizedBox(width: 9),
              Text(
                'HS MENTOR CONNECT',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Text(
            'Practice. Submit.\nImprove with your teacher.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              height: 1.05,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeroMetric(value: '${service.pendingCount}', label: 'PENDING'),
              const SizedBox(width: 8),
              _HeroMetric(value: '${service.reviewedCount}', label: 'REVIEWED'),
              const SizedBox(width: 8),
              _HeroMetric(
                value: service.reviewedCount == 0
                    ? '—'
                    : service.averageTeacherRating.toStringAsFixed(1),
                label: 'AVG / 5',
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
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.white.withValues(alpha: 0.20)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFFFD4D7),
                fontSize: 7,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewTabs extends StatelessWidget {
  const _ReviewTabs({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TabButton(
            active: selected == 0,
            icon: Icons.mark_chat_read_rounded,
            label: 'My reviews',
            onTap: () => onSelected(0),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _TabButton(
            active: selected == 1,
            icon: Icons.upload_file_rounded,
            label: 'Send session',
            onTap: () => onSelected(1),
          ),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.active,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool active;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryRed : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? AppColors.primaryRed : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: active ? AppColors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: active ? AppColors.white : AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountNotice extends StatelessWidget {
  const _AccountNotice({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          const Icon(
            Icons.person_add_alt_1_rounded,
            color: AppColors.brightRed,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Create a student profile so your teacher sees your correct name, course and branch.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ),
          TextButton(onPressed: onOpen, child: const Text('Open')),
        ],
      ),
    );
  }
}

class _MyReviewsTab extends StatelessWidget {
  const _MyReviewsTab({required this.service, required this.onMessage});

  final TeacherReviewService service;
  final void Function(String text, bool success) onMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'My mentor feedback',
          subtitle: 'Track pending sessions and completed teacher reviews',
        ),
        const SizedBox(height: 14),
        if (service.submissions.isEmpty)
          const _EmptyCard(
            icon: Icons.forum_outlined,
            title: 'No teacher review yet',
            subtitle: 'Send a completed practice session to begin.',
          )
        else
          ...service.submissions.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: _SubmissionCard(
                submission: item,
                onWithdraw: item.isReviewed
                    ? null
                    : () async {
                        final result = await service.withdraw(item.id);
                        onMessage(result.message, result.success);
                      },
              ),
            ),
          ),
      ],
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({required this.submission, this.onWithdraw});

  final TeacherReviewSubmission submission;
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  submission.isReviewed
                      ? Icons.verified_rounded
                      : Icons.hourglass_top_rounded,
                  color: AppColors.brightRed,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      submission.sessionTitle,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${submission.moduleName} • ${submission.formattedDuration} • AI ${submission.coachScore}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(reviewed: submission.isReviewed),
            ],
          ),
          if (submission.studentNote.isNotEmpty) ...[
            const SizedBox(height: 13),
            Text(
              'Your note: ${submission.studentNote}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 9,
                height: 1.45,
              ),
            ),
          ],
          if (submission.isReviewed) ...[
            const SizedBox(height: 16),
            _RatingGrid(submission: submission),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primaryRed.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.primaryRed.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TEACHER FEEDBACK',
                    style: TextStyle(
                      color: AppColors.brightRed,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    submission.teacherFeedback,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 11,
                      height: 1.45,
                    ),
                  ),
                  if (submission.nextFocus.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Next focus • ${submission.nextFocus}',
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Your teacher can now review this session.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 9,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onWithdraw,
                  child: const Text('Withdraw'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RatingGrid extends StatelessWidget {
  const _RatingGrid({required this.submission});

  final TeacherReviewSubmission submission;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 2.6,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _RatingItem(label: 'Sur', value: submission.surRating),
        _RatingItem(label: 'Timing', value: submission.timingRating),
        _RatingItem(label: 'Expression', value: submission.expressionRating),
        _RatingItem(label: 'Consistency', value: submission.consistencyRating),
      ],
    );
  }
}

class _RatingItem extends StatelessWidget {
  const _RatingItem({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 8,
              ),
            ),
          ),
          const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
          const SizedBox(width: 3),
          Text(
            '$value',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.reviewed});

  final bool reviewed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: reviewed
            ? const Color(0xFF183D29)
            : AppColors.primaryRed.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        reviewed ? 'REVIEWED' : 'PENDING',
        style: TextStyle(
          color: reviewed ? const Color(0xFF73E6A2) : AppColors.brightRed,
          fontSize: 7,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _SendSessionTab extends StatelessWidget {
  const _SendSessionTab({
    required this.service,
    required this.sessions,
    required this.onSubmit,
  });

  final TeacherReviewService service;
  final List<SessionRecord> sessions;
  final ValueChanged<SessionRecord> onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Choose a practice session',
          subtitle: 'Send AI session results to your HS MUSIC teacher',
        ),
        const SizedBox(height: 14),
        if (sessions.isEmpty)
          const _EmptyCard(
            icon: Icons.graphic_eq_rounded,
            title: 'No completed session yet',
            subtitle:
                'Complete Vocal AI, Guitar, Piano or Rhythm practice first.',
          )
        else
          ...sessions.take(12).map((session) {
            final sent = service.hasSubmissionFor(session.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SessionChoice(
                session: session,
                sent: sent,
                onSend: sent ? null : () => onSubmit(session),
              ),
            );
          }),
      ],
    );
  }
}

class _SessionChoice extends StatelessWidget {
  const _SessionChoice({
    required this.session,
    required this.sent,
    required this.onSend,
  });

  final SessionRecord session;
  final bool sent;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Container(
            width: 47,
            height: 47,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.graphic_eq_rounded,
              color: AppColors.brightRed,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${session.moduleName} • ${session.formattedDuration} • Score ${session.coachScore}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          sent
              ? const Icon(Icons.check_circle_rounded, color: Color(0xFF73E6A2))
              : FilledButton.tonal(
                  onPressed: onSend,
                  child: const Text('Send', style: TextStyle(fontSize: 9)),
                ),
        ],
      ),
    );
  }
}

class _SubmitSheet extends StatefulWidget {
  const _SubmitSheet({
    required this.service,
    required this.session,
    required this.profile,
  });

  final TeacherReviewService service;
  final SessionRecord session;
  final StudentProfile? profile;

  @override
  State<_SubmitSheet> createState() => _SubmitSheetState();
}

class _SubmitSheetState extends State<_SubmitSheet> {
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final profile = widget.profile;
    final result = await widget.service.submitSession(
      session: widget.session,
      studentName: profile?.fullName ?? 'HS MUSIC Student',
      course: profile?.course ?? 'Singing',
      branch: profile?.branch ?? 'Preetam Nagar',
      studentNote: _note.text,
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
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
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
            const Text(
              'Send for teacher review',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.session.title} • AI score ${widget.session.coachScore}',
              style: const TextStyle(color: AppColors.brightRed, fontSize: 10),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _note,
              maxLength: 180,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Note for teacher (optional)',
                hintText: 'Example: Please check my high notes and timing.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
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
                  : const Icon(Icons.send_rounded),
              label: Text(_saving ? 'Sending…' : 'Send session'),
            ),
          ],
        ),
      ),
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

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _Panel(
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

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _ReviewBackground extends StatelessWidget {
  const _ReviewBackground();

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
      child: CustomPaint(painter: _ReviewGlowPainter()),
    );
  }
}

class _ReviewGlowPainter extends CustomPainter {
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
