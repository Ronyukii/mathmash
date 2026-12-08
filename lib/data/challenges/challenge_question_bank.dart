import '../../models/challenge_models.dart';
import 'form1_questions.dart';
import 'form2_3_questions.dart';

export 'form1_questions.dart';
export 'form2_3_questions.dart';

/// Combined question bank across Form 1, Form 2, and Form 3.
const List<ChallengeQuestion> allChallengeQuestions = [
  ...form1ChallengeQuestions,
  ...form2ChallengeQuestions,
  ...form3ChallengeQuestions,
];

/// Returns an unmodifiable list of challenge questions for [form].
List<ChallengeQuestion> questionsForForm(SchoolForm form) {
  switch (form) {
    case SchoolForm.form1:
      return form1ChallengeQuestions;
    case SchoolForm.form2:
      return form2ChallengeQuestions;
    case SchoolForm.form3:
      return form3ChallengeQuestions;
  }
}

/// Returns an unmodifiable list of challenge questions matching [form] and [topic].
List<ChallengeQuestion> questionsFor(SchoolForm form, ChallengeTopic topic) {
  return List<ChallengeQuestion>.unmodifiable(
    questionsForForm(form).where((question) => question.topic == topic),
  );
}
