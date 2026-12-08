import '../../models/adaptive_progress.dart';
import '../../models/exercise_progress.dart';
import '../../models/user_profile.dart';

abstract class CloudProgressRepository {
  Future<UserProfile?> fetchProfile(String userId);
  Future<void> upsertProfile(String userId, UserProfile profile);

  Future<List<ExerciseProgress>> fetchExerciseProgress(String userId);
  Future<void> upsertExerciseProgress(
    String userId,
    List<ExerciseProgress> items,
  );

  Future<List<AdaptiveProgress>> fetchAdaptiveProgress(String userId);
  Future<void> upsertAdaptiveProgress(
    String userId,
    List<AdaptiveProgress> items,
  );
}