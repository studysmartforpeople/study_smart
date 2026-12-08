import 'package:cloud_firestore/cloud_firestore.dart';

import 'learning_curriculum.dart';
import 'learning_language.dart';

class LearningProgress {
  final Map<String, int> bestScores;
  final Set<String> passedQuizIds;
  final Set<String> unlockedLessonIds;
  final Set<String> selectedSubjectIds;
  final Set<String> startedLessonIds;
  final Set<String> completedLessonIds;
  final int creditPoints;
  final int bonusCredits;
  final String? lastQuizId;

  const LearningProgress({
    required this.bestScores,
    required this.passedQuizIds,
    required this.unlockedLessonIds,
    required this.selectedSubjectIds,
    required this.startedLessonIds,
    required this.completedLessonIds,
    this.creditPoints = 0,
    this.bonusCredits = 0,
    this.lastQuizId,
  });

  factory LearningProgress.initial() => const LearningProgress(
    bestScores: {},
    passedQuizIds: {},
    unlockedLessonIds: {},
    selectedSubjectIds: {},
    startedLessonIds: {},
    completedLessonIds: {},
    lastQuizId: null,
  );

  factory LearningProgress.fromData(Map<String, dynamic>? data) {
    if (data == null) return LearningProgress.initial();

    final rawScores = data['bestScores'];
    final rawPassedIds = data['passedQuizIds'];
    final rawUnlockedIds = data['unlockedLessonIds'];
    final rawSelectedSubjectIds = data['selectedSubjectIds'];
    final rawStartedLessonIds = data['startedLessonIds'];
    final rawCompletedLessonIds = data['completedLessonIds'];
    final rawLastQuizId = data['lastQuizId'];
    final rawCredits = data['credits'];
    final rawBonusCredits = data['bonusCredits'] ?? 0;
    final rawCreditPoints = data['creditPoints'];

    if (rawScores is! Map ||
        rawPassedIds is! List ||
        rawUnlockedIds is! List ||
        (data.containsKey('selectedSubjectIds') &&
            rawSelectedSubjectIds is! List) ||
        (rawStartedLessonIds != null && rawStartedLessonIds is! List) ||
        (rawCompletedLessonIds != null && rawCompletedLessonIds is! List) ||
        (rawLastQuizId != null && rawLastQuizId is! String) ||
        rawCredits is! int ||
        rawBonusCredits is! int ||
        rawBonusCredits < 0 ||
        (rawCreditPoints != null && rawCreditPoints is! int)) {
      throw const FormatException(
        'Learning progress data has an invalid shape.',
      );
    }

    final bestScores = <String, int>{};
    for (final entry in rawScores.entries) {
      if (entry.key is! String || entry.value is! int) {
        throw const FormatException('Learning progress scores are invalid.');
      }
      bestScores[entry.key as String] = entry.value as int;
    }

    if (rawPassedIds.any((id) => id is! String) ||
        rawUnlockedIds.any((id) => id is! String) ||
        (rawStartedLessonIds is List &&
            rawStartedLessonIds.any((id) => id is! String)) ||
        (rawCompletedLessonIds is List &&
            rawCompletedLessonIds.any((id) => id is! String)) ||
        (rawSelectedSubjectIds is List &&
            rawSelectedSubjectIds.any((id) => id is! String))) {
      throw const FormatException('Learning progress IDs are invalid.');
    }

    final passedQuizIds = rawPassedIds.cast<String>().toSet();
    final unlockedLessonIds = rawUnlockedIds.cast<String>().toSet();
    final creditPoints = rawCreditPoints is int
        ? rawCreditPoints
        : passedQuizIds.length * 100;
    if (creditPoints < 0) {
      throw const FormatException('Learning credit points are invalid.');
    }
    final selectedSubjectIds = rawSelectedSubjectIds is List
        ? rawSelectedSubjectIds.cast<String>().toSet()
        : <String>{};
    final startedLessonIds = rawStartedLessonIds is List
        ? rawStartedLessonIds.cast<String>().toSet()
        : <String>{};
    final completedLessonIds = rawCompletedLessonIds is List
        ? rawCompletedLessonIds.cast<String>().toSet()
        : <String>{};
    if (selectedSubjectIds.any(
          (id) => !LearningCurriculum.containsSubject(id),
        ) ||
        [...startedLessonIds, ...completedLessonIds].any(
          (id) => !LearningCurriculum.lessons.any((lesson) => lesson.id == id),
        ) ||
        !startedLessonIds.containsAll(completedLessonIds)) {
      throw const FormatException('Learning progress subject IDs are invalid.');
    }
    final lastQuizId = rawLastQuizId as String?;
    if (lastQuizId != null &&
        !LearningCurriculum.quizzes.any((quiz) => quiz.id == lastQuizId)) {
      throw const FormatException('Learning progress quiz ID is invalid.');
    }
    final automaticCredits = (creditPoints ~/ 100) > passedQuizIds.length
        ? creditPoints ~/ 100
        : passedQuizIds.length;
    if (rawCredits != automaticCredits + rawBonusCredits ||
        bestScores.values.any((score) => score < 0 || score > 100)) {
      throw const FormatException('Learning progress values are invalid.');
    }

    return LearningProgress(
      bestScores: bestScores,
      passedQuizIds: passedQuizIds,
      unlockedLessonIds: unlockedLessonIds,
      selectedSubjectIds: selectedSubjectIds,
      startedLessonIds: startedLessonIds,
      completedLessonIds: completedLessonIds,
      creditPoints: creditPoints,
      bonusCredits: rawBonusCredits,
      lastQuizId: lastQuizId,
    );
  }

