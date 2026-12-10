import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:study_smart_dev/app.dart';
import 'package:study_smart_dev/core/services/app_theme_controller.dart';
import 'package:study_smart_dev/core/utils/date_of_birth_format.dart';
import 'package:study_smart_dev/features/auth/data/student_registration_repository.dart';
import 'package:study_smart_dev/features/admin/data/admin_student_repository.dart';
import 'package:study_smart_dev/features/student/data/learning_curriculum.dart';
import 'package:study_smart_dev/features/student/data/learning_language.dart';
import 'package:study_smart_dev/features/student/data/learning_progress_repository.dart';
import 'package:study_smart_dev/features/student/data/preferred_language_repository.dart';
import 'package:study_smart_dev/shared/widgets/stat_card.dart';

class _MemoryAdminStudentRepository extends AdminStudentRepository {
  final List<AdminStudentRecord> students;

  _MemoryAdminStudentRepository(this.students);

  @override
  Future<List<AdminStudentRecord>> fetchStudents() async => students;
}

class _MemoryLearningProgressRepository extends LearningProgressRepository {
  late LearningProgress _progress;
  int? submittedScore;
  final List<QuizAttemptRecord> _attempts = [];

  _MemoryLearningProgressRepository({
    Set<String> selectedSubjectIds = const {LearningSubjectIds.englishBasic},
  }) {
    _progress = LearningProgress.initial().withSelectedSubjects(
      selectedSubjectIds,
    );
  }

  @override
  Stream<LearningProgress> watch(String userId) => Stream.value(_progress);

  @override
  Stream<List<QuizAttemptRecord>> watchQuizAttempts(String userId) =>
      Stream.value(List.unmodifiable(_attempts.reversed));

  @override
  Future<LearningProgress> markLessonStarted({
    required String userId,
    required String lessonId,
  }) async {
    _progress = _progress.withLessonStarted(lessonId);
    return _progress;
  }

  @override
  Future<LearningProgress> markLessonCompleted({
    required String userId,
    required String lessonId,
  }) async {
    _progress = _progress.withLessonCompleted(lessonId);
    return _progress;
  }

  @override
  Future<LearningProgress> setSubjectSelected({
    required String userId,
    required String subjectId,
    required bool selected,
  }) async {
    final subjectIds = Set<String>.from(_progress.selectedSubjectIds);
    if (selected) {
      subjectIds.add(subjectId);
    } else {
      subjectIds.remove(subjectId);
    }
    _progress = _progress.withSelectedSubjects(subjectIds);
    return _progress;
  }

  @override
  Future<QuizSubmissionResult> submitQuiz({
    required String userId,
    required QuizDefinition quiz,
    required List<int> answers,
    required int elapsedSeconds,
    required LearningLanguage language,
  }) async {
    final score = calculateQuizScore(
      quiz,
      answers.map((answer) => answer < 0 ? null : answer).toList(),
    );
    submittedScore = score;
    final result = _progress.withQuizResult(quiz: quiz, score: score);
    _progress = result.progress;
    _attempts.add(
      QuizAttemptRecord(
        id: 'test-${_attempts.length + 1}',
        quizId: quiz.id,
        language: language,
        answers: answers,
        score: score,
        elapsedSeconds: elapsedSeconds,
        attemptedAt: DateTime.now(),
      ),
    );
    return result;
  }
}

class _MemoryPreferredLanguageRepository extends PreferredLanguageRepository {
  LearningLanguage language = LearningLanguage.english;
  final _controller = StreamController<LearningLanguage>.broadcast();

  @override
  Stream<LearningLanguage> watch(String userId) async* {
    yield language;
    yield* _controller.stream;
  }

  @override
  Future<void> setLanguage({
    required String userId,
    required LearningLanguage language,
  }) async {
    this.language = language;
    _controller.add(language);
  }

  Future<void> dispose() => _controller.close();
}

class _TestUser implements User {
  const _TestUser();

  @override
  String get uid => 'test-user';

