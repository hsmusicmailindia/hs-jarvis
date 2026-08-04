import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/teacher_hub.dart';
import 'package:hs_music_ai/services/teacher_hub_service.dart';

void main() {
  test(
    'teacher hub stores profile, batch, plan and aggregate attendance',
    () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 8, 3, 9);
      final service = TeacherHubService(nowProvider: () => now);
      await service.load();

      final profile = await service.updateProfile(
        teacherName: 'Meera Sharma',
        specialization: 'Singing',
        branch: 'Preetam Nagar',
        bio: 'Hindustani vocal faculty and performance mentor.',
      );
      expect(profile.success, isTrue);

      final batch = await service.createBatch(
        name: 'Morning Riyaz',
        course: 'Singing',
        branch: 'Preetam Nagar',
        weekdays: const [1, 3, 5],
        startMinutes: 600,
        durationMinutes: 60,
        studentCount: 12,
      );
      expect(batch.success, isTrue);
      final batchId = service.batches.single.id;

      final lesson = await service.createLessonPlan(
        batchId: batchId,
        title: 'Yaman alap',
        focus: 'Pitch stability and phrase control',
        durationMinutes: 45,
        dueDate: DateTime(2026, 8, 5),
      );
      expect(lesson.success, isTrue);
      final attendance = await service.recordAttendance(
        batchId: batchId,
        presentCount: 10,
        totalCount: 12,
        date: now,
      );
      expect(attendance.success, isTrue);
      expect(service.averageAttendance, closeTo(83.33, 0.01));
      expect(service.todayBatches.single.name, 'Morning Riyaz');

      final restored = TeacherHubService(nowProvider: () => now);
      await restored.load();
      expect(restored.displayName, 'Meera Sharma');
      expect(restored.batches, hasLength(1));
      expect(restored.lessonPlans, hasLength(1));
      expect(restored.attendanceRecords, hasLength(1));
      expect(restored.batchName(batchId), 'Morning Riyaz');

      restored.dispose();
      service.dispose();
    },
  );

  test('teacher hub models repair invalid options and ranges', () {
    final batch = TeacherBatch.fromMap({
      'id': 'bad',
      'name': 'Evening',
      'course': 'Drums',
      'branch': 'Unknown',
      'weekdays': [0, 9],
      'start_minutes': 9999,
      'duration_minutes': 5,
      'student_count': 500,
    });
    expect(batch.course, 'Singing');
    expect(batch.branch, 'Preetam Nagar');
    expect(batch.weekdays, const [2, 4, 6]);
    expect(batch.startMinutes, 1439);
    expect(batch.durationMinutes, 30);
    expect(batch.studentCount, 100);

    final attendance = TeacherAttendanceRecord.fromMap({
      'id': 'a',
      'batch_id': 'bad',
      'total_count': 5,
      'present_count': 20,
    });
    expect(attendance.presentCount, 5);
    expect(attendance.percentage, 100);
  });
}