  int get credits =>
      ((creditPoints ~/ 100) > passedQuizIds.length
          ? creditPoints ~/ 100
          : passedQuizIds.length) +
      bonusCredits;
  int get quizPasses => passedQuizIds.length;
  int get creditRemainder => creditPoints % 100;

  LearningProgress withSelectedSubjects(Set<String> subjectIds) {
    if (subjectIds.any((id) => !LearningCurriculum.containsSubject(id))) {
      throw ArgumentError.value(
        subjectIds,
        'subjectIds',
        'Every selected subject must exist in the curriculum.',
      );
    }

    final nextUnlockedLessonIds = Set<String>.from(unlockedLessonIds);
    for (final subjectId in subjectIds) {
      final firstLesson = LearningCurriculum.firstLessonForSubject(subjectId);
      if (firstLesson != null) nextUnlockedLessonIds.add(firstLesson.id);
    }

    return LearningProgress(
      bestScores: bestScores,
      passedQuizIds: passedQuizIds,
      unlockedLessonIds: nextUnlockedLessonIds,
      selectedSubjectIds: Set<String>.from(subjectIds),
      startedLessonIds: startedLessonIds,
      completedLessonIds: completedLessonIds,
      creditPoints: creditPoints,
      bonusCredits: bonusCredits,
      lastQuizId: lastQuizId,
    );
  }

  LearningProgress withBonusCredits(int newBonusCredits) {
    if (newBonusCredits < 0) {
      throw ArgumentError.value(
        newBonusCredits,
        'newBonusCredits',
        'Bonus credits cannot be negative.',
      );
    }
    return LearningProgress(
      bestScores: bestScores,
      passedQuizIds: passedQuizIds,
      unlockedLessonIds: unlockedLessonIds,
      selectedSubjectIds: selectedSubjectIds,
      startedLessonIds: startedLessonIds,
      completedLessonIds: completedLessonIds,
      creditPoints: creditPoints,
      bonusCredits: newBonusCredits,
      lastQuizId: lastQuizId,
    );
  }

  LearningProgress withLessonStarted(String lessonId) {
    final lesson = LearningCurriculum.lessonById(lessonId);
    if (!selectedSubjectIds.contains(lesson.subjectId)) {
      throw StateError(
        'Select this lesson subject before starting the lesson.',
      );
    }

    return LearningProgress(
      bestScores: bestScores,
      passedQuizIds: passedQuizIds,
      unlockedLessonIds: unlockedLessonIds,
      selectedSubjectIds: selectedSubjectIds,
      startedLessonIds: {...startedLessonIds, lessonId},
      completedLessonIds: completedLessonIds,
      creditPoints: creditPoints,
      bonusCredits: bonusCredits,
      lastQuizId: lastQuizId,
    );
  }

  LearningProgress withLessonCompleted(String lessonId) {
    final started = withLessonStarted(lessonId);
    return LearningProgress(
      bestScores: started.bestScores,
      passedQuizIds: started.passedQuizIds,
      unlockedLessonIds: started.unlockedLessonIds,
      selectedSubjectIds: started.selectedSubjectIds,
      startedLessonIds: started.startedLessonIds,
      completedLessonIds: {...started.completedLessonIds, lessonId},
      creditPoints: started.creditPoints,
      bonusCredits: started.bonusCredits,
      lastQuizId: started.lastQuizId,
    );
  }

