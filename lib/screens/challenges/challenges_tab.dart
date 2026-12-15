import 'package:flutter/material.dart';

import '../../data/challenges/challenge_question_bank.dart';
import '../../models/challenge_models.dart';
import '../../services/challenge_session_store.dart';
import '../../services/profile_store.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/math_graphics.dart';
import 'challenge_session_screen.dart';
import 'challenge_setup_sheet.dart';

/// Main Challenges tab displaying the Form selector, session summary,
/// and entry cards for Quick practice, Topic challenge, and Mixed challenge.
class ChallengesTab extends StatefulWidget {
  const ChallengesTab({
    super.key,
    this.store,
    this.questionBank,
    this.profileStore,
  });

  final ChallengeSessionStore? store;
  final List<ChallengeQuestion>? questionBank;
  final ProfileStore? profileStore;

  @override
  State<ChallengesTab> createState() => _ChallengesTabState();
}

class _ChallengesTabState extends State<ChallengesTab> {
  late SchoolForm _selectedForm;
  late SchoolForm _lastProfileForm;

  ChallengeSessionStore get _store =>
      widget.store ?? ChallengeSessionStore.instance;

  ProfileStore get _profileStore =>
      widget.profileStore ?? ProfileStore.instance;

  List<ChallengeQuestion> get _bank =>
      widget.questionBank ?? allChallengeQuestions;

  @override
  void initState() {
    super.initState();
    _lastProfileForm = _profileStore.profile.schoolForm;
    _selectedForm = _lastProfileForm;
    _profileStore.addListener(_handleProfileChanged);
  }

  @override
  void didUpdateWidget(covariant ChallengesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldProfile = oldWidget.profileStore ?? ProfileStore.instance;
    if (oldProfile != _profileStore) {
      oldProfile.removeListener(_handleProfileChanged);
      _profileStore.addListener(_handleProfileChanged);
      _lastProfileForm = _profileStore.profile.schoolForm;
      _selectedForm = _lastProfileForm;
    }
  }

  @override
  void dispose() {
    _profileStore.removeListener(_handleProfileChanged);
    super.dispose();
  }

  void _handleProfileChanged() {
    final nextProfileForm = _profileStore.profile.schoolForm;
    if (nextProfileForm != _lastProfileForm) {
      _lastProfileForm = nextProfileForm;
      if (mounted && _selectedForm != nextProfileForm) {
        setState(() => _selectedForm = nextProfileForm);
      }
    }
  }

