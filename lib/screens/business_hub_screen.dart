import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app.dart';
import '../models/business_hub.dart';
import '../models/parent_hub.dart';
import '../models/student_profile.dart';
import '../models/teacher_hub.dart';
import '../services/business_hub_service.dart';
import '../services/parent_hub_service.dart';
import '../services/teacher_hub_service.dart';
import '../theme/app_theme.dart';
import 'parent_hub_screen.dart';
import 'teacher_hub_screen.dart';

class BusinessHubScreen extends StatefulWidget {
  const BusinessHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<BusinessHubScreen> createState() => _BusinessHubScreenState();
}

class _BusinessHubScreenState extends State<BusinessHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 4).toInt(),
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _message(BusinessActionResult result) {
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

  Future<void> _shareText(String text, String title) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: title));
  }

  Future<void> _addStudent(BusinessHubService service) async {
    final result = await showModalBottomSheet<BusinessActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StudentEditorSheet(service: service),
    );
    if (result != null) _message(result);
  }

  Future<void> _addInvoice(BusinessHubService service) async {
    if (service.students.isEmpty) {
      _message(
        const BusinessActionResult(
          success: false,
          message: 'Add a student before creating an invoice.',
        ),
      );
      return;
    }
    final result = await showModalBottomSheet<BusinessActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InvoiceEditorSheet(service: service),
    );
    if (result != null) _message(result);
  }

  Future<void> _recordPayment(
    BusinessHubService service,
    BusinessInvoice invoice,
  ) async {
    final result = await showModalBottomSheet<BusinessActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PaymentEditorSheet(service: service, invoice: invoice),
    );
    if (result != null) _message(result);
  }

  Future<void> _issueCertificate(BusinessHubService service) async {
    if (service.students.isEmpty) {
      _message(
        const BusinessActionResult(
          success: false,
          message: 'Add a student before issuing a certificate.',
        ),
      );
      return;
    }
    final result = await showModalBottomSheet<BusinessActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CertificateEditorSheet(service: service),
    );
    if (result != null) _message(result);
  }

  @override
  Widget build(BuildContext context) {
    final service = BusinessHubScope.of(context);
    final teacher = TeacherHubScope.of(context);
    final parent = ParentHubScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _BusinessBackground()),
          SafeArea(
            child: Column(
              children: [
                const _BusinessHeader(),
                const SizedBox(height: 10),
                _BusinessHero(service: service),
                const SizedBox(height: 12),
                TabBar(
                  controller: _tabs,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: AppColors.border,
                  indicatorColor: AppColors.brightRed,
                  labelColor: AppColors.textPrimary,
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                  tabs: const [
                    Tab(text: 'Student ERP'),
                    Tab(text: 'Teachers'),
                    Tab(text: 'Parents'),
                    Tab(text: 'Certificates'),
                    Tab(text: 'Payments'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      _StudentsTab(
                        service: service,
                        onAdd: () => _addStudent(service),
                        onShare: _shareText,
                        onMessage: _message,
                      ),
                      _TeachersTab(service: service, teacher: teacher),
                      _ParentsTab(service: service, parent: parent),
                      _CertificatesTab(
                        service: service,
                        onIssue: () => _issueCertificate(service),
                        onShare: _shareText,
                        onMessage: _message,
                      ),
                      _PaymentsTab(
                        service: service,
                        onCreate: () => _addInvoice(service),
                        onPayment: (invoice) =>
                            _recordPayment(service, invoice),
                        onShare: _shareText,
                      ),
                    ],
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

class _BusinessHeader extends StatelessWidget {
  const _BusinessHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 18, 0),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: 'Back',
            onPressed: () => Navigator.maybePop(context),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.white,
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PHASE 8 • OPERATIONS',
                  style: TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'HS MUSIC Business',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: AppColors.primaryRed.withValues(alpha: 0.4),
              ),
            ),
            child: const Text(
              'ERP',
              style: TextStyle(
                color: AppColors.brightRed,
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BusinessHero extends StatelessWidget {
  const _BusinessHero({required this.service});

  final BusinessHubService service;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFFB10A12), Color(0xFF5C0810), Color(0xFF171015)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.business_center_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ONE CONNECTED BUSINESS SYSTEM',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Students to receipts',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    _HeroValue(
                      value: '${service.activeStudentCount}',
                      label: 'ACTIVE',
                    ),
                    _HeroValue(
                      value: '${service.teacherBatchCount}',
                      label: 'BATCHES',
                    ),
                    _HeroValue(
                      value: _money(service.totalOutstanding),
                      label: 'DUE',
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
}

class _HeroValue extends StatelessWidget {
  const _HeroValue({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 6,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentsTab extends StatelessWidget {
  const _StudentsTab({
    required this.service,
    required this.onAdd,
    required this.onShare,
    required this.onMessage,
  });

  final BusinessHubService service;
  final VoidCallback onAdd;
  final Future<void> Function(String text, String title) onShare;
  final ValueChanged<BusinessActionResult> onMessage;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        _SectionHeading(
          eyebrow: 'ADMISSION + STUDENT RECORDS',
          title: 'Student ERP',
          description:
              '${service.activeStudentCount} active • ${service.inactiveStudentCount} hold/inactive',
          actionLabel: 'Add student',
          onAction: onAdd,
        ),
        const SizedBox(height: 14),
        if (service.students.isEmpty)
          _EmptyPanel(
            icon: Icons.person_add_alt_1_rounded,
            title: 'No student records yet',
            text: 'Add the first admission to start ERP records.',
            actionLabel: 'Add student',
            onAction: onAdd,
          )
        else
          for (final student in service.students) ...[
            _StudentCard(
              student: student,
              service: service,
              onShare: onShare,
              onStatus: (status) async =>
                  onMessage(await service.setStudentStatus(student.id, status)),
            ),
            const SizedBox(height: 12),
          ],
        const _InfoPanel(
          icon: Icons.cloud_done_rounded,
          text:
              'Student Account profiles automatically join the ERP roster. Admission records remain available offline.',
        ),
      ],
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({
    required this.student,
    required this.service,
    required this.onShare,
    required this.onStatus,
  });

  final BusinessStudent student;
  final BusinessHubService service;
  final Future<void> Function(String text, String title) onShare;
  final ValueChanged<BusinessStudentStatus> onStatus;

  @override
  Widget build(BuildContext context) {
    final color = switch (student.status) {
      BusinessStudentStatus.active => AppColors.success,
      BusinessStudentStatus.onHold => AppColors.warning,
      BusinessStudentStatus.inactive => AppColors.textSecondary,
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _panelDecoration(border: color.withValues(alpha: 0.35)),
      child: Column(
        children: [
          Row(
            children: [
              _InitialAvatar(name: student.fullName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.fullName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${student.admissionNumber} • ${student.course}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<BusinessStudentStatus>(
                tooltip: 'Change student status',
                onSelected: onStatus,
                color: AppColors.surfaceLight,
                itemBuilder: (_) => BusinessStudentStatus.values
                    .map(
                      (status) => PopupMenuItem(
                        value: status,
                        child: Text(status.label),
                      ),
                    )
                    .toList(),
                child: _StatusChip(text: student.status.label, color: color),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _SmallDetail(
                  icon: Icons.location_on_rounded,
                  text: student.branch,
                ),
              ),
              Expanded(
                child: _SmallDetail(
                  icon: Icons.currency_rupee_rounded,
                  text: '${_money(student.monthlyFee)}/month',
                ),
              ),
              Expanded(
                child: _SmallDetail(
                  icon: Icons.event_rounded,
                  text: 'Due ${student.feeDueDay}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => onShare(
                    service.admissionLetterFor(student),
                    'HS MUSIC Admission Letter',
                  ),
                  icon: const Icon(Icons.description_rounded, size: 16),
                  label: const Text('Admission'),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => onShare(
                    service.idCardFor(student),
                    'HS MUSIC Student ID',
                  ),
                  icon: const Icon(Icons.badge_rounded, size: 16),
                  label: const Text('ID card'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeachersTab extends StatelessWidget {
  const _TeachersTab({required this.service, required this.teacher});

  final BusinessHubService service;
  final TeacherHubService teacher;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        _SectionHeading(
          eyebrow: 'FACULTY OPERATIONS',
          title: 'Teacher Dashboard',
          description: teacher.profile.teacherName.trim().isEmpty
              ? 'Connect a faculty profile and manage teaching operations.'
              : '${teacher.displayName} • ${teacher.profile.specialization}',
          actionLabel: 'Open hub',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const TeacherHubScreen()),
          ),
        ),
        const SizedBox(height: 14),
        _MetricGrid(
          items: [
            _MetricData(
              icon: Icons.groups_rounded,
              value: '${service.teacherBatchCount}',
              label: 'Active batches',
            ),
            _MetricData(
              icon: Icons.person_rounded,
              value: '${service.teacherStudentSeats}',
              label: 'Student seats',
            ),
            _MetricData(
              icon: Icons.assignment_rounded,
              value: '${service.teacherPendingLessons}',
              label: 'Pending plans',
            ),
            _MetricData(
              icon: Icons.fact_check_rounded,
              value: '${service.teacherAttendance.round()}%',
              label: 'Attendance',
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _Subheading(title: 'Active teaching batches'),
        const SizedBox(height: 10),
        if (teacher.batches.where((batch) => batch.active).isEmpty)
          _EmptyPanel(
            icon: Icons.school_rounded,
            title: 'No teaching batch yet',
            text: 'Create batches, lesson plans and attendance in Teacher Hub.',
            actionLabel: 'Open Teacher Hub',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TeacherHubScreen()),
            ),
          )
        else
          for (final batch in teacher.batches.where((item) => item.active)) ...[
            _TeacherBatchCard(batch: batch),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _TeacherBatchCard extends StatelessWidget {
  const _TeacherBatchCard({required this.batch});

  final TeacherBatch batch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _panelDecoration(),
      child: Row(
        children: [
          const _SquareIcon(icon: Icons.school_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  batch.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${batch.course} • ${batch.branch}\n${batch.daysLabel} • ${batch.timeLabel}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          _StatusChip(
            text: '${batch.studentCount} students',
            color: AppColors.brightRed,
          ),
        ],
      ),
    );
  }
}

class _ParentsTab extends StatelessWidget {
  const _ParentsTab({required this.service, required this.parent});

  final BusinessHubService service;
  final ParentHubService parent;

  @override
  Widget build(BuildContext context) {
    final profile = parent.profile;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        _SectionHeading(
          eyebrow: 'FAMILY CONNECTION',
          title: 'Parent Dashboard',
          description: profile == null
              ? 'Create a parent profile for reports, goals and feedback.'
              : '${profile.parentName} • ${profile.relation.label}',
          actionLabel: 'Open hub',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ParentHubScreen()),
          ),
        ),
        const SizedBox(height: 14),
        _MetricGrid(
          items: [
            _MetricData(
              icon: Icons.verified_user_rounded,
              value: service.hasParentProfile ? 'Yes' : 'No',
              label: 'Parent profile',
            ),
            _MetricData(
              icon: Icons.flag_rounded,
              value: '${service.familyGoalCount}',
              label: 'Active goals',
            ),
            _MetricData(
              icon: Icons.rate_review_rounded,
              value: '${service.familyFeedbackCount}',
              label: 'Check-ins',
            ),
            _MetricData(
              icon: Icons.star_rounded,
              value: service.familyRating == 0
                  ? '—'
                  : service.familyRating.toStringAsFixed(1),
              label: 'Family rating',
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _Subheading(title: 'Family support goals'),
        const SizedBox(height: 10),
        if (parent.goals.isEmpty)
          _EmptyPanel(
            icon: Icons.family_restroom_rounded,
            title: 'No family goals yet',
            text:
                'Parent Hub connects weekly progress, support goals and feedback.',
            actionLabel: 'Open Parent Hub',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ParentHubScreen()),
            ),
          )
        else
          for (final goal in parent.goals.take(5)) ...[
            _GoalRow(goal: goal),
            const SizedBox(height: 9),
          ],
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.goal});

  final ParentSupportGoal goal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _panelDecoration(),
      child: Row(
        children: [
          Icon(
            goal.completed
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: goal.completed ? AppColors.success : AppColors.brightRed,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              goal.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            _shortDate(goal.dueDate),
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 8),
          ),
        ],
      ),
    );
  }
}

class _CertificatesTab extends StatelessWidget {
  const _CertificatesTab({
    required this.service,
    required this.onIssue,
    required this.onShare,
    required this.onMessage,
  });

  final BusinessHubService service;
  final VoidCallback onIssue;
  final Future<void> Function(String text, String title) onShare;
  final ValueChanged<BusinessActionResult> onMessage;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        _SectionHeading(
          eyebrow: 'VERIFIED ACHIEVEMENTS',
          title: 'Certificates',
          description:
              '${service.issuedCertificateCount} active verified certificates',
          actionLabel: 'Issue',
          onAction: onIssue,
        ),
        const SizedBox(height: 14),
        if (service.certificates.isEmpty)
          _EmptyPanel(
            icon: Icons.workspace_premium_rounded,
            title: 'No certificate issued',
            text: 'Issue a numbered HS MUSIC certificate to an ERP student.',
            actionLabel: 'Issue certificate',
            onAction: onIssue,
          )
        else
          for (final certificate in service.certificates) ...[
            _CertificateCard(
              certificate: certificate,
              onShare: () => onShare(
                service.certificateText(certificate),
                'HS MUSIC Certificate',
              ),
              onToggle: () async => onMessage(
                await service.toggleCertificateStatus(certificate.id),
              ),
            ),
            const SizedBox(height: 12),
          ],
        const _InfoPanel(
          icon: Icons.security_rounded,
          text:
              'Every certificate has a unique verification number. PDF design and public verification can be extended without changing saved records.',
        ),
      ],
    );
  }
}

class _CertificateCard extends StatelessWidget {
  const _CertificateCard({
    required this.certificate,
    required this.onShare,
    required this.onToggle,
  });

  final BusinessCertificate certificate;
  final VoidCallback onShare;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final issued = certificate.status == BusinessCertificateStatus.issued;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF191919), Color(0xFF101010)],
        ),
        border: Border.all(
          color: issued
              ? AppColors.primaryRed.withValues(alpha: 0.5)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _SquareIcon(icon: Icons.workspace_premium_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      certificate.studentName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      certificate.certificateNumber,
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusChip(
                text: certificate.status.label,
                color: issued ? AppColors.success : AppColors.error,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            certificate.achievement,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${certificate.course} • ${_shortDate(certificate.issuedAt)} • ${certificate.verifiedBy}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onShare,
                  icon: const Icon(Icons.share_rounded, size: 16),
                  label: const Text('Share'),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: OutlinedButton(
                  onPressed: onToggle,
                  child: Text(issued ? 'Revoke' : 'Restore'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentsTab extends StatelessWidget {
  const _PaymentsTab({
    required this.service,
    required this.onCreate,
    required this.onPayment,
    required this.onShare,
  });

  final BusinessHubService service;
  final VoidCallback onCreate;
  final ValueChanged<BusinessInvoice> onPayment;
  final Future<void> Function(String text, String title) onShare;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      children: [
        _SectionHeading(
          eyebrow: 'FEE LEDGER + RECEIPTS',
          title: 'Payments',
          description:
              '${service.invoices.length} invoices • ${service.overdueInvoiceCount} overdue',
          actionLabel: 'New invoice',
          onAction: onCreate,
        ),
        const SizedBox(height: 14),
        _MetricGrid(
          items: [
            _MetricData(
              icon: Icons.receipt_long_rounded,
              value: _money(service.totalBilled),
              label: 'Total billed',
            ),
            _MetricData(
              icon: Icons.payments_rounded,
              value: _money(service.totalCollected),
              label: 'Collected',
            ),
            _MetricData(
              icon: Icons.schedule_rounded,
              value: _money(service.totalOutstanding),
              label: 'Outstanding',
            ),
            _MetricData(
              icon: Icons.warning_amber_rounded,
              value: '${service.overdueInvoiceCount}',
              label: 'Overdue',
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _Subheading(title: 'Invoices'),
        const SizedBox(height: 10),
        if (service.invoices.isEmpty)
          _EmptyPanel(
            icon: Icons.receipt_long_rounded,
            title: 'No invoice created',
            text: 'Create a student fee invoice and record payments safely.',
            actionLabel: 'Create invoice',
            onAction: onCreate,
          )
        else
          for (final invoice in service.invoices) ...[
            _InvoiceCard(
              invoice: invoice,
              service: service,
              onPayment: () => onPayment(invoice),
              onShare: onShare,
            ),
            const SizedBox(height: 12),
          ],
        const _InfoPanel(
          icon: Icons.info_outline_rounded,
          text:
              'This module records institute fees and receipts. It does not charge a bank account or run an online payment gateway.',
        ),
      ],
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({
    required this.invoice,
    required this.service,
    required this.onPayment,
    required this.onShare,
  });

  final BusinessInvoice invoice;
  final BusinessHubService service;
  final VoidCallback onPayment;
  final Future<void> Function(String text, String title) onShare;

  @override
  Widget build(BuildContext context) {
    final student = service.studentById(invoice.studentId);
    final status = service.statusFor(invoice);
    final paid = service.paidAmountFor(invoice);
    final balance = service.balanceFor(invoice);
    final receipts = service.paymentsForInvoice(invoice.id);
    final color = switch (status) {
      BusinessInvoiceStatus.paid => AppColors.success,
      BusinessInvoiceStatus.partial => AppColors.warning,
      BusinessInvoiceStatus.overdue => AppColors.error,
      BusinessInvoiceStatus.due => AppColors.brightRed,
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _panelDecoration(border: color.withValues(alpha: 0.35)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _SquareIcon(icon: Icons.receipt_long_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student?.fullName ?? 'HS MUSIC Student',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${invoice.invoiceNumber} • ${invoice.title}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusChip(text: status.label, color: color),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              _InvoiceValue(label: 'AMOUNT', value: _money(invoice.amount)),
              _InvoiceValue(label: 'PAID', value: _money(paid)),
              _InvoiceValue(label: 'BALANCE', value: _money(balance)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Due ${_shortDate(invoice.dueDate)}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 8),
          ),
          if (receipts.isNotEmpty) ...[
            const SizedBox(height: 9),
            for (final receipt in receipts) ...[
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 15,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '${receipt.receiptNumber} • ${_money(receipt.amount)} • ${receipt.method.label}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Share receipt',
                    onPressed: () => onShare(
                      service.receiptText(receipt),
                      'HS MUSIC Payment Receipt',
                    ),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.share_rounded, size: 16),
                  ),
                ],
              ),
            ],
          ],
          if (balance > 0) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onPayment,
                icon: const Icon(Icons.add_card_rounded, size: 17),
                label: const Text('Record payment'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InvoiceValue extends StatelessWidget {
  const _InvoiceValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 6,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
  });

  final String eyebrow;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: const TextStyle(
                  color: AppColors.brightRed,
                  fontSize: 7,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 4),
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
                description,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        FilledButton(
          onPressed: onAction,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: Text(actionLabel, style: const TextStyle(fontSize: 9)),
        ),
      ],
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.items});

  final List<_MetricData> items;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.65,
      ),
      itemCount: items.length,
      itemBuilder: (_, index) => Container(
        padding: const EdgeInsets.all(14),
        decoration: _panelDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(items[index].icon, color: AppColors.brightRed, size: 19),
            const SizedBox(height: 7),
            Text(
              items[index].value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              items[index].label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricData {
  const _MetricData({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;
}

class _Subheading extends StatelessWidget {
  const _Subheading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: _panelDecoration(),
      child: Column(
        children: [
          Icon(icon, color: AppColors.brightRed, size: 34),
          const SizedBox(height: 11),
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
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryRed.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.brightRed, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 8,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        _initials(name),
        style: const TextStyle(
          color: AppColors.brightRed,
          fontSize: 13,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _SquareIcon extends StatelessWidget {
  const _SquareIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: AppColors.brightRed, size: 21),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 7,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _SmallDetail extends StatelessWidget {
  const _SmallDetail({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.brightRed, size: 13),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 7),
          ),
        ),
      ],
    );
  }
}

class _BusinessBackground extends StatelessWidget {
  const _BusinessBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const ColoredBox(color: AppColors.black),
        Positioned(
          right: -100,
          top: 40,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryRed.withValues(alpha: 0.07),
            ),
          ),
        ),
      ],
    );
  }
}

class _StudentEditorSheet extends StatefulWidget {
  const _StudentEditorSheet({required this.service});

  final BusinessHubService service;

  @override
  State<_StudentEditorSheet> createState() => _StudentEditorSheetState();
}

class _StudentEditorSheetState extends State<_StudentEditorSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _guardian = TextEditingController();
  final _fee = TextEditingController(text: '1500');
  final _note = TextEditingController();
  String _course = StudentProfile.courseOptions.first;
  String _branch = StudentProfile.branchOptions.first;
  int _dueDay = 1;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _guardian.dispose();
    _fee.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.addStudent(
      fullName: _name.text,
      phone: _phone.text,
      guardianName: _guardian.text,
      course: _course,
      branch: _branch,
      monthlyFee: int.tryParse(_fee.text.trim()) ?? -1,
      feeDueDay: _dueDay,
      note: _note.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.success) Navigator.pop(context, result);
    if (!result.success) _sheetMessage(context, result.message);
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'New student admission',
      subtitle: 'Create an ERP record, admission number and student ID.',
      saving: _saving,
      onSave: _save,
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Student full name'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Phone (optional)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _guardian,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Parent/guardian (optional)',
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _course,
          decoration: const InputDecoration(labelText: 'Course'),
          items: StudentProfile.courseOptions
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() => _course = value);
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _branch,
          decoration: const InputDecoration(labelText: 'Branch'),
          items: StudentProfile.branchOptions
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() => _branch = value);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _fee,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Monthly fee (₹)'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: _dueDay,
          decoration: const InputDecoration(labelText: 'Monthly fee due day'),
          items: [1, 5, 8, 10, 15, 20, 25, 28]
              .map(
                (day) => DropdownMenuItem(value: day, child: Text('Day $day')),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _dueDay = value);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          maxLength: 180,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Student note'),
        ),
      ],
    );
  }
}

class _InvoiceEditorSheet extends StatefulWidget {
  const _InvoiceEditorSheet({required this.service});

  final BusinessHubService service;

  @override
  State<_InvoiceEditorSheet> createState() => _InvoiceEditorSheetState();
}

class _InvoiceEditorSheetState extends State<_InvoiceEditorSheet> {
  late String _studentId;
  final _title = TextEditingController(text: 'Monthly Course Fee');
  late final TextEditingController _amount;
  late DateTime _dueDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final student = widget.service.students.first;
    _studentId = student.id;
    _amount = TextEditingController(text: '${student.monthlyFee}');
    final now = DateTime.now();
    _dueDate = DateTime(now.year, now.month, student.feeDueDay);
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _studentChanged(String id) {
    final student = widget.service.studentById(id)!;
    final now = DateTime.now();
    setState(() {
      _studentId = id;
      _amount.text = '${student.monthlyFee}';
      _dueDate = DateTime(now.year, now.month, student.feeDueDay);
    });
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 2),
      initialDate: _dueDate,
    );
    if (value != null && mounted) setState(() => _dueDate = value);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.createInvoice(
      studentId: _studentId,
      title: _title.text,
      billingMonth: DateTime(_dueDate.year, _dueDate.month),
      amount: int.tryParse(_amount.text.trim()) ?? 0,
      dueDate: _dueDate,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.success) Navigator.pop(context, result);
    if (!result.success) _sheetMessage(context, result.message);
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Create fee invoice',
      subtitle: 'Generate a monthly fee ledger entry for one student.',
      saving: _saving,
      onSave: _save,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _studentId,
          decoration: const InputDecoration(labelText: 'Student'),
          items: widget.service.students
              .map(
                (student) => DropdownMenuItem(
                  value: student.id,
                  child: Text(student.fullName),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) _studentChanged(value);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          decoration: const InputDecoration(labelText: 'Invoice title'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Amount (₹)'),
        ),
        const SizedBox(height: 12),
        _DateSelector(label: 'Due date', value: _dueDate, onTap: _pickDate),
      ],
    );
  }
}

