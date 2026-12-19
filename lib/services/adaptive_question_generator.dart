import 'dart:math';

import '../models/challenge_models.dart';

class AdaptiveQuestionGenerator {
  AdaptiveQuestionGenerator({Random? random}) : _rng = random ?? Random();

  final Random _rng;

  int _nextInt(int min, int max) => min + _rng.nextInt(max - min + 1);

  int _nonZeroInt(int min, int max) {
    int val = 0;
    while (val == 0) {
      val = _nextInt(min, max);
    }
    return val;
  }

  /// Generates a [ChallengeQuestion] that keeps the same structural pattern
  /// for [topic] while scaling numerical calculation difficulty to [level] (1..3).
  ChallengeQuestion generate({
    required SchoolForm form,
    required ChallengeTopic topic,
    required int level,
  }) {
    final clampedLevel = level.clamp(1, 3);
    switch (topic) {
      case ChallengeTopic.meetAlgebra:
        return _generateMeetAlgebra(form, clampedLevel);
      case ChallengeTopic.algebraicTerms:
        return _generateAlgebraicTerms(form, clampedLevel);
      case ChallengeTopic.algebraicExpressions:
        return _generateEvaluateExpression(form, clampedLevel);
      case ChallengeTopic.simplifyingExpressions:
        return _generateSimplifyLikeTerms(form, clampedLevel);
      case ChallengeTopic.linearEquations:
        return _generateLinearEquation(form, clampedLevel);
    }
  }

  /// Skeleton: "If x = [xVal], what is the value of x + [offset]?"
  ChallengeQuestion _generateMeetAlgebra(SchoolForm form, int level) {
    final int xVal;
    final int offset;

    if (level == 1) {
      xVal = _nextInt(1, 6);
      offset = _nextInt(1, 5);
    } else if (level == 2) {
      xVal = _nextInt(4, 14);
      offset = _nextInt(5, 15);
    } else {
      xVal = _nonZeroInt(-12, 18);
      offset = _nonZeroInt(-15, 19);
    }

    final answer = xVal + offset;
    final opStr = offset >= 0 ? '+ $offset' : '- ${offset.abs()}';

    final distractors = <int>{
      xVal - offset,
      xVal * offset.abs(),
      answer + 1,
      answer - 2,
    };

    return _buildNumericQuestion(
      id: 'dyn_meet_${form.name}_L${level}_${_rng.nextInt(99999)}',
      form: form,
      topic: ChallengeTopic.meetAlgebra,
      level: level,
      prompt: 'If x = $xVal, find the value of x $opStr.',
      correctValue: answer,
      distractors: distractors,
      hint: 'Replace x with $xVal, then calculate $xVal $opStr.',
      explanation: 'Substitute x = $xVal into x $opStr: $xVal $opStr = $answer.',
    );
  }

  /// Skeleton: "What is the coefficient of x in [coeff]x + [constant]?"
  ChallengeQuestion _generateAlgebraicTerms(SchoolForm form, int level) {
    final int coeff;
    final int constant;

    if (level == 1) {
      coeff = _nextInt(2, 6);
      constant = _nextInt(1, 8);
    } else if (level == 2) {
      coeff = _nextInt(6, 15);
      constant = _nextInt(4, 18);
    } else {
      coeff = _nonZeroInt(-14, -2);
      constant = _nonZeroInt(-15, 15);
    }

    final constStr = constant >= 0 ? '+ $constant' : '- ${constant.abs()}';
    final distractors = <int>{
      constant,
      coeff.abs() == coeff ? -coeff : coeff.abs(),
      coeff + constant,
      coeff + 1,
    };

    return _buildNumericQuestion(
      id: 'dyn_terms_${form.name}_L${level}_${_rng.nextInt(99999)}',
      form: form,
      topic: ChallengeTopic.algebraicTerms,
      level: level,
      prompt: 'Identify the coefficient of x in the expression ${coeff}x $constStr.',
      correctValue: coeff,
      distractors: distractors,
      hint: 'The coefficient is the number (including its sign) multiplying x.',
      explanation:
          'In ${coeff}x $constStr, the term with x is ${coeff}x, so its coefficient is $coeff.',
    );
  }

