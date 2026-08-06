enum BusinessStudentStatus { active, onHold, inactive }

extension BusinessStudentStatusData on BusinessStudentStatus {
  String get label => switch (this) {
    BusinessStudentStatus.active => 'Active',
    BusinessStudentStatus.onHold => 'On hold',
    BusinessStudentStatus.inactive => 'Inactive',
  };
}

class BusinessStudent {
  const BusinessStudent({
    required this.id,
    required this.admissionNumber,
    required this.fullName,
    required this.phone,
    required this.guardianName,
    required this.course,
    required this.branch,
    required this.monthlyFee,
    required this.feeDueDay,
    required this.joinedAt,
    required this.status,
    required this.note,
  });

  final String id;
  final String admissionNumber;
  final String fullName;
  final String phone;
  final String guardianName;
  final String course;
  final String branch;
  final int monthlyFee;
  final int feeDueDay;
  final DateTime joinedAt;
  final BusinessStudentStatus status;
  final String note;

  BusinessStudent copyWith({
    String? fullName,
    String? phone,
    String? guardianName,
    String? course,
    String? branch,
    int? monthlyFee,
    int? feeDueDay,
    BusinessStudentStatus? status,
    String? note,
  }) {
    return BusinessStudent(
      id: id,
      admissionNumber: admissionNumber,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      guardianName: guardianName ?? this.guardianName,
      course: course ?? this.course,
      branch: branch ?? this.branch,
      monthlyFee: monthlyFee ?? this.monthlyFee,
      feeDueDay: feeDueDay ?? this.feeDueDay,
      joinedAt: joinedAt,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'admission_number': admissionNumber,
    'full_name': fullName,
    'phone': phone,
    'guardian_name': guardianName,
    'course': course,
    'branch': branch,
    'monthly_fee': monthlyFee,
    'fee_due_day': feeDueDay,
    'joined_at': joinedAt.toIso8601String(),
    'status': status.name,
    'note': note,
  };

  factory BusinessStudent.fromMap(Map<String, dynamic> map) {
    final rawStatus = map['status'] as String? ?? '';
    return BusinessStudent(
      id: map['id'] as String? ?? '',
      admissionNumber: (map['admission_number'] as String? ?? '').trim(),
      fullName: (map['full_name'] as String? ?? 'HS MUSIC Student').trim(),
      phone: (map['phone'] as String? ?? '').trim(),
      guardianName: (map['guardian_name'] as String? ?? '').trim(),
      course: (map['course'] as String? ?? 'Singing').trim(),
      branch: (map['branch'] as String? ?? 'Preetam Nagar').trim(),
      monthlyFee: ((map['monthly_fee'] as num?)?.toInt() ?? 0)
          .clamp(0, 100000)
          .toInt(),
      feeDueDay: ((map['fee_due_day'] as num?)?.toInt() ?? 1)
          .clamp(1, 28)
          .toInt(),
      joinedAt:
          DateTime.tryParse(map['joined_at'] as String? ?? '') ??
          DateTime.now(),
      status: BusinessStudentStatus.values.firstWhere(
        (item) => item.name == rawStatus,
        orElse: () => BusinessStudentStatus.active,
      ),
      note: (map['note'] as String? ?? '').trim(),
    );
  }
}

enum BusinessPaymentMethod { cash, upi, card, bankTransfer }

extension BusinessPaymentMethodData on BusinessPaymentMethod {
  String get label => switch (this) {
    BusinessPaymentMethod.cash => 'Cash',
    BusinessPaymentMethod.upi => 'UPI',
    BusinessPaymentMethod.card => 'Card',
    BusinessPaymentMethod.bankTransfer => 'Bank transfer',
  };
}

enum BusinessInvoiceStatus { due, partial, paid, overdue }

extension BusinessInvoiceStatusData on BusinessInvoiceStatus {
  String get label => switch (this) {
    BusinessInvoiceStatus.due => 'Due',
    BusinessInvoiceStatus.partial => 'Part paid',
    BusinessInvoiceStatus.paid => 'Paid',
    BusinessInvoiceStatus.overdue => 'Overdue',
  };
}

class BusinessInvoice {
  const BusinessInvoice({
    required this.id,
    required this.invoiceNumber,
    required this.studentId,
    required this.title,
    required this.billingMonth,
    required this.amount,
    required this.dueDate,
    required this.createdAt,
  });

  final String id;
  final String invoiceNumber;
  final String studentId;
  final String title;
  final DateTime billingMonth;
  final int amount;
  final DateTime dueDate;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'invoice_number': invoiceNumber,
    'student_id': studentId,
    'title': title,
    'billing_month': billingMonth.toIso8601String(),
    'amount': amount,
    'due_date': dueDate.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
  };

