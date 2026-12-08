import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import '../../models/adaptive_progress.dart';
import '../../models/challenge_models.dart';
import '../../models/exercise_progress.dart';
import '../../models/user_profile.dart';
import 'cloud_progress_repository.dart';

class SupabaseProgressRepository implements CloudProgressRepository {
  final supa.SupabaseClient? _client;

  SupabaseProgressRepository({supa.SupabaseClient? client}) : _client = client;

  supa.SupabaseClient? get _resolvedClient {
    if (_client != null) return _client;
    try {
      return supa.Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  supa.SupabaseClient _requireClient() {
    final client = _resolvedClient;
    if (client == null) {
      throw StateError('Supabase client is not initialized.');
    }
    return client;
  }

  SchoolForm _parseSchoolForm(dynamic raw) {
    if (raw is SchoolForm) return raw;
    if (raw is String) {
      for (final form in SchoolForm.values) {
        if (form.name == raw || form.label.toLowerCase() == raw.toLowerCase()) {
          return form;
        }
      }
      final parsedInt = int.tryParse(raw);
      if (parsedInt != null) {
        return _schoolFormFromNumber(parsedInt);
      }
    }
    if (raw is num) {
      return _schoolFormFromNumber(raw.toInt());
    }
    return SchoolForm.form1;
  }

  SchoolForm _schoolFormFromNumber(int number) {
    switch (number.clamp(1, 3)) {
      case 2:
        return SchoolForm.form2;
      case 3:
        return SchoolForm.form3;
      case 1:
      default:
        return SchoolForm.form1;
    }
  }

  int _schoolFormToNumber(SchoolForm form) {
    switch (form) {
      case SchoolForm.form1:
        return 1;
      case SchoolForm.form2:
        return 2;
      case SchoolForm.form3:
        return 3;
    }
  }

  @override
  Future<UserProfile?> fetchProfile(String userId) async {
    final client = _requireClient();
    final row = await client
        .from('profiles')
        .select()
        .eq('user_id', userId)
        .maybeSingle();

    if (row == null) return null;

    final timerSecondsRaw =
        (row['default_seconds_per_question'] as num?)?.toInt() ?? 45;
    final validTimerSeconds = [30, 45, 60].contains(timerSecondsRaw)
        ? timerSecondsRaw
        : 45;

    final goalRaw = (row['daily_goal'] as num?)?.toInt() ?? 10;
    final validGoal = goalRaw.clamp(5, 50);

    return UserProfile(
      displayName: (row['display_name'] as String?)?.trim().isNotEmpty == true
          ? (row['display_name'] as String).trim()
          : 'Student Learner',
      schoolForm: _parseSchoolForm(row['school_form']),
      avatarId: (row['avatar_id'] as String?) ?? 'student',
      dailyGoal: validGoal,
      preferences: AppPreferences(
        defaultTimerEnabled: (row['default_timer_enabled'] as bool?) ?? true,
        defaultSecondsPerQuestion: validTimerSeconds,
        largeTextEnabled: (row['large_text_enabled'] as bool?) ?? false,
      ),
    );
  }

  @override
  Future<void> upsertProfile(String userId, UserProfile profile) async {
    final client = _requireClient();
    await client.from('profiles').upsert({
      'user_id': userId,
      'display_name': profile.displayName,
      'school_form': _schoolFormToNumber(profile.schoolForm),
      'avatar_id': profile.avatarId,
      'daily_goal': profile.dailyGoal,
      'default_timer_enabled': profile.preferences.defaultTimerEnabled,
      'default_seconds_per_question':
          profile.preferences.defaultSecondsPerQuestion,
      'large_text_enabled': profile.preferences.largeTextEnabled,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');
  }

  @override
  Future<List<ExerciseProgress>> fetchExerciseProgress(String userId) async {
    final client = _requireClient();
    final rows = await client
        .from('exercise_progress')
        .select()
        .eq('user_id', userId);

    final result = <ExerciseProgress>[];
    for (final raw in rows) {
      final map = Map<String, dynamic>.from(raw as Map);
      final exerciseId = map['exercise_id'] as String?;
      if (exerciseId == null || exerciseId.isEmpty) continue;

      result.add(
        ExerciseProgress(
          exerciseId: exerciseId,
          latestScore: (map['latest_score'] as num?)?.toInt() ?? 0,
          bestScore: (map['best_score'] as num?)?.toInt() ?? 0,
          totalQuestions: (map['total_questions'] as num?)?.toInt() ?? 0,
          attempts: (map['attempts'] as num?)?.toInt() ?? 1,
          lastCompleted: DateTime.tryParse(
                (map['last_completed'] as String?) ?? '',
              ) ??
              DateTime.now().toUtc(),
        ),
      );
    }
    return result;
  }

  @override
  Future<void> upsertExerciseProgress(
    String userId,
    List<ExerciseProgress> items,
  ) async {
    if (items.isEmpty) return;
    final client = _requireClient();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final payload = items
        .map(
          (item) => {
            'user_id': userId,
            'exercise_id': item.exerciseId,
            'latest_score': item.latestScore,
            'best_score': item.bestScore,
            'total_questions': item.totalQuestions,
            'attempts': item.attempts,
            'last_completed': item.lastCompleted.toUtc().toIso8601String(),
            'updated_at': nowIso,
          },
        )
        .toList();

    await client
        .from('exercise_progress')
        .upsert(payload, onConflict: 'user_id,exercise_id');
  }

  @override
  Future<List<AdaptiveProgress>> fetchAdaptiveProgress(String userId) async {
    final client = _requireClient();
    final rows = await client
        .from('adaptive_progress')
        .select()
        .eq('user_id', userId);

    final result = <AdaptiveProgress>[];
    for (final raw in rows) {
      final map = Map<String, dynamic>.from(raw as Map);
      final topicId = map['topic_id'] as String?;
      if (topicId == null || topicId.isEmpty) continue;

      result.add(
        AdaptiveProgress(
          topicId: topicId,
          difficultyLevel: ((map['difficulty_level'] as num?)?.toInt() ?? 1)
              .clamp(1, 3),
          correctStreak: (map['correct_streak'] as num?)?.toInt() ?? 0,
          incorrectStreak: (map['incorrect_streak'] as num?)?.toInt() ?? 0,
          totalCorrect: (map['total_correct'] as num?)?.toInt() ?? 0,
          totalAnswered: (map['total_answered'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return result;
  }

  @override
  Future<void> upsertAdaptiveProgress(
    String userId,
    List<AdaptiveProgress> items,
  ) async {
    if (items.isEmpty) return;
    final client = _requireClient();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final payload = items
        .map(
          (item) => {
            'user_id': userId,
            'topic_id': item.topicId,
            'difficulty_level': item.difficultyLevel.clamp(1, 3),
            'correct_streak': item.correctStreak,
            'incorrect_streak': item.incorrectStreak,
            'total_correct': item.totalCorrect,
            'total_answered': item.totalAnswered,
            'updated_at': nowIso,
          },
        )
        .toList();

    await client
        .from('adaptive_progress')
        .upsert(payload, onConflict: 'user_id,topic_id');
  }
}