  /// Skeleton: "Evaluate [a]x + [b]y when x = [xVal] and y = [yVal]."
  ChallengeQuestion _generateEvaluateExpression(SchoolForm form, int level) {
    final int a;
    final int b;
    final int xVal;
    final int yVal;

    if (level == 1) {
      a = _nextInt(2, 4);
      b = _nextInt(1, 4);
      xVal = _nextInt(1, 4);
      yVal = _nextInt(1, 4);
    } else if (level == 2) {
      a = _nextInt(3, 7);
      b = _nextInt(2, 6);
      xVal = _nextInt(2, 7);
      yVal = _nextInt(2, 6);
    } else {
      a = _nextInt(3, 8);
      b = _nonZeroInt(-7, 8);
      xVal = _nonZeroInt(-5, 6);
      yVal = _nonZeroInt(-5, 6);
    }

    final answer = (a * xVal) + (b * yVal);
    final bTerm = b == 1
        ? '+ y'
        : b == -1
            ? '- y'
            : (b >= 0 ? '+ ${b}y' : '- ${b.abs()}y');

    // Common mistakes: swapping x & y, or adding instead of multiplying
    final distractors = <int>{
      (a * yVal) + (b * xVal),
      (a + xVal) + (b + yVal),
      (a * xVal) - (b * yVal),
      answer + a,
    };

    return _buildNumericQuestion(
      id: 'dyn_expr_${form.name}_L${level}_${_rng.nextInt(99999)}',
      form: form,
      topic: ChallengeTopic.algebraicExpressions,
      level: level,
      prompt: 'Evaluate ${a}x $bTerm when x = $xVal and y = $yVal.',
      correctValue: answer,
      distractors: distractors,
      hint: 'Multiply $a by ($xVal) first, then combine with $b × ($yVal).',
      explanation:
        '$a($xVal) ${b >= 0 ? '+ $b' : '- ${b.abs()}'}($yVal) = ${a * xVal} + (${b * yVal}) = $answer.',
    );
  }

  /// Skeleton: "Simplify: [a]x + [b]x + [c]"
  ChallengeQuestion _generateSimplifyLikeTerms(SchoolForm form, int level) {
    final int a;
    final int b;
    final int c;

    if (level == 1) {
      a = _nextInt(1, 4);
      b = _nextInt(1, 5);
      c = _nextInt(1, 6);
    } else if (level == 2) {
      a = _nextInt(4, 9);
      b = _nextInt(3, 8);
      c = _nextInt(2, 12);
    } else {
      a = _nextInt(5, 12);
      b = _nonZeroInt(-9, -2);
      c = _nonZeroInt(-11, 11);
      if (a + b == 0) {
        // Avoid zero x-term so format stays consistent
        return _generateSimplifyLikeTerms(form, level);
      }
    }

    final sumCoeff = a + b;
    final aStr = a == 1 ? 'x' : '${a}x';
    final bStr = b == 1
        ? '+ x'
        : b == -1
            ? '- x'
            : (b >= 0 ? '+ ${b}x' : '- ${b.abs()}x');
    final cStr = c >= 0 ? '+ $c' : '- ${c.abs()}';

    String formatExpr(int xCoeff, int constant) {
      if (xCoeff == 0 && constant == 0) return '0';
      if (xCoeff == 0) return '$constant';
      final xPart = xCoeff == 1
          ? 'x'
          : xCoeff == -1
              ? '-x'
              : '${xCoeff}x';
      if (constant == 0) return xPart;
      final cPart = constant >= 0 ? '+ $constant' : '- ${constant.abs()}';
      return '$xPart $cPart';
    }

    final correctStr = formatExpr(sumCoeff, c);
    final candidateOptions = <String>{
      correctStr,
      formatExpr(a - b, c),
      formatExpr(sumCoeff + c, 0),
      formatExpr(sumCoeff, -c),
      formatExpr(a * b, c),
    }.toList();

    while (candidateOptions.length < 4) {
      candidateOptions.add(formatExpr(sumCoeff + candidateOptions.length, c));
    }

    final options = candidateOptions.take(4).toList()..shuffle(_rng);
    final correctIndex = options.indexOf(correctStr);

    return ChallengeQuestion(
      id: 'dyn_simp_${form.name}_L${level}_${_rng.nextInt(99999)}',
      form: form,
      topic: ChallengeTopic.simplifyingExpressions,
      difficulty: level,
      prompt: 'Simplify: $aStr $bStr $cStr',
      options: options,
      correctIndex: correctIndex,
      hint: 'Combine the like x-terms ($aStr $bStr) and keep the constant $cStr separate.',
      explanation:
          'Combine like terms: ($a ${b >= 0 ? '+ $b' : '- ${b.abs()}'})x $cStr = $correctStr.',
    );
  }

