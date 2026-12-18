import '../../models/adaptive_progress.dart';
import '../../models/exercise_progress.dart';
import '../../models/user_profile.dart';

class CloudUserProgress {
  final String userId;
  final String displayName;
  final String? email;
  final UserProfile profile;
  final Map<String, ExerciseProgress> exerciseProgress;
  final Map<String, AdaptiveProgress> adaptiveProgress;
  final Map<String, dynamic> challengeSessions;
  final DateTime updatedAt;

  const CloudUserProgress({
    required this.userId,
    required this.displayName,
    this.email,
    required this.profile,
    required this.exerciseProgress,
    required this.adaptiveProgress,
    required this.challengeSessions,
    required this.updatedAt,
  });

  factory CloudUserProgress.freshDefault({
    required String userId,
    required String displayName,
    String? email,
  }) {
    final cleanName = displayName.trim().isNotEmpty
        ? displayName.trim()
        : 'Student Learner';
    return CloudUserProgress(
      userId: userId,
      displayName: cleanName,
      email: email,
      profile: UserProfile(displayName: cleanName),
      exerciseProgress: const <String, ExerciseProgress>{},
      adaptiveProgress: const <String, AdaptiveProgress>{},
      challengeSessions: const <String, dynamic>{},
      updatedAt: DateTime.now().toUtc(),
    );
  }
}

abstract class CloudProgressRepository {
  bool get isAvailable;
  Future<CloudUserProgress?> fetchUserProgress(String userId);
  Future<void> upsertUserProgress(CloudUserProgress progress);
}
