import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/models/course_learning.dart';
import 'package:hs_music_ai/services/artist_score_service.dart';
import 'package:hs_music_ai/services/course_learning_service.dart';
import 'package:hs_music_ai/services/teacher_hub_service.dart';

void main() {
  group('CourseLearningService', () {
    test(
      'provides complete course paths and sequential lesson progress',
      () async {
        SharedPreferences.setMockInitialValues({});
        final now = DateTime(2026, 8, 1, 12);
        final score = ArtistScoreService();
        final teacher = TeacherHubService(nowProvider: () => now);
        final learning = CourseLearningService(
          artistScoreService: score,
          teacherHubService: teacher,
          nowProvider: () => now,
        );
        await score.load();
        await teacher.load();
        await learning.load();

        expect(learning.courses.length, 9);
        expect(
          learning.courses.every((course) => course.totalLessons == 8),
          isTrue,
        );

        final course = learning.courseById('singing_foundation')!;
        final first = course.lessons.first;
        final second = course.lessons[1];
        await learning.enrollCourse(course.id);

        expect(learning.isLessonUnlocked(course.id, first.id), isTrue);
        expect(learning.isLessonUnlocked(course.id, second.id), isFalse);

        await learning.toggleExercise(course.id, first.id);
        final result = await learning.completeLesson(course.id, first.id);

        expect(result.success, isTrue);
        expect(learning.isExerciseComplete(course.id, first.id), isTrue);
        expect(learning.isLessonUnlocked(course.id, second.id), isTrue);
        expect(learning.homework.length, 1);

        final homeworkResult = await learning.completeHomework(
          learning.homework.first.id,
          studentNote: 'My Sa landing became cleaner.',
        );
        expect(homeworkResult.success, isTrue);
        expect(learning.homework.first.status, LearningWorkStatus.completed);
        expect(score.verifiedActivityCount, 1);

        learning.dispose();
        teacher.dispose();
        score.dispose();
      },
    );

    test(
      'syncs and submits assignments from Teacher Hub lesson plans',
      () async {
        SharedPreferences.setMockInitialValues({});
        final now = DateTime(2026, 8, 1, 12);
        final score = ArtistScoreService();
        final teacher = TeacherHubService(nowProvider: () => now);
        final learning = CourseLearningService(
          artistScoreService: score,
          teacherHubService: teacher,
          nowProvider: () => now,
        );
        await score.load();
        await teacher.load();
        await learning.load();
        await teacher.updateProfile(
          teacherName: 'Meera Sharma',
          specialization: 'Singing',
          branch: 'Preetam Nagar',
          bio: 'Hindustani vocal faculty and performance mentor.',
        );
        await teacher.createBatch(
          name: 'Foundation Singing',
          course: 'Singing',
          branch: 'Preetam Nagar',
          weekdays: const [2, 4, 6],
          startMinutes: 1020,
          durationMinutes: 60,
          studentCount: 12,
        );
        await teacher.createLessonPlan(
          batchId: teacher.batches.first.id,
          title: 'Sa–Pa Stability',
          focus: 'Record three steady Sa and Pa holds.',
          durationMinutes: 20,
          dueDate: now.add(const Duration(days: 3)),
        );

        await learning.syncFromTeacherHub();
        expect(learning.teacherAssignments.length, 1);
        expect(learning.teacherAssignments.first.assignedBy, 'Meera Sharma');
        expect(learning.teacherAssignments.first.courseLabel, 'Singing');

        final result = await learning.submitTeacherAssignment(
          learning.teacherAssignments.first.id,
          submissionNote: 'Completed and saved all three recordings.',
        );
        expect(result.success, isTrue);
        expect(
          learning.teacherAssignments.first.status,
          LearningWorkStatus.submitted,
        );

        learning.dispose();
        teacher.dispose();
        score.dispose();
      },
    );
  });
}
