import 'learning_content_translations.dart';
import 'learning_language.dart';

class LearningSubjectIds {
  static const englishBasic = 'english_basic';
  static const computerBasic = 'computer_basic';
  static const mathematicsBasic = 'mathematics_basic';
  static const programmingBasic = 'programming_basic';
}

class LearningSubject {
  final String id;
  final String name;
  final String description;

  const LearningSubject({
    required this.id,
    required this.name,
    required this.description,
  });
}

class LessonConcept {
  final String term;
  final String meaning;

  const LessonConcept({required this.term, required this.meaning});
}

class LessonSection {
  final String title;
  final String body;
  final List<String> keyPoints;

  const LessonSection({
    required this.title,
    required this.body,
    this.keyPoints = const [],
  });
}

class LessonDefinition {
  final String id;
  final String title;
  final String subjectId;
  final String subject;
  final String level;
  final String duration;
  final String summary;
  final List<LessonSection> sections;
  final List<LessonConcept> concepts;

  const LessonDefinition({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.subject,
    required this.level,
    required this.duration,
    required this.summary,
    required this.sections,
    required this.concepts,
  });

  String titleFor(LearningLanguage language) =>
      LearningContentTranslations.lessonTitle(
        lessonId: id,
        englishTitle: title,
        language: language,
      );

  String subjectFor(LearningLanguage language) => language.isKhmer
      ? _khmerSubjectNames[subjectId] ??
            (throw StateError('Missing Khmer subject name for "$subjectId".'))
      : subject;

  String summaryFor(LearningLanguage language) =>
      LearningContentTranslations.lessonSummary(
        summary: summary,
        language: language,
      );

  String levelFor(LearningLanguage language) =>
      language.isKhmer ? _khmerLevels[level] ?? level : level;

  String durationFor(LearningLanguage language) => language.isKhmer
      ? duration.replaceFirst('mins', 'នាទី').replaceFirst('min', 'នាទី')
      : duration;

  String conceptMeaningFor(LessonConcept concept, LearningLanguage language) =>
      LearningContentTranslations.conceptMeaning(
        lessonId: id,
        term: concept.term,
        khmerMeaning: concept.meaning,
        language: language,
      );
}

class QuizQuestion {
  final String prompt;
  final List<String> options;
  final int correctOption;
  final String? explanation;

  const QuizQuestion({
    required this.prompt,
    required this.options,
    required this.correctOption,
    this.explanation,
  });
}

class QuizDefinition {
  final String id;
  final String title;
  final String lessonId;
  final String? nextLessonId;
  final List<QuizQuestion> questions;

  const QuizDefinition({
    required this.id,
    required this.title,
    required this.lessonId,
    required this.nextLessonId,
    required this.questions,
  });
}

class LearningCurriculum {
  static const passScore = 80;
  static const questionsPerQuiz = 10;

  static const subjects = [
    LearningSubject(
      id: LearningSubjectIds.englishBasic,
      name: 'English Basic',
      description: 'Build vocabulary, grammar, and reading confidence.',
    ),
    LearningSubject(
      id: LearningSubjectIds.computerBasic,
      name: 'Computer Basic',
      description: 'Learn hardware, software, and digital safety basics.',
    ),
    LearningSubject(
      id: LearningSubjectIds.mathematicsBasic,
      name: 'Mathematics Basic',
      description: 'Practice arithmetic, fractions, and problem solving.',
    ),
    LearningSubject(
      id: LearningSubjectIds.programmingBasic,
      name: 'Programming Basic',
      description: 'Start coding with logic, variables, and loops.',
    ),
  ];

  static final List<LessonDefinition> lessons = List.unmodifiable(
    _lessonPlans.map(_createLesson),
  );

  static final List<QuizDefinition> quizzes = List.unmodifiable([
    for (final lesson in lessons) _createQuiz(lesson),
  ]);

  static List<LessonDefinition> lessonsForSubject(String subjectId) =>
      lessons.where((lesson) => lesson.subjectId == subjectId).toList();

  static LessonDefinition? firstLessonForSubject(String subjectId) {
    for (final lesson in lessons) {
      if (lesson.subjectId == subjectId) return lesson;
    }
    return null;
  }

  static LessonDefinition lessonById(String id) =>
      lessons.firstWhere((lesson) => lesson.id == id);

  static QuizDefinition? quizForLesson(String lessonId) {
    for (final quiz in quizzes) {
      if (quiz.lessonId == lessonId) return quiz;
    }
    return null;
  }

  static QuizDefinition quizById(String id) =>
      quizzes.firstWhere((quiz) => quiz.id == id);

  static QuizDefinition? quizUnlockingLesson(String lessonId) {
    for (final quiz in quizzes) {
      if (quiz.nextLessonId == lessonId) return quiz;
    }
    return null;
  }

  static bool containsSubject(String subjectId) =>
      subjects.any((subject) => subject.id == subjectId);

  static QuizDefinition quizForLanguage(
    QuizDefinition quiz,
    LearningLanguage language,
  ) {
    final lesson = lessonById(quiz.lessonId);
    if (lesson.subjectId == LearningSubjectIds.mathematicsBasic) {
      return QuizDefinition(
        id: quiz.id,
        title: language.isKhmer
            ? '${lesson.titleFor(language)} - តេស្ត'
            : '${lesson.title} - Test',
        lessonId: quiz.lessonId,
        nextLessonId: quiz.nextLessonId,
        questions: _createMathQuizQuestions(lesson.id, khmer: language.isKhmer),
      );
    }
    final concepts = lesson.concepts;
    final meanings = [
      for (final concept in concepts)
        lesson.conceptMeaningFor(concept, language),
    ];
    final questions = <QuizQuestion>[];

    for (var index = 0; index < concepts.length; index++) {
      final concept = concepts[index];
      final firstDistractor = concepts[(index + 1) % concepts.length];
      final secondDistractor = concepts[(index + 3) % concepts.length];
      final answerMeaning = meanings[index];
      final firstDistractorMeaning = meanings[(index + 1) % meanings.length];
      final secondDistractorMeaning = meanings[(index + 3) % meanings.length];
      final khmer = language.isKhmer;

      questions
        ..add(
          _multipleChoiceQuestion(
            prompt: khmer
                ? 'តើពាក្យ "${concept.term}" មានន័យដូចម្តេច?'
                : 'What does "${concept.term}" mean?',
            answer: answerMeaning,
            distractors: [firstDistractorMeaning, secondDistractorMeaning],
            correctIndex: index % 3,
          ),
        )
        ..add(
          _multipleChoiceQuestion(
            prompt: khmer
                ? 'តើពាក្យណាមានន័យថា៖ $answerMeaning?'
                : 'Which term means: $answerMeaning?',
            answer: concept.term,
            distractors: [firstDistractor.term, secondDistractor.term],
            correctIndex: (index + 1) % 3,
          ),
        );
    }

    return QuizDefinition(
      id: quiz.id,
      title: language.isKhmer
          ? '${lesson.titleFor(language)} - តេស្ត'
          : quiz.title,
      lessonId: quiz.lessonId,
      nextLessonId: quiz.nextLessonId,
      questions: questions,
    );
  }
}

class _LessonPlan {
  final String id;
  final String title;
  final String subjectId;
  final String level;
  final String duration;
  final String summary;
  final List<LessonConcept> concepts;

  const _LessonPlan({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.level,
    required this.duration,
    required this.summary,
    required this.concepts,
  });
}

LessonDefinition _createLesson(_LessonPlan plan) {
  final subject = LearningCurriculum.subjects.firstWhere(
    (item) => item.id == plan.subjectId,
  );

  return LessonDefinition(
    id: plan.id,
    title: plan.title,
    subjectId: plan.subjectId,
    subject: subject.name,
    level: plan.level,
    duration: plan.duration,
    summary: plan.summary,
    concepts: plan.concepts,
    sections: plan.subjectId == LearningSubjectIds.mathematicsBasic
        ? _createMathLessonSections(plan)
        : [
            LessonSection(
              title: 'គោលគំនិតសំខាន់ៗ (Key concepts)',
              body: plan.summary,
              keyPoints: [
                for (final concept in plan.concepts)
                  '${concept.term}: ${concept.meaning}',
              ],
            ),
          ],
  );
}

