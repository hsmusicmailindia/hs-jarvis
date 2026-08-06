import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/artist_score.dart';
import '../models/session_record.dart';
import '../models/teacher_review.dart';
import 'artist_score_service.dart';

class TeacherReviewService extends ChangeNotifier {
  TeacherReviewService({
    DateTime Function()? nowProvider,
    ArtistScoreService? artistScoreService,
  }) : _nowProvider = nowProvider ?? DateTime.now,
       _artistScoreService = artistScoreService;

  static const _storageKey = 'hs_music_teacher_reviews_v1';

  final DateTime Function() _nowProvider;
  final ArtistScoreService? _artistScoreService;
  final List<TeacherReviewSubmission> _submissions = [];
  bool _loaded = false;
  int _dataRevision = 0;

  bool get isLoaded => _loaded;
  int get dataRevision => _dataRevision;
  List<TeacherReviewSubmission> get submissions =>
      List.unmodifiable(_submissions);
  List<TeacherReviewSubmission> get pending => _submissions
      .where((item) => item.status == TeacherReviewStatus.pending)
      .toList();
  List<TeacherReviewSubmission> get reviewed => _submissions
      .where((item) => item.status == TeacherReviewStatus.reviewed)
      .toList();
  int get pendingCount => pending.length;
  int get reviewedCount => reviewed.length;

  double get averageTeacherRating {
    final items = reviewed;
    if (items.isEmpty) return 0;
    return items.fold<double>(0, (sum, item) => sum + item.teacherAverage) /
        items.length;
  }

  bool hasSubmissionFor(String sessionId) =>
      _submissions.any((item) => item.sessionId == sessionId);

  TeacherReviewSubmission? submissionFor(String sessionId) {
    for (final item in _submissions) {
      if (item.sessionId == sessionId) return item;
    }
    return null;
  }

  Future<void> load() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _submissions
          ..clear()
          ..addAll(
            decoded.whereType<Map>().map(
              (item) => TeacherReviewSubmission.fromMap(
                Map<String, dynamic>.from(item),
              ),
            ),
          );
      } catch (_) {
        _submissions.clear();
      }
    }
    _sort();
    _loaded = true;
    notifyListeners();
  }

  Future<TeacherReviewActionResult> submitSession({
    required SessionRecord session,
    required String studentName,
    required String course,
    required String branch,
    required String studentNote,
  }) async {
    await load();
    if (hasSubmissionFor(session.id)) {
      return const TeacherReviewActionResult(
        success: false,
        message: 'This session is already in Teacher Review.',
      );
    }
    final note = studentNote.trim();
    if (note.length > 180) {
      return const TeacherReviewActionResult(
        success: false,
        message: 'Student note must stay within 180 characters.',
      );
    }
    final now = _nowProvider();
    _submissions.add(
      TeacherReviewSubmission(
        id: 'review_${now.microsecondsSinceEpoch}',
        sessionId: session.id,
        studentName: studentName.trim().length >= 2
            ? studentName.trim()
            : 'HS MUSIC Student',
        course: course.trim().isEmpty ? 'Singing' : course.trim(),
        branch: branch.trim().isEmpty ? 'Preetam Nagar' : branch.trim(),
        sessionTitle: session.title,
        moduleName: session.moduleName,
        submittedAt: now,
        coachScore: session.coachScore,
        practiceSeconds: session.practiceSeconds,
        studentNote: note,
        status: TeacherReviewStatus.pending,
      ),
    );
    await _commit();
    return const TeacherReviewActionResult(
      success: true,
      message: 'Practice session sent for teacher review.',
    );
  }

  Future<TeacherReviewActionResult> saveTeacherReview({
    required String submissionId,
    required int surRating,
    required int timingRating,
    required int expressionRating,
    required int consistencyRating,
    required String teacherFeedback,
    required String nextFocus,
  }) async {
    final index = _submissions.indexWhere((item) => item.id == submissionId);
    if (index < 0) {
      return const TeacherReviewActionResult(
        success: false,
        message: 'Review submission could not be found.',
      );
    }
    if (_submissions[index].isReviewed) {
      return const TeacherReviewActionResult(
        success: false,
        message: 'This teacher review is already published.',
      );
    }
    final ratings = [
      surRating,
      timingRating,
      expressionRating,
      consistencyRating,
    ];
    if (ratings.any((rating) => rating < 1 || rating > 5)) {
      return const TeacherReviewActionResult(
        success: false,
        message: 'Give every skill a rating from 1 to 5.',
      );
    }
    final feedback = teacherFeedback.trim();
    final focus = nextFocus.trim();
    if (feedback.length < 5) {
      return const TeacherReviewActionResult(
        success: false,
        message: 'Add a short teacher feedback note.',
      );
    }
    if (feedback.length > 300 || focus.length > 120) {
      return const TeacherReviewActionResult(
        success: false,
        message: 'Teacher feedback or next focus is too long.',
      );
    }
    final reviewedAt = _nowProvider();
    final average =
        (surRating + timingRating + expressionRating + consistencyRating) / 4;
    _submissions[index] = _submissions[index].reviewed(
      surRating: surRating,
      timingRating: timingRating,
      expressionRating: expressionRating,
      consistencyRating: consistencyRating,
      teacherFeedback: feedback,
      nextFocus: focus,
      reviewedAt: reviewedAt,
    );
    final artistScore = _artistScoreService;
    if (artistScore != null) {
      await artistScore.recordVerifiedActivity(
        type: ArtistScoreActivityType.teacherRating,
        title: 'Teacher Review • ${_submissions[index].sessionTitle}',
        points: (average * 12).round(),
        verifiedBy: 'HS MUSIC Faculty',
        note: focus.isEmpty ? feedback : focus,
        verifiedAt: reviewedAt,
      );
    }
    await _commit();
    return const TeacherReviewActionResult(
      success: true,
      message: 'Teacher review published for the student.',
    );
  }

  Future<TeacherReviewActionResult> withdraw(String submissionId) async {
    final index = _submissions.indexWhere((item) => item.id == submissionId);
    if (index < 0) {
      return const TeacherReviewActionResult(
        success: false,
        message: 'Submission could not be found.',
      );
    }
    if (_submissions[index].isReviewed) {
      return const TeacherReviewActionResult(
        success: false,
        message: 'A completed teacher review cannot be withdrawn.',
      );
    }
    _submissions.removeAt(index);
    await _commit();
    return const TeacherReviewActionResult(
      success: true,
      message: 'Pending submission withdrawn.',
    );
  }

  Map<String, dynamic> exportForSync() => {
    'submissions': _submissions.map((item) => item.toMap()).toList(),
  };

  Future<void> replaceFromSync(Map<String, dynamic> map) async {
    _submissions
      ..clear()
      ..addAll(
        (map['submissions'] as List<dynamic>? ?? const []).whereType<Map>().map(
          (item) =>
              TeacherReviewSubmission.fromMap(Map<String, dynamic>.from(item)),
        ),
      );
    _loaded = true;
    await _commit();
  }

  Future<void> _commit() async {
    _sort();
    _dataRevision++;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(_submissions.map((item) => item.toMap()).toList()),
    );
    notifyListeners();
  }

  void _sort() {
    _submissions.sort((a, b) {
      if (a.status != b.status) {
        return a.status == TeacherReviewStatus.pending ? -1 : 1;
      }
      return b.submittedAt.compareTo(a.submittedAt);
    });
  }
}
