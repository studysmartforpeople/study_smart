import 'package:flutter/material.dart';

import '../../../../core/utils/firebase_error_message.dart';
import '../../../../shared/widgets/select_subject_prompt.dart';
import '../../data/learning_curriculum.dart';
import '../../data/learning_language.dart';
import '../../data/learning_progress_repository.dart';

class QuizzesPage extends StatefulWidget {
  final String userId;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;
  final VoidCallback? onChooseSubjects;

  const QuizzesPage({
    super.key,
    required this.userId,
    this.progressRepository = const LearningProgressRepository(),
    this.language = LearningLanguage.english,
    this.onChooseSubjects,
  });

  @override
  State<QuizzesPage> createState() => _QuizzesPageState();
}

class _QuizzesPageState extends State<QuizzesPage> {
  String _category = 'All';
  bool _showHistory = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LearningProgress>(
      stream: widget.progressRepository.watch(widget.userId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SelectableText(
                firebaseErrorMessage(
                  snapshot.error!,
                  action: 'Loading quiz progress',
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
            message: 'Choose a subject to see its lesson quizzes and results.',
            onChooseSubjects: widget.onChooseSubjects,
          );
        }

        final selectedQuizzes = LearningCurriculum.quizzes.where((quiz) {
          final lesson = LearningCurriculum.lessonById(quiz.lessonId);
          return progress.selectedSubjectIds.contains(lesson.subjectId);
        }).toList();
        final hasMath = progress.selectedSubjectIds.contains(
          LearningSubjectIds.mathematicsBasic,
        );
        final categories = <String>[
          'All',
          if (hasMath) ...[
            'Addition',
            'Subtraction',
            'Multiplication',
            'Division',
          ],
        ];
        if (!categories.contains(_category)) {
          _category = 'All';
        }
        final quizzes = selectedQuizzes.where((quiz) {
          if (_category == 'All') return true;
          return _mathCategoriesForQuiz(quiz).contains(_category);
        }).toList();
        final totalQuizzes = LearningCurriculum.quizzes.length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            Text(
              'Your quizzes',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose a practice category and earn credits as you learn.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment<bool>(
                  value: false,
                  icon: Icon(Icons.quiz_rounded),
                  label: Text('Practice'),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: Icon(Icons.history_rounded),
                  label: Text('History'),
                ),
              ],
              selected: {_showHistory},
              onSelectionChanged: (selection) =>
                  setState(() => _showHistory = selection.single),
            ),
            if (_showHistory) ...[
              const SizedBox(height: 16),
              _QuizAttemptHistory(
                userId: widget.userId,
                progressRepository: widget.progressRepository,
                language: widget.language,
              ),
            ] else ...[
              if (hasMath) ...[
                const SizedBox(height: 16),
                _MathCategoryPicker(
                  categories: categories,
                  selected: _category,
                  language: widget.language,
                  onSelected: (category) =>
                      setState(() => _category = category),
                ),
              ],
              const SizedBox(height: 18),
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface
                                  .withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.workspace_premium_rounded,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${progress.credits} credits earned',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '$totalQuizzes quizzes in your learning library',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: (progress.credits / totalQuizzes)
                              .clamp(0.0, 1.0)
                              .toDouble(),
                          minHeight: 7,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer
                              .withValues(alpha: 0.12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Pass a quiz with ${LearningCurriculum.passScore}% to '
                        'earn a credit and unlock the next lesson.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (final quiz in quizzes)
                _QuizCard(
                  quiz: quiz,
                  progress: progress,
                  userId: widget.userId,
                  progressRepository: widget.progressRepository,
                  language: widget.language,
                ),
            ],
          ],
        );
      },
    );
  }
}

