import 'package:material_ui/material_ui.dart';

import '../../models/challenge_models.dart';
import '../../theme/app_colors.dart';

class ChallengeResultView extends StatelessWidget {
  final ChallengeResult result;
  final VoidCallback onTryAgain;
  final VoidCallback onBackToChallenges;

  const ChallengeResultView({
    super.key,
    required this.result,
    required this.onTryAgain,
    required this.onBackToChallenges,
  });

  @override
  Widget build(BuildContext context) {
    final accuracy = result.accuracyPercent;
    final subtitleParts = <String>[
      result.config.mode.title,
      result.config.form.label,
      if (result.config.topic != null) result.config.topic!.title,
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeroSummaryCard(
              accuracy: accuracy,
              subtitle: subtitleParts.join(' • '),
              message: _encouragingMessage(accuracy),
              finalAdaptiveLevel: result.finalAdaptiveLevel,
              showAdaptiveLevel:
                  result.config.mode == ChallengeMode.quickPractice,
            ),
            const SizedBox(height: 18),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ResultStatCard(
                      icon: Icons.check_circle_outline_rounded,
                      label: 'Score',
                      value: '${result.score}/${result.totalQuestions}',
                      tint: const Color(0xFFEAE8FF),
                      iconColor: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResultStatCard(
                      icon: Icons.local_fire_department_rounded,
                      label: 'Best Streak',
                      value: '${result.bestStreak}',
                      tint: const Color(0xFFFFEBDD),
                      iconColor: const Color(0xFFCB814C),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResultStatCard(
                      icon: Icons.timer_outlined,
                      label: 'Time Taken',
                      value: _formatElapsed(result.elapsed),
                      tint: const Color(0xFFE4EEFF),
                      iconColor: AppColors.blue,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _BreakdownCard(result: result),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onTryAgain,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Try Again'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onBackToChallenges,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35)),
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(32),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Back to Challenges'),
            ),
          ],
        ),
      ),
    );
  }

  String _encouragingMessage(int accuracy) {
    if (accuracy >= 85) {
      return 'Outstanding work! You mastered this challenge.';
    }
    if (accuracy >= 60) {
      return 'Great effort! Keep building your algebra momentum.';
    }
    return 'Good practice! Review the breakdown and try again.';
  }

  String _formatElapsed(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 86400);
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes}m ${seconds}s';
  }
}

class _HeroSummaryCard extends StatelessWidget {
  final int accuracy;
  final String subtitle;
  final String message;
  final int finalAdaptiveLevel;
  final bool showAdaptiveLevel;

  const _HeroSummaryCard({
    required this.accuracy,
    required this.subtitle,
    required this.message,
    required this.finalAdaptiveLevel,
    required this.showAdaptiveLevel,
  });

  @override
  Widget build(BuildContext context) {
    final IconData heroIcon;
    if (accuracy >= 80) {
      heroIcon = Icons.emoji_events_rounded;
    } else if (accuracy >= 50) {
      heroIcon = Icons.stars_rounded;
    } else {
      heroIcon = Icons.school_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.purple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.26),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.blue.withValues(alpha: 0.55),
                    width: 1.5,
                  ),
                ),
                child: Icon(heroIcon, color: AppColors.peach, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CHALLENGE COMPLETE',
                      style: TextStyle(
                        color: AppColors.blue,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.92),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            runSpacing: 4,
            children: [
              Text(
                '$accuracy%',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  showAdaptiveLevel
                      ? 'Accuracy • Level $finalAdaptiveLevel'
                      : 'Accuracy',
                  style: TextStyle(
                    color: AppColors.peach.withValues(alpha: 0.95),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.88),
              fontSize: 14,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final Color iconColor;

  const _ResultStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: tint,
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final ChallengeResult result;

  const _BreakdownCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final isMixed = result.config.mode == ChallengeMode.mixedChallenge;
    final rows = isMixed ? _buildTopicRows() : _buildDifficultyRows();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isMixed ? 'Breakdown by Topic' : 'Breakdown by Difficulty',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            const Text(
              'No question outcomes recorded.',
              style: TextStyle(color: Colors.black54, fontSize: 13),
            )
          else
            ...rows.map((row) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _BreakdownBarRow(row: row),
                )),
        ],
      ),
    );
  }

  List<_BreakdownEntry> _buildDifficultyRows() {
    final entries = <_BreakdownEntry>[];
    for (var difficulty = 1; difficulty <= 3; difficulty++) {
      final matching = result.outcomes
          .where((o) => o.question.difficulty.clamp(1, 3) == difficulty)
          .toList();
      if (matching.isEmpty) continue;
      final correct = matching.where((o) => o.isCorrect).length;
      entries.add(
        _BreakdownEntry(
          label: '${difficultyLabel(difficulty)} (L$difficulty)',
          correct: correct,
          total: matching.length,
          color: _difficultyColor(difficulty),
        ),
      );
    }
    return entries;
  }

  List<_BreakdownEntry> _buildTopicRows() {
    final entries = <_BreakdownEntry>[];
    for (final topic in ChallengeTopic.values) {
      final matching =
          result.outcomes.where((o) => o.question.topic == topic).toList();
      if (matching.isEmpty) continue;
      final correct = matching.where((o) => o.isCorrect).length;
      entries.add(
        _BreakdownEntry(
          label: topic.title,
          correct: correct,
          total: matching.length,
          color: AppColors.secondary,
        ),
      );
    }
    return entries;
  }

  Color _difficultyColor(int difficulty) {
    switch (difficulty) {
      case 1:
        return AppColors.success;
      case 2:
        return AppColors.warning;
      default:
        return AppColors.error;
    }
  }
}

class _BreakdownEntry {
  final String label;
  final int correct;
  final int total;
  final Color color;

  const _BreakdownEntry({
    required this.label,
    required this.correct,
    required this.total,
    required this.color,
  });
}

class _BreakdownBarRow extends StatelessWidget {
  final _BreakdownEntry row;

  const _BreakdownBarRow({required this.row});

  @override
  Widget build(BuildContext context) {
    final progress = row.total == 0 ? 0.0 : row.correct / row.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                row.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
            ),
            Text(
              '${row.correct}/${row.total}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: row.color.withValues(alpha: 0.16),
            valueColor: AlwaysStoppedAnimation<Color>(row.color),
          ),
        ),
      ],
    );
  }
}
