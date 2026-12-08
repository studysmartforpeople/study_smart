import 'package:flutter/material.dart';

import '../../data/learning_curriculum.dart';

Color subjectColorForId(String subjectId) => switch (subjectId) {
  LearningSubjectIds.englishBasic => Colors.indigo,
  LearningSubjectIds.computerBasic => Colors.teal,
  LearningSubjectIds.mathematicsBasic => Colors.deepOrange,
  LearningSubjectIds.programmingBasic => Colors.deepPurple,
  _ => Colors.blueGrey,
};

IconData subjectIconForId(String subjectId) => switch (subjectId) {
  LearningSubjectIds.englishBasic => Icons.translate_rounded,
  LearningSubjectIds.computerBasic => Icons.computer_rounded,
  LearningSubjectIds.mathematicsBasic => Icons.calculate_rounded,
  LearningSubjectIds.programmingBasic => Icons.code_rounded,
  _ => Icons.menu_book_rounded,
};
