import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/business_hub.dart';
import '../models/student_profile.dart';
import 'parent_hub_service.dart';
import 'student_auth_service.dart';
import 'teacher_hub_service.dart';

class BusinessHubService extends ChangeNotifier {
  BusinessHubService({
    required StudentAuthService studentAuthService,
    required TeacherHubService teacherHubService,
    required ParentHubService parentHubService,
    DateTime Function()? nowProvider,
  }) : _studentAuthService = studentAuthService,
       _teacherHubService = teacherHubService,
       _parentHubService = parentHubService,
       _nowProvider = nowProvider ?? DateTime.now {
    _studentAuthService.addListener(_authChanged);
    _teacherHubService.addListener(_sourceChanged);
    _parentHubService.addListener(_sourceChanged);
  }

  static const _storageKey = 'hs_music_business_hub_v1';

  final StudentAuthService _studentAuthService;
  final TeacherHubService _teacherHubService;
  final ParentHubService _parentHubService;
  final DateTime Function() _nowProvider;
  final List<BusinessStudent> _students = [];
  final List<BusinessInvoice> _invoices = [];
  final List<BusinessPayment> _payments = [];
  final List<BusinessCertificate> _certificates = [];

  bool _loaded = false;
  int _dataRevision = 0;

  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;
  List<BusinessStudent> get students => List.unmodifiable(_students);
  List<BusinessInvoice> get invoices => List.unmodifiable(_invoices);
  List<BusinessPayment> get payments => List.unmodifiable(_payments);
  List<BusinessCertificate> get certificates =>
      List.unmodifiable(_certificates);

  int get activeStudentCount => _students
      .where((student) => student.status == BusinessStudentStatus.active)
      .length;
  int get inactiveStudentCount => _students
      .where((student) => student.status != BusinessStudentStatus.active)
      .length;
  int get issuedCertificateCount => _certificates
      .where(
        (certificate) => certificate.status == BusinessCertificateStatus.issued,
      )
      .length;
  int get teacherBatchCount => _teacherHubService.activeBatchCount;
  int get teacherStudentSeats => _teacherHubService.totalStudentSeats;
  int get teacherPendingLessons => _teacherHubService.pendingLessonCount;
  double get teacherAttendance => _teacherHubService.averageAttendance;
  bool get hasParentProfile => _parentHubService.hasProfile;
  int get familyGoalCount => _parentHubService.activeGoalCount;
  int get familyFeedbackCount => _parentHubService.feedbackCount;
  double get familyRating => _parentHubService.averageFamilyRating;

