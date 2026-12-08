import 'package:flutter_test/flutter_test.dart';
import 'package:mathmash/data/challenges/challenge_question_bank.dart';
import 'package:mathmash/models/challenge_models.dart';

void main() {
  group('Challenge question bank integrity', () {
    test('contains exact counts: 75 per Form, 15 per topic, 5 per difficulty', () {
      expect(form1ChallengeQuestions.length, 75);
      expect(form2ChallengeQuestions.length, 75);
      expect(form3ChallengeQuestions.length, 75);
      expect(allChallengeQuestions.length, 225);

      for (final form in SchoolForm.values) {
        final byForm = questionsForForm(form);
        expect(byForm.length, 75, reason: '${form.label} should have 75 questions');
        expect(byForm.every((q) => q.form == form), isTrue);

        for (final topic in ChallengeTopic.values) {
          final byTopic = questionsFor(form, topic);
          expect(
            byTopic.length,
            15,
            reason: '${form.label} / ${topic.title} should have 15 questions',
          );

          for (var difficulty = 1; difficulty <= 3; difficulty++) {
            final byDifficulty = byTopic
                .where((q) => q.difficulty == difficulty)
                .toList();
            expect(
              byDifficulty.length,
              5,
              reason:
                  '${form.label} / ${topic.title} / L$difficulty should have 5 questions',
            );
          }
        }
      }
    });

    test('every question has unique ID, valid answer index, 4 distinct options, and full metadata', () {
      final seenIds = <String>{};
      final seenPrompts = <String>{};

      for (final q in allChallengeQuestions) {
        expect(q.id.trim(), isNotEmpty);
        expect(seenIds.add(q.id), isTrue, reason: 'Duplicate ID: ${q.id}');

        final normalizedPrompt = q.prompt.trim().toLowerCase();
        expect(normalizedPrompt, isNotEmpty, reason: '${q.id} has empty prompt');
        expect(
          seenPrompts.add(normalizedPrompt),
          isTrue,
          reason: 'Duplicate prompt on ${q.id}: ${q.prompt}',
        );

        expect(q.hint.trim(), isNotEmpty, reason: '${q.id} has empty hint');
        expect(
          q.explanation.trim(),
          isNotEmpty,
          reason: '${q.id} has empty explanation',
        );
        expect(q.difficulty, inInclusiveRange(1, 3), reason: '${q.id} invalid difficulty');
        expect(q.options.length, 4, reason: '${q.id} must have exactly 4 options');
        expect(q.correctIndex, inInclusiveRange(0, 3), reason: '${q.id} invalid correctIndex');

        final trimmedOptions = q.options.map((o) => o.trim()).toList();
        for (final option in trimmedOptions) {
          expect(option, isNotEmpty, reason: '${q.id} has an empty option');
        }
        expect(
          trimmedOptions.toSet().length,
          4,
          reason: '${q.id} has duplicate options: ${q.options}',
        );
      }
    });
  });
}