  QuizSubmissionResult withQuizResult({
    required QuizDefinition quiz,
    required int score,
  }) {
    if (score < 0 || score > 100) {
      throw ArgumentError.value(score, 'score', 'Score must be from 0 to 100.');
    }
    final lesson = LearningCurriculum.lessonById(quiz.lessonId);
    if (!selectedSubjectIds.contains(lesson.subjectId)) {
      throw StateError('Select this lesson subject before taking its quiz.');
    }
    if (!unlockedLessonIds.contains(lesson.id)) {
      throw StateError('Unlock this lesson before submitting its quiz.');
    }

    final previouslyPassed = passedQuizIds.contains(quiz.id);
    final passed = previouslyPassed || score >= LearningCurriculum.passScore;
    final nextBestScores = Map<String, int>.from(bestScores);
    final previousBest = nextBestScores[quiz.id] ?? 0;
    if (score > previousBest) nextBestScores[quiz.id] = score;

    final nextPassedQuizIds = Set<String>.from(passedQuizIds);
    final nextUnlockedLessonIds = Set<String>.from(unlockedLessonIds);
    final previousAutomaticCredits =
        (creditPoints ~/ 100) > passedQuizIds.length
        ? creditPoints ~/ 100
        : passedQuizIds.length;
    final nextCreditPoints = creditPoints + score;
    if (passed) {
      nextPassedQuizIds.add(quiz.id);
      if (quiz.nextLessonId case final nextLessonId?) {
        final nextLesson = LearningCurriculum.lessonById(nextLessonId);
        if (nextLesson.subjectId != lesson.subjectId) {
          throw StateError('A quiz cannot unlock a lesson in another subject.');
        }
        nextUnlockedLessonIds.add(nextLessonId);
      }
    }
    final nextPassedCount = nextPassedQuizIds.length;
    final nextAutomaticCredits = (nextCreditPoints ~/ 100) > nextPassedCount
        ? nextCreditPoints ~/ 100
        : nextPassedCount;

    return QuizSubmissionResult(
      progress: LearningProgress(
        bestScores: nextBestScores,
        passedQuizIds: nextPassedQuizIds,
        unlockedLessonIds: nextUnlockedLessonIds,
        selectedSubjectIds: selectedSubjectIds,
        startedLessonIds: startedLessonIds,
        completedLessonIds: completedLessonIds,
        creditPoints: nextCreditPoints,
        bonusCredits: bonusCredits,
        lastQuizId: quiz.id,
      ),
      earnedCredit: nextAutomaticCredits > previousAutomaticCredits,
      score: score,
    );
  }

