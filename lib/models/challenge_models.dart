enum ChallengeMode {
  quickPractice,
  topicChallenge,
  mixedChallenge,
}

extension ChallengeModeExtension on ChallengeMode {
  String get id {
    switch (this) {
      case ChallengeMode.quickPractice:
        return 'quick_practice';
      case ChallengeMode.topicChallenge:
        return 'topic_challenge';
      case ChallengeMode.mixedChallenge:
        return 'mixed_challenge';
    }
  }

  String get title {
    switch (this) {
      case ChallengeMode.quickPractice:
        return 'Quick practice';
      case ChallengeMode.topicChallenge:
        return 'Topic challenge';
      case ChallengeMode.mixedChallenge:
        return 'Mixed challenge';
    }
  }

  String get description {
    switch (this) {
      case ChallengeMode.quickPractice:
        return '5 adaptive questions to warm up your skills';
      case ChallengeMode.topicChallenge:
        return '15 questions scaling from Easy to Hard on one topic';
      case ChallengeMode.mixedChallenge:
        return '20 varied questions across all algebra topics';
    }
  }

  int get defaultQuestionCount {
    switch (this) {
      case ChallengeMode.quickPractice:
        return 5;
      case ChallengeMode.topicChallenge:
        return 15;
      case ChallengeMode.mixedChallenge:
        return 20;
    }
  }
}

enum SchoolForm {
  form1,
  form2,
  form3,
}

extension SchoolFormExtension on SchoolForm {
  int get number {
    switch (this) {
      case SchoolForm.form1:
        return 1;
      case SchoolForm.form2:
        return 2;
      case SchoolForm.form3:
        return 3;
    }
  }

  String get label {
    switch (this) {
      case SchoolForm.form1:
        return 'Form 1';
      case SchoolForm.form2:
        return 'Form 2';
      case SchoolForm.form3:
        return 'Form 3';
    }
  }

  String get shortLabel {
    switch (this) {
      case SchoolForm.form1:
        return 'F1';
      case SchoolForm.form2:
        return 'F2';
      case SchoolForm.form3:
        return 'F3';
    }
  }
}

enum ChallengeTopic {
  meetAlgebra,
  algebraicTerms,
  algebraicExpressions,
  simplifyingExpressions,
  linearEquations,
}

extension ChallengeTopicExtension on ChallengeTopic {
  String get id {
    switch (this) {
      case ChallengeTopic.meetAlgebra:
        return 'meet_algebra';
      case ChallengeTopic.algebraicTerms:
        return 'algebraic_terms';
      case ChallengeTopic.algebraicExpressions:
        return 'algebraic_expressions';
      case ChallengeTopic.simplifyingExpressions:
        return 'simplifying_expressions';
      case ChallengeTopic.linearEquations:
        return 'linear_equations';
    }
  }

  String get title {
    switch (this) {
      case ChallengeTopic.meetAlgebra:
        return 'Meet Algebra';
      case ChallengeTopic.algebraicTerms:
        return 'Algebraic Terms';
      case ChallengeTopic.algebraicExpressions:
        return 'Algebraic Expressions';
      case ChallengeTopic.simplifyingExpressions:
        return 'Simplifying Expressions';
      case ChallengeTopic.linearEquations:
        return 'Linear Equations';
    }
  }

  String get subtitle {
    switch (this) {
      case ChallengeTopic.meetAlgebra:
        return 'Discover variables and constants';
      case ChallengeTopic.algebraicTerms:
        return 'Understand coefficients and terms';
      case ChallengeTopic.algebraicExpressions:
        return 'Write and evaluate expressions';
      case ChallengeTopic.simplifyingExpressions:
        return 'Combine like terms';
      case ChallengeTopic.linearEquations:
        return 'Understand equality and equations';
    }
  }

  String get difficultyTag {
    switch (this) {
      case ChallengeTopic.meetAlgebra:
        return 'Beginner';
      case ChallengeTopic.algebraicTerms:
        return 'Beginner';
      case ChallengeTopic.algebraicExpressions:
        return 'Intermediate';
      case ChallengeTopic.simplifyingExpressions:
        return 'Intermediate';
      case ChallengeTopic.linearEquations:
        return 'Advanced';
    }
  }
}