  factory BusinessInvoice.fromMap(Map<String, dynamic> map) {
    return BusinessInvoice(
      id: map['id'] as String? ?? '',
      invoiceNumber: (map['invoice_number'] as String? ?? '').trim(),
      studentId: map['student_id'] as String? ?? '',
      title: (map['title'] as String? ?? 'Course Fee').trim(),
      billingMonth:
          DateTime.tryParse(map['billing_month'] as String? ?? '') ??
          DateTime.now(),
      amount: ((map['amount'] as num?)?.toInt() ?? 0).clamp(0, 1000000).toInt(),
      dueDate:
          DateTime.tryParse(map['due_date'] as String? ?? '') ?? DateTime.now(),
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class BusinessPayment {
  const BusinessPayment({
    required this.id,
    required this.receiptNumber,
    required this.invoiceId,
    required this.amount,
    required this.method,
    required this.reference,
    required this.receivedAt,
  });

  final String id;
  final String receiptNumber;
  final String invoiceId;
  final int amount;
  final BusinessPaymentMethod method;
  final String reference;
  final DateTime receivedAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'receipt_number': receiptNumber,
    'invoice_id': invoiceId,
    'amount': amount,
    'method': method.name,
    'reference': reference,
    'received_at': receivedAt.toIso8601String(),
  };

  factory BusinessPayment.fromMap(Map<String, dynamic> map) {
    final rawMethod = map['method'] as String? ?? '';
    return BusinessPayment(
      id: map['id'] as String? ?? '',
      receiptNumber: (map['receipt_number'] as String? ?? '').trim(),
      invoiceId: map['invoice_id'] as String? ?? '',
      amount: ((map['amount'] as num?)?.toInt() ?? 0).clamp(0, 1000000).toInt(),
      method: BusinessPaymentMethod.values.firstWhere(
        (item) => item.name == rawMethod,
        orElse: () => BusinessPaymentMethod.cash,
      ),
      reference: (map['reference'] as String? ?? '').trim(),
      receivedAt:
          DateTime.tryParse(map['received_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

enum BusinessCertificateStatus { issued, revoked }

extension BusinessCertificateStatusData on BusinessCertificateStatus {
  String get label => switch (this) {
    BusinessCertificateStatus.issued => 'Verified',
    BusinessCertificateStatus.revoked => 'Revoked',
  };
}

class BusinessCertificate {
  const BusinessCertificate({
    required this.id,
    required this.certificateNumber,
    required this.studentId,
    required this.studentName,
    required this.course,
    required this.achievement,
    required this.issuedAt,
    required this.verifiedBy,
    required this.status,
  });

  final String id;
  final String certificateNumber;
  final String studentId;
  final String studentName;
  final String course;
  final String achievement;
  final DateTime issuedAt;
  final String verifiedBy;
  final BusinessCertificateStatus status;

  BusinessCertificate copyWith({BusinessCertificateStatus? status}) {
    return BusinessCertificate(
      id: id,
      certificateNumber: certificateNumber,
      studentId: studentId,
      studentName: studentName,
      course: course,
      achievement: achievement,
      issuedAt: issuedAt,
      verifiedBy: verifiedBy,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'certificate_number': certificateNumber,
    'student_id': studentId,
    'student_name': studentName,
    'course': course,
    'achievement': achievement,
    'issued_at': issuedAt.toIso8601String(),
    'verified_by': verifiedBy,
    'status': status.name,
  };

  factory BusinessCertificate.fromMap(Map<String, dynamic> map) {
    final rawStatus = map['status'] as String? ?? '';
    return BusinessCertificate(
      id: map['id'] as String? ?? '',
      certificateNumber: (map['certificate_number'] as String? ?? '').trim(),
      studentId: map['student_id'] as String? ?? '',
      studentName: (map['student_name'] as String? ?? 'HS MUSIC Student')
          .trim(),
      course: (map['course'] as String? ?? 'Music').trim(),
      achievement: (map['achievement'] as String? ?? 'Course Completion')
          .trim(),
      issuedAt:
          DateTime.tryParse(map['issued_at'] as String? ?? '') ??
          DateTime.now(),
      verifiedBy: (map['verified_by'] as String? ?? 'HS MUSIC').trim(),
      status: BusinessCertificateStatus.values.firstWhere(
        (item) => item.name == rawStatus,
        orElse: () => BusinessCertificateStatus.issued,
      ),
    );
  }
}

class BusinessActionResult {
  const BusinessActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