class QuizInstructionsScreen extends StatelessWidget {
  final String userId;
  final QuizDefinition quiz;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const QuizInstructionsScreen({
    super.key,
    required this.userId,
    required this.quiz,
    required this.progressRepository,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lesson = LearningCurriculum.lessonById(quiz.lessonId);
    final isKhmer = language.isKhmer;

    return Scaffold(
      appBar: AppBar(
        title: Text(isKhmer ? 'ការណែនាំតេស្ត' : 'Quiz instructions'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [scheme.primary, const Color(0xFF9867F5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.workspace_premium_rounded,
                  color: Colors.white.withValues(alpha: 0.9),
                  size: 32,
                ),
                const SizedBox(height: 12),
                Text(
                  lesson.subjectFor(language),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  quiz.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  lesson.summaryFor(language),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _QuizInfoCard(
                  icon: Icons.help_outline_rounded,
                  label: isKhmer ? 'សំណួរ' : 'Questions',
                  value: '${quiz.questions.length}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuizInfoCard(
                  icon: Icons.flag_outlined,
                  label: isKhmer ? 'ពិន្ទុជាប់' : 'Pass score',
                  value: '${LearningCurriculum.passScore}%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuizInfoCard(
                  icon: Icons.signal_cellular_alt_rounded,
                  label: isKhmer ? 'កម្រិត' : 'Difficulty',
                  value: lesson.levelFor(language),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuizInfoCard(
                  icon: Icons.timer_outlined,
                  label: isKhmer ? 'ពេលវេលា' : 'Time limit',
                  value: isKhmer ? 'មិនកំណត់' : 'Untimed',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isKhmer ? 'មុនពេលចាប់ផ្តើម' : 'Before you start',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _InstructionLine(
                    text: isKhmer
                        ? 'ជ្រើសចម្លើយមួយសម្រាប់សំណួរនីមួយៗ។'
                        : 'Choose one answer for each question.',
                  ),
                  _InstructionLine(
                    text: isKhmer
                        ? 'អ្នកអាចត្រឡប់ទៅសំណួរមុន និងពិនិត្យចម្លើយបាន។'
                        : 'You can move between questions and review your answers.',
                  ),
                  _InstructionLine(
                    text: isKhmer
                        ? 'សំណួរដែលមិនឆ្លើយ នឹងមិនទទួលពិន្ទុ។'
                        : 'Unanswered questions count as incorrect.',
                  ),
                  _InstructionLine(
                    text: isKhmer
                        ? 'ត្រូវបានពិន្ទុ ${LearningCurriculum.passScore}% ដើម្បីជាប់។'
                        : 'Score at least ${LearningCurriculum.passScore}% to pass.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QuizAttemptScreen(
                  userId: userId,
                  quiz: quiz,
                  progressRepository: progressRepository,
                  language: language,
                ),
              ),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(isKhmer ? 'ចាប់ផ្តើមតេស្ត' : 'Start quiz'),
          ),
        ],
      ),
    );
  }
}

class _QuizInfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _QuizInfoCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: scheme.primary),
            const SizedBox(height: 10),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstructionLine extends StatelessWidget {
  final String text;

  const _InstructionLine({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_rounded,
            size: 18,
            color: Theme.of(context).colorScheme.tertiary,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _QuizAttemptHistory extends StatelessWidget {
  final String userId;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const _QuizAttemptHistory({
    required this.userId,
    required this.progressRepository,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QuizAttemptRecord>>(
      stream: progressRepository.watchQuizAttempts(userId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return SelectableText(
            firebaseErrorMessage(
              snapshot.error!,
              action: 'Loading quiz history',
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 38,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    language.isKhmer
                        ? 'មិនទាន់មានប្រវត្តិតេស្តទេ។'
                        : 'No quiz attempts yet.',
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            for (final attempt in snapshot.data!)
              _QuizAttemptTile(
                attempt: attempt,
                progressRepository: progressRepository,
                userId: userId,
              ),
          ],
        );
      },
    );
  }
}

class _QuizAttemptTile extends StatelessWidget {
  final QuizAttemptRecord attempt;
  final LearningProgressRepository progressRepository;
  final String userId;

  const _QuizAttemptTile({
    required this.attempt,
    required this.progressRepository,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final baseQuiz = LearningCurriculum.quizById(attempt.quizId);
    final quiz = LearningCurriculum.quizForLanguage(baseQuiz, attempt.language);
    final passed = attempt.score >= LearningCurriculum.passScore;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: passed
              ? Theme.of(context).colorScheme.tertiaryContainer
              : Theme.of(context).colorScheme.secondaryContainer,
          child: Icon(
            passed ? Icons.check_rounded : Icons.refresh_rounded,
            color: passed
                ? Theme.of(context).colorScheme.tertiary
                : Theme.of(context).colorScheme.secondary,
          ),
        ),
        title: Text(quiz.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          attempt.attemptedAt == null
              ? 'Attempt date unavailable'
              : _formatAttemptDate(attempt.attemptedAt!),
        ),
        trailing: Text(
          '${attempt.score}%',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: passed
                ? Theme.of(context).colorScheme.tertiary
                : Theme.of(context).colorScheme.error,
            fontWeight: FontWeight.w800,
          ),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => QuizReviewScreen(
              quiz: quiz,
              answers: attempt.answers,
              score: attempt.score,
              elapsedSeconds: attempt.elapsedSeconds,
              userId: userId,
              progressRepository: progressRepository,
            ),
          ),
        ),
      ),
    );
  }
}

String _formatAttemptDate(DateTime dateTime) {
  final local = dateTime.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.year}-$month-$day $hour:$minute';
}

Set<String> _mathCategoriesForQuiz(QuizDefinition quiz) {
  switch (quiz.lessonId) {
    case 'math_addition_subtraction':
      return {'Addition', 'Subtraction'};
    case 'math_multiplication':
      return {'Multiplication'};
    case 'math_division':
      return {'Division'};
    default:
      return const {};
  }
}

class _MathCategoryPicker extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final LearningLanguage language;
  final ValueChanged<String> onSelected;