class ChallengeQuestion {
  final String id;
  final SchoolForm form;
  final ChallengeTopic topic;
  final int difficulty; // 1 = Easy, 2 = Medium, 3 = Hard
  final String prompt;
  final List<String> options; // 4 options
  final int correctIndex; // 0..3
  final String hint;
  final String explanation;

  const ChallengeQuestion({
    required this.id,
    required this.form,
    required this.topic,
    required this.difficulty,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.hint,
    required this.explanation,
  });
}

class ChallengeConfig {
  final ChallengeMode mode;
  final SchoolForm form;
  final ChallengeTopic? topic;
  final int questionCount;
  final bool timerEnabled;
  final int secondsPerQuestion;

  const ChallengeConfig({
    required this.mode,
    required this.form,
    this.topic,
    required this.questionCount,
    this.timerEnabled = false,
    this.secondsPerQuestion = 45,
  });

  factory ChallengeConfig.forMode({
    required ChallengeMode mode,
    required SchoolForm form,
    ChallengeTopic? topic,
    int? questionCount,
    bool timerEnabled = false,
    int secondsPerQuestion = 45,
  }) {
    return ChallengeConfig(
      mode: mode,
      form: form,
      topic: topic,
      questionCount: questionCount ?? mode.defaultQuestionCount,
      timerEnabled: timerEnabled,
      secondsPerQuestion: secondsPerQuestion,
    );
  }

  ChallengeConfig copyWith({
    ChallengeMode? mode,
    SchoolForm? form,
    ChallengeTopic? topic,
    bool clearTopic = false,
    int? questionCount,
    bool? timerEnabled,
    int? secondsPerQuestion,
  }) {
    return ChallengeConfig(
      mode: mode ?? this.mode,
      form: form ?? this.form,
      topic: clearTopic ? null : (topic ?? this.topic),
      questionCount: questionCount ?? this.questionCount,
      timerEnabled: timerEnabled ?? this.timerEnabled,
      secondsPerQuestion: secondsPerQuestion ?? this.secondsPerQuestion,
    );
  }
}

class ChallengeQuestionOutcome {
  final ChallengeQuestion question;
  final int? selectedIndex;
  final bool isCorrect;
  final bool usedHint;
  final bool timedOut;

  const ChallengeQuestionOutcome({
    required this.question,
    this.selectedIndex,
    required this.isCorrect,
    this.usedHint = false,
    this.timedOut = false,
  });
}

class ChallengeResult {
  final ChallengeConfig config;
  final int score;
  final int totalQuestions;
  final int bestStreak;
  final int finalAdaptiveLevel;
  final Duration elapsed;
  final List<ChallengeQuestionOutcome> outcomes;
  final DateTime completedAt;

  ChallengeResult({
    required this.config,
    required this.score,
    required this.totalQuestions,
    required this.bestStreak,
    required this.finalAdaptiveLevel,
    required this.elapsed,
    required this.outcomes,
    DateTime? completedAt,
  }) : completedAt = completedAt ?? DateTime.now();

  int get accuracyPercent {
    if (totalQuestions <= 0) return 0;
    return ((score / totalQuestions) * 100).round().clamp(0, 100);
  }
}

class ChallengeModeStats {
  final int attempts;
  final int bestScore;
  final int bestTotal;
  final int bestAccuracyPercent;
  final int bestStreak;
  final DateTime? lastPlayed;

  const ChallengeModeStats({
    required this.attempts,
    required this.bestScore,
    required this.bestTotal,
    required this.bestAccuracyPercent,
    required this.bestStreak,
    this.lastPlayed,
  });

  bool get hasPlayed => attempts > 0;

  static const empty = ChallengeModeStats(
    attempts: 0,
    bestScore: 0,
    bestTotal: 0,
    bestAccuracyPercent: 0,
    bestStreak: 0,
  );
}

String difficultyLabel(int difficulty) {
  switch (difficulty) {
    case 1:
      return 'Easy';
    case 2:
      return 'Medium';
    case 3:
      return 'Hard';
    default:
      return difficulty < 1 ? 'Easy' : 'Hard';
  }
}