  /// Skeleton: "Solve for x: [a]x + [b] = [c]" (Guaranteed clean integer x!)
  ChallengeQuestion _generateLinearEquation(SchoolForm form, int level) {
    final int a;
    final int xSolution;
    final int b;

    if (level == 1) {
      a = _nextInt(2, 4);
      xSolution = _nextInt(1, 5);
      b = _nextInt(1, 6);
    } else if (level == 2) {
      a = _nextInt(3, 7);
      xSolution = _nextInt(2, 9);
      b = _nextInt(3, 14);
    } else {
      a = _nextInt(3, 8);
      xSolution = _nonZeroInt(-8, 9);
      b = _nonZeroInt(-15, 16);
    }

    // Reverse-compute c so x is ALWAYS a clean integer
    final c = (a * xSolution) + b;
    final bStr = b >= 0 ? '+ $b' : '- ${b.abs()}';

    // Smart distractors based on classic algebra errors:
    // 1) Adding b instead of subtracting b: (c + b) ~/ a
    // 2) Forgetting to divide by a: c - b
    // 3) Off-by-one / sign flip
    final distractors = <int>{
      ((c + b) / a).round(),
      c - b,
      -xSolution,
      xSolution + 1,
      xSolution - 1,
    };

    return _buildNumericQuestion(
      id: 'dyn_lin_${form.name}_L${level}_${_rng.nextInt(99999)}',
      form: form,
      topic: ChallengeTopic.linearEquations,
      level: level,
      prompt: 'Solve for x: ${a}x $bStr = $c',
      correctValue: xSolution,
      distractors: distractors,
      hint: b >= 0
          ? 'Subtract $b from both sides first, then divide by $a.'
          : 'Add ${b.abs()} to both sides first, then divide by $a.',
      explanation:
          'Step 1: ${a}x = $c ${b >= 0 ? '- $b' : '+ ${b.abs()}'} = ${c - b}.\n'
          'Step 2: x = ${c - b} ÷ $a = $xSolution.',
    );
  }

  ChallengeQuestion _buildNumericQuestion({
    required String id,
    required SchoolForm form,
    required ChallengeTopic topic,
    required int level,
    required String prompt,
    required int correctValue,
    required Set<int> distractors,
    required String hint,
    required String explanation,
  }) {
    final uniqueChoices = <int>{correctValue};
    for (final d in distractors) {
      if (d != correctValue) {
        uniqueChoices.add(d);
      }
      if (uniqueChoices.length == 4) break;
    }

    int pad = 2;
    while (uniqueChoices.length < 4) {
      uniqueChoices.add(correctValue + pad);
      pad = pad > 0 ? -pad : (-pad + 1);
    }

    final options = uniqueChoices.map((e) => e.toString()).toList()
      ..shuffle(_rng);
    final correctIndex = options.indexOf(correctValue.toString());

    return ChallengeQuestion(
      id: id,
      form: form,
      topic: topic,
      difficulty: level,
      prompt: prompt,
      options: options,
      correctIndex: correctIndex,
      hint: hint,
      explanation: explanation,
    );
  }
}