class _PaymentEditorSheet extends StatefulWidget {
  const _PaymentEditorSheet({required this.service, required this.invoice});

  final BusinessHubService service;
  final BusinessInvoice invoice;

  @override
  State<_PaymentEditorSheet> createState() => _PaymentEditorSheetState();
}

class _PaymentEditorSheetState extends State<_PaymentEditorSheet> {
  late final TextEditingController _amount;
  final _reference = TextEditingController();
  BusinessPaymentMethod _method = BusinessPaymentMethod.upi;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
      text: '${widget.service.balanceFor(widget.invoice)}',
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.recordPayment(
      invoiceId: widget.invoice.id,
      amount: int.tryParse(_amount.text.trim()) ?? 0,
      method: _method,
      reference: _reference.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.success) Navigator.pop(context, result);
    if (!result.success) _sheetMessage(context, result.message);
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Record payment',
      subtitle:
          '${widget.invoice.invoiceNumber} • Balance ${_money(widget.service.balanceFor(widget.invoice))}',
      saving: _saving,
      onSave: _save,
      children: [
        TextField(
          controller: _amount,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Amount received (₹)'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<BusinessPaymentMethod>(
          initialValue: _method,
          decoration: const InputDecoration(labelText: 'Payment method'),
          items: BusinessPaymentMethod.values
              .map(
                (method) =>
                    DropdownMenuItem(value: method, child: Text(method.label)),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _method = value);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _reference,
          decoration: const InputDecoration(
            labelText: 'Transaction reference (optional)',
          ),
        ),
      ],
    );
  }
}