  int get totalBilled =>
      _invoices.fold(0, (total, invoice) => total + invoice.amount);
  int get totalCollected =>
      _payments.fold(0, (total, payment) => total + payment.amount);
  int get totalOutstanding =>
      (totalBilled - totalCollected).clamp(0, 100000000);
  int get overdueInvoiceCount => _invoices
      .where(
        (invoice) =>
            statusFor(invoice) == BusinessInvoiceStatus.overdue ||
            (statusFor(invoice) == BusinessInvoiceStatus.partial &&
                _nowProvider().isAfter(invoice.dueDate)),
      )
      .length;

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _applyMap(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {
        _clear();
      }
    }
    _repairData();
    _sortData();
    _loaded = true;
    await _syncAuthenticatedStudent();
    notifyListeners();
  }

  BusinessStudent? studentById(String id) {
    for (final student in _students) {
      if (student.id == id) return student;
    }
    return null;
  }

  BusinessInvoice? invoiceById(String id) {
    for (final invoice in _invoices) {
      if (invoice.id == id) return invoice;
    }
    return null;
  }

  List<BusinessInvoice> invoicesForStudent(String studentId) => _invoices
      .where((invoice) => invoice.studentId == studentId)
      .toList(growable: false);

  List<BusinessPayment> paymentsForInvoice(String invoiceId) => _payments
      .where((payment) => payment.invoiceId == invoiceId)
      .toList(growable: false);

  int paidAmountFor(BusinessInvoice invoice) => paymentsForInvoice(
    invoice.id,
  ).fold(0, (total, payment) => total + payment.amount);

  int balanceFor(BusinessInvoice invoice) =>
      (invoice.amount - paidAmountFor(invoice)).clamp(0, invoice.amount);

  BusinessInvoiceStatus statusFor(BusinessInvoice invoice) {
    final paid = paidAmountFor(invoice);
    if (paid >= invoice.amount && invoice.amount > 0) {
      return BusinessInvoiceStatus.paid;
    }
    if (paid > 0) return BusinessInvoiceStatus.partial;
    final dueEnd = DateTime(
      invoice.dueDate.year,
      invoice.dueDate.month,
      invoice.dueDate.day,
      23,
      59,
      59,
    );
    return _nowProvider().isAfter(dueEnd)
        ? BusinessInvoiceStatus.overdue
        : BusinessInvoiceStatus.due;
  }

  Future<BusinessActionResult> addStudent({
    required String fullName,
    required String phone,
    required String guardianName,
    required String course,
    required String branch,
    required int monthlyFee,
    required int feeDueDay,
    String note = '',
  }) async {
    await load();
    final cleanName = fullName.trim();
    final cleanNote = note.trim();
    if (cleanName.length < 2) {
      return const BusinessActionResult(
        success: false,
        message: 'Enter the student’s full name.',
      );
    }
    if (monthlyFee < 0 || monthlyFee > 100000) {
      return const BusinessActionResult(
        success: false,
        message: 'Enter a valid monthly fee.',
      );
    }
    if (feeDueDay < 1 || feeDueDay > 28) {
      return const BusinessActionResult(
        success: false,
        message: 'Fee due day must be from 1 to 28.',
      );
    }
    if (cleanNote.length > 180) {
      return const BusinessActionResult(
        success: false,
        message: 'Student note must stay within 180 characters.',
      );
    }
    final now = _nowProvider();
    _students.add(
      BusinessStudent(
        id: 'student_${now.microsecondsSinceEpoch}_${_students.length}',
        admissionNumber: _nextAdmissionNumber(now),
        fullName: cleanName,
        phone: phone.trim(),
        guardianName: guardianName.trim(),
        course: StudentProfile.courseOptions.contains(course)
            ? course
            : 'Singing',
        branch: StudentProfile.branchOptions.contains(branch)
            ? branch
            : 'Preetam Nagar',
        monthlyFee: monthlyFee,
        feeDueDay: feeDueDay,
        joinedAt: now,
        status: BusinessStudentStatus.active,
        note: cleanNote,
      ),
    );
    await _commit();
    return const BusinessActionResult(
      success: true,
      message: 'Student admission added to ERP.',
    );
  }

  Future<BusinessActionResult> setStudentStatus(
    String studentId,
    BusinessStudentStatus status,
  ) async {
    final index = _students.indexWhere((student) => student.id == studentId);
    if (index < 0) {
      return const BusinessActionResult(
        success: false,
        message: 'Student record was not found.',
      );
    }
    _students[index] = _students[index].copyWith(status: status);
    await _commit();
    return BusinessActionResult(
      success: true,
      message: 'Student status changed to ${status.label}.',
    );
  }

  Future<BusinessActionResult> createInvoice({
    required String studentId,
    required String title,
    required DateTime billingMonth,
    required int amount,
    required DateTime dueDate,
  }) async {
    await load();
    final student = studentById(studentId);
    if (student == null) {
      return const BusinessActionResult(
        success: false,
        message: 'Select a student for this invoice.',
      );
    }
    if (amount <= 0 || amount > 1000000) {
      return const BusinessActionResult(
        success: false,
        message: 'Invoice amount must be greater than zero.',
      );
    }
    final cleanTitle = title.trim();
    if (cleanTitle.length < 2) {
      return const BusinessActionResult(
        success: false,
        message: 'Enter an invoice title.',
      );
    }
    final duplicate = _invoices.any(
      (invoice) =>
          invoice.studentId == studentId &&
          invoice.billingMonth.year == billingMonth.year &&
          invoice.billingMonth.month == billingMonth.month &&
          invoice.title.toLowerCase() == cleanTitle.toLowerCase(),
    );
    if (duplicate) {
      return const BusinessActionResult(
        success: false,
        message: 'This student already has the same monthly invoice.',
      );
    }
    final now = _nowProvider();
    _invoices.add(
      BusinessInvoice(
        id: 'invoice_${now.microsecondsSinceEpoch}_${_invoices.length}',
        invoiceNumber: _nextInvoiceNumber(now),
        studentId: studentId,
        title: cleanTitle,
        billingMonth: DateTime(billingMonth.year, billingMonth.month),
        amount: amount,
        dueDate: DateTime(dueDate.year, dueDate.month, dueDate.day),
        createdAt: now,
      ),
    );
    await _commit();
    return BusinessActionResult(
      success: true,
      message: 'Invoice created for ${student.fullName}.',
    );
  }

  Future<BusinessActionResult> recordPayment({
    required String invoiceId,
    required int amount,
    required BusinessPaymentMethod method,
    String reference = '',
  }) async {
    await load();
    final invoice = invoiceById(invoiceId);
    if (invoice == null) {
      return const BusinessActionResult(
        success: false,
        message: 'Invoice was not found.',
      );
    }
    final balance = balanceFor(invoice);
    if (amount <= 0 || amount > balance) {
      return BusinessActionResult(
        success: false,
        message: 'Payment must be between ₹1 and ₹$balance.',
      );
    }
    final now = _nowProvider();
    _payments.add(
      BusinessPayment(
        id: 'payment_${now.microsecondsSinceEpoch}_${_payments.length}',
        receiptNumber: _nextReceiptNumber(now),
        invoiceId: invoiceId,
        amount: amount,
        method: method,
        reference: reference.trim(),
        receivedAt: now,
      ),
    );
    await _commit();
    return BusinessActionResult(
      success: true,
      message: balance == amount
          ? 'Full payment received and receipt created.'
          : 'Part payment received and receipt created.',
    );
  }

  Future<BusinessActionResult> issueCertificate({
    required String studentId,
    required String course,
    required String achievement,
    required String verifiedBy,
    required DateTime issuedAt,
  }) async {
    await load();
    final student = studentById(studentId);
    final cleanAchievement = achievement.trim();
    final verifier = verifiedBy.trim();
    if (student == null) {
      return const BusinessActionResult(
        success: false,
        message: 'Select a student for the certificate.',
      );
    }
    if (cleanAchievement.length < 3) {
      return const BusinessActionResult(
        success: false,
        message: 'Enter the certificate achievement.',
      );
    }
    if (verifier.length < 2) {
      return const BusinessActionResult(
        success: false,
        message: 'Enter the authorized verifier’s name.',
      );
    }
    final now = _nowProvider();
    _certificates.add(
      BusinessCertificate(
        id: 'certificate_${now.microsecondsSinceEpoch}_${_certificates.length}',
        certificateNumber: _nextCertificateNumber(now),
        studentId: studentId,
        studentName: student.fullName,
        course: course.trim().isEmpty ? student.course : course.trim(),
        achievement: cleanAchievement,
        issuedAt: DateTime(issuedAt.year, issuedAt.month, issuedAt.day),
        verifiedBy: verifier,
        status: BusinessCertificateStatus.issued,
      ),
    );
    await _commit();
    return BusinessActionResult(
      success: true,
      message: 'Verified certificate issued to ${student.fullName}.',
    );
  }

  Future<BusinessActionResult> toggleCertificateStatus(String id) async {
    final index = _certificates.indexWhere((item) => item.id == id);
    if (index < 0) {
      return const BusinessActionResult(
        success: false,
        message: 'Certificate was not found.',
      );
    }
    final current = _certificates[index];
    final next = current.status == BusinessCertificateStatus.issued
        ? BusinessCertificateStatus.revoked
        : BusinessCertificateStatus.issued;
    _certificates[index] = current.copyWith(status: next);
    await _commit();
    return BusinessActionResult(
      success: true,
      message: 'Certificate status changed to ${next.label}.',
    );
  }

  String admissionLetterFor(BusinessStudent student) {
    final date = _dateLabel(student.joinedAt);
    return 'HS MUSIC ADMISSION CONFIRMATION\n\n'
        'Admission No: ${student.admissionNumber}\n'
        'Student: ${student.fullName}\n'
        'Course: ${student.course}\n'
        'Branch: ${student.branch}\n'
        'Enrollment Date: $date\n'
        'Monthly Fee: ₹${student.monthlyFee}\n'
        'Fee Due Day: ${student.feeDueDay}\n\n'
        'This confirms the student’s enrollment with HS MUSIC. Course fees '
        'remain due on the fixed monthly date while enrollment is active.';
  }

  String idCardFor(BusinessStudent student) =>
      'HS MUSIC STUDENT ID\n${student.fullName}\n'
      '${student.admissionNumber}\n${student.course} • ${student.branch}\n'
      'Status: ${student.status.label}';

  String certificateText(BusinessCertificate certificate) =>
      'HS MUSIC CERTIFICATE\n\nThis certifies that '
      '${certificate.studentName} has successfully achieved '
      '${certificate.achievement} in ${certificate.course}.\n\n'
      'Certificate No: ${certificate.certificateNumber}\n'
      'Issued: ${_dateLabel(certificate.issuedAt)}\n'
      'Verified by: ${certificate.verifiedBy}\n'
      'Status: ${certificate.status.label}';

  String receiptText(BusinessPayment payment) {
    final invoice = invoiceById(payment.invoiceId);
    final student = invoice == null ? null : studentById(invoice.studentId);
    return 'HS MUSIC PAYMENT RECEIPT\n\n'
        'Receipt No: ${payment.receiptNumber}\n'
        'Student: ${student?.fullName ?? 'HS MUSIC Student'}\n'
        'Invoice: ${invoice?.invoiceNumber ?? payment.invoiceId}\n'
        'Amount received: ₹${payment.amount}\n'
        'Method: ${payment.method.label}\n'
        'Date: ${_dateLabel(payment.receivedAt)}';
  }

  Map<String, dynamic> exportForSync() => {
    'students': _students.map((item) => item.toMap()).toList(),
    'invoices': _invoices.map((item) => item.toMap()).toList(),
    'payments': _payments.map((item) => item.toMap()).toList(),
    'certificates': _certificates.map((item) => item.toMap()).toList(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    _applyMap(map);
    _repairData();
    _sortData();
    _loaded = true;
    await _syncAuthenticatedStudent();
    await _commit();
  }

  void _applyMap(Map<String, dynamic> map) {
    _students
      ..clear()
      ..addAll(
        (map['students'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) => BusinessStudent.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _invoices
      ..clear()
      ..addAll(
        (map['invoices'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) => BusinessInvoice.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _payments
      ..clear()
      ..addAll(
        (map['payments'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) => BusinessPayment.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _certificates
      ..clear()
      ..addAll(
        (map['certificates'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) =>
                  BusinessCertificate.fromMap(Map<String, dynamic>.from(item)),
            ),
      );
  }

  void _repairData() {
    final uniqueStudents = <String, BusinessStudent>{};
    for (final student in _students) {
      if (student.id.isNotEmpty &&
          student.admissionNumber.isNotEmpty &&
          student.fullName.isNotEmpty) {
        uniqueStudents[student.id] = student;
      }
    }
    _students
      ..clear()
      ..addAll(uniqueStudents.values);
    final studentIds = _students.map((student) => student.id).toSet();

    final uniqueInvoices = <String, BusinessInvoice>{};
    for (final invoice in _invoices) {
      if (invoice.id.isNotEmpty &&
          invoice.invoiceNumber.isNotEmpty &&
          invoice.amount > 0 &&
          studentIds.contains(invoice.studentId)) {
        uniqueInvoices[invoice.id] = invoice;
      }
    }
    _invoices
      ..clear()
      ..addAll(uniqueInvoices.values);
    final invoiceIds = _invoices.map((invoice) => invoice.id).toSet();

    final uniquePayments = <String, BusinessPayment>{};
    for (final payment in _payments) {
      if (payment.id.isNotEmpty &&
          payment.receiptNumber.isNotEmpty &&
          payment.amount > 0 &&
          invoiceIds.contains(payment.invoiceId)) {
        uniquePayments[payment.id] = payment;
      }
    }
    _payments
      ..clear()
      ..addAll(uniquePayments.values);

    final uniqueCertificates = <String, BusinessCertificate>{};
    for (final certificate in _certificates) {
      if (certificate.id.isNotEmpty &&
          certificate.certificateNumber.isNotEmpty &&
          studentIds.contains(certificate.studentId)) {
        uniqueCertificates[certificate.id] = certificate;
      }
    }
    _certificates
      ..clear()
      ..addAll(uniqueCertificates.values);
  }

  void _sortData() {
    _students.sort((first, second) {
      final status = first.status.index.compareTo(second.status.index);
      if (status != 0) return status;
      return first.fullName.compareTo(second.fullName);
    });
    _invoices.sort((first, second) => second.dueDate.compareTo(first.dueDate));
    _payments.sort(
      (first, second) => second.receivedAt.compareTo(first.receivedAt),
    );
    _certificates.sort(
      (first, second) => second.issuedAt.compareTo(first.issuedAt),
    );
  }

  Future<void> _syncAuthenticatedStudent() async {
    if (!_loaded) return;
    final profile = _studentAuthService.profile;
    if (profile == null) return;
    final index = _students.indexWhere((student) => student.id == profile.id);
    if (index < 0) {
      final now = _nowProvider();
      _students.add(
        BusinessStudent(
          id: profile.id,
          admissionNumber: _nextAdmissionNumber(now),
          fullName: profile.fullName,
          phone: profile.phone,
          guardianName: '',
          course: profile.course,
          branch: profile.branch,
          monthlyFee: _defaultMonthlyFee(profile.course),
          feeDueDay: 1,
          joinedAt: profile.createdAt,
          status: BusinessStudentStatus.active,
          note: 'Synced from Student Account',
        ),
      );
      await _commit();
      return;
    }
    final current = _students[index];
    if (current.fullName != profile.fullName ||
        current.phone != profile.phone ||
        current.course != profile.course ||
        current.branch != profile.branch) {
      _students[index] = current.copyWith(
        fullName: profile.fullName,
        phone: profile.phone,
        course: profile.course,
        branch: profile.branch,
      );
      await _commit();
    }
  }

  int _defaultMonthlyFee(String course) => switch (course) {
    'Guitar' || 'Piano' || 'Dance' => 1200,
    'Multiple Courses' => 1950,
    _ => 1500,
  };

  String _nextAdmissionNumber(DateTime now) =>
      'HS-${now.year}-${(_students.length + 1).toString().padLeft(4, '0')}';

  String _nextInvoiceNumber(DateTime now) =>
      'INV-${now.year}-${(_invoices.length + 1).toString().padLeft(4, '0')}';

  String _nextReceiptNumber(DateTime now) =>
      'REC-${now.year}-${(_payments.length + 1).toString().padLeft(4, '0')}';

  String _nextCertificateNumber(DateTime now) =>
      'HSM-${now.year}-${(_certificates.length + 1).toString().padLeft(5, '0')}';

  String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _commit() async {
    _dataRevision++;
    _sortData();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(exportForSync()));
    notifyListeners();
  }

  void _authChanged() {
    if (_loaded) unawaited(_syncAuthenticatedStudent());
    notifyListeners();
  }

  void _sourceChanged() => notifyListeners();

  void _clear() {
    _students.clear();
    _invoices.clear();
    _payments.clear();
    _certificates.clear();
  }

  @override
  void dispose() {
    _studentAuthService.removeListener(_authChanged);
    _teacherHubService.removeListener(_sourceChanged);
    _parentHubService.removeListener(_sourceChanged);
    super.dispose();
  }
}