  const _MathCategoryPicker({
    required this.categories,
    required this.selected,
    required this.language,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category == selected;
          final icon = switch (category) {
            'Addition' => Icons.add_rounded,
            'Subtraction' => Icons.remove_rounded,
            'Multiplication' => Icons.close_rounded,
            'Division' => Icons.percent_rounded,
            _ => Icons.grid_view_rounded,
          };
          final label = switch (category) {
            'Addition' => language.isKhmer ? 'បូក' : 'Addition',
            'Subtraction' => language.isKhmer ? 'ដក' : 'Subtraction',
            'Multiplication' => language.isKhmer ? 'គុណ' : 'Multiplication',
            'Division' => language.isKhmer ? 'ចែក' : 'Division',
            _ => language.isKhmer ? 'ទាំងអស់' : 'All',
          };
          return ChoiceChip(
            selected: isSelected,
            onSelected: (_) => onSelected(category),
            avatar: Icon(icon, size: 18),
            label: Text(label),
          );
        },
      ),
    );
  }
}

class _QuizCard extends StatelessWidget {
  final QuizDefinition quiz;
  final LearningProgress progress;
  final String userId;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const _QuizCard({
    required this.quiz,
    required this.progress,
    required this.userId,
    required this.progressRepository,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final lesson = LearningCurriculum.lessonById(quiz.lessonId);
    final localizedQuiz = LearningCurriculum.quizForLanguage(quiz, language);
    final lessonUnlocked = progress.unlockedLessonIds.contains(quiz.lessonId);
    final passed = progress.passedQuizIds.contains(quiz.id);
    final bestScore = progress.bestScores[quiz.id];
    final status = !lessonUnlocked
        ? language.isKhmer
              ? 'ជាប់សោ'
              : 'Locked'
        : passed
        ? language.isKhmer
              ? 'បានបញ្ចប់'
              : 'Completed'
        : language.isKhmer
        ? 'រួចរាល់'
        : 'Ready';
    final subtitle = bestScore == null
        ? '${lesson.subjectFor(language)} · ${lesson.titleFor(language)} · '
              '${language.isKhmer ? 'ត្រូវបានពិន្ទុ' : 'Pass with'} '
              '${LearningCurriculum.passScore}% '
              '${language.isKhmer ? 'ដើម្បីទទួលបាន 1 credit' : 'to earn 1 credit'}'
        : '${lesson.subjectFor(language)} · ${lesson.titleFor(language)} · '
              '${language.isKhmer ? 'ពិន្ទុល្អបំផុត' : 'Best score'}: $bestScore%';

    final scheme = Theme.of(context).colorScheme;
    final statusColor = !lessonUnlocked
        ? scheme.onSurfaceVariant
        : passed
        ? Colors.green.shade700
        : scheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: scheme.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            passed
                ? Icons.check_rounded
                : lessonUnlocked
                ? Icons.quiz_rounded
                : Icons.lock_outline_rounded,
            color: statusColor,
          ),
        ),
        title: Text(
          localizedQuiz.title,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(subtitle),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withValues(alpha: 0.25)),
          ),
          child: Text(
            status,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: statusColor, fontWeight: FontWeight.w600),
          ),
        ),
        onTap: lessonUnlocked
            ? () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => QuizInstructionsScreen(
                    userId: userId,
                    quiz: localizedQuiz,
                    progressRepository: progressRepository,
                    language: language,
                  ),
                ),
              )
            : () {
                final requiredQuiz = LearningCurriculum.quizUnlockingLesson(
                  lesson.id,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      requiredQuiz == null
                          ? 'Choose ${lesson.subject} to unlock this quiz.'
                          : 'Pass ${requiredQuiz.title} with '
                                '${LearningCurriculum.passScore}% to unlock '
                                '${lesson.title}.',
                    ),
                  ),
                );
              },
      ),
    );
  }
}

