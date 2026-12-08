import 'package:flutter/material.dart';

import '../../../../core/utils/firebase_error_message.dart';
import '../../../../shared/widgets/select_subject_prompt.dart';
import '../../data/learning_curriculum.dart';
import '../../data/learning_language.dart';
import '../../data/learning_progress_repository.dart';
import 'quizzes_page.dart';

class LessonsPage extends StatelessWidget {
  final String userId;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;
  final VoidCallback? onChooseSubjects;

  const LessonsPage({
    super.key,
    required this.userId,
    this.progressRepository = const LearningProgressRepository(),
    this.language = LearningLanguage.english,
    this.onChooseSubjects,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LearningProgress>(
      stream: progressRepository.watch(userId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SelectableText(
                firebaseErrorMessage(
                  snapshot.error!,
                  action: 'Loading lesson progress',
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final progress = snapshot.data!;
        if (progress.selectedSubjectIds.isEmpty) {
          return SelectSubjectPrompt(
            message:
                'Select a subject to see its lessons and learning content.',
            onChooseSubjects: onChooseSubjects,
          );
        }

        final lessons = LearningCurriculum.lessons
            .where(
              (lesson) =>
                  progress.selectedSubjectIds.contains(lesson.subjectId),
            )
            .toList();

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Your lessons',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              language.isKhmer
                  ? 'បើកមេរៀនណាមួយដើម្បីសិក្សា ហើយធ្វើតេស្តនៅពេលដោះសោរ។'
                  : 'Open any lesson to study, then take its test when unlocked.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            for (final lesson in lessons)
              _LessonCard(
                lesson: lesson,
                quizUnlocked: progress.unlockedLessonIds.contains(lesson.id),
                started: progress.startedLessonIds.contains(lesson.id),
                completed:
                    progress.completedLessonIds.contains(lesson.id) ||
                    progress.passedQuizIds.contains(
                      LearningCurriculum.quizForLesson(lesson.id)?.id,
                    ),
                passed: progress.passedQuizIds.contains(
                  LearningCurriculum.quizForLesson(lesson.id)?.id,
                ),
                userId: userId,
                progressRepository: progressRepository,
                language: language,
              ),
          ],
        );
      },
    );
  }
}

class _LessonCard extends StatelessWidget {
  final LessonDefinition lesson;
  final bool quizUnlocked;
  final bool started;
  final bool completed;
  final bool passed;
  final String userId;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const _LessonCard({
    required this.lesson,
    required this.quizUnlocked,
    required this.started,
    required this.completed,
    required this.passed,
    required this.userId,
    required this.progressRepository,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: scheme.primaryContainer,
          child: Icon(
            Icons.menu_book_rounded,
            color: scheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          lesson.titleFor(language),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${lesson.subjectFor(language)} · ${lesson.levelFor(language)} · '
            '${lesson.durationFor(language)}'
            '${completed
                ? (language.isKhmer ? ' · បានបញ្ចប់' : ' · Completed')
                : started
                ? (language.isKhmer ? ' · កំពុងរៀន' : ' · In progress')
                : ''}'
            '${passed ? (language.isKhmer ? ' · តេស្តជាប់' : ' · Quiz passed') : ''}',
          ),
        ),
        trailing: Icon(
          completed
              ? Icons.check_circle_rounded
              : started
              ? Icons.play_circle_outline_rounded
              : Icons.chevron_right_rounded,
          color: completed ? scheme.tertiary : scheme.onSurfaceVariant,
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LessonDetailScreen(
              userId: userId,
              lesson: lesson,
              quizUnlocked: quizUnlocked,
              progressRepository: progressRepository,
              language: language,
            ),
          ),
        ),
      ),
    );
  }
}

class LessonDetailScreen extends StatefulWidget {
  final String userId;
  final LessonDefinition lesson;
  final bool quizUnlocked;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const LessonDetailScreen({
    super.key,
    required this.userId,
    required this.lesson,
    required this.quizUnlocked,
    this.progressRepository = const LearningProgressRepository(),
    this.language = LearningLanguage.english,
  });

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  bool _isCompleting = false;
  bool _isCompletedLocally = false;

  @override
  void initState() {
    super.initState();
    _markStarted();
  }