List<LessonSection> _createMathLessonSections(_LessonPlan plan) {
  final concepts = LessonSection(
    title: 'គោលគំនិតសំខាន់ៗ (Key concepts)',
    body: plan.summary,
    keyPoints: [
      for (final concept in plan.concepts)
        '${concept.term}: ${concept.meaning}',
    ],
  );

  final switchPlan = switch (plan.id) {
    'math_place_value' => const LessonSection(
      title: 'រៀនធ្វើជំហានៗ (Step by step)',
      body: 'ចាប់ផ្តើមពីចំនួនតូច មុនពេលទៅចំនួនធំ។ 12 មាន 1 tens និង 2 ones។ បន្ទាប់មក 34 មាន 3 tens និង 4 ones។',
      keyPoints: [
        '១) ដកតួលេខរៀង: 10, 20, 30',
        '២) លេខស្តាំបំផុតជាប់ ones',
        '៣) លេខខាងឆ្វេងស្ថិតនៅ tens',
        '៤) ដល់ hundreds បន្ថែម៖ 347 = 3 hundreds, 4 tens, 7 ones',
      ],
    ),
    'math_addition_subtraction' => const LessonSection(
      title: 'លំហាត់តាមកម្រិត (Practice step by step)',
      body: 'សម្រាប់បូក និងដក៖ ចាប់ផ្តើមពីលេខតូចៗ បន្ទាប់មកបូកចម្លងខ្ទង់ និងដល់ចំនួនធំ។',
      keyPoints: [
        'Easy - បូក៖ 12 + 5 = 17',
        'Easy - ដក៖ 20 - 8 = 12',
        'Medium - បូក៖ 34 + 67 = 101',
        'Medium - ដក៖ 101 - 67 = 34',
        'Hard - បូក៖ 125 + 268 = 393',
        'Hard - ដក៖ 500 - 275 = 225',
        'Check៖ បូក និងដកអាចពិនិត្យគ្នាទៅវិញទៅមក',
      ],
    ),
    'math_multiplication' => const LessonSection(
      title: 'លំហាត់តាមកម្រិត (Practice step by step)',
      body:
          'គុណតាមលំដាប់៖ តារាងងាយៗ → គុណក្រុម → ចំនួនពហុក្រុម និងចំនួនពីខ្ទង់។',
      keyPoints: [
        'Easy៖ 2 × 3 = 6',
        'Easy៖ 4 × 5 = 20',
        'Medium៖ 6 × 7 = 42',
        'Medium៖ 12 × 3 = 36',
        'Hard៖ 24 × 6 = 144',
        'Hard៖ 125 × 4 = 500',
        'Check៖ 24 × 6 = 24 × 6 repeated',
      ],
    ),
    'math_division' => const LessonSection(
      title: 'លំហាត់តាមកម្រិត (Practice step by step)',
      body:
          'ចែកតាមលំដាប់៖ ចែកស្មើគ្នា → សល់កំណត់ → ចែកចំនួនធំ និងត្រួតពិនិត្យ។',
      keyPoints: [
        'Easy៖ 6 ÷ 2 = 3',
        'Easy៖ 12 ÷ 3 = 4',
        'Medium៖ 20 ÷ 5 = 4',
        'Medium៖ 15 ÷ 4 = 3 remainder 3',
        'Hard៖ 144 ÷ 12 = 12',
        'Hard៖ 525 ÷ 5 = 105',
        'Check៖ quotient × divisor + remainder = dividend',
      ],
    ),
    'math_fractions' => const LessonSection(
      title: 'រៀនពីងាយទៅខ្លាំង (Practice step by step)',
      body: 'ស្រាប់ 1/2 ជាស្មើពីរផ្នែក។ បន្ទាប់មកត្រូវប្រៀប 1/4, 2/4 និង 1/2។',
      keyPoints: [
        '១) 1/2 = one half',
        '២) 1/4 = one quarter',
        '៣) 2/4 = 1/2',
        '៤) 3/4 = three quarters',
        '៥) Compare fractions with equal denominators',
      ],
    ),
    'math_decimals' => const LessonSection(
      title: 'រៀនតាមកម្រិត (Practice step by step)',
      body: 'ចាប់ពី 0.1 បន្ទាប់មកទាក់ទងទៅ tenths និង hundredths។',
      keyPoints: [
        '១) 0.1 = one tenth',
        '២) 0.5 = five tenths',
        '៣) 0.25 = 25 hundredths',
        '៤) 1.20 > 1.02',
        '៥) Compare tenths before hundredths',
      ],
    ),
    'math_measurement' => const LessonSection(
      title: 'អនុវត្តន៍វាស់វែង (Practice step by step)',
      body: 'រៀនជ្រើស unit មុនពេលវាស់។ ប្រើ cm សម្រាប់វត្ថុតូច និង m សម្រាប់វត្ថុធំ។',
      keyPoints: [
        '១) Measure a pencil in cm',
        '២) Measure a table in m',
        '៣) 1 m = 100 cm',
        '៤) Find perimeter: 5 cm + 3 cm + 5 cm + 3 cm = 16 cm',
        '៥) Choose length, mass, or capacity correctly',
      ],
    ),
    'math_geometry' => const LessonSection(
      title: 'ស្គាល់រូបតាមរបៀប (Practice step by step)',
      body: 'ចាប់ពីរូបសាមញ្ញ មុនពេលរាប់ sides និង vertices។',
      keyPoints: [
        '១) Triangle: 3 sides, 3 vertices',
        '២) Rectangle: 4 sides, 4 vertices',
        '៣) Square: 4 equal sides',
        '៤) Pentagon: 5 sides',
        '៥) Use angle, side, and vertex to describe shapes',
      ],
    ),
    'math_patterns' => const LessonSection(
      title: 'លំនាំតាមកម្រិត (Practice step by step)',
      body: 'រីករាយសង្កេតលំនាំតូចៗ មុនពេលស្វែងរក rule។',
      keyPoints: [
        '១) 2, 4, 6, 8 → add 2',
        '២) 5, 10, 15, 20 → add 5',
        '៣) 1, 3, 5, 7 → next term is 9',
        '៤) 50, 40, 30, 20 → subtract 10',
        '៥) Check the rule across every term',
      ],
    ),
    'math_word_problems' => const LessonSection(
      title: 'ដំណើរការដោះស្រាយចំណោទ',
      body: 'សូមអានបញ្ហា បង្ហាញ unknown និងជ្រើស operation មុនគិតចម្លើយ។',
      keyPoints: [
        '១) Lina has 12 pencils. She buys 8 more.',
        '២) Known information: 12 and 8',
        '៣) Unknown: total pencils',
        '៤) Operation: 12 + 8 = 20',
        '៥) Check: 20 - 8 = 12',
      ],
    ),
    _ => const LessonSection(
      title: 'អនុវត្តន៍មូលដ្ឋាន',
      body: 'ចាប់ផ្តើមដោយចំនួនតូច ហើយបង្កើនកម្រិតបន្តិចម្តងៗ។',
      keyPoints: [],
    ),
  };

  return [concepts, switchPlan];
}

QuizDefinition _createQuiz(LessonDefinition lesson) {
  final sameSubjectLessons = LearningCurriculum.lessonsForSubject(
    lesson.subjectId,
  );
  final lessonIndex = sameSubjectLessons.indexWhere(
    (item) => item.id == lesson.id,
  );
  final nextLesson = lessonIndex + 1 < sameSubjectLessons.length
      ? sameSubjectLessons[lessonIndex + 1]
      : null;

  return QuizDefinition(
    id: _quizId(lesson.id),
    title: _quizTitle(lesson),
    lessonId: lesson.id,
    nextLessonId: nextLesson?.id,
    questions: _createQuestions(lesson),
  );
}

List<QuizQuestion> _createQuestions(LessonDefinition lesson) {
  if (lesson.subjectId == LearningSubjectIds.mathematicsBasic) {
    return _createMathQuizQuestions(lesson.id, khmer: true);
  }
  final concepts = lesson.concepts;
  if (concepts.length != LearningCurriculum.questionsPerQuiz ~/ 2) {
    throw StateError(
      '${lesson.id} must define five concepts to create a 10-question quiz.',
    );
  }

  final questions = <QuizQuestion>[];
  for (var index = 0; index < concepts.length; index++) {
    final concept = concepts[index];
    final firstDistractor = concepts[(index + 1) % concepts.length];
    final secondDistractor = concepts[(index + 3) % concepts.length];

    questions
      ..add(
        _multipleChoiceQuestion(
          prompt:
              'តើ "${concept.term}" មានន័យដូចម្តេច? '
              '(What does this term mean?)',
          answer: concept.meaning,
          distractors: [firstDistractor.meaning, secondDistractor.meaning],
          correctIndex: index % 3,
        ),
      )
      ..add(
        _multipleChoiceQuestion(
          prompt:
              'តើពាក្យណាសំដៅលើ៖ ${concept.meaning}? '
              '(Which term matches this meaning?)',
          answer: concept.term,
          distractors: [firstDistractor.term, secondDistractor.term],
          correctIndex: (index + 1) % 3,
        ),
      );
  }
  return questions;
}