class QuizAttemptScreen extends StatefulWidget {
  final String userId;
  final QuizDefinition quiz;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const QuizAttemptScreen({
    super.key,
    required this.userId,
    required this.quiz,
    this.progressRepository = const LearningProgressRepository(),
    this.language = LearningLanguage.english,
  });

  @override
  State<QuizAttemptScreen> createState() => _QuizAttemptScreenState();
}

class _QuizAttemptScreenState extends State<QuizAttemptScreen> {
  late final List<int?> _selectedOptions = List.filled(
    widget.quiz.questions.length,
    null,
  );
  DateTime _startedAt = DateTime.now();
  int _questionIndex = 0;
  int? _elapsedSeconds;
  bool _isSubmitting = false;
  QuizSubmissionResult? _result;
  List<int>? _submittedAnswers;

  Future<void> _confirmSubmit() async {
    final unansweredCount = _selectedOptions
        .where((answer) => answer == null)
        .length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          widget.language.isKhmer ? 'បញ្ជូនតេស្ត?' : 'Submit your quiz?',
        ),
        content: Text(
          unansweredCount == 0
              ? widget.language.isKhmer
                    ? 'សូមបញ្ជាក់ថាអ្នកចង់បញ្ជូនចម្លើយ។'
                    : 'Are you sure you want to submit your answers?'
              : widget.language.isKhmer
              ? 'នៅសល់ $unansweredCount សំណួរមិនទាន់ឆ្លើយ។ សំណួរទាំងនេះនឹងមិនទទួលពិន្ទុ។'
              : '$unansweredCount question(s) are unanswered and will count as incorrect.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(widget.language.isKhmer ? 'បន្តធ្វើ' : 'Keep working'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(widget.language.isKhmer ? 'បញ្ជូន' : 'Submit'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _submit();
  }

