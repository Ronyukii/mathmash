import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import '../../models/adaptive_progress.dart';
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

  @override
  bool get isAvailable => _resolvedClient != null;

  @override
  Future<CloudUserProgress?> fetchUserProgress(String userId) async {
    final client = _resolvedClient;
    if (client == null) return null;

    final row = await client
        .from('user_progress')
        .select()
        .eq('user_id', userId)
        .maybeSingle();

    if (row == null) return null;

    final map = Map<String, dynamic>.from(row as Map);

    final rawDisplayName = (map['display_name'] as String?)?.trim();
    final rawEmail = (map['email'] as String?)?.trim();

    UserProfile parsedProfile = const UserProfile();
    final rawProfile = map['profile'];
    if (rawProfile is Map) {
      parsedProfile = UserProfile.fromJson(
        Map<String, dynamic>.from(rawProfile),
      );
    }

    final resolvedDisplayName = (rawDisplayName != null &&
            rawDisplayName.isNotEmpty)
        ? rawDisplayName
        : (!parsedProfile.isDefaultName ? parsedProfile.displayName : 'Student Learner');

    if (parsedProfile.isDefaultName && resolvedDisplayName != 'Student Learner') {
      parsedProfile = parsedProfile.copyWith(displayName: resolvedDisplayName);
    }

    final parsedExercises = <String, ExerciseProgress>{};
    final rawExercises = map['exercise_progress'];
    if (rawExercises is Map) {
      for (final entry in rawExercises.entries) {
        if (entry.value is Map) {
          try {
            final item = ExerciseProgress.fromJson(
              Map<String, dynamic>.from(entry.value as Map),
            );
            parsedExercises[item.exerciseId] = item;
          } catch (_) {
            // Skip malformed exercise progress entry.
          }
        }
      }
    }

    final parsedAdaptive = <String, AdaptiveProgress>{};
    final rawAdaptive = map['adaptive_progress'];
    if (rawAdaptive is Map) {
      for (final entry in rawAdaptive.entries) {
        if (entry.value is Map) {
          try {
            final item = AdaptiveProgress.fromJson(
              Map<String, dynamic>.from(entry.value as Map),
            );
            parsedAdaptive[item.topicId] = item;
          } catch (_) {
            // Skip malformed adaptive progress entry.
          }
        }
      }
    }

    final rawChallenges = map['challenge_sessions'];
    final parsedChallenges = rawChallenges is Map
        ? Map<String, dynamic>.from(rawChallenges)
        : <String, dynamic>{};

    final updatedAt =
        DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
            DateTime.now().toUtc();

    return CloudUserProgress(
      userId: userId,
      displayName: resolvedDisplayName,
      email: rawEmail?.isNotEmpty == true ? rawEmail : null,
      profile: parsedProfile,
      exerciseProgress: parsedExercises,
      adaptiveProgress: parsedAdaptive,
      challengeSessions: parsedChallenges,
      updatedAt: updatedAt,
    );
  }

  @override
  Future<void> upsertUserProgress(CloudUserProgress progress) async {
    final client = _resolvedClient;
    if (client == null) return;

    await client.from('user_progress').upsert({
      'user_id': progress.userId,
      'display_name': progress.displayName,
      'email': progress.email,
      'profile': progress.profile.toJson(),
      'exercise_progress': {
        for (final entry in progress.exerciseProgress.entries)
          entry.key: entry.value.toJson(),
      },
      'adaptive_progress': {
        for (final entry in progress.adaptiveProgress.entries)
          entry.key: entry.value.toJson(),
      },
      'challenge_sessions': progress.challengeSessions,
      'updated_at': progress.updatedAt.toUtc().toIso8601String(),
    }, onConflict: 'user_id');
  }
}
