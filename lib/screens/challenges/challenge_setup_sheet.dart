import 'package:material_ui/material_ui.dart';

import '../../models/challenge_models.dart';
import '../../services/challenge_session_store.dart';
import '../../theme/app_colors.dart';

/// Opens the pre-challenge configuration modal bottom sheet for
/// [ChallengeMode.topicChallenge] or [ChallengeMode.mixedChallenge].
///
/// Returns the selected [ChallengeConfig] when the user taps the primary CTA,
/// or `null` if the sheet is dismissed.
Future<ChallengeConfig?> showChallengeSetupSheet({
  required BuildContext context,
  required ChallengeMode mode,
  required SchoolForm initialForm,
  required ChallengeSessionStore store,
  bool initialTimerEnabled = false,
  int initialSecondsPerQuestion = 45,
}) {
  return showModalBottomSheet<ChallengeConfig>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
    ),
    builder: (context) => ChallengeSetupSheet(
      mode: mode,
      initialForm: initialForm,
      store: store,
      initialTimerEnabled: initialTimerEnabled,
      initialSecondsPerQuestion: initialSecondsPerQuestion,
    ),
  );
}

/// Modal bottom sheet content for configuring a Topic or Mixed challenge.
class ChallengeSetupSheet extends StatefulWidget {
  const ChallengeSetupSheet({
    super.key,
    required this.mode,
    required this.initialForm,
    required this.store,
    this.initialTimerEnabled = false,
    this.initialSecondsPerQuestion = 45,
  });

  final ChallengeMode mode;
  final SchoolForm initialForm;
  final ChallengeSessionStore store;
  final bool initialTimerEnabled;
  final int initialSecondsPerQuestion;

  @override
  State<ChallengeSetupSheet> createState() => _ChallengeSetupSheetState();
}

class _ChallengeSetupSheetState extends State<ChallengeSetupSheet> {
  static const List<int> _topicQuestionCounts = [5, 10, 15];
  static const List<int> _mixedQuestionCounts = [10, 15, 20];

  late SchoolForm _selectedForm;
  ChallengeTopic _selectedTopic = ChallengeTopic.meetAlgebra;
  late int _selectedQuestionCount;
  late bool _timerEnabled;

  bool get _isTopicChallenge => widget.mode == ChallengeMode.topicChallenge;

  List<int> get _questionCounts =>
      _isTopicChallenge ? _topicQuestionCounts : _mixedQuestionCounts;

  int get _defaultQuestionCount => _isTopicChallenge ? 15 : 20;

