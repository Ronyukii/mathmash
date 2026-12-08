import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'challenge_models.dart';

class AvatarPreset {
  final String id;
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  const AvatarPreset({
    required this.id,
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  static const List<AvatarPreset> presets = [
    AvatarPreset(
      id: 'student',
      label: 'Learner',
      icon: Icons.person_rounded,
      backgroundColor: AppColors.peach,
      iconColor: AppColors.primary,
    ),
    AvatarPreset(
      id: 'bulb',
      label: 'Spark',
      icon: Icons.lightbulb_rounded,
      backgroundColor: Color(0xFFFFF0C2),
      iconColor: Color(0xFF8C5A00),
    ),
    AvatarPreset(
      id: 'rocket',
      label: 'Rocket',
      icon: Icons.rocket_launch_rounded,
      backgroundColor: Color(0xFFE4EEFF),
      iconColor: AppColors.primary,
    ),
    AvatarPreset(
      id: 'solver',
      label: 'Solver',
      icon: Icons.calculate_rounded,
      backgroundColor: Color(0xFFEAE8FF),
      iconColor: AppColors.purple,
    ),
    AvatarPreset(
      id: 'star',
      label: 'Star',
      icon: Icons.auto_awesome_rounded,
      backgroundColor: Color(0xFFE0F7EC),
      iconColor: Color(0xFF1E7A50),
    ),
    AvatarPreset(
      id: 'flash',
      label: 'Flash',
      icon: Icons.bolt_rounded,
      backgroundColor: Color(0xFFFFEBDD),
      iconColor: Color(0xFFB85E24),
    ),
  ];

  static AvatarPreset byId(String id) {
    for (final preset in presets) {
      if (preset.id == id) return preset;
    }
    return presets.first;
  }
}

class LearnerRank {
  final int level;
  final String title;
  final String subtitle;
  final int minActivities;
  final int? nextThreshold;

  const LearnerRank({
    required this.level,
    required this.title,
    required this.subtitle,
    required this.minActivities,
    required this.nextThreshold,
  });

  double progressFor(int totalActivities) {
    final next = nextThreshold;
    if (next == null) return 1.0;
    final span = next - minActivities;
    if (span <= 0) return 1.0;
    return ((totalActivities - minActivities) / span).clamp(0.0, 1.0);
  }

  static LearnerRank fromActivityCount(int totalActivities) {
    if (totalActivities >= 10) {
      return const LearnerRank(
        level: 5,
        title: 'MathMash Master',
        subtitle: 'Top algebra adventurer!',
        minActivities: 10,
        nextThreshold: null,
      );
    }
    if (totalActivities >= 6) {
      return const LearnerRank(
        level: 4,
        title: 'Equation Pro',
        subtitle: 'Balancing equations with confidence',
        minActivities: 6,
        nextThreshold: 10,
      );
    }
    if (totalActivities >= 3) {
      return const LearnerRank(
        level: 3,
        title: 'Term Tamer',
        subtitle: 'Building real algebra momentum',
        minActivities: 3,
        nextThreshold: 6,
      );
    }
    if (totalActivities >= 1) {
      return const LearnerRank(
        level: 2,
        title: 'Variable Scout',
        subtitle: 'Off to a great start!',
        minActivities: 1,
        nextThreshold: 3,
      );
    }
    return const LearnerRank(
      level: 1,
      title: 'Algebra Explorer',
      subtitle: 'Complete an exercise or challenge to level up',
      minActivities: 0,
      nextThreshold: 1,
    );
  }
}

class LearnerBadge {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final bool unlocked;

  const LearnerBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.unlocked,
  });

  static List<LearnerBadge> evaluate({
    required int exercisesCompleted,
    required int challengesCompleted,
    required int bestStreak,
    required double averageAccuracyPercent,
    required int highestAdaptiveLevel,
  }) {
    final totalActivities = exercisesCompleted + challengesCompleted;

    return [
      LearnerBadge(
        id: 'first_step',
        title: 'First Step',
        description: 'Complete your first exercise or challenge',
        icon: Icons.flag_rounded,
        color: AppColors.secondary,
        unlocked: totalActivities >= 1,
      ),
      LearnerBadge(
        id: 'challenger',
        title: 'Challenger',
        description: 'Finish a MathMash challenge session',
        icon: Icons.bolt_rounded,
        color: const Color(0xFFCB814C),
        unlocked: challengesCompleted >= 1,
      ),
      LearnerBadge(
        id: 'hot_streak',
        title: 'Hot Streak',
        description: 'Reach a streak of 3 correct answers',
        icon: Icons.local_fire_department_rounded,
        color: const Color(0xFFE57373),
        unlocked: bestStreak >= 3,
      ),
      LearnerBadge(
        id: 'sharp_mind',
        title: 'Sharp Mind',
        description: 'Score 80%+ average accuracy in exercises',
        icon: Icons.track_changes_rounded,
        color: AppColors.success,
        unlocked: exercisesCompleted >= 1 && averageAccuracyPercent >= 80,
      ),
      LearnerBadge(
        id: 'level_up',
        title: 'Level Up',
        description: 'Reach adaptive difficulty Level 2 or higher',
        icon: Icons.trending_up_rounded,
        color: AppColors.blue,
        unlocked: highestAdaptiveLevel >= 2,
      ),
      LearnerBadge(
        id: 'math_regular',
        title: 'Math Regular',
        description: 'Complete 5 exercises or challenges',
        icon: Icons.workspace_premium_rounded,
        color: AppColors.purple,
        unlocked: totalActivities >= 5,
      ),
    ];
  }
}

