import 'package:flutter/material.dart';

import '../../models/adaptive_progress.dart';
import '../../models/challenge_models.dart';
import '../../models/exercise_progress.dart';
import '../../services/adaptive_learning_service.dart';
import '../../services/auth/auth_store.dart';
import '../../services/challenge_session_store.dart';
import '../../services/progress_service.dart';
import '../../services/profile_store.dart';
import '../../services/sync/sync_coordinator.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/math_graphics.dart';

class _TopicMeta {
  final ChallengeTopic enumTopic;
  final String id;
  final String title;
  final String levelTag;

  const _TopicMeta({
    required this.enumTopic,
    required this.id,
    required this.title,
    required this.levelTag,
  });
}

const List<_TopicMeta> _kAlgebraTopics = <_TopicMeta>[
  _TopicMeta(
    enumTopic: ChallengeTopic.meetAlgebra,
    id: 'meet_algebra',
    title: 'Meet Algebra',
    levelTag: 'Beginner',
  ),
  _TopicMeta(
    enumTopic: ChallengeTopic.algebraicTerms,
    id: 'algebraic_terms',
    title: 'Algebraic Terms',
    levelTag: 'Beginner',
  ),
  _TopicMeta(
    enumTopic: ChallengeTopic.algebraicExpressions,
    id: 'algebraic_expressions',
    title: 'Algebraic Expressions',
    levelTag: 'Intermediate',
  ),
  _TopicMeta(
    enumTopic: ChallengeTopic.simplifyingExpressions,
    id: 'simplifying_expressions',
    title: 'Simplifying Expressions',
    levelTag: 'Intermediate',
  ),
  _TopicMeta(
    enumTopic: ChallengeTopic.linearEquations,
    id: 'linear_equations',
    title: 'Linear Equations',
    levelTag: 'Advanced',
  ),
];

class _TopicSnapshot {
  final _TopicMeta meta;
  final AdaptiveProgress adaptive;
  final ChallengeModeStats challengeStats;
  final int matchingExerciseCount;
  final double? matchingExerciseAccuracy;

  const _TopicSnapshot({
    required this.meta,
    required this.adaptive,
    required this.challengeStats,
    required this.matchingExerciseCount,
    required this.matchingExerciseAccuracy,
  });

  double get combinedAccuracy {
    if (adaptive.totalAnswered > 0) {
      return (adaptive.totalCorrect / adaptive.totalAnswered) * 100;
    }

    if (challengeStats.hasPlayed && challengeStats.bestTotal > 0) {
      return (challengeStats.bestScore / challengeStats.bestTotal) * 100;
    }

    return matchingExerciseAccuracy ?? 0;
  }

  bool get hasActivity =>
      adaptive.totalAnswered > 0 ||
      challengeStats.hasPlayed ||
      matchingExerciseCount > 0;
}

class ProgressTab extends StatefulWidget {
  const ProgressTab({
    super.key,
    this.challengeStore,
    this.profileStore,
    this.refreshTick = 0,
  });

  final ChallengeSessionStore? challengeStore;
  final ProfileStore? profileStore;
  final int refreshTick;