  Future<void> _markStarted() async {
    try {
      await widget.progressRepository.markLessonStarted(
        userId: widget.userId,
        lessonId: widget.lesson.id,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            firebaseErrorMessage(error, action: 'Saving lesson progress'),
          ),
        ),
      );
    }
  }

  Future<void> _markCompleted() async {
    setState(() => _isCompleting = true);
    try {
      await widget.progressRepository.markLessonCompleted(
        userId: widget.userId,
        lessonId: widget.lesson.id,
      );
      if (!mounted) return;
      setState(() => _isCompletedLocally = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.language.isKhmer
                ? 'បានសម្គាល់មេរៀនថាបានបញ្ចប់។'
                : 'Lesson marked as complete.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            firebaseErrorMessage(error, action: 'Completing lesson'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isCompleting = false);
    }
  }

  void _openLesson(LessonDefinition lesson, LearningProgress progress) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LessonDetailScreen(
          userId: widget.userId,
          lesson: lesson,
          quizUnlocked: progress.unlockedLessonIds.contains(lesson.id),
          progressRepository: widget.progressRepository,
          language: widget.language,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lesson = widget.lesson;
    final language = widget.language;
    final progressRepository = widget.progressRepository;
    final quiz = LearningCurriculum.quizForLesson(lesson.id);
    final localizedQuiz = quiz == null
        ? null
        : LearningCurriculum.quizForLanguage(quiz, language);
    final subjectLessons = LearningCurriculum.lessonsForSubject(
      lesson.subjectId,
    );
    final lessonIndex = subjectLessons.indexOf(lesson);

    return Scaffold(
      appBar: AppBar(title: Text(lesson.titleFor(language))),
      body: StreamBuilder<LearningProgress>(
        stream: progressRepository.watch(widget.userId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SelectableText(
                  firebaseErrorMessage(
                    snapshot.error!,
                    action: 'Loading lesson progress',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final progress = snapshot.data!;
          final isCompleted =
              _isCompletedLocally ||
              progress.completedLessonIds.contains(lesson.id);
          final isQuizUnlocked =
              progress.unlockedLessonIds.contains(lesson.id) ||
              widget.quizUnlocked;
          final completedInSubject = subjectLessons
              .where((item) => progress.completedLessonIds.contains(item.id))
              .length;
          final showDetailedMathSections =
              language.isKhmer &&
              lesson.subjectId == LearningSubjectIds.mathematicsBasic;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      scheme.primary,
                      Color.lerp(scheme.primary, const Color(0xFFA783FF), 0.6)!,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.subjectFor(language).toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lesson.titleFor(language),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lesson.summaryFor(language),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _LessonMetaChip(
                          icon: Icons.menu_book_rounded,
                          label: '${lessonIndex + 1}/${subjectLessons.length}',
                        ),
                        _LessonMetaChip(
                          icon: Icons.signal_cellular_alt_rounded,
                          label: lesson.levelFor(language),
                        ),
                        _LessonMetaChip(
                          icon: Icons.schedule_rounded,
                          label: lesson.durationFor(language),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              language.isKhmer
                                  ? 'វឌ្ឍនភាពមេរៀន'
                                  : 'Lesson progress',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '$completedInSubject/${subjectLessons.length}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: subjectLessons.isEmpty
                              ? 0
                              : completedInSubject / subjectLessons.length,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (lesson.concepts.isNotEmpty) ...[
                        Text(
                          language.isKhmer ? 'គោលគំនិតសំខាន់ៗ' : 'Key concepts',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final concept in lesson.concepts)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: scheme.tertiary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${concept.term}: '
                                    '${lesson.conceptMeaningFor(concept, language)}',
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              if (showDetailedMathSections)
                for (final section in lesson.sections)
                  Card(
                    margin: const EdgeInsets.only(top: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            section.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(section.body),
                          if (section.keyPoints.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            for (final point in section.keyPoints)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 7),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.circle,
                                      size: 7,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(point)),
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
              if (localizedQuiz != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: isQuizUnlocked
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => QuizInstructionsScreen(
                              userId: widget.userId,
                              quiz: localizedQuiz,
                              progressRepository: progressRepository,
                              language: language,
                            ),
                          ),
                        )
                      : null,
                  icon: Icon(
                    isQuizUnlocked
                        ? Icons.quiz_rounded
                        : Icons.lock_outline_rounded,
                  ),
                  label: Text(
                    isQuizUnlocked
                        ? language.isKhmer
                              ? 'ចាប់ផ្តើមតេស្ត'
                              : 'Take ${localizedQuiz.title}'
                        : language.isKhmer
                        ? 'តេស្តជាប់សោរ'
                        : 'Test locked',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: isCompleted || _isCompleting ? null : _markCompleted,
                icon: _isCompleting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.task_alt_rounded,
                      ),
                label: Text(
                  isCompleted
                      ? language.isKhmer
                            ? 'បានបញ្ចប់'
                            : 'Lesson completed'
                      : language.isKhmer
                      ? 'សម្គាល់ថាបានបញ្ចប់'
                      : 'Mark as completed',
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: lessonIndex > 0
                          ? () => _openLesson(
                              subjectLessons[lessonIndex - 1],
                              progress,
                            )
                          : null,
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text(language.isKhmer ? 'មុន' : 'Previous'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: lessonIndex + 1 < subjectLessons.length
                          ? () => _openLesson(
                              subjectLessons[lessonIndex + 1],
                              progress,
                            )
                          : null,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(language.isKhmer ? 'បន្ទាប់' : 'Next lesson'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LessonMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _LessonMetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
