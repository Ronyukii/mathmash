import 'package:flutter/material.dart';

import '../../data/challenges/challenge_question_bank.dart';
import '../../models/challenge_models.dart';
import '../../services/challenge_session_store.dart';
import '../../services/profile_store.dart';
import '../../theme/app_colors.dart';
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

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const _ChallengeBanner(),
            const SizedBox(height: 16),
            _FormSelectorBar(
              selectedForm: _selectedForm,
              onFormSelected: (form) {
                if (form != _selectedForm) {
                  setState(() => _selectedForm = form);
                }
              },
            ),
            if (_store.totalSessionsCompleted > 0) ...[
              const SizedBox(height: 12),
              _SessionSummaryBar(
                sessionsCompleted: _store.totalSessionsCompleted,
                bestStreak: _store.bestOverallStreak,
              ),
            ],
            const SizedBox(height: 16),
            _ChallengeModeCard(
              title: 'Quick practice',
              description: 'A short warm-up with basic algebra questions.',
              baseTag: '5 questions • Adaptive',
              statusTag: _statusTagFor(
                quickStats,
                fallback: 'Ready to play',
              ),
              hasBestScore: quickStats.hasPlayed,
              icon: Icons.timer_outlined,
              onTap: _startQuickPractice,
            ),
            const SizedBox(height: 12),
            _ChallengeModeCard(
              title: 'Topic challenge',
              description: 'Focus on a topic you want to strengthen.',
              baseTag: '15 questions • Scales up',
              statusTag: _statusTagFor(
                topicStats,
                fallback: 'Choose a topic',
              ),
              hasBestScore: topicStats.hasPlayed,
              icon: Icons.track_changes_rounded,
              onTap: () =>
                  _startConfiguredChallenge(ChallengeMode.topicChallenge),
            ),
            const SizedBox(height: 12),
            _ChallengeModeCard(
              title: 'Mixed challenge',
              description: 'Try a mix of algebra skills in one session.',
              baseTag: '20 questions • Mixed topics',
              statusTag: _statusTagFor(
                mixedStats,
                fallback: 'Varied difficulty',
              ),
              hasBestScore: mixedStats.hasPlayed,
              icon: Icons.shuffle_rounded,
              onTap: () =>
                  _startConfiguredChallenge(ChallengeMode.mixedChallenge),
            ),
          ],
        );
      },
    );
  }
}

class _ChallengeBanner extends StatelessWidget {
  const _ChallengeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ready for a challenge?',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Test your algebra skills with quick warm-ups, focused topic sets, or mixed sessions.',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.86),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.bolt_rounded, color: AppColors.peach, size: 42),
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
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5E1F5)),
      ),
      child: Row(
        children: [
          for (final form in SchoolForm.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: form == selectedForm,
                child: Material(
                  color: form == selectedForm
                      ? AppColors.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onFormSelected(form),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 8,
                      ),
                      child: Text(
                        form.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: form == selectedForm
                              ? AppColors.white
                              : AppColors.dark,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.secondary.withValues(alpha: 0.22),
        ),
      ),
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
            iconColor: const Color(0xFFCB814C),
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
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final String baseTag;
  final String statusTag;
  final bool hasBestScore;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: AppColors.peach.withValues(alpha: 0.5),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _CardTagPill(
                          label: baseTag,
                          backgroundColor:
                              AppColors.secondary.withValues(alpha: 0.1),
                          textColor: AppColors.primary,
                        ),
                        _CardTagPill(
                          label: statusTag,
                          backgroundColor: hasBestScore
                              ? AppColors.success.withValues(alpha: 0.15)
                              : AppColors.secondary.withValues(alpha: 0.14),
                          textColor: hasBestScore
                              ? const Color(0xFF2B7A57)
                              : AppColors.secondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Colors.black54,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardTagPill extends StatelessWidget {
  const _CardTagPill({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }
}
