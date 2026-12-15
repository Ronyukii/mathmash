import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/models/challenge_models.dart';
import 'package:mathmash/screens/challenges/challenge_session_screen.dart';
import 'package:mathmash/services/adaptive_learning_service.dart';
import 'package:mathmash/services/adaptive_question_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AdaptiveLearningService.clearAll();
  });

  group('AdaptiveQuestionGenerator numerical scaling', () {
    test('produces valid questions across levels 1..3 for every topic', () {
      final generator = AdaptiveQuestionGenerator(random: Random(42));

      for (final topic in ChallengeTopic.values) {
        for (final level in [1, 2, 3]) {
          final question = generator.generate(
            form: SchoolForm.form1,
            topic: topic,
            level: level,
          );

          expect(question.form, SchoolForm.form1);
          expect(question.topic, topic);
          expect(question.difficulty, level);
          expect(question.prompt.trim(), isNotEmpty);
          expect(question.options.length, 4);
          expect(question.options.toSet().length, 4);
          expect(question.correctIndex, inInclusiveRange(0, 3));
          expect(question.hint.trim(), isNotEmpty);
          expect(question.explanation.trim(), isNotEmpty);
        }
      }
    });

    test('clamps out-of-range levels to 1..3', () {
      final generator = AdaptiveQuestionGenerator(random: Random(7));

      final low = generator.generate(
        form: SchoolForm.form2,
        topic: ChallengeTopic.linearEquations,
        level: -5,
      );
      final high = generator.generate(
        form: SchoolForm.form2,
        topic: ChallengeTopic.linearEquations,
        level: 99,
      );

      expect(low.difficulty, 1);
      expect(high.difficulty, 3);
    });

    test('linear equations always include an exact integer solution', () {
      final generator = AdaptiveQuestionGenerator(random: Random(123));

      for (final level in [1, 2, 3]) {
        for (var i = 0; i < 20; i++) {
          final question = generator.generate(
            form: SchoolForm.form1,
            topic: ChallengeTopic.linearEquations,
            level: level,
          );
          final correctAnswer = question.options[question.correctIndex];
          expect(int.tryParse(correctAnswer), isNotNull);
        }
      }
    });
  });

  group('ChallengeSessionScreen adaptive Quick Practice flow', () {
    testWidgets(
      'scales difficulty up to L2 after two correct answers without hints',
      (tester) async {
        final config = ChallengeConfig(
          mode: ChallengeMode.quickPractice,
          form: SchoolForm.form1,
          topic: ChallengeTopic.linearEquations,
          questionCount: 3,
          timerEnabled: false,
          secondsPerQuestion: 30,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ChallengeSessionScreen(
              config: config,
              questionBank: const [],
              random: Random(101),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Question 1 of 3'), findsOneWidget);
        expect(find.textContaining('L1'), findsWidgets);

        await _answerCurrentQuestion(
          tester,
          expectCorrect: true,
        );
        expect(find.text('Streak: 1'), findsOneWidget);
        await _tapNextQuestion(tester);

        await _answerCurrentQuestion(
          tester,
          expectCorrect: true,
        );
        expect(
          find.text('Level up! Difficulty increased to Level 2'),
          findsOneWidget,
        );
        await _tapNextQuestion(tester);

        expect(find.text('Question 3 of 3'), findsOneWidget);
        expect(find.textContaining('L2'), findsWidgets);

        final persisted = await AdaptiveLearningService.getProgress(
          ChallengeTopic.linearEquations.id,
        );
        expect(persisted.totalAnswered, 2);
        expect(persisted.totalCorrect, 2);
        // AdaptiveLearningService uses correctAnswersToIncrease = 3, so after 2
        // non-hinted right answers the persisted level remains 1 while session
        // tracker has leveled up to 2.
        expect(persisted.difficultyLevel, 1);
      },
    );

    testWidgets(
      'scales difficulty back down after two wrong answers',
      (tester) async {
        final config = ChallengeConfig(
          mode: ChallengeMode.quickPractice,
          form: SchoolForm.form1,
          topic: ChallengeTopic.linearEquations,
          questionCount: 5,
          timerEnabled: false,
          secondsPerQuestion: 30,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ChallengeSessionScreen(
              config: config,
              questionBank: const [],
              random: Random(202),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Reach Level 2 with two consecutive correct answers.
        await _answerCurrentQuestion(
          tester,
          expectCorrect: true,
        );
        await _tapNextQuestion(tester);

        await _answerCurrentQuestion(
          tester,
          expectCorrect: true,
        );
        await _tapNextQuestion(tester);

        expect(find.textContaining('L2'), findsWidgets);

        // Two wrong answers scale difficulty back to Level 1.
        await _answerCurrentQuestion(
          tester,
          expectCorrect: false,
        );
        await _tapNextQuestion(tester);

        await _answerCurrentQuestion(
          tester,
          expectCorrect: false,
        );
        expect(
          find.text('Adjusted to Level 1 to reinforce fundamentals'),
          findsOneWidget,
        );
      },
    );
  });
}

Future<void> _tapOptionLetter(WidgetTester tester, String letter) async {
  final badge = find.text(letter);
  await tester.ensureVisible(badge.first);
  await tester.pumpAndSettle();
  await tester.tap(badge.first);
  await tester.pumpAndSettle();
}

Future<void> _tapNextQuestion(WidgetTester tester) async {
  final nextFinder = find.text('Next Question');
  await tester.ensureVisible(nextFinder);
  await tester.pumpAndSettle();
  await tester.tap(nextFinder);
  await tester.pumpAndSettle();
}

Future<void> _answerCurrentQuestion(
  WidgetTester tester, {
  required bool expectCorrect,
}) async {
  final promptFinder = find.textContaining('Solve for x:');
  final promptText = tester.widget<Text>(promptFinder).data ?? '';

  final match = RegExp(
    r'Solve for x:\s*(-?\d+)x\s*([+-])\s*(\d+)\s*=\s*(-?\d+)',
  ).firstMatch(promptText);

  if (match == null) {
    await _tapOptionLetter(tester, 'A');
    return;
  }

  final a = int.parse(match.group(1)!);
  final sign = match.group(2)!;
  final bMag = int.parse(match.group(3)!);
  final c = int.parse(match.group(4)!);
  final b = sign == '+' ? bMag : -bMag;
  final expectedAnswer = ((c - b) ~/ a).toString();

  const letters = ['A', 'B', 'C', 'D'];
  final targetLetter = expectCorrect
      ? letters.firstWhere(
          (letter) => _optionTextForLetter(tester, letter) == expectedAnswer,
          orElse: () => 'A',
        )
      : letters.firstWhere(
          (letter) => _optionTextForLetter(tester, letter) != expectedAnswer,
          orElse: () => 'B',
        );

  await _tapOptionLetter(tester, targetLetter);
}

String? _optionTextForLetter(WidgetTester tester, String letter) {
  final badgeFinder = find.text(letter);
  if (badgeFinder.evaluate().isEmpty) return null;

  final rowFinder = find.ancestor(
    of: badgeFinder.first,
    matching: find.byType(Row),
  );
  if (rowFinder.evaluate().isEmpty) return null;

  final textsInRow = find.descendant(
    of: rowFinder.first,
    matching: find.byType(Text),
  );
  if (textsInRow.evaluate().length < 2) return null;

  return tester.widget<Text>(textsInRow.at(1)).data;
}