  @override
  String? get displayName => 'Alex';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Firebase Auth errors include useful codes and explanations', () {
    final message = firebaseErrorMessage(
      FirebaseAuthException(code: 'invalid-credential'),
      action: 'Student login',
    );

    expect(message, contains('Firebase Auth invalid-credential'));
    expect(message, contains('email or password is incorrect'));
  });

  test('Firestore errors include plugin, code, and server details', () {
    final message = firebaseErrorMessage(
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Missing or insufficient permissions.',
      ),
      action: 'Loading account profile',
    );

    expect(message, contains('cloud_firestore permission-denied'));
    expect(message, contains('Missing or insufficient permissions.'));
  });

  test('Student codes use the padded sequential format', () {
    expect(formatStudentCode(1), 'SDS2026-0001');
    expect(formatStudentCode(9), 'SDS2026-0009');
    expect(formatStudentCode(10), 'SDS2026-0010');
    expect(formatStudentCode(1000), 'SDS2026-1000');
  });

  test('Birth dates round-trip as date-only values', () {
    final date = DateTime(2010, 4, 7);
    final storedDate = serializeDateOfBirth(date);

    expect(storedDate, '2010-04-07');
    expect(parseDateOfBirth(storedDate), date);
    expect(formatDateOfBirth(date), '07/04/2010');
    expect(parseDateOfBirth('2010-02-30'), isNull);
  });

  test('Mathematics lessons start small and grow in difficulty', () {
    final placeValue = LearningCurriculum.lessonById('math_place_value');
    final addition = LearningCurriculum.lessonById('math_addition_subtraction');

    expect(
      placeValue.sections.last.keyPoints,
      contains('២) លេខស្តាំបំផុតជាប់ ones'),
    );
    expect(
      addition.sections.last.keyPoints,
      contains('Medium - បូក៖ 34 + 67 = 101'),
    );
    final multiplication = LearningCurriculum.lessonById('math_multiplication');
    final division = LearningCurriculum.lessonById('math_division');
    expect(
      multiplication.sections.last.keyPoints,
      contains('Hard៖ 125 × 4 = 500'),
    );
    expect(division.sections.last.keyPoints, contains('Hard៖ 525 ÷ 5 = 105'));
    final additionQuiz = LearningCurriculum.quizForLanguage(
      LearningCurriculum.quizForLesson('math_addition_subtraction')!,
      LearningLanguage.english,
    );
    expect(additionQuiz.questions, hasLength(10));
    expect(
      additionQuiz.questions.any(
        (question) =>
            question.prompt == '34 + 67 = ?' &&
            question.options.contains('101'),
      ),
      isTrue,
    );
  });

  testWidgets('Study Smart landing screen loads', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LandingScreen()));

    expect(find.text('Study Smart'), findsWidgets);
    expect(find.byKey(const ValueKey('study-smart-logo')), findsOneWidget);
    expect(find.text('Student Login'), findsOneWidget);
    expect(find.text('Student Register'), findsOneWidget);
  });

  testWidgets('Student login accepts a prefilled email', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: StudentLoginScreen(initialEmail: 'student@gmail.com'),
      ),
    );

    final emailField = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(emailField.controller?.text, 'student@gmail.com');
    expect(find.byKey(const ValueKey('study-smart-logo')), findsOneWidget);
  });

  testWidgets('Student registration asks for birth date, not age or code', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: StudentRegisterScreen()));

    expect(find.text('First Name'), findsOneWidget);
    expect(find.text('Last Name'), findsOneWidget);
    expect(find.text('Full Name'), findsNothing);
    expect(find.text('Date of Birth'), findsOneWidget);
    expect(find.byKey(const ValueKey('study-smart-logo')), findsOneWidget);
    expect(find.text('Select date of birth'), findsOneWidget);
    expect(find.text('Age'), findsNothing);
    expect(find.text('Student Code'), findsNothing);
    expect(find.byTooltip('Show password'), findsOneWidget);
    expect(find.byTooltip('Show confirm password'), findsNothing);

    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.pump();
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    var passwordField = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(TextFormField).at(3),
        matching: find.byType(EditableText),
      ),
    );
    var confirmPasswordField = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(TextFormField).at(4),
        matching: find.byType(EditableText),
      ),
    );
    expect(passwordField.obscureText, isFalse);
    expect(confirmPasswordField.obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    passwordField = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(TextFormField).at(3),
        matching: find.byType(EditableText),
      ),
    );
    confirmPasswordField = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(TextFormField).at(4),
        matching: find.byType(EditableText),
      ),
    );
    expect(passwordField.obscureText, isTrue);
    expect(confirmPasswordField.obscureText, isTrue);

    await tester.tap(find.text('Select date of birth'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Student login can show and hide the password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: StudentLoginScreen()));

    var passwordField = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(TextFormField).last,
        matching: find.byType(EditableText),
      ),
    );
    expect(passwordField.obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    passwordField = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(TextFormField).last,
        matching: find.byType(EditableText),
      ),
    );
    expect(passwordField.obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('Admin login can show and hide the password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AdminLoginScreen()));

    final emailField = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(emailField.controller?.text, 'admin@studysmart.com');
    expect(find.byKey(const ValueKey('study-smart-logo')), findsOneWidget);

    var passwordField = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(TextFormField).last,
        matching: find.byType(EditableText),
      ),
    );
    expect(passwordField.obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    passwordField = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(TextFormField).last,
        matching: find.byType(EditableText),
      ),
    );
    expect(passwordField.obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('Admin dashboard shows real student progress and details', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final themeController = AppThemeController();
    addTearDown(themeController.dispose);

    final firstQuiz = LearningCurriculum.quizzes.first;
    final progress = LearningProgress.initial()
        .withSelectedSubjects({LearningSubjectIds.englishBasic})
        .withQuizResult(quiz: firstQuiz, score: 80)
        .progress;
    final repository = _MemoryAdminStudentRepository([
      AdminStudentRecord(
        uid: 'student-1',
        fullName: 'Sok Dara',
        email: 'sok@example.com',
        studentCode: 'ST-001',
        progress: progress,
      ),
      AdminStudentRecord(
        uid: 'student-2',
        fullName: 'Maly',
        email: 'maly@example.com',
        studentCode: 'ST-002',
        progress: LearningProgress.initial(),
      ),
    ]);

    await tester.pumpWidget(
      AppThemeScope(
        controller: themeController,
        child: AnimatedBuilder(
          animation: themeController,
          builder: (context, _) => MaterialApp(
            theme: ThemeData.light(),
            darkTheme: ThemeData.dark(),
            themeMode: themeController.themeMode,
            home: AdminDashboardScreen(
              user: const _TestUser(),
              repository: repository,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Switch to dark mode'), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pumpAndSettle();
    expect(themeController.isDarkMode, isTrue);
    expect(
      Theme.of(tester.element(find.text('Dashboard overview'))).brightness,
      Brightness.dark,
    );
    expect(find.byTooltip('Switch to light mode'), findsOneWidget);

    expect(find.text('Students'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Started learning'), findsOneWidget);
    expect(find.text('Quiz passes'), findsOneWidget);
    final startedLearningCard = find.ancestor(
      of: find.text('Started learning'),
      matching: find.byType(Card),
    );
    final quizPassesCard = find.ancestor(
      of: find.text('Quiz passes'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: startedLearningCard, matching: find.text('1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: quizPassesCard, matching: find.text('1')),
      findsOneWidget,
    );
    expect(find.text('Average progress'), findsOneWidget);
    expect(find.text('1%'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sok Dara'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sok Dara'), findsOneWidget);

    await tester.tap(find.text('Sok Dara'));
    await tester.pumpAndSettle();

    expect(find.text('Progress: 1/40 quizzes passed'), findsOneWidget);
    expect(find.text('Best score: 80% · Passed'), findsOneWidget);
    expect(find.textContaining('English Alphabet: A, B, C'), findsOneWidget);
    expect(find.text('Credits: 1'), findsOneWidget);
    expect(find.text('Credit progress: 80/100'), findsOneWidget);
    expect(find.byTooltip('Give one credit'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dark mode setting changes theme and persists', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final themeController = AppThemeController();
    final languageRepository = _MemoryPreferredLanguageRepository();

    await tester.pumpWidget(
      AppThemeScope(
        controller: themeController,
        child: AnimatedBuilder(
          animation: themeController,
          builder: (context, _) => MaterialApp(
            theme: ThemeData.light(),
            darkTheme: ThemeData.dark(),
            themeMode: themeController.themeMode,
            home: Scaffold(
              body: SettingsPage(
                userId: 'student-1',
                languageRepository: languageRepository,
                onLogout: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.light,
    );

    await tester.tap(find.widgetWithText(SwitchListTile, 'Dark mode'));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.dark,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(AppThemeController.preferenceKey), isTrue);

    expect(find.text('Email notifications'), findsNothing);
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.text('Preferred language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ខ្មែរ'));
    await tester.pumpAndSettle();
    expect(languageRepository.language, LearningLanguage.khmer);
    expect(find.text('ខ្មែរ'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await languageRepository.dispose();
    themeController.dispose();
  });

  test('Lessons and quiz content follow the selected learning language', () {
    for (final lesson in LearningCurriculum.lessons) {
      expect(lesson.titleFor(LearningLanguage.khmer), isNotEmpty);
      expect(lesson.summaryFor(LearningLanguage.english), isNotEmpty);
      for (final concept in lesson.concepts) {
        expect(
          lesson.conceptMeaningFor(concept, LearningLanguage.english),
          isNotEmpty,
        );
        expect(
          lesson.conceptMeaningFor(concept, LearningLanguage.khmer),
          isNotEmpty,
        );
      }

      final quiz = LearningCurriculum.quizForLesson(lesson.id)!;
      final englishQuiz = LearningCurriculum.quizForLanguage(
        quiz,
        LearningLanguage.english,
      );
      final khmerQuiz = LearningCurriculum.quizForLanguage(
        quiz,
        LearningLanguage.khmer,
      );
      if (lesson.subjectId == LearningSubjectIds.mathematicsBasic) {
        expect(englishQuiz.questions.first.prompt, isNotEmpty);
        expect(khmerQuiz.questions.first.prompt, isNotEmpty);
      } else {
        expect(englishQuiz.questions.first.prompt, startsWith('What does'));
        expect(khmerQuiz.questions.first.prompt, startsWith('តើពាក្យ'));
      }
      expect(englishQuiz.questions, hasLength(10));
      expect(khmerQuiz.questions, hasLength(10));
    }
  });

  test('Passing the beginner English quiz unlocks Vocabulary Essentials', () {
    final firstLesson = LearningCurriculum.lessons.first;
    final quiz = LearningCurriculum.quizzes.first;

    expect(firstLesson.title, 'English Alphabet: A, B, C');
    expect(quiz.lessonId, firstLesson.id);
    expect(
      LearningCurriculum.lessonById(quiz.nextLessonId!).title,
      'Vocabulary Essentials',
    );
    expect(
      calculateQuizScore(
        quiz,
        List<int>.generate(
          quiz.questions.length,
          (index) => index < 8
              ? quiz.questions[index].correctOption
              : (quiz.questions[index].correctOption + 1) %
                    quiz.questions[index].options.length,
        ),
      ),
      80,
    );
    expect(
      calculateQuizScore(quiz, List<int?>.filled(quiz.questions.length, null)),
      0,
    );
    expect(LearningCurriculum.subjects, hasLength(4));
    for (final subject in LearningCurriculum.subjects) {
      final lessons = LearningCurriculum.lessonsForSubject(subject.id);
      expect(lessons, hasLength(10));
      for (final lesson in lessons) {
        expect(
          LearningCurriculum.quizForLesson(lesson.id)?.questions,
          hasLength(LearningCurriculum.questionsPerQuiz),
        );
      }
    }
  });

  test('New learning progress waits for the student to choose subjects', () {
    final progress = LearningProgress.fromData(null);

    expect(progress.credits, 0);
    expect(progress.bestScores, isEmpty);
    expect(progress.selectedSubjectIds, isEmpty);
    expect(progress.unlockedLessonIds, isEmpty);
    expect(progress.startedLessonIds, isEmpty);
    expect(progress.completedLessonIds, isEmpty);
    expect(progress.lastQuizId, isNull);
  });

  test('Lesson progress persists started and completed states', () {
    final lesson = LearningCurriculum.lessons.first;
    final initial = LearningProgress.initial().withSelectedSubjects({
      lesson.subjectId,
    });

    final started = initial.withLessonStarted(lesson.id);
    expect(started.startedLessonIds, {lesson.id});
    expect(started.completedLessonIds, isEmpty);

    final completed = started.withLessonCompleted(lesson.id);
    expect(completed.startedLessonIds, {lesson.id});
    expect(completed.completedLessonIds, {lesson.id});
    expect(
      LearningProgress.fromData(completed.toFirestoreData()).completedLessonIds,
      {lesson.id},
    );
  });

  test(
    'Older progress documents remain readable without subject selections',
    () {
      final progress = LearningProgress.fromData({
        'bestScores': const <String, int>{},
        'passedQuizIds': const <String>[],
        'unlockedLessonIds': const ['english_alphabet'],
        'credits': 0,
      });

      expect(progress.selectedSubjectIds, isEmpty);
      expect(progress.unlockedLessonIds, {'english_alphabet'});
      expect(progress.lastQuizId, isNull);
    },
  );

  test('Quiz scores accumulate across 100 percent to earn a credit', () {
    final initial = LearningProgress.initial().withSelectedSubjects({
      LearningSubjectIds.englishBasic,
    });
    final firstQuiz = LearningCurriculum.quizzes.first;
    final first = initial.withQuizResult(quiz: firstQuiz, score: 50);
    expect(first.progress.credits, 0);
    expect(first.progress.creditRemainder, 50);

    final second = first.progress.withQuizResult(quiz: firstQuiz, score: 50);
    expect(second.progress.credits, 1);
    expect(second.progress.creditRemainder, 0);
    expect(second.earnedCredit, isTrue);
  });

  test('Passing a quiz earns one credit and unlocks the next lesson once', () {
    final initial = LearningProgress.initial().withSelectedSubjects({
      LearningSubjectIds.englishBasic,
    });
    final quiz = LearningCurriculum.quizzes.first;

    final failedAttempt = initial.withQuizResult(quiz: quiz, score: 60);
    expect(failedAttempt.progress.credits, 0);
    expect(failedAttempt.earnedCredit, isFalse);
    expect(failedAttempt.progress.lastQuizId, quiz.id);
    expect(failedAttempt.progress.unlockedLessonIds, {
      LearningCurriculum.lessons.first.id,
    });

    final passedAttempt = initial.withQuizResult(quiz: quiz, score: 80);
    expect(passedAttempt.progress.credits, 1);
    expect(passedAttempt.earnedCredit, isTrue);
    expect(passedAttempt.progress.lastQuizId, quiz.id);
    expect(
      passedAttempt.progress.unlockedLessonIds,
      contains(quiz.nextLessonId),
    );
    expect(
      passedAttempt.progress.unlockedLessonIds,
      isNot(contains('computer_safety')),
    );

    final retake = passedAttempt.progress.withQuizResult(
      quiz: quiz,
      score: 100,
    );
    expect(retake.progress.credits, 1);
    expect(retake.progress.bestScores[quiz.id], 100);
    expect(retake.earnedCredit, isFalse);
  });

  testWidgets('Mathematics quiz answers use numbered choices', (
    WidgetTester tester,
  ) async {
    final quiz = LearningCurriculum.quizForLanguage(
      LearningCurriculum.quizForLesson('math_addition_subtraction')!,
      LearningLanguage.english,
    );
    final repository = _MemoryLearningProgressRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: QuizAttemptScreen(
          userId: 'student-1',
          quiz: quiz,
          progressRepository: repository,
          language: LearningLanguage.english,
        ),
      ),
    );

    expect(find.textContaining('1.  '), findsOneWidget);
    expect(find.textContaining('2.  '), findsOneWidget);
    expect(find.textContaining('3.  '), findsOneWidget);
  });

  testWidgets('Passing a quiz shows the next lesson unlocked', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _MemoryLearningProgressRepository();
    final quiz = LearningCurriculum.quizzes.first;
    final englishQuiz = LearningCurriculum.quizForLanguage(
      quiz,
      LearningLanguage.english,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuizzesPage(
            userId: 'student-1',
            progressRepository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('Locked'), findsWidgets);

    await tester.tap(find.text(quiz.title));
    await tester.pumpAndSettle();
    expect(find.text('Quiz instructions'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Start quiz'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(QuizInstructionsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Start quiz'));
    await tester.pumpAndSettle();

    for (var index = 0; index < englishQuiz.questions.length - 1; index++) {
      final question = englishQuiz.questions[index];
      final answer = find.text(question.options[question.correctOption]);
      await tester.scrollUntilVisible(
        answer,
        150,
        scrollable: find
            .descendant(
              of: find.byType(QuizAttemptScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(answer);
      await tester.pump();
      await tester.tap(find.text('Next question'));
      await tester.pumpAndSettle();
    }

    final lastQuestion = englishQuiz.questions.last;
    final lastAnswer = find.text(
      lastQuestion.options[lastQuestion.correctOption],
    );
    await tester.scrollUntilVisible(
      lastAnswer,
      150,
      scrollable: find
          .descendant(
            of: find.byType(QuizAttemptScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(lastAnswer);
    await tester.pump();
    await tester.tap(find.text('Submit quiz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(repository.submittedScore, 100);
    expect(find.text('Your score: 100%'), findsOneWidget);
    expect(find.text('Vocabulary Essentials is now unlocked.'), findsOneWidget);
    expect(find.text('Total credits: 1'), findsOneWidget);
  });

  testWidgets('Quiz history opens a review of a saved attempt', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryLearningProgressRepository();
    final quiz = LearningCurriculum.quizzes.first;
    await repository.submitQuiz(
      userId: 'student-1',
      quiz: quiz,
      answers: [for (final question in quiz.questions) question.correctOption],
      elapsedSeconds: 37,
      language: LearningLanguage.english,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuizzesPage(
            userId: 'student-1',
            progressRepository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text(quiz.title), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    await tester.tap(find.text(quiz.title));
    await tester.pumpAndSettle();

    expect(find.text('Review answers'), findsOneWidget);
    expect(find.text('Correct answer'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile progress shows earned credits and quiz scores', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryLearningProgressRepository();
    final firstQuiz = LearningCurriculum.quizzes.first;
    await repository.submitQuiz(
      userId: 'student-1',
      quiz: firstQuiz,
      answers: [
        for (final question in firstQuiz.questions) question.correctOption,
      ],
      elapsedSeconds: 30,
      language: LearningLanguage.english,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              ProgressOverview(
                userId: 'student-1',
                progressRepository: repository,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 / 40 credits earned'), findsOneWidget);
    expect(find.text('Best score: 100%'), findsOneWidget);
    expect(find.text('Not attempted'), findsNWidgets(39));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home page displays the student overview in dark mode', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: ThemeMode.dark,
        home: Scaffold(
          body: StudentHomePage(
            user: const _TestUser(),
            progressRepository: _MemoryLearningProgressRepository(
              selectedSubjectIds: {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('Your overview'), findsOneWidget);
    expect(find.text('Start your learning journey'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home overview reflects selected subject quiz progress', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryLearningProgressRepository();
    await repository.submitQuiz(
      userId: 'student-1',
      quiz: LearningCurriculum.quizzes.first,
      answers: [
        for (final question in LearningCurriculum.quizzes.first.questions)
          question.correctOption,
      ],
      elapsedSeconds: 30,
      language: LearningLanguage.english,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudentHomePage(
            user: const _TestUser(),
            progressRepository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('10%'), findsNWidgets(2));
    expect(find.text('100%'), findsNWidgets(2));
    expect(find.text('1 of 10 lessons completed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Subjects page displays responsive learning cards', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubjectListPage(
            userId: 'student-1',
            progressRepository: _MemoryLearningProgressRepository(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose your subjects'), findsOneWidget);
    expect(find.text('English Basic'), findsOneWidget);
    expect(find.text('Programming Basic'), findsOneWidget);
    expect(tester.getSize(find.byType(Card).first).height, lessThan(300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Selecting a subject unlocks it and saves the selection', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryLearningProgressRepository(
      selectedSubjectIds: {},
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubjectListPage(
            userId: 'student-1',
            progressRepository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start learning').first);
    await tester.pumpAndSettle();

    expect(find.text('Remove subject'), findsOneWidget);
    expect(find.text('1 selected · 40 lessons available'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Selecting subjects unlocks only their first lessons', () {
    final progress = LearningProgress.initial().withSelectedSubjects({
      LearningSubjectIds.computerBasic,
      LearningSubjectIds.programmingBasic,
    });

    expect(progress.selectedSubjectIds, {
      LearningSubjectIds.computerBasic,
      LearningSubjectIds.programmingBasic,
    });
    expect(progress.unlockedLessonIds, {
      'computer_parts',
      'programming_algorithms',
    });
  });

  testWidgets('Lessons show selected subject content and its quiz', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryLearningProgressRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonsPage(
            userId: 'student-1',
            progressRepository: repository,
            language: LearningLanguage.khmer,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('អក្ខរក្រមអង់គ្លេស៖ A, B, C'), findsOneWidget);
    expect(find.text('Computer Safety'), findsNothing);
    await tester.tap(find.text('អក្ខរក្រមអង់គ្លេស៖ A, B, C'));
    await tester.pumpAndSettle();

    expect(find.text('គោលគំនិតសំខាន់ៗ'), findsOneWidget);
    expect(find.textContaining('អក្សរ A-Z'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('ចាប់ផ្តើមតេស្ត'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('ចាប់ផ្តើមតេស្ត'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('សម្គាល់ថាបានបញ្ចប់'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('សម្គាល់ថាបានបញ្ចប់'));
    await tester.pumpAndSettle();
    expect(find.text('បានបញ្ចប់'), findsOneWidget);
    expect(repository._progress.completedLessonIds, {'english_alphabet'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('Locked lessons can be studied while their tests stay locked', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryLearningProgressRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonsPage(
            userId: 'student-1',
            progressRepository: repository,
            language: LearningLanguage.english,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Vocabulary Essentials'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Vocabulary Essentials'));
    await tester.pumpAndSettle();

    expect(find.text('Key concepts'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Test locked'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    final lockedTestButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Test locked'),
    );
    expect(lockedTestButton.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quizzes only show quizzes for selected subjects', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryLearningProgressRepository(
      selectedSubjectIds: {LearningSubjectIds.computerBasic},
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuizzesPage(
            userId: 'student-1',
            progressRepository: repository,
            language: LearningLanguage.khmer,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ផ្នែកផ្សេងៗរបស់កុំព្យូទ័រ - តេស្ត'), findsOneWidget);
    expect(find.text('English Alphabet Quiz'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Stat card fits in a compact dashboard grid cell', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 123,
              height: 70,
              child: StatCard(
                title: 'Completed Lessons',
                value: '12',
                color: Colors.green,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
