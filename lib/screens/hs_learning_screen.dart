import 'package:flutter/material.dart';

import '../app.dart';
import '../models/course_learning.dart';
import '../services/course_learning_service.dart';
import '../theme/app_theme.dart';
import 'teacher_hub_screen.dart';

class HsLearningScreen extends StatefulWidget {
  const HsLearningScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<HsLearningScreen> createState() => _HsLearningScreenState();
}

class _HsLearningScreenState extends State<HsLearningScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _selectedCourseId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 4).toInt(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_selectedCourseId != null) return;
    final learning = CourseLearningScope.of(context);
    final profile = StudentAuthScope.of(context).profile;
    _selectedCourseId = learning.enrolledCourses.isNotEmpty
        ? learning.enrolledCourses.first.id
        : learning.recommendedCourseFor(profile?.course ?? 'Singing').id;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _message(CourseLearningActionResult result) {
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

  Future<void> _enroll(
    CourseLearningService learning,
    HsMusicCourse course,
  ) async {
    final result = await learning.enrollCourse(course.id);
    if (result.success && mounted) {
      setState(() => _selectedCourseId = course.id);
    }
    _message(result);
  }

  Future<void> _openLesson(
    CourseLearningService learning,
    HsMusicCourse course,
    HsCourseLesson lesson,
  ) async {
    final result = await learning.openLesson(course.id, lesson.id);
    if (!result.success) {
      _message(result);
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LessonDetailSheet(
        learning: learning,
        course: course,
        lesson: lesson,
        onResult: _message,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final learning = CourseLearningScope.of(context);
    final profile = StudentAuthScope.of(context).profile;
    final recommended = learning.recommendedCourseFor(
      profile?.course ?? 'Singing',
    );
    final selectedCourse =
        learning.courseById(_selectedCourseId ?? '') ?? recommended;

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          const Positioned.fill(child: _LearningBackground()),
          SafeArea(
            child: Column(
              children: [
                _LearningHeader(learning: learning),
                const SizedBox(height: 9),
                TabBar(
                  controller: _tabController,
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
                    Tab(text: 'Courses'),
                    Tab(text: 'Lessons'),
                    Tab(text: 'Exercises'),
                    Tab(text: 'Homework'),
                    Tab(text: 'Assignments'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _CoursesTab(
                        learning: learning,
                        recommended: recommended,
                        onEnroll: (course) => _enroll(learning, course),
                        onOpen: (course) {
                          setState(() => _selectedCourseId = course.id);
                          _tabController.animateTo(1);
                        },
                      ),
                      _LessonsTab(
                        learning: learning,
                        selectedCourse: selectedCourse,
                        onCourseSelected: (id) {
                          setState(() => _selectedCourseId = id);
                        },
                        onEnroll: () => _enroll(learning, selectedCourse),
                        onLessonTap: (lesson) =>
                            _openLesson(learning, selectedCourse, lesson),
                      ),
                      _ExercisesTab(
                        learning: learning,
                        selectedCourse: selectedCourse,
                        onCourseSelected: (id) {
                          setState(() => _selectedCourseId = id);
                        },
                        onResult: _message,
                      ),
                      _HomeworkTab(learning: learning, onResult: _message),
                      _AssignmentsTab(learning: learning, onResult: _message),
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

class _LearningHeader extends StatelessWidget {
  const _LearningHeader({required this.learning});

  final CourseLearningService learning;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Row(
        children: [
          if (canPop) ...[
            IconButton(
              onPressed: () => Navigator.maybePop(context),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.textPrimary,
              ),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: 10),
          ],
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PHASE 6 • COMPLETE MUSIC EDUCATION',
                  style: TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.25,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'HS MUSIC Learning',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 26,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.7,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: AppColors.primaryRed.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              children: [
                Text(
                  '${(learning.overallProgress * 100).round()}%',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'LEARNING',
                  style: TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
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

class _CoursesTab extends StatelessWidget {
  const _CoursesTab({
    required this.learning,
    required this.recommended,
    required this.onEnroll,
    required this.onOpen,
  });

  final CourseLearningService learning;
  final HsMusicCourse recommended;
  final ValueChanged<HsMusicCourse> onEnroll;
  final ValueChanged<HsMusicCourse> onOpen;

  @override
  Widget build(BuildContext context) {
    return _TabList(
      children: [
        _LearningHero(learning: learning, recommended: recommended),
        const SizedBox(height: 23),
        const _SectionTitle(
          title: 'Complete course library',
          subtitle:
              'Structured HS MUSIC pathways with lessons, exercises and assessments',
        ),
        const SizedBox(height: 12),
        ...learning.courses.map(
          (course) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _CourseCard(
              course: course,
              recommended: course.id == recommended.id,
              enrolled: learning.isEnrolled(course.id),
              progress: learning.progressFor(course.id),
              onAction: () => learning.isEnrolled(course.id)
                  ? onOpen(course)
                  : onEnroll(course),
            ),
          ),
        ),
      ],
    );
  }
}

class _LearningHero extends StatelessWidget {
  const _LearningHero({required this.learning, required this.recommended});

  final CourseLearningService learning;
  final HsMusicCourse recommended;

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
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.school_rounded, color: AppColors.white, size: 31),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Learn. Practise. Perform.',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Your recommended starting point is ${recommended.title}. Every completed lesson unlocks a practical exercise and homework.',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.82),
              fontSize: 10,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              _HeroMetric(
                value: '${learning.courses.length}',
                label: 'COURSES',
              ),
              const SizedBox(width: 10),
              _HeroMetric(
                value: '${learning.completedLessonCount}',
                label: 'LESSONS DONE',
              ),
              const SizedBox(width: 10),
              _HeroMetric(
                value: '${learning.pendingHomeworkCount}',
                label: 'HOMEWORK',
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.white,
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

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.recommended,
    required this.enrolled,
    required this.progress,
    required this.onAction,
  });

  final HsMusicCourse course;
  final bool recommended;
  final bool enrolled;
  final double progress;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      accent: recommended,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  _categoryIcon(course.category),
                  color: AppColors.brightRed,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            course.title,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (recommended)
                          const _SmallBadge(label: 'RECOMMENDED'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      course.subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            course.description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _CourseFact(
                icon: Icons.signal_cellular_alt_rounded,
                text: course.level,
              ),
              _CourseFact(
                icon: Icons.menu_book_rounded,
                text: '${course.totalLessons} lessons',
              ),
              _CourseFact(
                icon: Icons.calendar_month_rounded,
                text: '${course.estimatedWeeks} weeks',
              ),
              _CourseFact(
                icon: Icons.person_rounded,
                text: course.instructorName,
              ),
            ],
          ),
          if (enrolled) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: AppColors.surfaceLight,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.primaryRed,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${(progress * 100).round()}%',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: enrolled
                ? OutlinedButton.icon(
                    onPressed: onAction,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Continue course'),
                  )
                : FilledButton.icon(
                    onPressed: onAction,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add to My Learning'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CourseFact extends StatelessWidget {
  const _CourseFact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.brightRed, size: 12),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 7,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonsTab extends StatelessWidget {
  const _LessonsTab({
    required this.learning,
    required this.selectedCourse,
    required this.onCourseSelected,
    required this.onEnroll,
    required this.onLessonTap,
  });

  final CourseLearningService learning;
  final HsMusicCourse selectedCourse;
  final ValueChanged<String> onCourseSelected;
  final VoidCallback onEnroll;
  final ValueChanged<HsCourseLesson> onLessonTap;

  @override
  Widget build(BuildContext context) {
    final enrolled = learning.isEnrolled(selectedCourse.id);
    return _TabList(
      children: [
        const _SectionTitle(
          title: 'Structured lessons',
          subtitle: 'Complete each lesson in order to unlock the next step',
        ),
        const SizedBox(height: 12),
        _CourseSelector(
          courses: learning.enrolledCourses.isEmpty
              ? learning.courses
              : learning.enrolledCourses,
          selectedId: selectedCourse.id,
          onSelected: onCourseSelected,
        ),
        const SizedBox(height: 13),
        _CourseProgressHeader(course: selectedCourse, learning: learning),
        if (!enrolled) ...[
          const SizedBox(height: 13),
          _EmptyState(
            icon: Icons.lock_open_rounded,
            title: 'Add this course to begin',
            message:
                'Enrollment saves lesson progress, exercises, bookmarks and homework.',
            actionLabel: 'Add to My Learning',
            onAction: onEnroll,
          ),
        ] else ...[
          const SizedBox(height: 14),
          ...selectedCourse.modules.indexed.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ModuleCard(
                index: entry.$1 + 1,
                module: entry.$2,
                course: selectedCourse,
                learning: learning,
                onLessonTap: onLessonTap,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CourseSelector extends StatelessWidget {
  const _CourseSelector({
    required this.courses,
    required this.selectedId,
    required this.onSelected,
  });

  final List<HsMusicCourse> courses;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: courses
            .map(
              (course) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(course.title),
                  selected: course.id == selectedId,
                  onSelected: (_) => onSelected(course.id),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _CourseProgressHeader extends StatelessWidget {
  const _CourseProgressHeader({required this.course, required this.learning});

  final HsMusicCourse course;
  final CourseLearningService learning;

  @override
  Widget build(BuildContext context) {
    final progress = learning.progressFor(course.id);
    final completed =
        learning.enrollmentFor(course.id)?.completedLessonIds.length ?? 0;
    return _Panel(
      accent: true,
      child: Row(
        children: [
          Container(
            width: 55,
            height: 55,
            decoration: BoxDecoration(
              color: AppColors.primaryRed,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(_categoryIcon(course.category), color: AppColors.white),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: AppColors.surfaceLight,
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.primaryRed,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$completed/${course.totalLessons} lessons complete',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${(progress * 100).round()}%',
            style: const TextStyle(
              color: AppColors.brightRed,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.index,
    required this.module,
    required this.course,
    required this.learning,
    required this.onLessonTap,
  });

  final int index;
  final HsCourseModule module;
  final HsMusicCourse course;
  final CourseLearningService learning;
  final ValueChanged<HsCourseLesson> onLessonTap;

  @override
  Widget build(BuildContext context) {
    final completed = module.lessons
        .where((lesson) => learning.isLessonComplete(course.id, lesson.id))
        .length;
    return _Panel(
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(top: 8),
        iconColor: AppColors.brightRed,
        collapsedIconColor: AppColors.textSecondary,
        leading: CircleAvatar(
          backgroundColor: AppColors.primaryRed.withValues(alpha: 0.16),
          foregroundColor: AppColors.brightRed,
          child: Text(
            '$index',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        title: Text(
          module.title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
        subtitle: Text(
          '$completed/${module.lessons.length} lessons complete',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 8),
        ),
        children: module.lessons
            .map(
              (lesson) => _LessonTile(
                lesson: lesson,
                complete: learning.isLessonComplete(course.id, lesson.id),
                locked: !learning.isLessonUnlocked(course.id, lesson.id),
                bookmarked: learning.isBookmarked(course.id, lesson.id),
                onTap: () => onLessonTap(lesson),
                onBookmark: () => learning.toggleBookmark(course.id, lesson.id),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.lesson,
    required this.complete,
    required this.locked,
    required this.bookmarked,
    required this.onTap,
    required this.onBookmark,
  });

  final HsCourseLesson lesson;
  final bool complete;
  final bool locked;
  final bool bookmarked;
  final VoidCallback onTap;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        onTap: locked ? null : onTap,
        contentPadding: const EdgeInsets.fromLTRB(12, 5, 5, 5),
        leading: Icon(
          complete
              ? Icons.check_circle_rounded
              : locked
              ? Icons.lock_rounded
              : Icons.play_circle_rounded,
          color: complete
              ? const Color(0xFF57D68D)
              : locked
              ? AppColors.textSecondary
              : AppColors.brightRed,
        ),
        title: Text(
          lesson.title,
          style: TextStyle(
            color: locked ? AppColors.textSecondary : AppColors.textPrimary,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        subtitle: Text(
          '${lesson.format.label} • ${lesson.durationMinutes} min',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 7),
        ),
        trailing: IconButton(
          onPressed: locked ? null : onBookmark,
          icon: Icon(
            bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            size: 19,
          ),
          color: AppColors.brightRed,
        ),
      ),
    );
  }
}

class _ExercisesTab extends StatelessWidget {
  const _ExercisesTab({
    required this.learning,
    required this.selectedCourse,
    required this.onCourseSelected,
    required this.onResult,
  });

  final CourseLearningService learning;
  final HsMusicCourse selectedCourse;
  final ValueChanged<String> onCourseSelected;
  final ValueChanged<CourseLearningActionResult> onResult;

  @override
  Widget build(BuildContext context) {
    final enrolled = learning.enrolledCourses;
    return _TabList(
      children: [
        const _SectionTitle(
          title: 'Guided exercises',
          subtitle: 'Practical work attached to every course lesson',
        ),
        const SizedBox(height: 12),
        if (enrolled.isEmpty)
          const _EmptyState(
            icon: Icons.fitness_center_rounded,
            title: 'No active course yet',
            message: 'Add a course to unlock its guided exercise library.',
          )
        else ...[
          _CourseSelector(
            courses: enrolled,
            selectedId: selectedCourse.id,
            onSelected: onCourseSelected,
          ),
          const SizedBox(height: 13),
          ...selectedCourse.lessons.map((lesson) {
            final unlocked = learning.isLessonUnlocked(
              selectedCourse.id,
              lesson.id,
            );
            final complete = learning.isExerciseComplete(
              selectedCourse.id,
              lesson.id,
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ExerciseCard(
                lesson: lesson,
                unlocked: unlocked,
                complete: complete,
                onToggle: () async {
                  onResult(
                    await learning.toggleExercise(selectedCourse.id, lesson.id),
                  );
                },
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    required this.lesson,
    required this.unlocked,
    required this.complete,
    required this.onToggle,
  });

  final HsCourseLesson lesson;
  final bool unlocked;
  final bool complete;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            complete
                ? Icons.task_alt_rounded
                : unlocked
                ? Icons.fitness_center_rounded
                : Icons.lock_rounded,
            color: complete
                ? const Color(0xFF57D68D)
                : unlocked
                ? AppColors.brightRed
                : AppColors.textSecondary,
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
                        lesson.exerciseTitle,
                        style: TextStyle(
                          color: unlocked
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '${lesson.exerciseMinutes} min',
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  lesson.exerciseInstructions,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 9),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: unlocked ? onToggle : null,
                    icon: Icon(
                      complete ? Icons.refresh_rounded : Icons.check_rounded,
                      size: 17,
                    ),
                    label: Text(complete ? 'Reopen' : 'Mark complete'),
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

class _HomeworkTab extends StatelessWidget {
  const _HomeworkTab({required this.learning, required this.onResult});

  final CourseLearningService learning;
  final ValueChanged<CourseLearningActionResult> onResult;

  @override
  Widget build(BuildContext context) {
    return _TabList(
      children: [
        const _SectionTitle(
          title: 'Course homework',
          subtitle: 'Every completed lesson creates a focused seven-day task',
        ),
        const SizedBox(height: 12),
        if (learning.homework.isEmpty)
          const _EmptyState(
            icon: Icons.assignment_outlined,
            title: 'No homework yet',
            message:
                'Complete your first course lesson and its homework will appear here.',
          )
        else
          ...learning.homework.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _HomeworkCard(
                homework: item,
                course: learning.courseById(item.courseId),
                onComplete: () async {
                  final note = await _requestNote(
                    context,
                    title: 'Complete homework',
                    hint: 'What improved during this homework?',
                    buttonLabel: 'Complete homework',
                  );
                  if (note == null) return;
                  onResult(
                    await learning.completeHomework(item.id, studentNote: note),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _HomeworkCard extends StatelessWidget {
  const _HomeworkCard({
    required this.homework,
    required this.course,
    required this.onComplete,
  });

  final StudentHomework homework;
  final HsMusicCourse? course;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final complete = homework.status == LearningWorkStatus.completed;
    return _Panel(
      accent: !complete,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                complete ? Icons.task_alt_rounded : Icons.assignment_rounded,
                color: complete ? const Color(0xFF57D68D) : AppColors.brightRed,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      homework.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${course?.title ?? 'HS MUSIC Course'} • Due ${_date(homework.dueAt)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusBadge(status: homework.status),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            homework.instructions,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              height: 1.45,
            ),
          ),
          if (homework.studentNote?.isNotEmpty == true) ...[
            const SizedBox(height: 9),
            Text(
              'MY NOTE • ${homework.studentNote}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (!complete) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onComplete,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Complete homework'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AssignmentsTab extends StatelessWidget {
  const _AssignmentsTab({required this.learning, required this.onResult});

  final CourseLearningService learning;
  final ValueChanged<CourseLearningActionResult> onResult;

  @override
  Widget build(BuildContext context) {
    return _TabList(
      children: [
        const _SectionTitle(
          title: 'Teacher Assignments',
          subtitle:
              'Tasks published through the HS MUSIC Teacher lesson planner',
        ),
        const SizedBox(height: 12),
        if (learning.teacherAssignments.isEmpty)
          _EmptyState(
            icon: Icons.assignment_ind_outlined,
            title: 'No teacher assignment yet',
            message:
                'When your teacher publishes a lesson plan, it will arrive here automatically.',
            actionLabel: 'Open Teacher Hub',
            onAction: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TeacherHubScreen(),
                ),
              );
            },
          )
        else
          ...learning.teacherAssignments.map(
            (assignment) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AssignmentCard(
                assignment: assignment,
                onStart: () async {
                  onResult(
                    await learning.startTeacherAssignment(assignment.id),
                  );
                },
                onSubmit: () async {
                  final note = await _requestNote(
                    context,
                    title: 'Submit assignment',
                    hint:
                        'Add practice details, recording name or submission note',
                    buttonLabel: 'Submit to teacher',
                  );
                  if (note == null) return;
                  onResult(
                    await learning.submitTeacherAssignment(
                      assignment.id,
                      submissionNote: note,
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({
    required this.assignment,
    required this.onStart,
    required this.onSubmit,
  });

  final TeacherCourseAssignment assignment;
  final VoidCallback onStart;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final submitted =
        assignment.status == LearningWorkStatus.submitted ||
        assignment.status == LearningWorkStatus.reviewed ||
        assignment.status == LearningWorkStatus.completed;
    return _Panel(
      accent: !submitted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.primaryRed,
                child: Icon(Icons.school_rounded, color: AppColors.white),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assignment.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${assignment.courseLabel} • ${assignment.batchName}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusBadge(status: assignment.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            assignment.instructions,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _CourseFact(
                icon: Icons.person_rounded,
                text: assignment.assignedBy,
              ),
              _CourseFact(
                icon: Icons.timer_rounded,
                text: '${assignment.durationMinutes} min',
              ),
              _CourseFact(
                icon: Icons.event_rounded,
                text: 'Due ${_date(assignment.dueAt)}',
              ),
            ],
          ),
          if (assignment.submissionNote?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              'SUBMISSION • ${assignment.submissionNote}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (!submitted) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (assignment.status == LearningWorkStatus.assigned) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onStart,
                      child: const Text('Start'),
                    ),
                  ),
                  const SizedBox(width: 9),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: onSubmit,
                    child: const Text('Submit'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LessonDetailSheet extends StatelessWidget {
  const _LessonDetailSheet({
    required this.learning,
    required this.course,
    required this.lesson,
    required this.onResult,
  });

  final CourseLearningService learning;
  final HsMusicCourse course;
  final HsCourseLesson lesson;
  final ValueChanged<CourseLearningActionResult> onResult;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final complete = learning.isLessonComplete(course.id, lesson.id);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottom),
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
                color: AppColors.textSecondary,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 19),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.format.label,
                      style: const TextStyle(
                        color: AppColors.brightRed,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      lesson.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            lesson.summary,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle(
            title: 'Lesson outcomes',
            subtitle: 'Complete these outcomes before marking the lesson done',
          ),
          const SizedBox(height: 10),
          ...lesson.objectives.map(
            (objective) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppColors.brightRed,
                    size: 18,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      objective,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 10,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _Panel(
            accent: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lesson.exerciseTitle,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  lesson.exerciseInstructions,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${lesson.exerciseMinutes} guided minutes',
                  style: const TextStyle(
                    color: AppColors.brightRed,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: complete
                  ? null
                  : () async {
                      final result = await learning.completeLesson(
                        course.id,
                        lesson.id,
                      );
                      onResult(result);
                      if (result.success && context.mounted) {
                        Navigator.maybePop(context);
                      }
                    },
              icon: Icon(
                complete ? Icons.task_alt_rounded : Icons.check_rounded,
              ),
              label: Text(complete ? 'Lesson completed' : 'Complete lesson'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final LearningWorkStatus status;

  @override
  Widget build(BuildContext context) {
    final success =
        status == LearningWorkStatus.completed ||
        status == LearningWorkStatus.submitted ||
        status == LearningWorkStatus.reviewed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: success
            ? const Color(0xFF57D68D).withValues(alpha: 0.14)
            : AppColors.primaryRed.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        status.label.toUpperCase(),
        style: TextStyle(
          color: success ? const Color(0xFF57D68D) : AppColors.brightRed,
          fontSize: 6,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  const _SmallBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryRed,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 6,
          fontWeight: FontWeight.w900,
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
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 9,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        children: [
          Icon(icon, color: AppColors.brightRed, size: 39),
          const SizedBox(height: 11),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 13),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.accent = false});

  final Widget child;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: accent
              ? AppColors.primaryRed.withValues(alpha: 0.38)
              : AppColors.border,
        ),
      ),
      child: child,
    );
  }
}

class _TabList extends StatelessWidget {
  const _TabList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
      children: children,
    );
  }
}

class _LearningBackground extends StatelessWidget {
  const _LearningBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF110306), AppColors.black, Color(0xFF020202)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SizedBox.expand(),
    );
  }
}

IconData _categoryIcon(HsCourseCategory category) => switch (category) {
  HsCourseCategory.singing => Icons.mic_rounded,
  HsCourseCategory.guitar => Icons.music_note_rounded,
  HsCourseCategory.piano => Icons.piano_rounded,
  HsCourseCategory.dance => Icons.directions_run_rounded,
};

String _date(DateTime value) {
  final local = value.toLocal();
  return '${local.day}/${local.month}/${local.year}';
}

Future<String?> _requestNote(
  BuildContext context, {
  required String title,
  required String hint,
  required String buttonLabel,
}) async {
  final controller = TextEditingController();
  final result = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final bottom = MediaQuery.viewInsetsOf(sheetContext).bottom;
      return Container(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 22 + bottom),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 13),
            TextField(
              controller: controller,
              minLines: 3,
              maxLines: 5,
              autofocus: true,
              decoration: InputDecoration(hintText: hint),
            ),
            const SizedBox(height: 13),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () =>
                    Navigator.pop(sheetContext, controller.text.trim()),
                child: Text(buttonLabel),
              ),
            ),
          ],
        ),
      );
    },
  );
  controller.dispose();
  return result;
}