class AppPreferences {
  static const List<int> timerDurationOptions = [30, 45, 60];

  final bool defaultTimerEnabled;
  final int defaultSecondsPerQuestion;
  final bool largeTextEnabled;

  const AppPreferences({
    this.defaultTimerEnabled = false,
    this.defaultSecondsPerQuestion = 45,
    this.largeTextEnabled = false,
  });

  AppPreferences copyWith({
    bool? defaultTimerEnabled,
    int? defaultSecondsPerQuestion,
    bool? largeTextEnabled,
  }) {
    return AppPreferences(
      defaultTimerEnabled: defaultTimerEnabled ?? this.defaultTimerEnabled,
      defaultSecondsPerQuestion:
          defaultSecondsPerQuestion ?? this.defaultSecondsPerQuestion,
      largeTextEnabled: largeTextEnabled ?? this.largeTextEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'defaultTimerEnabled': defaultTimerEnabled,
      'defaultSecondsPerQuestion': defaultSecondsPerQuestion,
      'largeTextEnabled': largeTextEnabled,
    };
  }

  factory AppPreferences.fromJson(Map<String, dynamic> json) {
    final seconds = json['defaultSecondsPerQuestion'] as int? ?? 45;
    final safeSeconds =
        timerDurationOptions.contains(seconds) ? seconds : 45;

    return AppPreferences(
      defaultTimerEnabled: json['defaultTimerEnabled'] as bool? ?? false,
      defaultSecondsPerQuestion: safeSeconds,
      largeTextEnabled: json['largeTextEnabled'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppPreferences &&
        other.defaultTimerEnabled == defaultTimerEnabled &&
        other.defaultSecondsPerQuestion == defaultSecondsPerQuestion &&
        other.largeTextEnabled == largeTextEnabled;
  }

  @override
  int get hashCode => Object.hash(
        defaultTimerEnabled,
        defaultSecondsPerQuestion,
        largeTextEnabled,
      );
}

class UserProfile {
  static const String defaultDisplayName = 'Guest Learner';
  static const int defaultDailyGoal = 10;
  static const List<int> dailyGoalOptions = [5, 10, 15, 20];

  final String displayName;
  final SchoolForm schoolForm;
  final String avatarId;
  final int dailyGoal;
  final AppPreferences preferences;

  const UserProfile({
    this.displayName = defaultDisplayName,
    this.schoolForm = SchoolForm.form1,
    this.avatarId = 'student',
    this.dailyGoal = defaultDailyGoal,
    this.preferences = const AppPreferences(),
  });

  bool get isDefaultName {
    final trimmed = displayName.trim();
    return trimmed.isEmpty || trimmed == defaultDisplayName;
  }

  String get greetingName {
    return isDefaultName ? 'LEARNER' : displayName.trim().toUpperCase();
  }

  AvatarPreset get avatar => AvatarPreset.byId(avatarId);

  UserProfile copyWith({
    String? displayName,
    SchoolForm? schoolForm,
    String? avatarId,
    int? dailyGoal,
    AppPreferences? preferences,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      schoolForm: schoolForm ?? this.schoolForm,
      avatarId: avatarId ?? this.avatarId,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      preferences: preferences ?? this.preferences,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'displayName': displayName,
      'schoolForm': schoolForm.number,
      'avatarId': avatarId,
      'dailyGoal': dailyGoal,
      'preferences': preferences.toJson(),
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawName = (json['displayName'] as String?)?.trim();
    final displayName =
        (rawName == null || rawName.isEmpty) ? defaultDisplayName : rawName;

    final formNumber = json['schoolForm'] as int? ?? 1;
    final schoolForm = _formFromNumber(formNumber);

    final rawAvatarId = json['avatarId'] as String? ?? 'student';
    final avatarId = AvatarPreset.byId(rawAvatarId).id;

    final rawGoal = json['dailyGoal'] as int? ?? defaultDailyGoal;
    final dailyGoal = rawGoal.clamp(5, 50);

    final rawPrefs = json['preferences'];
    final preferences = rawPrefs is Map
        ? AppPreferences.fromJson(Map<String, dynamic>.from(rawPrefs))
        : const AppPreferences();

    return UserProfile(
      displayName: displayName,
      schoolForm: schoolForm,
      avatarId: avatarId,
      dailyGoal: dailyGoal,
      preferences: preferences,
    );
  }

  static SchoolForm _formFromNumber(int number) {
    switch (number) {
      case 2:
        return SchoolForm.form2;
      case 3:
        return SchoolForm.form3;
      default:
        return SchoolForm.form1;
    }
  }

  @override
  bool operator ==(Object other) {
    return other is UserProfile &&
        other.displayName == displayName &&
        other.schoolForm == schoolForm &&
        other.avatarId == avatarId &&
        other.dailyGoal == dailyGoal &&
        other.preferences == preferences;
  }

  @override
  int get hashCode => Object.hash(
        displayName,
        schoolForm,
        avatarId,
        dailyGoal,
        preferences,
      );
}
