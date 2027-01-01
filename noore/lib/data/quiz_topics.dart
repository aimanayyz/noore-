import 'package:flutter/material.dart';

class QuizTopic {
  const QuizTopic(this.name, this.icon, this.inTune, this.differ);
  final String name;
  final IconData icon;
  final String inTune;
  final String differ;
}

/// Index = question_id - 1 (quiz ke 10 sawal ki tarteeb).
const quizTopics = <QuizTopic>[
  QuizTopic('Family', Icons.family_restroom_rounded,
      'You see caring for family in a similar way.',
      'You picture caring for parents differently.'),
  QuizTopic('Money', Icons.savings_outlined,
      'You handle money and surprises alike.',
      'You save and spend differently.'),
  QuizTopic('Career', Icons.work_outline_rounded,
      'You weigh career moves much the same.',
      'You rank career moves differently.'),
  QuizTopic('Faith', Icons.mosque_outlined,
      'Faith plays a similar role in your homes.',
      'Faith sits differently in your daily lives.'),
  QuizTopic('Conflict', Icons.forum_outlined,
      'You cool down and talk things through alike.',
      'You need different things after an argument.'),
  QuizTopic('Social life', Icons.groups_2_outlined,
      'You enjoy similar weekends.',
      'Your ideal weekends are quite different.'),
  QuizTopic('Children', Icons.child_care_rounded,
      'Your timing for a family is close.',
      'Your timing for children differs.'),
  QuizTopic('Big decisions', Icons.home_work_outlined,
      'You share a view on who decides big things.',
      'You differ on how much family guides big decisions.'),
  QuizTopic('Work and home', Icons.balance_rounded,
      'You picture work and home in a similar way.',
      'You picture work and home differently once children arrive.'),
  QuizTopic('Life vision', Icons.landscape_outlined,
      'Your ten-year pictures sit close together.',
      'Your ten-year pictures are far apart.'),
];