class _CertificateEditorSheet extends StatefulWidget {
  const _CertificateEditorSheet({required this.service});

  final BusinessHubService service;

  @override
  State<_CertificateEditorSheet> createState() =>
      _CertificateEditorSheetState();
}

class _CertificateEditorSheetState extends State<_CertificateEditorSheet> {
  late String _studentId;
  late final TextEditingController _course;
  final _achievement = TextEditingController(text: 'Course Completion');
  final _verifiedBy = TextEditingController(text: 'HS MUSIC Academic Team');
  DateTime _issuedAt = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final student = widget.service.students.first;
    _studentId = student.id;
    _course = TextEditingController(text: student.course);
  }

  @override
  void dispose() {
    _course.dispose();
    _achievement.dispose();
    _verifiedBy.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 5),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDate: _issuedAt,
    );
    if (value != null && mounted) setState(() => _issuedAt = value);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.service.issueCertificate(
      studentId: _studentId,
      course: _course.text,
      achievement: _achievement.text,
      verifiedBy: _verifiedBy.text,
      issuedAt: _issuedAt,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.success) Navigator.pop(context, result);
    if (!result.success) _sheetMessage(context, result.message);
  }

  @override
  Widget build(BuildContext context) {
    return _EditorShell(
      title: 'Issue certificate',
      subtitle: 'Create a unique verified HS MUSIC certificate number.',
      saving: _saving,
      onSave: _save,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _studentId,
          decoration: const InputDecoration(labelText: 'Student'),
          items: widget.service.students
              .map(
                (student) => DropdownMenuItem(
                  value: student.id,
                  child: Text(student.fullName),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            final student = widget.service.studentById(value)!;
            setState(() {
              _studentId = value;
              _course.text = student.course;
            });
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _course,
          decoration: const InputDecoration(labelText: 'Course'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _achievement,
          decoration: const InputDecoration(labelText: 'Achievement'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _verifiedBy,
          decoration: const InputDecoration(labelText: 'Verified by'),
        ),
        const SizedBox(height: 12),
        _DateSelector(label: 'Issue date', value: _issuedAt, onTap: _pickDate),
      ],
    );
  }
}

class _EditorShell extends StatelessWidget {
  const _EditorShell({
    required this.title,
    required this.subtitle,
    required this.children,
    required this.saving,
    required this.onSave,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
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
                  fontSize: 9,
                ),
              ),
              const SizedBox(height: 18),
              ...children,
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: saving ? null : onSave,
                  child: Text(saving ? 'Saving…' : 'Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateSelector extends StatelessWidget {
  const _DateSelector({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Row(
          children: [
            Expanded(child: Text(_shortDate(value))),
            const Icon(Icons.calendar_month_rounded, size: 19),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _panelDecoration({Color border = AppColors.border}) {
  return BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: border),
  );
}

void _sheetMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

String _money(int value) {
  final raw = value.toString();
  if (raw.length <= 3) return '₹$raw';
  final lastThree = raw.substring(raw.length - 3);
  var leading = raw.substring(0, raw.length - 3);
  final groups = <String>[];
  while (leading.length > 2) {
    groups.insert(0, leading.substring(leading.length - 2));
    leading = leading.substring(0, leading.length - 2);
  }
  if (leading.isNotEmpty) groups.insert(0, leading);
  return '₹${groups.join(',')},$lastThree';
}

String _shortDate(DateTime value) {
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
  return '${value.day} ${months[value.month - 1]} ${value.year}';
}

String _initials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'HS';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}