  @override
  State<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<ProgressTab> {
  bool _isLoading = true;
  int _loadEpoch = 0;
  Map<String, ExerciseProgress> _exercises = const <String, ExerciseProgress>{};
  Map<String, AdaptiveProgress> _adaptive = const <String, AdaptiveProgress>{};

  ChallengeSessionStore get _challengeStore =>
      widget.challengeStore ?? ChallengeSessionStore.instance;

  ProfileStore get _profileStore =>
      widget.profileStore ?? ProfileStore.instance;

  @override
  void initState() {
    super.initState();
    _challengeStore.addListener(_onStoreChanged);
    _profileStore.addListener(_onStoreChanged);
    AuthStore.instance.addListener(_onStoreChanged);
    SyncCoordinator.instance.addListener(_onStoreChanged);
    _reloadProgress(showLoading: true);
  }

  @override
  void didUpdateWidget(covariant ProgressTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldChallenge = oldWidget.challengeStore ?? ChallengeSessionStore.instance;
    if (oldChallenge != _challengeStore) {
      oldChallenge.removeListener(_onStoreChanged);
      _challengeStore.addListener(_onStoreChanged);
    }
    final oldProfile = oldWidget.profileStore ?? ProfileStore.instance;
    if (oldProfile != _profileStore) {
      oldProfile.removeListener(_onStoreChanged);
      _profileStore.addListener(_onStoreChanged);
    }
    if (oldWidget.refreshTick != widget.refreshTick) {
      _reloadProgress(showLoading: false);
    }
  }

  @override
  void dispose() {
    _challengeStore.removeListener(_onStoreChanged);
    _profileStore.removeListener(_onStoreChanged);
    AuthStore.instance.removeListener(_onStoreChanged);
    SyncCoordinator.instance.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    _reloadProgress(showLoading: false);
  }

  Future<void> _reloadProgress({bool showLoading = false}) async {
    final epoch = ++_loadEpoch;
    if (showLoading && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final exercises = await ProgressService.getAllProgress();
      final adaptive = await AdaptiveLearningService.getAllProgress();
      if (!mounted || epoch != _loadEpoch) return;
      setState(() {
        _exercises = exercises;
        _adaptive = adaptive;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || epoch != _loadEpoch) return;
      setState(() => _isLoading = false);
    }
  }

  List<_TopicSnapshot> _buildTopicSnapshots(SchoolForm activeForm) {
    final exerciseEntries = _exercises.entries.toList();

    return _kAlgebraTopics.map((meta) {
      final savedAdaptive = _adaptive[meta.id];
      final adaptive = savedAdaptive ??
          AdaptiveProgress(
            topicId: meta.id,
            difficultyLevel: 1,
            correctStreak: 0,
            incorrectStreak: 0,
            totalCorrect: 0,
            totalAnswered: 0,
          );

      final challengeStats = _challengeStore.statsForTopic(
        activeForm,
        meta.enumTopic,
      );

      final matching = exerciseEntries
          .where(
            (e) =>
                e.key.toLowerCase().contains(meta.id) ||
                e.key.toLowerCase().contains(meta.enumTopic.name.toLowerCase()) ||
                (meta.id == 'meet_algebra' &&
                    e.key.toLowerCase() == 'algebra_basics'),
          )
          .map((e) => e.value)
          .toList();

      double? avgAcc;
      if (matching.isNotEmpty) {
        double sum = 0;
        int valid = 0;
        for (final item in matching) {
          if (item.totalQuestions > 0) {
            sum += (item.bestScore / item.totalQuestions) * 100;
            valid += 1;
          }
        }
        if (valid > 0) {
          avgAcc = sum / valid;
        }
      }

      return _TopicSnapshot(
        meta: meta,
        adaptive: adaptive,
        challengeStats: challengeStats,
        matchingExerciseCount: matching.length,
        matchingExerciseAccuracy: avgAcc,
      );
    }).toList();
  }

  List<String> _buildRecommendations(List<_TopicSnapshot> topics) {
    final tips = <String>[];

    final activeTopics = topics.where((t) => t.hasActivity).toList();
    if (activeTopics.isEmpty) {
      tips.add(
        'Start with Meet Algebra or Algebraic Terms to build your baseline accuracy and unlock adaptive levels.',
      );
      tips.add(
        'Try a 5-question Quick Practice session in Challenges to test your speed without a timer.',
      );
      return tips;
    }

    // Find lowest accuracy topic with attempts
    final practiced = activeTopics
        .where(
          (t) =>
              t.adaptive.totalAnswered > 0 || t.challengeStats.hasPlayed,
        )
        .toList()
      ..sort((a, b) => a.combinedAccuracy.compareTo(b.combinedAccuracy));

    if (practiced.isNotEmpty && practiced.first.combinedAccuracy < 75) {
      final weakest = practiced.first;
      tips.add(
        'Focus on ${weakest.meta.title} (${weakest.combinedAccuracy.round()}% accuracy) with hints enabled before moving up.',
      );
    }

    // Check streak near level-up (adaptive rule: 3 unhinted correct -> level up)
    for (final t in topics) {
      if (t.adaptive.difficultyLevel < 3 && t.adaptive.correctStreak >= 2) {
        tips.add(
          '${t.meta.title} is at a ${t.adaptive.correctStreak}-answer streak—one more unhinted correct answer can level it up!',
        );
        break;
      }
    }

    // Check unstarted topics
    final unstarted = topics.where((t) => !t.hasActivity).toList();
    if (unstarted.isNotEmpty && tips.length < 2) {
      tips.add(
        'Explore ${unstarted.first.meta.title} (${unstarted.first.meta.levelTag}) next to cover all 5 Form 1 algebra topics.',
      );
    }

    if (tips.isEmpty) {
      tips.add(
        'Consistent work across topics—try a Mixed Challenge to test your skills under varied difficulty.',
      );
    }

    return tips.take(2).toList();
  }

  @override
  Widget build(BuildContext context) {
    final schoolForm = _profileStore.profile.schoolForm;
    final topics = _buildTopicSnapshots(schoolForm);

    final completedExercises = _exercises.values
        .where((e) => e.attempts > 0 || e.totalQuestions > 0)
        .length;

    int totalCorrect = 0;
    int totalAnswered = 0;
    for (final t in topics) {
      totalCorrect += t.adaptive.totalCorrect;
      totalAnswered += t.adaptive.totalAnswered;
    }

    final overallAccuracy = totalAnswered > 0
        ? ((totalCorrect / totalAnswered) * 100).round()
        : 0;

    final topicsWithActivity = topics.where((t) => t.hasActivity).length;
    final suggestions = _buildRecommendations(topics);

    return ColoredBox(
      color: AppColors.lavenderBg,
      child: RefreshIndicator(
        onRefresh: _reloadProgress,
        color: AppColors.primary,
        backgroundColor: AppColors.white,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: [
            _HeaderCard(
              schoolFormLabel: schoolForm.label,
              topicsActive: topicsWithActivity,
              totalTopics: topics.length,
              onRefresh: _reloadProgress,
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else ...[
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.22,
                children: [
                  _StatTile(
                    label: 'Exercise Sets',
                    value: '$completedExercises',
                    subtitle: 'Completed sets',
                    icon: Icons.assignment_turned_in_rounded,
                    tint: AppColors.softTintLavender,
                    accent: AppColors.chartElectricPurple,
                  ),
                  _StatTile(
                    label: 'Answer Accuracy',
                    value: totalAnswered > 0 ? '$overallAccuracy%' : '—',
                    subtitle: totalAnswered > 0
                        ? '$totalCorrect / $totalAnswered adaptive Qs'
                        : 'No answers yet',
                    icon: Icons.pie_chart_rounded,
                    tint: AppColors.softTintMint,
                    accent: AppColors.chartGreen,
                  ),
                  _StatTile(
                    label: 'Challenges Done',
                    value: '${_challengeStore.totalSessionsCompleted}',
                    subtitle: '${_challengeStore.history.length} saved runs',
                    icon: Icons.bolt_rounded,
                    tint: AppColors.softTintYellow,
                    accent: const Color(0xFFB27B00),
                  ),
                  _StatTile(
                    label: 'Best Streak',
                    value: '${_challengeStore.bestOverallStreak}',
                    subtitle: 'Challenge streak',
                    icon: Icons.local_fire_department_rounded,
                    tint: AppColors.softTintCoral,
                    accent: AppColors.chartOrange,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const MathSectionHeader(
                title: 'Recommended Next Steps',
                badgeText: 'Coach',
                badgeBackground: AppColors.softTintYellow,
                badgeForeground: AppColors.dark,
              ),
              const SizedBox(height: 10),
              ...suggestions.map(
                (tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _SuggestionCard(message: tip),
                ),
              ),
              const SizedBox(height: 12),
              const MathSectionHeader(
                title: 'Algebra Topic Mastery (5 Topics)',
                badgeText: 'f(x)',
              ),
              const SizedBox(height: 10),
              ...topics.map(
                (snap) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TopicProgressCard(snapshot: snap),
                ),
              ),
              if (_challengeStore.history.isNotEmpty) ...[
                const SizedBox(height: 10),
                const MathSectionHeader(
                  title: 'Recent Challenge Sessions',
                  badgeText: 'History',
                  badgeBackground: AppColors.softTintBlue,
                  badgeForeground: AppColors.primary,
                ),
                const SizedBox(height: 10),
                ..._challengeStore.history.take(5).map(
                      (session) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _RecentChallengeTile(result: session),
                      ),
                    ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.schoolFormLabel,
    required this.topicsActive,
    required this.totalTopics,
    required this.onRefresh,
  });

  final String schoolFormLabel;
  final int topicsActive;
  final int totalTopics;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final ratio = totalTopics > 0 ? topicsActive / totalTopics : 0.0;

    return MathPurpleBanner(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'STATS & MASTERY',
                      style: TextStyle(
                        color: AppColors.quizYellow,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your Learning Progress • $schoolFormLabel',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRefresh,
                tooltip: 'Refresh progress',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.white.withValues(alpha: 0.2),
                  foregroundColor: AppColors.white,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$topicsActive of $totalTopics Algebra topics active across exercises, adaptive practice, and challenges.',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.88),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          MathProgressBar(
            value: ratio,
            height: 10,
            fillColor: AppColors.quizLime,
            trackColor: AppColors.white.withValues(alpha: 0.25),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.accent,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return MathLightCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.mutedText,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: accent),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.dark,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MathLightCard(
      color: AppColors.softTintYellow,
      borderColor: AppColors.quizYellow,
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lightbulb_rounded,
              color: AppColors.warning,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicProgressCard extends StatelessWidget {
  const _TopicProgressCard({required this.snapshot});

  final _TopicSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final adaptive = snapshot.adaptive;
    final level = adaptive.difficultyLevel.clamp(1, 3);
    final levelProgress = level / 3.0;
    final accuracyPct = snapshot.hasActivity
        ? snapshot.combinedAccuracy.round().clamp(0, 100)
        : 0;
    final levelColor = level >= 3
        ? AppColors.chartGreen
        : (level == 2 ? AppColors.chartOrange : AppColors.chartElectricPurple);

    return MathLightCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  snapshot.meta.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MathPillBadge(
                label: 'Lv $level • ${difficultyLabel(level)}',
                backgroundColor: level >= 3
                    ? AppColors.softTintMint
                    : (level == 2
                        ? AppColors.softTintCoral
                        : AppColors.softTintLavender),
                foregroundColor:
                    level >= 3 ? const Color(0xFF1A7A49) : levelColor,
                fontSize: 11,
              ),
            ],
          ),
          const SizedBox(height: 10),
          MathProgressBar(
            value: snapshot.hasActivity ? levelProgress : 0,
            height: 10,
            fillColor: levelColor,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              MathPillBadge(
                label: snapshot.hasActivity
                    ? 'Accuracy: $accuracyPct%'
                    : 'Accuracy: —',
                backgroundColor: AppColors.softTintBlue,
                foregroundColor: AppColors.dark,
                fontSize: 11,
              ),
              MathPillBadge(
                label: 'Answered: ${adaptive.totalAnswered}',
                backgroundColor: AppColors.softTintBlue,
                foregroundColor: AppColors.mutedText,
                fontSize: 11,
              ),
              MathPillBadge(
                label: 'Streak: ${adaptive.correctStreak}',
                backgroundColor: AppColors.softTintCoral,
                foregroundColor: AppColors.chartOrange,
                fontSize: 11,
              ),
              if (snapshot.challengeStats.hasPlayed)
                MathPillBadge(
                  label:
                      'Challenge Best: ${snapshot.challengeStats.bestScore}/${snapshot.challengeStats.bestTotal}',
                  backgroundColor: AppColors.softTintMint,
                  foregroundColor: const Color(0xFF1A7A49),
                  fontSize: 11,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentChallengeTile extends StatelessWidget {
  const _RecentChallengeTile({required this.result});

  final ChallengeResult result;

  @override
  Widget build(BuildContext context) {
    final topicText = result.config.topic?.title ?? 'All Topics';
    return MathLightCard(
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.softTintYellow,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: AppColors.warning,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${result.config.mode.title} • ${result.config.form.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$topicText • Streak ${result.bestStreak}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          MathPillBadge(
            label:
                '${result.score}/${result.totalQuestions} (${result.accuracyPercent}%)',
            backgroundColor: AppColors.softTintMint,
            foregroundColor: const Color(0xFF1A7A49),
            fontSize: 11,
          ),
        ],
      ),
    );
  }
}