List<QuizQuestion> _createMathQuizQuestions(
  String lessonId, {
  required bool khmer,
}) {
  final questionSets = <String, List<QuizQuestion>>{
    'math_place_value': [
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'ក្នុងលេខ 34 តើ 3 មានតម្លៃប៉ុន្មាន?'
            : 'In 34, what is the value of 3?',
        answer: khmer ? '3 tens = 30' : '3 tens = 30',
        distractors: [
          khmer ? '3 ones = 3' : '3 ones = 3',
          khmer ? '3 hundreds = 300' : '3 hundreds = 300',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '347 មាន tens ចំនួនប៉ុន្មាន?'
            : 'How many tens are in 347?',
        answer: '4',
        distractors: const ['3', '7'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'លេខស្តាំបំផុតនៅទីតាំងណា?'
            : 'Which place is the rightmost digit in?',
        answer: khmer ? 'ones' : 'ones',
        distractors: khmer
            ? const ['tens', 'hundreds']
            : const ['tens', 'hundreds'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '12 មាន 1 tens និងប៉ុន្មាន ones?'
            : '12 has 1 tens and how many ones?',
        answer: '2',
        distractors: const ['1', '12'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '500 មាន hundreds ចំនួនប៉ុន្មាន?'
            : 'How many hundreds are in 500?',
        answer: '5',
        distractors: const ['50', '500'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '76 មាន tens និង ones ចំនួនប៉ុន្មាន?'
            : 'How many tens and ones are in 76?',
        answer: khmer ? '7 tens និង 6 ones' : '7 tens and 6 ones',
        distractors: [
          khmer ? '6 tens និង 7 ones' : '6 tens and 7 ones',
          khmer ? '70 tens និង 6 ones' : '70 tens and 6 ones',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'ក្នុងលេខ 208 តើ 8 នៅទីតាំងណា?'
            : 'In 208, where is 8 placed?',
        answer: khmer ? 'ones' : 'ones',
        distractors: khmer
            ? const ['tens', 'hundreds']
            : const ['tens', 'hundreds'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'លេខដែលមាន 6 hundreds តើណា?'
            : 'Which number has 6 hundreds?',
        answer: '625',
        distractors: const ['265', '562'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '42 បំបែកជាក្រុម tens និង ones ដូចម្តេច?'
            : 'How is 42 split into tens and ones?',
        answer: khmer ? '4 tens, 2 ones' : '4 tens, 2 ones',
        distractors: [
          khmer ? '2 tens, 4 ones' : '2 tens, 4 ones',
          khmer ? '40 tens, 2 ones' : '40 tens, 2 ones',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Number 999 មាន hundreds, tens និង ones ចំនួនប៉ុន្មាន?'
            : 'How many hundreds, tens, and ones are in 999?',
        answer: khmer
            ? '9 hundreds, 9 tens, 9 ones'
            : '9 hundreds, 9 tens, 9 ones',
        distractors: [
          khmer ? '9 hundreds, 90 tens, 9 ones' : '9 hundreds, 90 tens, 9 ones',
          khmer ? '99 hundreds, 9 tens, 9 ones' : '99 hundreds, 9 tens, 9 ones',
        ],
        correctIndex: 0,
      ),
    ],
    'math_addition_subtraction': [
      _multipleChoiceQuestion(
        prompt: khmer ? '12 + 5 = ?' : '12 + 5 = ?',
        answer: '17',
        distractors: const ['16', '18'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '28 + 6 = ?' : '28 + 6 = ?',
        answer: '34',
        distractors: const ['32', '36'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '34 + 67 = ?' : '34 + 67 = ?',
        answer: '101',
        distractors: const ['91', '111'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '125 + 268 = ?' : '125 + 268 = ?',
        answer: '393',
        distractors: const ['383', '413'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '101 - 67 = ?' : '101 - 67 = ?',
        answer: '34',
        distractors: const ['44', '43'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '50 - 18 = ?' : '50 - 18 = ?',
        answer: '32',
        distractors: const ['38', '42'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'តើ inverse operation នៃ 34 + 67 = 101 គឺអ្វី?'
            : 'What is the inverse operation for 34 + 67 = 101?',
        answer: khmer ? '101 - 67 = 34' : '101 - 67 = 34',
        distractors: [
          khmer ? '101 + 67 = 168' : '101 + 67 = 168',
          khmer ? '34 - 67 = -33' : '34 - 67 = -33',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '70 + 25 = ?' : '70 + 25 = ?',
        answer: '95',
        distractors: const ['85', '105'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '200 - 75 = ?' : '200 - 75 = ?',
        answer: '125',
        distractors: const ['135', '115'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '245 + 155 = ?' : '245 + 155 = ?',
        answer: '400',
        distractors: const ['390', '410'],
        correctIndex: 0,
      ),
    ],
    'math_multiplication': [
      _multipleChoiceQuestion(
        prompt: khmer ? '2 × 3 = ?' : '2 × 3 = ?',
        answer: '6',
        distractors: const ['5', '8'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '4 × 5 = ?' : '4 × 5 = ?',
        answer: '20',
        distractors: const ['9', '25'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '6 × 7 = ?' : '6 × 7 = ?',
        answer: '42',
        distractors: const ['36', '48'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '12 × 3 = ?' : '12 × 3 = ?',
        answer: '36',
        distractors: const ['15', '32'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '5 × 5 = ?' : '5 × 5 = ?',
        answer: '25',
        distractors: const ['20', '30'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '7 × 8 = ?' : '7 × 8 = ?',
        answer: '56',
        distractors: const ['54', '64'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'កត្តាផ្លាស់ប្តូរ 3 × 4 = 4 × ?'
            : 'Fill the factor: 3 × 4 = 4 × ?',
        answer: '3',
        distractors: const ['4', '12'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '3 groups of 4 មានសរុបប៉ុន្មាន?'
            : '3 groups of 4 equals what?',
        answer: '12',
        distractors: const ['7', '10'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '10 × 6 = ?' : '10 × 6 = ?',
        answer: '60',
        distractors: const ['16', '66'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '9 × 9 = ?' : '9 × 9 = ?',
        answer: '81',
        distractors: const ['72', '99'],
        correctIndex: 0,
      ),
    ],
    'math_division': [
      _multipleChoiceQuestion(
        prompt: khmer ? '6 ÷ 2 = ?' : '6 ÷ 2 = ?',
        answer: '3',
        distractors: const ['2', '4'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '12 ÷ 3 = ?' : '12 ÷ 3 = ?',
        answer: '4',
        distractors: const ['3', '5'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '20 ÷ 5 = ?' : '20 ÷ 5 = ?',
        answer: '4',
        distractors: const ['5', '6'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '15 ÷ 4 = ?' : '15 ÷ 4 = ?',
        answer: khmer ? '3 remainder 3' : '3 remainder 3',
        distractors: [
          khmer ? '3 remainder 2' : '3 remainder 2',
          khmer ? '4 remainder 1' : '4 remainder 1',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '24 ÷ 6 = ?' : '24 ÷ 6 = ?',
        answer: '4',
        distractors: const ['3', '6'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '32 ÷ 8 = ?' : '32 ÷ 8 = ?',
        answer: '4',
        distractors: const ['6', '8'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Check 3 × 5 = 15; 15 ÷ 5 = ?'
            : 'Check 3 × 5 = 15; 15 ÷ 5 = ?',
        answer: '3',
        distractors: const ['5', '15'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '18 ÷ 3 = ?' : '18 ÷ 3 = ?',
        answer: '6',
        distractors: const ['5', '9'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '10 ÷ 4 = ?' : '10 ÷ 4 = ?',
        answer: khmer ? '2 remainder 2' : '2 remainder 2',
        distractors: [
          khmer ? '2 remainder 1' : '2 remainder 1',
          khmer ? '3 remainder 1' : '3 remainder 1',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '45 ÷ 9 = ?' : '45 ÷ 9 = ?',
        answer: '5',
        distractors: const ['4', '9'],
        correctIndex: 0,
      ),
    ],
    'math_fractions': [
      _multipleChoiceQuestion(
        prompt: khmer ? '1/2 មានន័យដូចម្តេច?' : 'What does 1/2 mean?',
        answer: khmer ? 'ម្ភាគប្តូរមួយក្នុងចំនួនពីរ' : 'One of two equal parts',
        distractors: [
          khmer ? 'ពីរផ្នែកពេញ' : 'Two whole parts',
          khmer ? 'មួយផ្នែកពីបី' : 'One of three parts',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '1/4 ត្រូវបានគេហៅថាអ្វី?' : 'What is 1/4 called?',
        answer: khmer ? 'One quarter' : 'One quarter',
        distractors: const ['One half', 'One third'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '2/4 ស្មើនឹងប្រភាគណា?'
            : 'Which fraction is equal to 2/4?',
        answer: '1/2',
        distractors: const ['1/4', '3/4'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'ក្នុង 3/4 តើ numerator គឺប៉ុន្មាន?'
            : 'In 3/4, what is the numerator?',
        answer: '3',
        distractors: const ['4', '7'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'ក្នុង 5/8 តើ denominator គឺប៉ុន្មាន?'
            : 'In 5/8, what is the denominator?',
        answer: '8',
        distractors: const ['5', '13'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Which fraction is larger: 1/2 or 1/4?'
            : 'Which fraction is larger: 1/2 or 1/4?',
        answer: '1/2',
        distractors: const ['1/4', 'They are equal'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '4/8 ស្មើនឹងប្រភាគណា?'
            : 'Which fraction is equal to 4/8?',
        answer: '1/2',
        distractors: const ['1/4', '3/4'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '3/4 មាន 3 pieces ក្នុងចំនួនសរុបប៉ុន្មាន?'
            : 'In 3/4, how many equal parts make the whole?',
        answer: '4',
        distractors: const ['3', '7'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '1/3 + 1/3 = ?' : '1/3 + 1/3 = ?',
        answer: '2/3',
        distractors: const ['1/6', '3/3'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Equivalent fraction នៃ 1/2 គឺអ្វី?'
            : 'Which is an equivalent fraction for 1/2?',
        answer: '2/4',
        distractors: const ['1/3', '3/4'],
        correctIndex: 0,
      ),
    ],
    'math_decimals': [
      _multipleChoiceQuestion(
        prompt: khmer ? '0.1 មានន័យថាអ្វី?' : 'What does 0.1 mean?',
        answer: khmer ? 'One tenth' : 'One tenth',
        distractors: [
          khmer ? 'One hundredth' : 'One hundredth',
          khmer ? 'One whole' : 'One whole',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '0.25 មាន tenths និង hundredths?'
            : 'How many tenths and hundredths are in 0.25?',
        answer: khmer ? '2 tenths, 5 hundredths' : '2 tenths, 5 hundredths',
        distractors: [
          khmer ? '25 tenths' : '25 tenths',
          khmer ? '5 tenths, 2 hundredths' : '5 tenths, 2 hundredths',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '1.20 ធំជាង 1.02 ដែរឬទេ?'
            : 'Is 1.20 greater than 1.02?',
        answer: khmer ? 'Yes' : 'Yes',
        distractors: [khmer ? 'No' : 'No', khmer ? 'Equal' : 'Equal'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '0.5 បំផ្លែងជាប្រភាគស្មើឆ្ពោះណា?'
            : 'Which fraction is equal to 0.5?',
        answer: '1/2',
        distractors: const ['1/4', '1/5'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '0.10 + 0.20 = ?' : '0.10 + 0.20 = ?',
        answer: '0.30',
        distractors: const ['0.12', '0.22'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '0.75 មាន hundredths ប៉ុន្មាន?'
            : 'How many hundredths are in 0.75?',
        answer: '75',
        distractors: const ['7', '5'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'សញ្ញា decimal point បំបែកអ្វី?'
            : 'What does a decimal point separate?',
        answer: khmer ? 'Whole and decimal parts' : 'Whole and decimal parts',
        distractors: [
          khmer ? 'Addition and subtraction' : 'Addition and subtraction',
          khmer ? 'Two whole numbers' : 'Two whole numbers',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '0.8 ធំជាង 0.80 ដែរឬទេ?' : 'Is 0.8 equal to 0.80?',
        answer: khmer ? 'Yes' : 'Yes',
        distractors: [
          khmer ? 'No' : 'No',
          khmer ? 'Only in fractions' : 'Only in fractions',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'លេខ decimal ធំបំផុត: 0.4, 0.12, 0.35?'
            : 'Which decimal is largest: 0.4, 0.12, 0.35?',
        answer: '0.4',
        distractors: const ['0.12', '0.35'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '1.00 - 0.25 = ?' : '1.00 - 0.25 = ?',
        answer: '0.75',
        distractors: const ['0.25', '0.85'],
        correctIndex: 0,
      ),
    ],
    'math_measurement': [
      _multipleChoiceQuestion(
        prompt: khmer ? '1 m = ? cm' : '1 m = ? cm',
        answer: '100 cm',
        distractors: const ['10 cm', '1000 cm'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'វាស់ក្រុមដៃតូចបំផុតជ្រើស unit ណា?'
            : 'For a pencil, which unit is suitable?',
        answer: khmer ? 'centimetres' : 'centimetres',
        distractors: [
          khmer ? 'kilograms' : 'kilograms',
          khmer ? 'litres' : 'litres',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'រង្វង់រូបចតុកោណ 5 cm និង 3 cm មាន perimeter ប៉ុន្មាន?'
            : 'A rectangle with sides 5 cm and 3 cm has what perimeter?',
        answer: '16 cm',
        distractors: const ['8 cm', '15 cm'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Which unit measures mass?'
            : 'Which unit measures mass?',
        answer: khmer ? 'kilogram' : 'kilogram',
        distractors: [khmer ? 'metre' : 'metre', khmer ? 'litre' : 'litre'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Which unit measures capacity?'
            : 'Which unit measures capacity?',
        answer: khmer ? 'litre' : 'litre',
        distractors: [
          khmer ? 'metre' : 'metre',
          khmer ? 'kilogram' : 'kilogram',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '2 m = ? cm' : '2 m = ? cm',
        answer: '200 cm',
        distractors: const ['20 cm', '2000 cm'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? 'Perimeter គឺអ្វី?' : 'What is perimeter?',
        answer: khmer ? 'Length around a shape' : 'Length around a shape',
        distractors: [
          khmer ? 'Area inside' : 'Area inside',
          khmer ? 'Height only' : 'Height only',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '100 cm = ? m' : '100 cm = ? m',
        answer: '1 m',
        distractors: const ['10 m', '100 m'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'តើ 500 ml និង 500 ml សរុបប៉ុន្មាន?'
            : 'How much is 500 ml plus 500 ml?',
        answer: '1 litre',
        distractors: const ['500 ml', '2 litres'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Square side 4 cm មាន perimeter?'
            : 'A square with side 4 cm has what perimeter?',
        answer: '16 cm',
        distractors: const ['8 cm', '12 cm'],
        correctIndex: 0,
      ),
    ],
    'math_geometry': [
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Triangle មាន sides ចំនួនប៉ុន្មាន?'
            : 'How many sides does a triangle have?',
        answer: '3',
        distractors: const ['4', '5'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Rectangle មាន vertices ចំនួនប៉ុន្មាន?'
            : 'How many vertices does a rectangle have?',
        answer: '4',
        distractors: const ['3', '5'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Square មាន sides ស្មើគ្នា?'
            : 'Does a square have equal sides?',
        answer: khmer ? 'Yes, all four equal' : 'Yes, all four equal',
        distractors: [khmer ? 'Only two' : 'Only two', khmer ? 'No' : 'No'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Pentagon មាន sides ចំនួនប៉ុន្មាន?'
            : 'How many sides does a pentagon have?',
        answer: '5',
        distractors: const ['4', '6'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? 'Vertex គឺអ្វី?' : 'What is a vertex?',
        answer: khmer
            ? 'A corner where sides meet'
            : 'A corner where sides meet',
        distractors: [
          khmer ? 'A flat side' : 'A flat side',
          khmer ? 'A curved line' : 'A curved line',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? 'Angle គឺអ្វី?' : 'What is an angle?',
        answer: khmer
            ? 'The opening between two lines'
            : 'The opening between two lines',
        distractors: [
          khmer ? 'The length of a side' : 'The length of a side',
          khmer ? 'A whole shape' : 'A whole shape',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? 'Polygon គឺអ្វី?' : 'What is a polygon?',
        answer: khmer
            ? 'A closed shape with straight sides'
            : 'A closed shape with straight sides',
        distractors: [
          khmer ? 'A circle' : 'A circle',
          khmer ? 'An open line' : 'An open line',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Circle មាន sides ត្រង់?'
            : 'Does a circle have straight sides?',
        answer: khmer ? 'No' : 'No',
        distractors: [khmer ? 'Yes, 1' : 'Yes, 1', khmer ? 'Yes, 4' : 'Yes, 4'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Hexagon មាន sides ចំនួនប៉ុន្មាន?'
            : 'How many sides does a hexagon have?',
        answer: '6',
        distractors: const ['5', '7'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'រូបណាមាន 4 equal sides?'
            : 'Which shape has 4 equal sides?',
        answer: khmer ? 'Square' : 'Square',
        distractors: [
          khmer ? 'Triangle' : 'Triangle',
          khmer ? 'Pentagon' : 'Pentagon',
        ],
        correctIndex: 0,
      ),
    ],
    'math_patterns': [
      _multipleChoiceQuestion(
        prompt: khmer ? '2, 4, 6, 8, ?' : '2, 4, 6, 8, ?',
        answer: '10',
        distractors: const ['9', '12'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Rule នៃ 5, 10, 15, 20 គឺអ្វី?'
            : 'What is the rule for 5, 10, 15, 20?',
        answer: khmer ? 'Add 5' : 'Add 5',
        distractors: [
          khmer ? 'Add 2' : 'Add 2',
          khmer ? 'Multiply by 2' : 'Multiply by 2',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '1, 3, 5, 7, ?' : '1, 3, 5, 7, ?',
        answer: '9',
        distractors: const ['8', '10'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '50, 40, 30, 20, ?' : '50, 40, 30, 20, ?',
        answer: '10',
        distractors: const ['15', '0'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '3, 6, 9, 12, ?' : '3, 6, 9, 12, ?',
        answer: '15',
        distractors: const ['13', '18'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '10, 20, 30, ?' : '10, 20, 30, ?',
        answer: '40',
        distractors: const ['35', '50'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? 'A, B, A, B, ?' : 'A, B, A, B, ?',
        answer: 'A',
        distractors: const ['B', 'C'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '4, 8, 12, 16, ?' : '4, 8, 12, 16, ?',
        answer: '20',
        distractors: const ['18', '24'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? '100, 90, 80, ?' : '100, 90, 80, ?',
        answer: '70',
        distractors: const ['60', '75'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer ? 'Term គឺអ្វី?' : 'What is a term?',
        answer: khmer ? 'One item in a sequence' : 'One item in a sequence',
        distractors: [
          khmer ? 'The whole rule' : 'The whole rule',
          khmer ? 'A distractor answer' : 'A distractor answer',
        ],
        correctIndex: 0,
      ),
    ],
    'math_word_problems': [
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Lina មាន 12 pencils និងទិញ 8 ដូចម្តេចច្រើន?'
            : 'Lina has 12 pencils and buys 8 more. How many?',
        answer: '20',
        distractors: const ['4', '96'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'មាន apples 30 យក 12។ នៅសល់ប៉ុន្មាន?'
            : 'There are 30 apples. 12 are taken. How many remain?',
        answer: '18',
        distractors: const ['42', '15'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Box មាន 5 toys; មាន 4 boxes។ សរុបប៉ុន្មាន?'
            : 'One box has 5 toys. There are 4 boxes. How many toys?',
        answer: '20',
        distractors: const ['9', '25'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? '20 candies ចែក 5 children. ម្នាក់ៗបានប៉ុន្មាន?'
            : '20 candies are shared by 5 children. How many each?',
        answer: '4',
        distractors: const ['5', '15'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Unknown in a word problem គឺអ្វី?'
            : 'What is the unknown in a word problem?',
        answer: khmer
            ? 'The value we need to find'
            : 'The value we need to find',
        distractors: [
          khmer ? 'A known number' : 'A known number',
          khmer ? 'The final check' : 'The final check',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'សៀវភៅថ្លៃ 12 រូពី និងប៊ិចថ្លៃ 3 រៀល។ សរុបប៉ុន្មាន?'
            : 'A book costs 12 dollars and a pen costs 3 dollars. Total cost?',
        answer: '15 dollars',
        distractors: const ['9 dollars', '36 dollars'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Sam walks 4 km per day for 3 days. Total?'
            : 'Sam walks 4 km per day for 3 days. Total distance?',
        answer: '12 km',
        distractors: const ['7 km', '16 km'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'ចំណោទមាន 25 marbles, បាត់ 7។ នៅសល់?'
            : 'A bag has 25 marbles. 7 are lost. How many remain?',
        answer: '18',
        distractors: const ['32', '17'],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'ការពិនិត្យចម្លើយដោយប្រើ inverse operation ហៅថាអ្វី?'
            : 'Checking an answer with the reverse operation is called?',
        answer: khmer ? 'Check' : 'Check',
        distractors: [
          khmer ? 'Estimate' : 'Estimate',
          khmer ? 'Unknown' : 'Unknown',
        ],
        correctIndex: 0,
      ),
      _multipleChoiceQuestion(
        prompt: khmer
            ? 'Estimate 49 + 31 បង្គត់ទៅ 50 + 30 ជិតប៉ុន្មាន?'
            : 'Estimate 49 + 31 by using 50 + 30. Estimate?',
        answer: '80',
        distractors: const ['70', '90'],
        correctIndex: 0,
      ),
    ],
  };

  return questionSets[lessonId] ??
      _createMathConceptQuizQuestions(lessonId, khmer: khmer);
}

List<QuizQuestion> _createMathConceptQuizQuestions(
  String lessonId, {
  required bool khmer,
}) {
  final lesson = LearningCurriculum.lessonById(lessonId);
  final questions = <QuizQuestion>[];
  for (var index = 0; index < lesson.concepts.length; index++) {
    final concept = lesson.concepts[index];
    final next = lesson.concepts[(index + 1) % lesson.concepts.length];
    final other = lesson.concepts[(index + 3) % lesson.concepts.length];
    questions
      ..add(
        _multipleChoiceQuestion(
          prompt: khmer
              ? 'តើពាក្យ "${concept.term}" មានន័យដូចម្តេច?'
              : 'What does "${concept.term}" mean?',
          answer: concept.meaning,
          distractors: [next.meaning, other.meaning],
          correctIndex: index % 3,
        ),
      )
      ..add(
        _multipleChoiceQuestion(
          prompt: khmer
              ? 'តើពាក្យណាសំដៅលើ៖ ${concept.meaning}?'
              : 'Which term means: ${concept.meaning}?',
          answer: concept.term,
          distractors: [next.term, other.term],
          correctIndex: (index + 1) % 3,
        ),
      );
  }
  return questions;
}

QuizQuestion _multipleChoiceQuestion({
  required String prompt,
  required String answer,
  required List<String> distractors,
  required int correctIndex,
}) {
  final choices = [answer, ...distractors];
  final options = List<String>.generate(
    choices.length,
    (index) =>
        choices[(index - correctIndex + choices.length) % choices.length],
  );
  return QuizQuestion(
    prompt: prompt,
    options: options,
    correctOption: correctIndex,
  );
}

String _quizId(String lessonId) => switch (lessonId) {
  'english_alphabet' => 'english_alphabet_quiz',
  'english_vocabulary' => 'english_vocabulary_quiz',
  'computer_safety' => 'computer_safety_quiz',
  'math_fractions' => 'math_fractions_quiz',
  'programming_variables' => 'programming_variables_quiz',
  _ => '${lessonId}_quiz',
};

String _quizTitle(LessonDefinition lesson) => switch (lesson.id) {
  'english_alphabet' => 'English Alphabet Quiz',
  'english_vocabulary' => 'Vocabulary Essentials Quiz',
  'computer_safety' => 'Computer Safety Quiz',
  'math_fractions' => 'Fractions Quiz',
  'programming_variables' => 'Programming Variables Quiz',
  _ => '${lesson.title} Quiz',
};

const _khmerSubjectNames = <String, String>{
  LearningSubjectIds.englishBasic: 'មូលដ្ឋានភាសាអង់គ្លេស',
  LearningSubjectIds.computerBasic: 'មូលដ្ឋានកុំព្យូទ័រ',
  LearningSubjectIds.mathematicsBasic: 'មូលដ្ឋានគណិតវិទ្យា',
  LearningSubjectIds.programmingBasic: 'មូលដ្ឋានសរសេរកម្មវិធី',
};

const _khmerLevels = <String, String>{
  'Beginner': 'កម្រិតដំបូង',
  'Intermediate': 'កម្រិតមធ្យម',
  'Advanced': 'កម្រិតខ្ពស់',
};

const _lessonPlans = <_LessonPlan>[
  _LessonPlan(
    id: 'english_alphabet',
    title: 'English Alphabet: A, B, C',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '10 mins',
    summary:
        'រៀនស្គាល់អក្សរ A-Z អក្សរធំ/តូច និងសំឡេងដំបូងក្នុងពាក្យអង់គ្លេស។ '
        '(Recognize letters, cases, and beginning sounds.)',
    concepts: [
      LessonConcept(term: 'alphabet', meaning: 'សំណុំអក្សរ A-Z (letters A-Z)'),
      LessonConcept(
        term: 'uppercase',
        meaning: 'អក្សរធំ ដូចជា A (capital letter)',
      ),
      LessonConcept(
        term: 'lowercase',
        meaning: 'អក្សរតូច ដូចជា a (small letter)',
      ),
      LessonConcept(term: 'vowel', meaning: 'អក្សរស្រៈ A, E, I, O, U'),
      LessonConcept(term: 'consonant', meaning: 'ព្យញ្ជនៈ ដូចជា B និង C'),
    ],
  ),
  _LessonPlan(
    id: 'english_vocabulary',
    title: 'Vocabulary Essentials',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '15 mins',
    summary:
        'ពង្រីកពាក្យប្រើប្រាស់ប្រចាំថ្ងៃ ហើយប្រើបរិបទដើម្បីយល់ន័យ។ '
        '(Build everyday words and understand them in context.)',
    concepts: [
      LessonConcept(term: 'word', meaning: 'ពាក្យដែលមានសំឡេង និងអត្ថន័យ'),
      LessonConcept(term: 'meaning', meaning: 'អត្ថន័យដែលពាក្យចង់ប្រាប់'),
      LessonConcept(term: 'context', meaning: 'ពាក្យជុំវិញដែលជួយបកស្រាយន័យ'),
      LessonConcept(
        term: 'synonym',
        meaning: 'ពាក្យមានន័យប្រហាក់ប្រហែល (similar meaning)',
      ),
      LessonConcept(
        term: 'antonym',
        meaning: 'ពាក្យមានន័យផ្ទុយ (opposite meaning)',
      ),
    ],
  ),
  _LessonPlan(
    id: 'english_greetings',
    title: 'Greetings and Introductions',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '12 mins',
    summary:
        'ហាត់ស្វាគមន៍ ណែនាំខ្លួន និងប្រើពាក្យសមរម្យពេលជួបអ្នកដទៃ។ '
        '(Practice polite greetings and introductions.)',
    concepts: [
      LessonConcept(term: 'hello', meaning: 'ពាក្យស្វាគមន៍ “សួស្តី”'),
      LessonConcept(term: 'good morning', meaning: 'ការស្វាគមន៍ពេលព្រឹក'),
      LessonConcept(term: 'introduce', meaning: 'ប្រាប់ឈ្មោះ និងណែនាំខ្លួន'),
      LessonConcept(term: 'please', meaning: 'ពាក្យសុភាពពេលស្នើសុំ'),
      LessonConcept(term: 'thank you', meaning: 'ពាក្យសម្តែងការដឹងគុណ'),
    ],
  ),
  _LessonPlan(
    id: 'english_pronouns',
    title: 'Pronouns: I, You, We',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '14 mins',
    summary:
        'ស្គាល់ pronouns ដែលប្រើជំនួសឈ្មោះមនុស្ស ឬវត្ថុក្នុងប្រយោគ។ '
        '(Use pronouns instead of repeating names.)',
    concepts: [
      LessonConcept(
        term: 'pronoun',
        meaning: 'ពាក្យជំនួសនាម (a word used instead of a noun)',
      ),
      LessonConcept(term: 'I', meaning: 'ប្រើពេលអ្នកនិយាយសំដៅលើខ្លួនឯង'),
      LessonConcept(term: 'you', meaning: 'សំដៅលើមនុស្សដែលយើងកំពុងនិយាយជាមួយ'),
      LessonConcept(term: 'he / she', meaning: 'សំដៅលើមនុស្សម្នាក់ផ្សេងទៀត'),
      LessonConcept(
        term: 'we / they',
        meaning: 'we សំដៅក្រុមយើង; they សំដៅក្រុមផ្សេង',
      ),
    ],
  ),
  _LessonPlan(
    id: 'english_nouns',
    title: 'Nouns and Plurals',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '15 mins',
    summary:
        'រៀនសម្គាល់ nouns សម្រាប់មនុស្ស ទីកន្លែង វត្ថុ និងបង្កើតពហុវចនៈ។ '
        '(Name people, places, things, and more than one item.)',
    concepts: [
      LessonConcept(term: 'noun', meaning: 'នាមសម្រាប់មនុស្ស ទីកន្លែង ឬវត្ថុ'),
      LessonConcept(term: 'singular', meaning: 'នាមសំដៅលើមួយ (one item)'),
      LessonConcept(term: 'plural', meaning: 'នាមសំដៅលើច្រើនជាងមួយ'),
      LessonConcept(
        term: 'common noun',
        meaning: 'នាមទូទៅ ដូចជា city ឬ teacher',
      ),
      LessonConcept(
        term: 'proper noun',
        meaning: 'ឈ្មោះជាក់លាក់ ដូចជា Phnom Penh',
      ),
    ],
  ),
  _LessonPlan(
    id: 'english_verbs',
    title: 'Action Verbs',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '15 mins',
    summary:
        'រក verbs ក្នុងប្រយោគ ហើយប្រើពាក្យសកម្មភាពជាមួយប្រធានឱ្យត្រូវ។ '
        '(Find action words and match them with a subject.)',
    concepts: [
      LessonConcept(term: 'verb', meaning: 'កិរិយាសព្ទ ឬពាក្យបង្ហាញសកម្មភាព'),
      LessonConcept(term: 'action', meaning: 'អ្វីដែលមនុស្ស ឬវត្ថុកំពុងធ្វើ'),
      LessonConcept(
        term: 'base form',
        meaning: 'ទម្រង់ដើមរបស់កិរិយាសព្ទ ដូចជា play',
      ),
      LessonConcept(
        term: 'subject',
        meaning: 'អ្នក ឬវត្ថុដែលធ្វើសកម្មភាពក្នុងប្រយោគ',
      ),
      LessonConcept(
        term: 'present tense',
        meaning: 'ទម្រង់និយាយអំពីបច្ចុប្បន្ន',
      ),
    ],
  ),
  _LessonPlan(
    id: 'english_adjectives',
    title: 'Adjectives and Descriptions',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '14 mins',
    summary:
        'ប្រើ adjectives ដើម្បីពណ៌នាទំហំ ពណ៌ រូបរាង និងអារម្មណ៍។ '
        '(Describe nouns with clear details.)',
    concepts: [
      LessonConcept(term: 'adjective', meaning: 'គុណនាមដែលពណ៌នានាម'),
      LessonConcept(term: 'size', meaning: 'ទំហំ ដូចជា small ឬ large'),
      LessonConcept(term: 'color', meaning: 'ពណ៌ ដូចជា blue ឬ green'),
      LessonConcept(term: 'feeling', meaning: 'អារម្មណ៍ ដូចជា happy ឬ tired'),
      LessonConcept(
        term: 'description',
        meaning: 'ព័ត៌មានលម្អិតអំពីមនុស្ស ឬវត្ថុ',
      ),
    ],
  ),
  _LessonPlan(
    id: 'english_present_simple',
    title: 'Present Simple Sentences',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'បង្កើតប្រយោគ present simple សម្រាប់ទម្លាប់ និងការពិតប្រចាំថ្ងៃ។ '
        '(Talk about routines and facts.)',
    concepts: [
      LessonConcept(
        term: 'present simple',
        meaning: 'កាលបច្ចុប្បន្នសាមញ្ញ សម្រាប់ទម្លាប់',
      ),
      LessonConcept(term: 'routine', meaning: 'សកម្មភាពដែលធ្វើជាប្រចាំ'),
      LessonConcept(term: 'do / does', meaning: 'ជំនួយការសម្រាប់សំណួរ ឬបដិសេធ'),
      LessonConcept(term: 'negative', meaning: 'ប្រយោគបដិសេធ ដូចជា do not'),
      LessonConcept(
        term: 'often',
        meaning: 'adverb បង្ហាញភាពញឹកញាប់ (frequency)',
      ),
    ],
  ),
  _LessonPlan(
    id: 'english_question_words',
    title: 'Question Words',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '16 mins',
    summary:
        'ប្រើ question words ដើម្បីសួរអំពីវត្ថុ ទីកន្លែង ពេលវេលា និងមនុស្ស។ '
        '(Ask clear questions about everyday information.)',
    concepts: [
      LessonConcept(term: 'what', meaning: 'ប្រើសួរអំពីវត្ថុ ឬព័ត៌មាន'),
      LessonConcept(term: 'where', meaning: 'ប្រើសួរអំពីទីកន្លែង'),
      LessonConcept(term: 'when', meaning: 'ប្រើសួរអំពីពេលវេលា'),
      LessonConcept(term: 'who', meaning: 'ប្រើសួរអំពីមនុស្ស'),
      LessonConcept(term: 'why', meaning: 'ប្រើសួរអំពីមូលហេតុ'),
    ],
  ),
  _LessonPlan(
    id: 'english_reading',
    title: 'Reading Short Texts',
    subjectId: LearningSubjectIds.englishBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'អានអត្ថបទខ្លី ស្វែងរកគំនិតសំខាន់ ព័ត៌មានលម្អិត និងលំដាប់ព្រឹត្តិការណ៍។ '
        '(Read for meaning, details, and sequence.)',
    concepts: [
      LessonConcept(term: 'title', meaning: 'ចំណងជើងបង្ហាញប្រធានបទអត្ថបទ'),
      LessonConcept(
        term: 'main idea',
        meaning: 'គំនិតសំខាន់ដែលអត្ថបទចង់ប្រាប់',
      ),
      LessonConcept(
        term: 'detail',
        meaning: 'ព័ត៌មានជាក់លាក់គាំទ្រគំនិតសំខាន់',
      ),
      LessonConcept(term: 'context', meaning: 'ព័ត៌មានជុំវិញពាក្យជួយយល់ន័យ'),
      LessonConcept(term: 'sequence', meaning: 'លំដាប់ដែលព្រឹត្តិការណ៍កើតឡើង'),
    ],
  ),
  _LessonPlan(
    id: 'computer_parts',
    title: 'Computer Parts',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '15 mins',
    summary:
        'ស្គាល់ផ្នែករឹងសំខាន់ៗ និងរបៀបប្រើកុំព្យូទ័រសម្រាប់ការងារ។ '
        '(Identify common computer hardware.)',
    concepts: [
      LessonConcept(term: 'hardware', meaning: 'ផ្នែករឹងដែលអាចប៉ះបាន'),
      LessonConcept(
        term: 'CPU',
        meaning: 'ផ្នែកដំណើរការព័ត៌មាន និងបញ្ជាកុំព្យូទ័រ',
      ),
      LessonConcept(term: 'monitor', meaning: 'អេក្រង់បង្ហាញរូបភាព និងអត្ថបទ'),
      LessonConcept(term: 'keyboard', meaning: 'ឧបករណ៍បញ្ចូលអក្សរ និងលេខ'),
      LessonConcept(term: 'mouse', meaning: 'ឧបករណ៍ចង្អុល និងចុចលើអេក្រង់'),
    ],
  ),
  _LessonPlan(
    id: 'computer_software',
    title: 'Software and Operating Systems',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '16 mins',
    summary:
        'បែងចែក software, operating system និងកម្មវិធីដែលជួយធ្វើកិច្ចការ។ '
        '(Understand the programs that run a computer.)',
    concepts: [
      LessonConcept(
        term: 'software',
        meaning: 'កម្មវិធី និងសេចក្តីណែនាំសម្រាប់កុំព្យូទ័រ',
      ),
      LessonConcept(
        term: 'operating system',
        meaning: 'ប្រព័ន្ធគ្រប់គ្រងផ្នែករឹង និងកម្មវិធី',
      ),
      LessonConcept(
        term: 'application',
        meaning: 'កម្មវិធីសម្រាប់កិច្ចការជាក់លាក់',
      ),
      LessonConcept(
        term: 'update',
        meaning: 'កំណែថ្មីជួសជុលកំហុស និងពង្រឹងសុវត្ថិភាព',
      ),
      LessonConcept(
        term: 'license',
        meaning: 'លក្ខខណ្ឌអនុញ្ញាតឱ្យប្រើ software',
      ),
    ],
  ),
  _LessonPlan(
    id: 'computer_input_output',
    title: 'Input and Output Devices',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '15 mins',
    summary:
        'សម្គាល់ឧបករណ៍បញ្ចូលទិន្នន័យ និងឧបករណ៍បង្ហាញលទ្ធផល។ '
        '(Learn how devices send and receive information.)',
    concepts: [
      LessonConcept(
        term: 'input',
        meaning: 'ទិន្នន័យដែលអ្នកបញ្ចូលទៅកុំព្យូទ័រ',
      ),
      LessonConcept(term: 'output', meaning: 'លទ្ធផលដែលកុំព្យូទ័របង្ហាញចេញ'),
      LessonConcept(term: 'input device', meaning: 'ឧបករណ៍បញ្ជូនទិន្នន័យចូល'),
      LessonConcept(
        term: 'output device',
        meaning: 'ឧបករណ៍បង្ហាញ ឬបញ្ចេញលទ្ធផល',
      ),
      LessonConcept(
        term: 'touchscreen',
        meaning: 'អេក្រង់ដែលបញ្ចូល និងបង្ហាញព័ត៌មាន',
      ),
    ],
  ),
  _LessonPlan(
    id: 'computer_files',
    title: 'Files and Folders',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '16 mins',
    summary:
        'រៀបចំឯកសារដោយដាក់ឈ្មោះច្បាស់ និងរក្សាទុកក្នុង folders សមស្រប។ '
        '(Organize and protect your digital files.)',
    concepts: [
      LessonConcept(
        term: 'file',
        meaning: 'ឯកសារផ្ទុកទិន្នន័យមួយ ដូចជា text ឬ photo',
      ),
      LessonConcept(
        term: 'folder',
        meaning: 'ទីតាំងសម្រាប់ដាក់ និងរៀបចំ files',
      ),
      LessonConcept(
        term: 'file extension',
        meaning: 'អក្សរខាងចុងបង្ហាញប្រភេទ file ដូចជា .pdf',
      ),
      LessonConcept(term: 'save', meaning: 'រក្សាការផ្លាស់ប្តូរទៅក្នុងឯកសារ'),
      LessonConcept(
        term: 'backup',
        meaning: 'ច្បាប់ចម្លងសម្រាប់ស្ដារទិន្នន័យវិញ',
      ),
    ],
  ),
  _LessonPlan(
    id: 'computer_browser',
    title: 'Using a Web Browser',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '17 mins',
    summary:
        'ប្រើ browser ដើម្បីបើកគេហទំព័រ ស្វែងរកព័ត៌មាន និងពិនិត្យប្រភព។ '
        '(Browse the web carefully and find reliable information.)',
    concepts: [
      LessonConcept(
        term: 'internet',
        meaning: 'បណ្ដាញភ្ជាប់កុំព្យូទ័រទូទាំងពិភពលោក',
      ),
      LessonConcept(term: 'browser', meaning: 'កម្មវិធីសម្រាប់បើកគេហទំព័រ'),
      LessonConcept(term: 'URL', meaning: 'អាសយដ្ឋានរបស់ទំព័រគេហទំព័រ'),
      LessonConcept(
        term: 'search engine',
        meaning: 'សេវាកម្មស្វែងរកទំព័រព័ត៌មាន',
      ),
      LessonConcept(term: 'tab', meaning: 'ផ្ទាំងបើកគេហទំព័រមួយក្នុង browser'),
    ],
  ),
  _LessonPlan(
    id: 'computer_safety',
    title: 'Internet Safety and Passwords',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '20 mins',
    summary:
        'ការពារគណនី ពិនិត្យតំណភ្ជាប់សង្ស័យ និងសុំជំនួយពីមនុស្សដែលទុកចិត្ត។ '
        '(Protect accounts and make safe choices online.)',
    concepts: [
      LessonConcept(
        term: 'strong password',
        meaning: 'ពាក្យសម្ងាត់វែង និងពិបាកទាយ',
      ),
      LessonConcept(term: 'phishing', meaning: 'សារបោកបញ្ឆោតដើម្បីលួចព័ត៌មាន'),
      LessonConcept(
        term: 'privacy',
        meaning: 'ការរក្សាព័ត៌មានផ្ទាល់ខ្លួនឱ្យមានសុវត្ថិភាព',
      ),
      LessonConcept(
        term: 'suspicious link',
        meaning: 'តំណដែលមកពីប្រភពមិនស្គាល់ ឬគួរឱ្យសង្ស័យ',
      ),
      LessonConcept(term: 'sign out', meaning: 'ចាកចេញពីគណនីលើឧបករណ៍រួម'),
    ],
  ),
  _LessonPlan(
    id: 'computer_email',
    title: 'Email and Digital Communication',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '17 mins',
    summary:
        'សរសេរ email ច្បាស់ សុភាព និងពិនិត្យអ្នកទទួលមុនពេលផ្ញើ។ '
        '(Communicate clearly and safely by email.)',
    concepts: [
      LessonConcept(
        term: 'email address',
        meaning: 'អាសយដ្ឋានសម្រាប់ផ្ញើ និងទទួល email',
      ),
      LessonConcept(
        term: 'subject line',
        meaning: 'ចំណងជើងខ្លីបង្ហាញប្រធានបទ email',
      ),
      LessonConcept(term: 'inbox', meaning: 'ថតផ្ទុកសារដែលបានទទួល'),
      LessonConcept(term: 'attachment', meaning: 'ឯកសារភ្ជាប់ជាមួយសារ'),
      LessonConcept(term: 'reply', meaning: 'ការឆ្លើយតបទៅសារដែលបានទទួល'),
    ],
  ),
  _LessonPlan(
    id: 'computer_documents',
    title: 'Creating Documents',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'បង្កើតឯកសារអត្ថបទ កែទម្រង់ និងរក្សាទុកឯកសារឱ្យងាយរក។ '
        '(Create, format, and save a simple document.)',
    concepts: [
      LessonConcept(
        term: 'word processor',
        meaning: 'កម្មវិធីសម្រាប់សរសេរ និងកែអត្ថបទ',
      ),
      LessonConcept(term: 'cursor', meaning: 'សញ្ញាបង្ហាញទីតាំងអក្សរបន្ទាប់'),
      LessonConcept(term: 'format', meaning: 'ការកែរូបរាងអក្សរ និងកថាខណ្ឌ'),
      LessonConcept(term: 'document', meaning: 'ឯកសារដែលមានអត្ថបទ ឬរូបភាព'),
      LessonConcept(term: 'print', meaning: 'បញ្ជូនឯកសារទៅម៉ាស៊ីនបោះពុម្ព'),
    ],
  ),
  _LessonPlan(
    id: 'computer_networks',
    title: 'Networks and Connectivity',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'ស្គាល់ network, Wi-Fi និងរបៀបភ្ជាប់ឧបករណ៍ដើម្បីចែករំលែកទិន្នន័យ។ '
        '(Understand basic network connections.)',
    concepts: [
      LessonConcept(
        term: 'network',
        meaning: 'ឧបករណ៍ភ្ជាប់គ្នាដើម្បីចែករំលែកទិន្នន័យ',
      ),
      LessonConcept(term: 'Wi-Fi', meaning: 'ការភ្ជាប់បណ្ដាញឥតខ្សែ'),
      LessonConcept(term: 'router', meaning: 'ឧបករណ៍ចែកចាយការភ្ជាប់បណ្ដាញ'),
      LessonConcept(
        term: 'bandwidth',
        meaning: 'សមត្ថភាពផ្ទេរទិន្នន័យក្នុងពេលមួយ',
      ),
      LessonConcept(term: 'connection', meaning: 'តំណភ្ជាប់ឧបករណ៍ទៅ network'),
    ],
  ),
  _LessonPlan(
    id: 'computer_troubleshooting',
    title: 'Basic Troubleshooting',
    subjectId: LearningSubjectIds.computerBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'ពិនិត្យបញ្ហាកុំព្យូទ័រតាមជំហានសាមញ្ញ និងសុំជំនួយពេលចាំបាច់។ '
        '(Use safe steps to identify common problems.)',
    concepts: [
      LessonConcept(
        term: 'troubleshooting',
        meaning: 'ដំណើរការស្វែងរកមូលហេតុបញ្ហា',
      ),
      LessonConcept(
        term: 'restart',
        meaning: 'បិទហើយបើកប្រព័ន្ធឡើងវិញដោយសុវត្ថិភាព',
      ),
      LessonConcept(
        term: 'error message',
        meaning: 'សារបង្ហាញថាកម្មវិធីជួបបញ្ហា',
      ),
      LessonConcept(
        term: 'check connection',
        meaning: 'ពិនិត្យខ្សែ ឬ Wi-Fi មុនជំហានផ្សេង',
      ),
      LessonConcept(
        term: 'ask for help',
        meaning: 'សុំជំនួយពីអ្នកដែលមានចំណេះដឹង',
      ),
    ],
  ),
  _LessonPlan(
    id: 'math_place_value',
    title: 'Numbers and Place Value',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '16 mins',
    summary:
        'យល់ពីតម្លៃលេខតាមទីតាំង ones, tens, hundreds និងការបំបែកចំនួន។ '
        '(Read and build whole numbers.)',
    concepts: [
      LessonConcept(term: 'digit', meaning: 'និមិត្តសញ្ញាលេខពី 0 ដល់ 9'),
      LessonConcept(
        term: 'place value',
        meaning: 'តម្លៃរបស់លេខអាស្រ័យលើទីតាំង',
      ),
      LessonConcept(term: 'ones', meaning: 'ទីតាំងឯកតាខាងស្តាំបំផុត'),
      LessonConcept(term: 'tens', meaning: 'ទីតាំងស្មើក្រុមដប់'),
      LessonConcept(term: 'hundreds', meaning: 'ទីតាំងស្មើក្រុមមួយរយ'),
    ],
  ),
  _LessonPlan(
    id: 'math_addition_subtraction',
    title: 'Addition and Subtraction',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'ប្រើ addition ដើម្បីបូក និង subtraction ដើម្បីរកចំនួននៅសល់ ឬភាពខុសគ្នា។ '
        '(Combine and compare quantities.)',
    concepts: [
      LessonConcept(term: 'addition', meaning: 'ប្រមូលចំនួនចូលគ្នាដោយសញ្ញា +'),
      LessonConcept(term: 'sum', meaning: 'លទ្ធផលដែលបានពីការបូក'),
      LessonConcept(term: 'subtraction', meaning: 'ដកចំនួនដោយសញ្ញា −'),
      LessonConcept(term: 'difference', meaning: 'លទ្ធផលពីការដកចំនួនពីរ'),
      LessonConcept(
        term: 'inverse operations',
        meaning: 'ប្រមាណវិធីដែលអាចត្រួតពិនិត្យគ្នា',
      ),
    ],
  ),
  _LessonPlan(
    id: 'math_multiplication',
    title: 'Multiplication and Arrays',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'យល់ថាការគុណជាការបូកក្រុមស្មើៗគ្នា និងប្រើតារាងដើម្បីគណនា។ '
        '(Multiply equal groups efficiently.)',
    concepts: [
      LessonConcept(
        term: 'multiplication',
        meaning: 'ការបូកក្រុមចំនួនស្មើៗគ្នា',
      ),
      LessonConcept(term: 'factor', meaning: 'ចំនួនមួយក្នុងប្រមាណវិធីគុណ'),
      LessonConcept(term: 'product', meaning: 'លទ្ធផលដែលបានពីការគុណ'),
      LessonConcept(term: 'array', meaning: 'ការរៀបចំជាជួរដេក និងជួរឈរ'),
      LessonConcept(
        term: 'commutative property',
        meaning: 'ប្ដូរលំដាប់កត្តាហើយផលគុណនៅដដែល',
      ),
    ],
  ),
  _LessonPlan(
    id: 'math_division',
    title: 'Division and Equal Groups',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'ចែកចំនួនជាក្រុមស្មើៗគ្នា ហើយសម្គាល់ quotient និង remainder។ '
        '(Share quantities fairly and check with multiplication.)',
    concepts: [
      LessonConcept(term: 'division', meaning: 'ការបែងចែកជាក្រុមស្មើៗគ្នា'),
      LessonConcept(term: 'dividend', meaning: 'ចំនួនដែលត្រូវចែក'),
      LessonConcept(
        term: 'divisor',
        meaning: 'ចំនួនក្រុម ឬចំនួនដែលប្រើសម្រាប់ចែក',
      ),
      LessonConcept(term: 'quotient', meaning: 'ចម្លើយគត់ពីការចែក'),
      LessonConcept(term: 'remainder', meaning: 'ចំនួនដែលនៅសល់ក្រោយចែក'),
    ],
  ),
  _LessonPlan(
    id: 'math_fractions',
    title: 'Working with Fractions',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'សិក្សាប្រភាគជាផ្នែកស្មើៗគ្នានៃទាំងមូល និងអាន numerator/denominator។ '
        '(Describe equal parts of a whole.)',
    concepts: [
      LessonConcept(term: 'fraction', meaning: 'ចំនួនតំណាងឱ្យផ្នែកនៃទាំងមូល'),
      LessonConcept(
        term: 'numerator',
        meaning: 'លេខខាងលើប្រាប់ចំនួនផ្នែកដែលយក',
      ),
      LessonConcept(
        term: 'denominator',
        meaning: 'លេខខាងក្រោមប្រាប់ចំនួនផ្នែកសរុប',
      ),
      LessonConcept(
        term: 'equivalent fractions',
        meaning: 'ប្រភាគខុសទម្រង់តែមានតម្លៃស្មើគ្នា',
      ),
      LessonConcept(
        term: 'one half',
        meaning: 'មួយក្នុងចំណោមផ្នែកស្មើពីរ (1/2)',
      ),
    ],
  ),
  _LessonPlan(
    id: 'math_decimals',
    title: 'Decimals and Place Value',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'អានលេខទសភាគ និងស្គាល់ tenths, hundredths និងចំណុចទសភាគ។ '
        '(Read decimal values and compare their size.)',
    concepts: [
      LessonConcept(
        term: 'decimal',
        meaning: 'ចំនួនមានផ្នែកគត់ និងផ្នែកប្រភាគ',
      ),
      LessonConcept(
        term: 'decimal point',
        meaning: 'សញ្ញាបំបែកផ្នែកគត់ពីផ្នែកទសភាគ',
      ),
      LessonConcept(term: 'tenths', meaning: 'ទីតាំងដំបូងក្រោយចំណុចទសភាគ'),
      LessonConcept(term: 'hundredths', meaning: 'ទីតាំងទីពីរក្រោយចំណុចទសភាគ'),
      LessonConcept(
        term: 'compare decimals',
        meaning: 'ប្រៀបធៀបតម្លៃដោយមើលទីតាំងដូចគ្នា',
      ),
    ],
  ),
  _LessonPlan(
    id: 'math_measurement',
    title: 'Measurement and Units',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'វាស់ប្រវែង ម៉ាស និងចំណុះដោយជ្រើស units ដែលសមស្រប។ '
        '(Measure objects and choose useful units.)',
    concepts: [
      LessonConcept(term: 'length', meaning: 'ចម្ងាយពីចុងមួយទៅចុងមួយ'),
      LessonConcept(term: 'mass', meaning: 'បរិមាណសារធាតុក្នុងវត្ថុ'),
      LessonConcept(term: 'capacity', meaning: 'បរិមាណរាវដែលធុងអាចផ្ទុក'),
      LessonConcept(term: 'unit', meaning: 'ឯកតាសម្រាប់បង្ហាញការវាស់ ដូចជា cm'),
      LessonConcept(term: 'perimeter', meaning: 'ប្រវែងជុំវិញគែមរូបរាង'),
    ],
  ),
  _LessonPlan(
    id: 'math_geometry',
    title: 'Shapes and Geometry',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'ស្គាល់ shapes, sides, vertices និង angles ក្នុងរូបធរណីមាត្រ។ '
        '(Describe shapes by their sides and corners.)',
    concepts: [
      LessonConcept(term: 'shape', meaning: 'រូបរាងដែលកំណត់ដោយគែម ឬខ្សែកោង'),
      LessonConcept(term: 'side', meaning: 'ខ្សែបន្ទាត់បង្កើតគែមរូបរាង'),
      LessonConcept(term: 'vertex', meaning: 'ចំណុចដែលជ្រុងពីរជួបគ្នា'),
      LessonConcept(term: 'angle', meaning: 'ចន្លោះបើករវាងខ្សែពីរ'),
      LessonConcept(
        term: 'polygon',
        meaning: 'រូបបិទដែលមានជ្រុងជាបន្ទាត់ត្រង់',
      ),
    ],
  ),
  _LessonPlan(
    id: 'math_patterns',
    title: 'Patterns and Sequences',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '16 mins',
    summary:
        'រកលំនាំនៃចំនួន ឬរូបរាង ហើយព្យាករណ៍ធាតុបន្ទាប់ដោយប្រើ rule។ '
        '(Describe a pattern and continue its sequence.)',
    concepts: [
      LessonConcept(term: 'pattern', meaning: 'លំដាប់ដែលមានរបៀបកើតឡើងដដែលៗ'),
      LessonConcept(term: 'sequence', meaning: 'បញ្ជីធាតុតាមលំដាប់ជាក់លាក់'),
      LessonConcept(
        term: 'rule',
        meaning: 'សេចក្តីណែនាំបង្ហាញការផ្លាស់ប្តូររបស់លំនាំ',
      ),
      LessonConcept(term: 'term', meaning: 'ធាតុមួយនៅក្នុង sequence'),
      LessonConcept(term: 'predict', meaning: 'ទាយធាតុបន្ទាប់ដោយប្រើ rule'),
    ],
  ),
  _LessonPlan(
    id: 'math_word_problems',
    title: 'Solving Word Problems',
    subjectId: LearningSubjectIds.mathematicsBasic,
    level: 'Beginner',
    duration: '20 mins',
    summary:
        'អានបញ្ហា កំណត់ព័ត៌មានសំខាន់ ជ្រើសប្រមាណវិធី និងពិនិត្យចម្លើយ។ '
        '(Turn a story into a clear mathematical plan.)',
    concepts: [
      LessonConcept(
        term: 'known information',
        meaning: 'ទិន្នន័យដែលបញ្ហាបានផ្ដល់',
      ),
      LessonConcept(term: 'unknown', meaning: 'តម្លៃដែលយើងត្រូវរក'),
      LessonConcept(
        term: 'operation',
        meaning: 'ប្រមាណវិធីដែលត្រូវជ្រើស ដូចជា + ឬ ×',
      ),
      LessonConcept(
        term: 'estimate',
        meaning: 'ចម្លើយប្រហាក់ប្រហែលសម្រាប់ពិនិត្យ',
      ),
      LessonConcept(term: 'check', meaning: 'វិធីផ្ទៀងផ្ទាត់ថាចម្លើយសមហេតុផល'),
    ],
  ),
  _LessonPlan(
    id: 'programming_algorithms',
    title: 'Algorithms and Instructions',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'រៀបចំជំហានតាមលំដាប់ ដើម្បីដោះស្រាយបញ្ហាមុនសរសេរកូដ។ '
        '(Plan clear steps before writing a program.)',
    concepts: [
      LessonConcept(
        term: 'algorithm',
        meaning: 'ជំហានច្បាស់ៗសម្រាប់ដោះស្រាយបញ្ហា',
      ),
      LessonConcept(
        term: 'sequence',
        meaning: 'លំដាប់ដែលសេចក្តីណែនាំត្រូវអនុវត្ត',
      ),
      LessonConcept(
        term: 'instruction',
        meaning: 'បញ្ជាមួយដែលកុំព្យូទ័រអាចអនុវត្ត',
      ),
      LessonConcept(
        term: 'pseudocode',
        meaning: 'ផែនការកូដសរសេរជាភាសាមនុស្សងាយអាន',
      ),
      LessonConcept(term: 'decomposition', meaning: 'បំបែកបញ្ហាធំជាបញ្ហាតូចៗ'),
    ],
  ),
  _LessonPlan(
    id: 'programming_variables',
    title: 'Variables in Programming',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '25 mins',
    summary:
        'ប្រើ variables ដាក់ឈ្មោះទិន្នន័យ ហើយប្ដូរតម្លៃពេលកម្មវិធីដំណើរការ។ '
        '(Store and update information in a program.)',
    concepts: [
      LessonConcept(
        term: 'variable',
        meaning: 'កន្លែងមានឈ្មោះសម្រាប់រក្សាទុកតម្លៃ',
      ),
      LessonConcept(
        term: 'assignment',
        meaning: 'ការដាក់តម្លៃទៅក្នុង variable',
      ),
      LessonConcept(
        term: 'identifier',
        meaning: 'ឈ្មោះដែលប្រើសម្គាល់ variable',
      ),
      LessonConcept(
        term: 'value',
        meaning: 'ទិន្នន័យដែល variable កំពុងរក្សាទុក',
      ),
      LessonConcept(term: 'update', meaning: 'ការប្ដូរតម្លៃចាស់ទៅតម្លៃថ្មី'),
    ],
  ),
  _LessonPlan(
    id: 'programming_data_types',
    title: 'Data Types',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'ស្គាល់ប្រភេទទិន្នន័យ ដើម្បីជ្រើសរើសរបៀបរក្សា និងប្រើតម្លៃឱ្យត្រឹមត្រូវ។ '
        '(Choose a type that matches the data.)',
    concepts: [
      LessonConcept(term: 'integer', meaning: 'ចំនួនគត់គ្មានចំណុចទសភាគ'),
      LessonConcept(term: 'float', meaning: 'ចំនួនដែលអាចមានចំណុចទសភាគ'),
      LessonConcept(
        term: 'string',
        meaning: 'អត្ថបទ ឬតួអក្សរដែលដាក់ក្នុង quotes',
      ),
      LessonConcept(term: 'boolean', meaning: 'តម្លៃ true ឬ false'),
      LessonConcept(
        term: 'data type',
        meaning: 'ការបញ្ជាក់ប្រភេទតម្លៃដែល variable ផ្ទុក',
      ),
    ],
  ),
  _LessonPlan(
    id: 'programming_input_output',
    title: 'Input and Output',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '17 mins',
    summary:
        'ទទួល input ពីអ្នកប្រើ ដំណើរការទិន្នន័យ ហើយបង្ហាញ output ដែលងាយយល់។ '
        '(Build a simple input-process-output flow.)',
    concepts: [
      LessonConcept(term: 'input', meaning: 'ទិន្នន័យដែលកម្មវិធីទទួល'),
      LessonConcept(
        term: 'process',
        meaning: 'ការងារដែលកម្មវិធីធ្វើលើទិន្នន័យ',
      ),
      LessonConcept(term: 'output', meaning: 'លទ្ធផលដែលកម្មវិធីបង្ហាញ'),
      LessonConcept(
        term: 'prompt',
        meaning: 'សារ​ស្នើឱ្យអ្នកប្រើបញ្ចូលព័ត៌មាន',
      ),
      LessonConcept(
        term: 'validation',
        meaning: 'ការពិនិត្យ input មុនប្រើប្រាស់',
      ),
    ],
  ),
  _LessonPlan(
    id: 'programming_operators',
    title: 'Operators and Expressions',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '18 mins',
    summary:
        'ប្រើ operators សម្រាប់គណនា ប្រៀបធៀប និងបង្កើត expressions។ '
        '(Combine values into useful calculations and checks.)',
    concepts: [
      LessonConcept(
        term: 'arithmetic operator',
        meaning: 'សញ្ញាគណនា ដូចជា +, -, ×, ÷',
      ),
      LessonConcept(
        term: 'comparison operator',
        meaning: 'សញ្ញាប្រៀបធៀប ដូចជា < ឬ >',
      ),
      LessonConcept(
        term: 'equality operator',
        meaning: 'ពិនិត្យថាតម្លៃពីរស្មើគ្នាឬអត់',
      ),
      LessonConcept(
        term: 'logical operator',
        meaning: 'ភ្ជាប់លក្ខខណ្ឌ ដូចជា AND ឬ OR',
      ),
      LessonConcept(
        term: 'expression',
        meaning: 'តម្លៃ ឬប្រមាណវិធីដែលអាចគណនាបាន',
      ),
    ],
  ),
  _LessonPlan(
    id: 'programming_conditions',
    title: 'Conditions and Decisions',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '20 mins',
    summary:
        'ប្រើ if/else ដើម្បីឱ្យកម្មវិធីជ្រើសរើសសកម្មភាពតាមលក្ខខណ្ឌ។ '
        '(Make a program choose between paths.)',
    concepts: [
      LessonConcept(
        term: 'condition',
        meaning: 'សំណួរដែលមានចម្លើយ true ឬ false',
      ),
      LessonConcept(term: 'if', meaning: 'បញ្ជាឱ្យដំណើរការបើលក្ខខណ្ឌពិត'),
      LessonConcept(term: 'else', meaning: 'ផ្លូវជំនួសពេលលក្ខខណ្ឌមិនពិត'),
      LessonConcept(
        term: 'branch',
        meaning: 'ផ្លូវសកម្មភាពមួយក្នុងការសម្រេចចិត្ត',
      ),
      LessonConcept(
        term: 'boolean result',
        meaning: 'លទ្ធផល true ឬ false របស់ condition',
      ),
    ],
  ),
  _LessonPlan(
    id: 'programming_loops',
    title: 'Loops and Repetition',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '20 mins',
    summary:
        'ប្រើ loops ដើម្បីធ្វើសកម្មភាពដដែលៗ ហើយបញ្ចប់ពេលលក្ខខណ្ឌសមស្រប។ '
        '(Repeat instructions safely and predictably.)',
    concepts: [
      LessonConcept(term: 'loop', meaning: 'បញ្ជាឱ្យដំណើរការកូដម្តងហើយម្តងទៀត'),
      LessonConcept(term: 'iteration', meaning: 'ការធ្វើជុំមួយនៃ loop'),
      LessonConcept(term: 'for loop', meaning: 'loop សមស្របពេលដឹងចំនួនជុំ'),
      LessonConcept(term: 'while loop', meaning: 'loop បន្តដរាបណាលក្ខខណ្ឌពិត'),
      LessonConcept(
        term: 'stop condition',
        meaning: 'លក្ខខណ្ឌដែលធ្វើឱ្យ loop បញ្ចប់',
      ),
    ],
  ),
  _LessonPlan(
    id: 'programming_functions',
    title: 'Functions and Reusable Code',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '20 mins',
    summary:
        'រៀបចំកូដជាមុខងារដែលអាចហៅប្រើឡើងវិញ និងទទួលលទ្ធផលត្រឡប់។ '
        '(Organize repeated work into reusable functions.)',
    concepts: [
      LessonConcept(
        term: 'function',
        meaning: 'ក្រុមកូដមានឈ្មោះសម្រាប់កិច្ចការមួយ',
      ),
      LessonConcept(
        term: 'parameter',
        meaning: 'ឈ្មោះ input ដែល function រំពឹងទុក',
      ),
      LessonConcept(
        term: 'argument',
        meaning: 'តម្លៃជាក់ស្តែងដែលផ្ញើទៅ function',
      ),
      LessonConcept(
        term: 'return value',
        meaning: 'លទ្ធផលដែល function បញ្ជូនត្រឡប់',
      ),
      LessonConcept(term: 'reuse', meaning: 'ហៅប្រើកូដដដែលដោយមិនសរសេរឡើងវិញ'),
    ],
  ),
  _LessonPlan(
    id: 'programming_lists',
    title: 'Lists and Collections',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '20 mins',
    summary:
        'រក្សាតម្លៃជាច្រើនក្នុង list ហើយប្រើ index ដើម្បីអាន ឬកែធាតុ។ '
        '(Store and access an ordered group of values.)',
    concepts: [
      LessonConcept(term: 'list', meaning: 'បណ្ដុំតម្លៃដែលរក្សាតាមលំដាប់'),
      LessonConcept(term: 'element', meaning: 'តម្លៃមួយដែលស្ថិតនៅក្នុង list'),
      LessonConcept(term: 'index', meaning: 'ទីតាំងសម្រាប់ស្វែងរក element'),
      LessonConcept(term: 'length', meaning: 'ចំនួន elements នៅក្នុង list'),
      LessonConcept(term: 'append', meaning: 'បន្ថែម element ទៅចុង list'),
    ],
  ),
  _LessonPlan(
    id: 'programming_debugging',
    title: 'Debugging and Testing',
    subjectId: LearningSubjectIds.programmingBasic,
    level: 'Beginner',
    duration: '20 mins',
    summary:
        'សាកល្បងកូដ ស្វែងរក bugs និងកែបញ្ហាតាមភស្តុតាងពី error messages។ '
        '(Test, inspect, and improve a program.)',
    concepts: [
      LessonConcept(term: 'bug', meaning: 'កំហុសដែលធ្វើឱ្យកម្មវិធីដំណើរការខុស'),
      LessonConcept(
        term: 'error message',
        meaning: 'ព័ត៌មានបង្ហាញប្រភេទ ឬទីតាំងបញ្ហា',
      ),
      LessonConcept(
        term: 'breakpoint',
        meaning: 'ចំណុចផ្អាកកូដដើម្បីពិនិត្យតម្លៃ',
      ),
      LessonConcept(
        term: 'test case',
        meaning: 'input និងលទ្ធផលរំពឹងទុកសម្រាប់សាកល្បង',
      ),
      LessonConcept(term: 'debugging', meaning: 'ដំណើរការស្វែងរក និងកែ bugs'),
    ],
  ),
];

int calculateQuizScore(QuizDefinition quiz, List<int?> selectedOptions) {
  if (selectedOptions.length != quiz.questions.length) {
    throw ArgumentError('An answer entry is required for every question.');
  }

  for (var index = 0; index < selectedOptions.length; index++) {
    final selectedOption = selectedOptions[index];
    if (selectedOption != null &&
        (selectedOption < 0 ||
            selectedOption >= quiz.questions[index].options.length)) {
      throw ArgumentError.value(
        selectedOption,
        'selectedOptions[$index]',
        'Answer option is outside this question.',
      );
    }
  }

  final correctAnswers = quiz.questions.asMap().entries.where((entry) {
    return selectedOptions[entry.key] == entry.value.correctOption;
  }).length;
  return (correctAnswers * 100 / quiz.questions.length).round();
}