  Future<void> _launchSession(ChallengeConfig config) async {
    await Navigator.push<ChallengeResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ChallengeSessionScreen(
          config: config,
          questionBank: _bank,
          onSessionCompleted: _store.recordResult,
          useAdaptiveGenerator:
              config.mode == ChallengeMode.quickPractice &&
                  widget.questionBank == null,
        ),
      ),
    );
  }

  Future<void> _startQuickPractice() async {
    final config = ChallengeConfig(
      mode: ChallengeMode.quickPractice,
      form: _selectedForm,
      questionCount: 5,
      timerEnabled: false,
    );
    await _launchSession(config);
  }

  Future<void> _startConfiguredChallenge(ChallengeMode mode) async {
    final prefs = _profileStore.profile.preferences;
    final config = await showChallengeSetupSheet(
      context: context,
      mode: mode,
      initialForm: _selectedForm,
      store: _store,
      initialTimerEnabled: prefs.defaultTimerEnabled,
      initialSecondsPerQuestion: prefs.defaultSecondsPerQuestion,
    );
    if (config == null || !mounted) return;
    if (config.form != _selectedForm) {
      setState(() => _selectedForm = config.form);
    }
    await _launchSession(config);
  }

  String _statusTagFor(
    ChallengeModeStats stats, {
    required String fallback,
  }) {
    if (!stats.hasPlayed) return fallback;
    return 'Best: ${stats.bestScore}/${stats.bestTotal} (${stats.bestAccuracyPercent}%)';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final quickStats = _store.statsForMode(
          ChallengeMode.quickPractice,
          form: _selectedForm,
        );
        final topicStats = _store.statsForMode(
          ChallengeMode.topicChallenge,
          form: _selectedForm,
        );
        final mixedStats = _store.statsForMode(
          ChallengeMode.mixedChallenge,
          form: _selectedForm,
        );

        return ColoredBox(
          color: AppColors.lavenderBg,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
            children: [
              const _ChallengeBanner(),
              const SizedBox(height: 12),
              _FormSelectorBar(
                selectedForm: _selectedForm,
                onFormSelected: (form) {
                  if (form != _selectedForm) {
                    setState(() => _selectedForm = form);
                  }
                },
              ),
              if (_store.totalSessionsCompleted > 0) ...[
                const SizedBox(height: 10),
                _SessionSummaryBar(
                  sessionsCompleted: _store.totalSessionsCompleted,
                  bestStreak: _store.bestOverallStreak,
                ),
              ],
              const SizedBox(height: 12),
              _ChallengeModeCard(
                title: 'Quick practice',
                description: 'A short warm-up with basic algebra questions.',
                baseTag: '5 questions • Adaptive',
                statusTag: _statusTagFor(
                  quickStats,
                  fallback: 'Ready to play',
                ),
                hasBestScore: quickStats.hasPlayed,
                symbol: 'x',
                italicSymbol: true,
                tint: AppColors.softTintMint,
                accentColor: AppColors.chartGreen,
                onTap: _startQuickPractice,
              ),
              const SizedBox(height: 10),
              _ChallengeModeCard(
                title: 'Topic challenge',
                description: 'Focus on a topic you want to strengthen.',
                baseTag: '15 questions • Scales up',
                statusTag: _statusTagFor(
                  topicStats,
                  fallback: 'Choose a topic',
                ),
                hasBestScore: topicStats.hasPlayed,
                symbol: 'π',
                italicSymbol: false,
                tint: AppColors.softTintLavender,
                accentColor: AppColors.chartElectricPurple,
                onTap: () =>
                    _startConfiguredChallenge(ChallengeMode.topicChallenge),
              ),
              const SizedBox(height: 10),
              _ChallengeModeCard(
                title: 'Mixed challenge',
                description: 'Try a mix of algebra skills in one session.',
                baseTag: '20 questions • Mixed topics',
                statusTag: _statusTagFor(
                  mixedStats,
                  fallback: 'Varied difficulty',
                ),
                hasBestScore: mixedStats.hasPlayed,
                symbol: '∑',
                italicSymbol: false,
                tint: AppColors.softTintCoral,
                accentColor: AppColors.chartOrange,
                onTap: () =>
                    _startConfiguredChallenge(ChallengeMode.mixedChallenge),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ChallengeBanner extends StatelessWidget {
  const _ChallengeBanner();

  @override
  Widget build(BuildContext context) {
    return const MathPurpleBanner(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'QUIZ ARENA',
                  style: TextStyle(
                    color: AppColors.quizYellow,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Ready for a challenge?',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Test your algebra skills with quick warm-ups, focused topic sets, or mixed sessions.',
                  style: TextStyle(
                    color: Color(0xFFEDE6FF),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          Icon(Icons.bolt_rounded, color: AppColors.quizYellow, size: 38),
        ],
      ),
    );
  }
}

class _FormSelectorBar extends StatelessWidget {
  const _FormSelectorBar({
    required this.selectedForm,
    required this.onFormSelected,
  });

  final SchoolForm selectedForm;
  final ValueChanged<SchoolForm> onFormSelected;

  @override
  Widget build(BuildContext context) {
    return MathLightCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final form in SchoolForm.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: form == selectedForm,
                child: Material(
                  color: form == selectedForm
                      ? AppColors.lavenderHeaderMid
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onFormSelected(form),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 9,
                        horizontal: 8,
                      ),
                      child: Text(
                        form.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: form == selectedForm
                              ? AppColors.white
                              : AppColors.mutedText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SessionSummaryBar extends StatelessWidget {
  const _SessionSummaryBar({
    required this.sessionsCompleted,
    required this.bestStreak,
  });

  final int sessionsCompleted;
  final int bestStreak;

  @override
  Widget build(BuildContext context) {
    return MathLightCard(
      color: AppColors.softTintYellow,
      borderColor: AppColors.quizYellow,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _SummaryMetric(
            icon: Icons.bolt_rounded,
            iconColor: AppColors.primary,
            label: 'Sessions: $sessionsCompleted',
          ),
          _SummaryMetric(
            icon: Icons.local_fire_department_rounded,
            iconColor: AppColors.chartOrange,
            label: 'Best streak: $bestStreak',
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: iconColor),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
      ],
    );
  }
}

class _ChallengeModeCard extends StatelessWidget {
  const _ChallengeModeCard({
    required this.title,
    required this.description,
    required this.baseTag,
    required this.statusTag,
    required this.hasBestScore,
    required this.symbol,
    required this.italicSymbol,
    required this.tint,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final String description;
  final String baseTag;
  final String statusTag;
  final bool hasBestScore;
  final String symbol;
  final bool italicSymbol;
  final Color tint;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MathLightCard(
      onTap: onTap,
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          MathSymbolBadge(
            symbol: symbol,
            italic: italicSymbol,
            backgroundColor: tint,
            textColor: accentColor,
            size: 46,
            fontSize: 19,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.mutedText,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    MathPillBadge(
                      label: baseTag,
                      backgroundColor: AppColors.softTintBlue,
                      foregroundColor: AppColors.mutedText,
                      fontSize: 10.5,
                    ),
                    MathPillBadge(
                      label: statusTag,
                      backgroundColor: hasBestScore
                          ? AppColors.softTintMint
                          : AppColors.softTintLavender,
                      foregroundColor: hasBestScore
                          ? const Color(0xFF1A7A49)
                          : AppColors.primary,
                      fontSize: 10.5,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.quizYellow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              size: 19,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }
}