  @override
  void initState() {
    super.initState();
    _selectedForm = widget.initialForm;
    _selectedQuestionCount = _defaultQuestionCount;
    _timerEnabled = widget.initialTimerEnabled;
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 22),
                      const _SectionLabel('SCHOOL FORM'),
                      const SizedBox(height: 10),
                      _buildFormSelector(),
                      if (_isTopicChallenge) ...[
                        const SizedBox(height: 22),
                        const _SectionLabel('CHOOSE TOPIC'),
                        const SizedBox(height: 10),
                        ListenableBuilder(
                          listenable: widget.store,
                          builder: (context, _) => _buildTopicSelector(),
                        ),
                      ],
                      const SizedBox(height: 22),
                      const _SectionLabel('NUMBER OF QUESTIONS'),
                      const SizedBox(height: 10),
                      _buildQuestionCountSelector(),
                      const SizedBox(height: 18),
                      _buildTimerCard(),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size(double.infinity, 54),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(32),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text(
                    _isTopicChallenge
                        ? 'Start Topic Challenge'
                        : 'Start Mixed Challenge',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final icon = _isTopicChallenge
        ? Icons.track_changes_rounded
        : Icons.shuffle_rounded;
    final subtitle = _isTopicChallenge
        ? 'Scales linearly from Easy to Hard as you progress.'
        : 'Questions across all 5 topics with varied difficulty.';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: AppColors.peach,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primary, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.mode.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormSelector() {
    return Row(
      children: [
        for (var i = 0; i < SchoolForm.values.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _SegmentedPill(
              label: SchoolForm.values[i].label,
              selected: _selectedForm == SchoolForm.values[i],
              onTap: () {
                setState(() => _selectedForm = SchoolForm.values[i]);
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTopicSelector() {
    return Column(
      children: [
        for (var i = 0; i < ChallengeTopic.values.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildTopicRow(ChallengeTopic.values[i]),
        ],
      ],
    );
  }

  Widget _buildTopicRow(ChallengeTopic topic) {
    final visual = _topicVisual(topic);
    final isSelected = _selectedTopic == topic;
    final stats = widget.store.statsForTopic(_selectedForm, topic);
    final hasPlayed = stats.hasPlayed;

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected
            ? visual.color.withValues(alpha: 0.08)
            : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => setState(() => _selectedTopic = topic),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected ? visual.color : const Color(0xFFE5E1F5),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: visual.color.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(visual.icon, color: visual.color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        topic.subtitle,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: hasPlayed
                              ? AppColors.success.withValues(alpha: 0.14)
                              : visual.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          hasPlayed
                              ? 'Best: ${stats.bestScore}/${stats.bestTotal}'
                              : topic.difficultyTag,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: hasPlayed
                                ? const Color(0xFF2B7A57)
                                : visual.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: visual.color,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionCountSelector() {
    final counts = _questionCounts;
    return Row(
      children: [
        for (var i = 0; i < counts.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _SegmentedPill(
              label: '${counts[i]}',
              caption: counts[i] == _defaultQuestionCount
                  ? 'Default'
                  : 'questions',
              selected: _selectedQuestionCount == counts[i],
              onTap: () {
                setState(() => _selectedQuestionCount = counts[i]);
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTimerCard() {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _timerEnabled = !_timerEnabled),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5E1F5)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.timer_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Timed mode',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.initialSecondsPerQuestion} seconds per question',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _timerEnabled,
                activeThumbColor: AppColors.primary,
                onChanged: (value) {
                  setState(() => _timerEnabled = value);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    Navigator.pop(
      context,
      ChallengeConfig(
        mode: widget.mode,
        form: _selectedForm,
        topic: _isTopicChallenge ? _selectedTopic : null,
        questionCount: _selectedQuestionCount,
        timerEnabled: _timerEnabled,
        secondsPerQuestion: widget.initialSecondsPerQuestion,
      ),
    );
  }

  ({IconData icon, Color color}) _topicVisual(ChallengeTopic topic) {
    switch (topic) {
      case ChallengeTopic.meetAlgebra:
        return (
          icon: Icons.lightbulb_outline_rounded,
          color: const Color(0xFF7D75FF),
        );
      case ChallengeTopic.algebraicTerms:
        return (icon: Icons.functions_rounded, color: const Color(0xFF568FD4));
      case ChallengeTopic.algebraicExpressions:
        return (icon: Icons.calculate_outlined, color: const Color(0xFFCB814C));
      case ChallengeTopic.simplifyingExpressions:
        return (
          icon: Icons.auto_fix_high_rounded,
          color: const Color(0xFF55B88A),
        );
      case ChallengeTopic.linearEquations:
        return (icon: Icons.balance_rounded, color: const Color(0xFF9B70C9));
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w900,
        color: AppColors.primary,
      ),
    );
  }
}

class _SegmentedPill extends StatelessWidget {
  const _SegmentedPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.caption,
  });

  final String label;
  final String? caption;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 10,
              vertical: caption == null ? 12 : 10,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? AppColors.primary : const Color(0xFFE5E1F5),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: selected ? AppColors.white : AppColors.dark,
                  ),
                ),
                if (caption != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    caption!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.white.withValues(alpha: 0.85)
                          : Colors.black54,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