  Map<String, dynamic> toFirestoreData() => {
    'bestScores': bestScores,
    'passedQuizIds': passedQuizIds.toList(),
    'unlockedLessonIds': unlockedLessonIds.toList(),
    'selectedSubjectIds': selectedSubjectIds.toList(),
    'startedLessonIds': startedLessonIds.toList(),
    'completedLessonIds': completedLessonIds.toList(),
    'lastQuizId': lastQuizId,
    'creditPoints': creditPoints,
    'bonusCredits': bonusCredits,
    'credits': credits,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class QuizSubmissionResult {
  final LearningProgress progress;
  final bool earnedCredit;
  final int score;

  const QuizSubmissionResult({
    required this.progress,
    required this.earnedCredit,
    required this.score,
  });
}

class QuizAttemptRecord {
  final String id;
  final String quizId;
  final LearningLanguage language;
  final List<int> answers;
  final int score;
  final int elapsedSeconds;
  final DateTime? attemptedAt;

  const QuizAttemptRecord({
    required this.id,
    required this.quizId,
    required this.language,
    required this.answers,
    required this.score,
    required this.elapsedSeconds,
    required this.attemptedAt,
  });

  factory QuizAttemptRecord.fromSnapshot(
    QueryDocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    final quizId = data['quizId'];
    final rawAnswers = data['answers'];
    final score = data['score'];
    final elapsedSeconds = data['elapsedSeconds'];
    final attemptedAt = data['createdAt'];
    if (quizId is! String ||
        rawAnswers is! List ||
        rawAnswers.any((answer) => answer is! int) ||
        score is! int ||
        elapsedSeconds is! int ||
        elapsedSeconds < 0 ||
        (attemptedAt != null && attemptedAt is! Timestamp)) {
      throw const FormatException('Quiz attempt data has an invalid shape.');
    }

    final quiz = LearningCurriculum.quizById(quizId);
    final answers = rawAnswers.cast<int>();
    if (answers.length != quiz.questions.length ||
        answers.asMap().entries.any(
          (entry) =>
              entry.value < -1 ||
              entry.value >= quiz.questions[entry.key].options.length,
        ) ||
        score < 0 ||
        score > 100) {
      throw const FormatException('Quiz attempt values are invalid.');
    }

    return QuizAttemptRecord(
      id: snapshot.id,
      quizId: quizId,
      language: LearningLanguage.fromPreference(data['language']),
      answers: answers,
      score: score,
      elapsedSeconds: elapsedSeconds,
      attemptedAt: attemptedAt is Timestamp ? attemptedAt.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestoreData() => {
    'quizId': quizId,
    'language': language.preferenceValue,
    'answers': answers,
    'score': score,
    'elapsedSeconds': elapsedSeconds,
    'createdAt': FieldValue.serverTimestamp(),
  };
}

class LearningProgressRepository {
  const LearningProgressRepository();

  DocumentReference<Map<String, dynamic>> _progressDocument(String userId) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('learningProgress')
          .doc('current');

  CollectionReference<Map<String, dynamic>> _attemptsCollection(
    String userId,
  ) => FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('quizAttempts');

  Stream<LearningProgress> watch(String userId) =>
      _progressDocument(userId)
          .snapshots()
          .map((snapshot) => LearningProgress.fromData(snapshot.data()));

  Stream<List<QuizAttemptRecord>> watchQuizAttempts(String userId) =>
      _attemptsCollection(userId)
          .orderBy('createdAt', descending: true)
          .limit(30)
          .snapshots()
          .map(
            (snapshot) =>
                snapshot.docs.map(QuizAttemptRecord.fromSnapshot).toList(),
          );

  Future<LearningProgress> markLessonStarted({
    required String userId,
    required String lessonId,
  }) => _updateLessonProgress(
    userId: userId,
    update: (progress) => progress.withLessonStarted(lessonId),
  );

  Future<LearningProgress> markLessonCompleted({
    required String userId,
    required String lessonId,
  }) => _updateLessonProgress(
    userId: userId,
    update: (progress) => progress.withLessonCompleted(lessonId),
  );

  Future<LearningProgress> _updateLessonProgress({
    required String userId,
    required LearningProgress Function(LearningProgress) update,
  }) {
    final document = _progressDocument(userId);
    return FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(document);
      final progress = update(LearningProgress.fromData(snapshot.data()));
      transaction.set(document, progress.toFirestoreData());
      return progress;
    });
  }

  Future<LearningProgress> setSubjectSelected({
    required String userId,
    required String subjectId,
    required bool selected,
  }) {
    final document = _progressDocument(userId);
    return FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(document);
      final current = LearningProgress.fromData(snapshot.data());
      final subjectIds = Set<String>.from(current.selectedSubjectIds);
      if (selected) {
        subjectIds.add(subjectId);
      } else {
        subjectIds.remove(subjectId);
      }
      final progress = current.withSelectedSubjects(subjectIds);
      transaction.set(document, progress.toFirestoreData());
      return progress;
    });
  }

  Future<QuizSubmissionResult> submitQuiz({
    required String userId,
    required QuizDefinition quiz,
    required List<int> answers,
    required int elapsedSeconds,
    required LearningLanguage language,
  }) {
    if (elapsedSeconds < 0 ||
        answers.length != quiz.questions.length ||
        answers.asMap().entries.any(
          (entry) =>
              entry.value < -1 ||
              entry.value >= quiz.questions[entry.key].options.length,
        )) {
      throw ArgumentError('Quiz answers or elapsed time are invalid.');
    }

    final document = _progressDocument(userId);
    final attemptDocument = _attemptsCollection(userId).doc();
    final score = calculateQuizScore(
      quiz,
      answers.map((answer) => answer < 0 ? null : answer).toList(),
    );
    return FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(document);
      final current = LearningProgress.fromData(snapshot.data());
      final result = current.withQuizResult(quiz: quiz, score: score);
      transaction.set(document, result.progress.toFirestoreData());
      transaction.set(
        attemptDocument,
        QuizAttemptRecord(
          id: attemptDocument.id,
          quizId: quiz.id,
          language: language,
          answers: answers,
          score: score,
          elapsedSeconds: elapsedSeconds,
          attemptedAt: null,
        ).toFirestoreData(),
      );
      return result;
    });
  }
}
