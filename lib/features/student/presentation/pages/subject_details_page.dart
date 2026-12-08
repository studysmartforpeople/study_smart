import 'package:flutter/material.dart';

import '../../../../core/utils/firebase_error_message.dart';
import '../../data/learning_curriculum.dart';
import '../../data/learning_language.dart';
import '../../data/learning_progress_repository.dart';
import 'learning_subject_style.dart';
import 'lessons_page.dart';
import 'quizzes_page.dart';

class SubjectDetailsPage extends StatefulWidget {
  final String userId;
  final LearningSubject subject;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const SubjectDetailsPage({
    super.key,
    required this.userId,
    required this.subject,
    this.progressRepository = const LearningProgressRepository(),
    this.language = LearningLanguage.english,
  });

  @override
  State<SubjectDetailsPage> createState() => _SubjectDetailsPageState();
}

class _SubjectDetailsPageState extends State<SubjectDetailsPage> {
  bool _isSavingSelection = false;

  Future<void> _toggleSubject(bool selected) async {
    setState(() => _isSavingSelection = true);
    try {
      await widget.progressRepository.setSubjectSelected(
        userId: widget.userId,
        subjectId: widget.subject.id,
        selected: !selected,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            firebaseErrorMessage(error, action: 'Updating selected subjects'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSavingSelection = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lessons = LearningCurriculum.lessonsForSubject(widget.subject.id);
    final quizzes = lessons
        .map((lesson) => LearningCurriculum.quizForLesson(lesson.id))
        .whereType<QuizDefinition>()
        .toList();
    final color = subjectColorForId(widget.subject.id);

    return Scaffold(
      appBar: AppBar(title: Text(widget.subject.name)),
      body: StreamBuilder<LearningProgress>(
        stream: widget.progressRepository.watch(widget.userId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SelectableText(
                  firebaseErrorMessage(
                    snapshot.error!,
                    action: 'Loading subject progress',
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
          final isSelected = progress.selectedSubjectIds.contains(
            widget.subject.id,
          );
          final completedLessons = lessons.where((lesson) {
            final quiz = LearningCurriculum.quizForLesson(lesson.id);
            return progress.completedLessonIds.contains(lesson.id) ||
                (quiz != null && progress.passedQuizIds.contains(quiz.id));
          }).length;
          final progressValue = lessons.isEmpty
              ? 0.0
              : completedLessons / lessons.length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.72)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        subjectIconForId(widget.subject.id),
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.subject.name,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.subject.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _SubjectHeroMetric(
                          value: '$completedLessons/${lessons.length}',
                          label: 'Lessons done',
                        ),
                        const SizedBox(width: 20),
                        _SubjectHeroMetric(
                          value: '${quizzes.length}',
                          label: 'Quizzes',
                        ),
                        const Spacer(),
                        SizedBox(
                          width: 54,
                          height: 54,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: progressValue,
                                strokeWidth: 5,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.2,
                                ),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                              Text(
                                '${(progressValue * 100).round()}%',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Learning progress',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${lessons.length - completedLessons} lessons left',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progressValue,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _isSavingSelection
                            ? null
                            : () => _toggleSubject(isSelected),
                        icon: _isSavingSelection
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                isSelected
                                    ? Icons.remove_circle_outline_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                        label: Text(
                          isSelected ? 'Remove subject' : 'Start learning',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Learning objectives',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              for (final lesson in lessons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 19,
                        color: scheme.tertiary,
                      ),
                      const SizedBox(width: 9),
                      Expanded(child: Text(lesson.summaryFor(widget.language))),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                'Lessons',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              for (var index = 0; index < lessons.length; index++)
                _SubjectLessonTile(
                  lesson: lessons[index],
                  index: index,
                  completed:
                      progress.completedLessonIds.contains(lessons[index].id) ||
                      progress.passedQuizIds.contains(
                        LearningCurriculum.quizForLesson(lessons[index].id)?.id,
                      ),
                  started: progress.startedLessonIds.contains(
                    lessons[index].id,
                  ),
                  quizUnlocked: progress.unlockedLessonIds.contains(
                    lessons[index].id,
                  ),
                  userId: widget.userId,
                  progressRepository: widget.progressRepository,
                  language: widget.language,
                ),
              Text(
                'Related quizzes',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              for (final quiz in quizzes)
                _SubjectQuizTile(
                  quiz: LearningCurriculum.quizForLanguage(
                    quiz,
                    widget.language,
                  ),
                  unlocked: progress.unlockedLessonIds.contains(quiz.lessonId),
                  userId: widget.userId,
                  progressRepository: widget.progressRepository,
                  language: widget.language,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SubjectHeroMetric extends StatelessWidget {
  final String value;
  final String label;

  const _SubjectHeroMetric({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Colors.white.withValues(alpha: 0.82)),
        ),
      ],
    );
  }
}

class _SubjectLessonTile extends StatelessWidget {
  final LessonDefinition lesson;
  final int index;
  final bool completed;
  final bool started;
  final bool quizUnlocked;
  final String userId;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const _SubjectLessonTile({
    required this.lesson,
    required this.index,
    required this.completed,
    required this.started,
    required this.quizUnlocked,
    required this.userId,
    required this.progressRepository,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final icon = completed
        ? Icons.check_circle_rounded
        : started
        ? Icons.play_circle_outline_rounded
        : Icons.radio_button_unchecked_rounded;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: completed
              ? scheme.tertiaryContainer
              : scheme.primaryContainer,
          child: completed
              ? Icon(icon, color: scheme.tertiary)
              : Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        title: Text(
          lesson.titleFor(language),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${lesson.levelFor(language)} · ${lesson.durationFor(language)}',
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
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

class _SubjectQuizTile extends StatelessWidget {
  final QuizDefinition quiz;
  final bool unlocked;
  final String userId;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const _SubjectQuizTile({
    required this.quiz,
    required this.unlocked,
    required this.userId,
    required this.progressRepository,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          unlocked ? Icons.quiz_rounded : Icons.lock_outline_rounded,
          color: unlocked ? scheme.primary : scheme.onSurfaceVariant,
        ),
        title: Text(quiz.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${quiz.questions.length} questions'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: unlocked
            ? () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => QuizInstructionsScreen(
                    userId: userId,
                    quiz: quiz,
                    progressRepository: progressRepository,
                    language: language,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
