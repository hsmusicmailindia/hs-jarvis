import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/business_hub.dart';
import 'package:hs_music_ai/models/parent_hub.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';
import 'package:hs_music_ai/services/business_hub_service.dart';
import 'package:hs_music_ai/services/parent_hub_service.dart';
import 'package:hs_music_ai/services/student_auth_service.dart';
import 'package:hs_music_ai/services/teacher_hub_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('student, invoice and receipt workflow persists correctly', () async {
    SharedPreferences.setMockInitialValues({});
    final services = await _services();
    final business = services.business;

    final admission = await business.addStudent(
      fullName: 'Aarav Sharma',
      phone: '9876543210',
      guardianName: 'Neha Sharma',
      course: 'Guitar',
      branch: 'Kalindipuram',
      monthlyFee: 1200,
      feeDueDay: 8,
    );
    expect(admission.success, isTrue);
    final student = business.students.single;
    expect(student.admissionNumber, 'HS-2026-0001');

    final invoiceResult = await business.createInvoice(
      studentId: student.id,
      title: 'Monthly Course Fee',
      billingMonth: DateTime(2026, 8),
      amount: 1200,
      dueDate: DateTime(2026, 8, 8),
    );
    expect(invoiceResult.success, isTrue);
    final invoice = business.invoices.single;
    expect(business.statusFor(invoice), BusinessInvoiceStatus.due);

    expect(
      (await business.recordPayment(
        invoiceId: invoice.id,
        amount: 500,
        method: BusinessPaymentMethod.upi,
        reference: 'UPI123',
      )).success,
      isTrue,
    );
    expect(business.statusFor(invoice), BusinessInvoiceStatus.partial);
    expect(business.balanceFor(invoice), 700);

    expect(
      (await business.recordPayment(
        invoiceId: invoice.id,
        amount: 700,
        method: BusinessPaymentMethod.cash,
      )).success,
      isTrue,
    );
    expect(business.statusFor(invoice), BusinessInvoiceStatus.paid);
    expect(business.totalCollected, 1200);
    expect(business.totalOutstanding, 0);
    expect(business.payments, hasLength(2));

    final restored = BusinessHubService(
      studentAuthService: services.auth,
      teacherHubService: services.teacher,
      parentHubService: services.parent,
      nowProvider: () => DateTime(2026, 8, 2, 10),
    );
    await restored.load();
    expect(restored.students, hasLength(1));
    expect(restored.invoices, hasLength(1));
    expect(restored.payments, hasLength(2));
    expect(
      restored.statusFor(restored.invoices.single),
      BusinessInvoiceStatus.paid,
    );

    restored.dispose();
    services.dispose();
  });

  test('certificate and student status remain verifiable', () async {
    SharedPreferences.setMockInitialValues({});
    final services = await _services();
    final business = services.business;
    await business.addStudent(
      fullName: 'Saanvi Gupta',
      phone: '',
      guardianName: '',
      course: 'Singing',
      branch: 'Preetam Nagar',
      monthlyFee: 1500,
      feeDueDay: 5,
    );
    final student = business.students.single;

    final result = await business.issueCertificate(
      studentId: student.id,
      course: 'Singing',
      achievement: 'Beginner Singing Course Completion',
      verifiedBy: 'Harshit Srivastava',
      issuedAt: DateTime(2026, 8, 2),
    );
    expect(result.success, isTrue);
    final certificate = business.certificates.single;
    expect(certificate.certificateNumber, 'HSM-2026-00001');
    expect(business.certificateText(certificate), contains('Verified'));

    await business.toggleCertificateStatus(certificate.id);
    expect(
      business.certificates.single.status,
      BusinessCertificateStatus.revoked,
    );
    await business.setStudentStatus(student.id, BusinessStudentStatus.onHold);
    expect(business.students.single.status, BusinessStudentStatus.onHold);

    services.dispose();
  });

  test(
    'student account, teacher and parent data connect to business dashboard',
    () async {
      SharedPreferences.setMockInitialValues({});
      final services = await _services(loadBusiness: false);
      await services.auth.createAccount(
        fullName: 'Riya Singh',
        email: 'riya@example.com',
        password: 'singing7',
        phone: '9999999999',
        course: 'Singing',
        branch: 'Preetam Nagar',
      );
      await services.teacher.createBatch(
        name: 'Evening Singing',
        course: 'Singing',
        branch: 'Preetam Nagar',
        weekdays: const [2, 4, 6],
        startMinutes: 1080,
        durationMinutes: 60,
        studentCount: 8,
      );
      await services.parent.saveProfile(
        parentName: 'Sunita Singh',
        relation: ParentRelation.mother,
      );
      await services.parent.addGoal(
        title: 'Support twenty minutes of daily riyaaz',
        dueDate: DateTime(2026, 8, 9),
      );
      await services.business.load();

      expect(services.business.students.single.fullName, 'Riya Singh');
      expect(services.business.teacherBatchCount, 1);
      expect(services.business.teacherStudentSeats, 8);
      expect(services.business.hasParentProfile, isTrue);
      expect(services.business.familyGoalCount, 1);

      services.dispose();
    },
  );
}

Future<_BusinessTestServices> _services({bool loadBusiness = true}) async {
  final artistScore = ArtistScoreService();
  await artistScore.load();
  final auth = StudentAuthService();
  await auth.load();
  final teacher = TeacherHubService(
    nowProvider: () => DateTime(2026, 8, 2, 10),
  );
  await teacher.load();
  final parent = ParentHubService(
    artistScoreService: artistScore,
    nowProvider: () => DateTime(2026, 8, 2, 10),
  );
  await parent.load();
  final business = BusinessHubService(
    studentAuthService: auth,
    teacherHubService: teacher,
    parentHubService: parent,
    nowProvider: () => DateTime(2026, 8, 2, 10),
  );
  if (loadBusiness) await business.load();
  return _BusinessTestServices(
    artistScore: artistScore,
    auth: auth,
    teacher: teacher,
    parent: parent,
    business: business,
  );
}

class _BusinessTestServices {
  const _BusinessTestServices({
    required this.artistScore,
    required this.auth,
    required this.teacher,
    required this.parent,
    required this.business,
  });

  final ArtistScoreService artistScore;
  final StudentAuthService auth;
  final TeacherHubService teacher;
  final ParentHubService parent;
  final BusinessHubService business;

  void dispose() {
    business.dispose();
    parent.dispose();
    teacher.dispose();
    auth.dispose();
    artistScore.dispose();
  }
}