  Future<void> _submit() async {
    final answers = _selectedOptions.map((answer) => answer ?? -1).toList();
    final elapsedSeconds = DateTime.now().difference(_startedAt).inSeconds;
    setState(() => _elapsedSeconds = elapsedSeconds);
    setState(() => _isSubmitting = true);

    try {
      final result = await widget.progressRepository.submitQuiz(
        userId: widget.userId,
        quiz: widget.quiz,
        answers: answers,
        elapsedSeconds: elapsedSeconds,
        language: widget.language,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _submittedAnswers = answers;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            firebaseErrorMessage(error, action: 'Saving quiz result'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _retry() {
    setState(() {
      for (var index = 0; index < _selectedOptions.length; index++) {
        _selectedOptions[index] = null;
      }
      _questionIndex = 0;
      _startedAt = DateTime.now();
      _elapsedSeconds = null;
      _result = null;
      _submittedAnswers = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.quiz.title)),
      body: _result == null
          ? _buildQuestion()
          : _buildResult(_result!, _submittedAnswers!),
    );
  }

  Widget _buildQuestion() {
    final question = widget.quiz.questions[_questionIndex];
    final lesson = LearningCurriculum.lessonById(widget.quiz.lessonId);
    final isMath = lesson.subjectId == LearningSubjectIds.mathematicsBasic;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                          widget.language.isKhmer
                              ? 'សំណួរ ${_questionIndex + 1} នៃ ${widget.quiz.questions.length}'
                              : 'Question ${_questionIndex + 1} of ${widget.quiz.questions.length}',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${_selectedOptions.where((answer) => answer != null).length}/${widget.quiz.questions.length} answered',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value:
                          (_questionIndex + 1) / widget.quiz.questions.length,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (
                        var index = 0;
                        index < widget.quiz.questions.length;
                        index++
                      )
                        _QuestionNumberChip(
                          number: index + 1,
                          isCurrent: index == _questionIndex,
                          isAnswered: _selectedOptions[index] != null,
                          onTap: _isSubmitting
                              ? null
                              : () => setState(() => _questionIndex = index),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: ListView(
                key: ValueKey(_questionIndex),
                children: [
                  Text(
                    question.prompt,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.language.isKhmer
                        ? 'ជ្រើសចម្លើយមួយ។'
                        : 'Select one answer.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  RadioGroup<int>(
                    groupValue: _selectedOptions[_questionIndex],
                    onChanged: _isSubmitting
                        ? (_) {}
                        : (value) => setState(
                            () => _selectedOptions[_questionIndex] = value,
                          ),
                    child: Column(
                      children: [
                        for (
                          var index = 0;
                          index < question.options.length;
                          index++
                        )
                          Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            clipBehavior: Clip.antiAlias,
                            child: isMath
                                ? RadioListTile<int>(
                                    value: index,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    title: Text(
                                      '${index + 1}.  ${question.options[index]}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  )
                                : RadioListTile<int>(
                                    value: index,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    title: Text(question.options[index]),
                                  ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _questionIndex == 0 || _isSubmitting
                      ? null
                      : () => setState(() => _questionIndex--),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(widget.language.isKhmer ? 'មុន' : 'Previous'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isSubmitting
                      ? null
                      : _questionIndex == widget.quiz.questions.length - 1
                      ? _confirmSubmit
                      : () => setState(() => _questionIndex++),
                  icon: _isSubmitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _questionIndex == widget.quiz.questions.length - 1
                              ? Icons.check_rounded
                              : Icons.arrow_forward_rounded,
                        ),
                  label: Text(
                    _isSubmitting
                        ? (widget.language.isKhmer
                              ? 'កំពុងរក្សាទុក...'
                              : 'Saving...')
                        : _questionIndex == widget.quiz.questions.length - 1
                        ? (widget.language.isKhmer
                              ? 'បញ្ជូនតេស្ត'
                              : 'Submit quiz')
                        : (widget.language.isKhmer
                              ? 'បន្ទាប់'
                              : 'Next question'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResult(QuizSubmissionResult result, List<int> answers) {
    final score = result.score;
    final passed = score >= LearningCurriculum.passScore;
    final nextLesson = widget.quiz.nextLessonId == null
        ? null
        : LearningCurriculum.lessonById(widget.quiz.nextLessonId!);
    final correctCount = widget.quiz.questions
        .asMap()
        .entries
        .where((entry) => answers[entry.key] == entry.value.correctOption)
        .length;
    final unansweredCount = answers.where((answer) => answer == -1).length;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          color: passed
              ? Theme.of(context).colorScheme.tertiaryContainer
              : Theme.of(context).colorScheme.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Icon(
                  passed ? Icons.celebration_rounded : Icons.refresh_rounded,
                  size: 54,
                  color: passed
                      ? Theme.of(context).colorScheme.tertiary
                      : Theme.of(context).colorScheme.secondary,
                ),
                const SizedBox(height: 10),
                Text(
                  passed
                      ? (widget.language.isKhmer ? 'ជាប់ហើយ!' : 'Quiz passed!')
                      : (widget.language.isKhmer
                            ? 'សូមព្យាយាមម្តងទៀត'
                            : 'Keep practicing'),
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your score: $score%',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  result.earnedCredit
                      ? widget.language.isKhmer
                            ? 'បានទទួល Credit ថ្មីដោយស្វ័យប្រវត្តិ។'
                            : 'A new credit was earned automatically.'
                      : passed
                      ? widget.language.isKhmer
                            ? 'ជាប់ហើយ! Credit ពិន្ទុបន្តពីលទ្ធផលមុន។'
                            : 'Passed! Your credit progress is being kept.'
                      : result.progress.passedQuizIds.contains(widget.quiz.id)
                      ? widget.language.isKhmer
                            ? 'មិនជាប់លើកនេះទេ ប៉ុន្តែលទ្ធផលជាប់ពីមុននៅដដែល។'
                            : 'Not passed this time. Your previous pass is kept.'
                      : widget.language.isKhmer
                      ? 'អ្នកត្រូវការពិន្ទុ ${LearningCurriculum.passScore}% ដើម្បីជាប់។ សូមសាកម្ដងទៀត។'
                      : 'You need ${LearningCurriculum.passScore}% to pass. Try again.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _ResultMetric(
                  label: 'Correct answers',
                  value: '$correctCount/${widget.quiz.questions.length}',
                  icon: Icons.check_circle_outline_rounded,
                ),
                const Divider(height: 20),
                _ResultMetric(
                  label: 'Incorrect answers',
                  value:
                      '${widget.quiz.questions.length - correctCount - unansweredCount}',
                  icon: Icons.cancel_outlined,
                ),
                const Divider(height: 20),
                _ResultMetric(
                  label: 'Unanswered',
                  value: '$unansweredCount',
                  icon: Icons.help_outline_rounded,
                ),
                const Divider(height: 20),
                _ResultMetric(
                  label: 'Time taken',
                  value: _formatElapsed(_elapsedSeconds ?? 0),
                  icon: Icons.timer_outlined,
                ),
              ],
            ),
          ),
        ),
        if (passed && nextLesson != null) ...[
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.lock_open_rounded,
                color: Theme.of(context).colorScheme.tertiary,
              ),
              title: Text(
                widget.language.isKhmer
                    ? 'បានដោះសោ ${nextLesson.titleFor(widget.language)} ហើយ។'
                    : '${nextLesson.title} is now unlocked.',
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'Total credits: ${result.progress.credits}',
          textAlign: TextAlign.center,
        ),
        Text(
          widget.language.isKhmer
              ? 'ពិន្ទុ Credit: ${result.progress.creditRemainder}/100'
              : 'Credit progress: ${result.progress.creditRemainder}/100',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => QuizReviewScreen(
                quiz: widget.quiz,
                answers: answers,
                score: score,
                elapsedSeconds: _elapsedSeconds ?? 0,
                userId: widget.userId,
                progressRepository: widget.progressRepository,
                language: widget.language,
              ),
            ),
          ),
          icon: const Icon(Icons.fact_check_outlined),
          label: Text(
            widget.language.isKhmer ? 'ពិនិត្យចម្លើយ' : 'Review answers',
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _retry,
          child: Text(widget.language.isKhmer ? 'សាកម្តងទៀត' : 'Try again'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.language.isKhmer ? 'ត្រឡប់ក្រោយ' : 'Back'),
        ),
      ],
    );
  }
}

class _QuestionNumberChip extends StatelessWidget {
  final int number;
  final bool isCurrent;
  final bool isAnswered;
  final VoidCallback? onTap;

  const _QuestionNumberChip({
    required this.number,
    required this.isCurrent,
    required this.isAnswered,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = isAnswered ? scheme.tertiary : scheme.outline;
    return SizedBox(
      width: 38,
      height: 38,
      child: Material(
        color: isCurrent
            ? scheme.primary
            : isAnswered
            ? scheme.tertiaryContainer
            : scheme.surfaceContainerHighest,
        shape: CircleBorder(
          side: BorderSide(
            color: isCurrent ? scheme.primary : color.withValues(alpha: 0.35),
            width: isCurrent ? 2 : 1,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(
            child: Text(
              '$number',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: isCurrent ? scheme.onPrimary : scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ResultMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class QuizReviewScreen extends StatelessWidget {
  final QuizDefinition quiz;
  final List<int> answers;
  final int score;
  final int elapsedSeconds;
  final String userId;
  final LearningProgressRepository progressRepository;
  final LearningLanguage language;

  const QuizReviewScreen({
    super.key,
    required this.quiz,
    required this.answers,
    required this.score,
    required this.elapsedSeconds,
    required this.userId,
    required this.progressRepository,
    this.language = LearningLanguage.english,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(language.isKhmer ? 'ពិនិត្យចម្លើយ' : 'Review answers'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    color: scheme.primary,
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quiz.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '$score% · ${_formatElapsed(elapsedSeconds)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (var index = 0; index < quiz.questions.length; index++)
            _QuizReviewCard(
              number: index + 1,
              question: quiz.questions[index],
              selectedAnswer: answers[index],
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QuizInstructionsScreen(
                  userId: userId,
                  quiz: quiz,
                  progressRepository: progressRepository,
                  language: language,
                ),
              ),
            ),
            icon: const Icon(Icons.replay_rounded),
            label: Text(language.isKhmer ? 'សាកតេស្តម្តងទៀត' : 'Retry quiz'),
          ),
        ],
      ),
    );
  }
}

class _QuizReviewCard extends StatelessWidget {
  final int number;
  final QuizQuestion question;
  final int selectedAnswer;

  const _QuizReviewCard({
    required this.number,
    required this.question,
    required this.selectedAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final isCorrect = selectedAnswer == question.correctOption;
    final isUnanswered = selectedAnswer < 0;
    final scheme = Theme.of(context).colorScheme;
    final statusColor = isCorrect
        ? scheme.tertiary
        : isUnanswered
        ? scheme.outline
        : scheme.error;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Question $number',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: scheme.primary),
            ),
            const SizedBox(height: 6),
            Text(
              question.prompt,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            _ReviewAnswerLine(
              label: 'Your answer',
              value: isUnanswered
                  ? 'Unanswered'
                  : question.options[selectedAnswer],
              color: statusColor,
            ),
            const SizedBox(height: 8),
            _ReviewAnswerLine(
              label: 'Correct answer',
              value: question.options[question.correctOption],
              color: scheme.tertiary,
            ),
            if (question.explanation?.isNotEmpty == true) ...[
              const SizedBox(height: 12),
              Text(
                question.explanation!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewAnswerLine extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ReviewAnswerLine({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

String _formatElapsed(int seconds) {
  final minutes = seconds ~/ 60;
  final remainder = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remainder.toString().padLeft(2, '0')}';
}
