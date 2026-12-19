import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/adaptive_progress.dart';
import 'storage_scope.dart';
import 'sync/sync_coordinator.dart';

class AdaptiveLearningService {
  static const String _storageKey = 'mathmash_adaptive_progress';

  static String get _activeStorageKey => StorageScope.key(_storageKey);

  static const int minimumLevel = 1;
  static const int maximumLevel = 3;

  static const int correctAnswersToIncrease = 3;
  static const int incorrectAnswersToDecrease = 2;

  static Completer<void>? _activeWriteLock;

  static Future<T> _enqueueWrite<T>(Future<T> Function() action) async {
    while (_activeWriteLock != null) {
      await _activeWriteLock!.future;
    }
    final lock = Completer<void>();
    _activeWriteLock = lock;
    try {
      return await action();
    } finally {
      if (identical(_activeWriteLock, lock)) {
        _activeWriteLock = null;
      }
      lock.complete();
    }
  }

  static Future<Map<String, AdaptiveProgress>> getAllProgress() async {
    final preferences = await SharedPreferences.getInstance();
    String? savedData = preferences.getString(_activeStorageKey);
    if ((savedData == null || savedData.isEmpty) && StorageScope.isGuest) {
      savedData = preferences.getString(_storageKey);
    }

    if (savedData == null || savedData.isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(savedData) as Map<String, dynamic>;

      return decoded.map((key, value) {
        return MapEntry(
          key,
          AdaptiveProgress.fromJson(
            Map<String, dynamic>.from(value as Map),
          ),
        );
      });
    } catch (_) {
      return {};
    }
  }

  static Future<AdaptiveProgress> getProgress(String topicId) async {
    final allProgress = await getAllProgress();

    return allProgress[topicId] ?? AdaptiveProgress(topicId: topicId);
  }

  static Future<int> getDifficultyLevel(String topicId) async {
    final progress = await getProgress(topicId);
    return progress.difficultyLevel;
  }

  static Future<AdaptiveProgress> recordAnswer({
    required String topicId,
    required bool isCorrect,
    required bool usedHint,
  }) {
    return _enqueueWrite(() async {
      final preferences = await SharedPreferences.getInstance();
      final allProgress = await getAllProgress();

      final previous =
          allProgress[topicId] ?? AdaptiveProgress(topicId: topicId);

      int level = previous.difficultyLevel;
      int correctStreak = previous.correctStreak;
      int incorrectStreak = previous.incorrectStreak;

      if (isCorrect) {
        correctStreak++;
        incorrectStreak = 0;

        // Hinted answers count towards accuracy but do not
        // increase the difficulty streak.
        if (usedHint) {
          correctStreak = 0;
        } else if (correctStreak >= correctAnswersToIncrease) {
          level = (level + 1)
              .clamp(
                minimumLevel,
                maximumLevel,
              )
              .toInt();
          correctStreak = 0;
        }
      } else {
        incorrectStreak++;
        correctStreak = 0;

        if (incorrectStreak >= incorrectAnswersToDecrease) {
          level = (level - 1)
              .clamp(
                minimumLevel,
                maximumLevel,
              )
              .toInt();
          incorrectStreak = 0;
        }
      }

      final updated = AdaptiveProgress(
        topicId: topicId,
        difficultyLevel: level,
        correctStreak: correctStreak,
        incorrectStreak: incorrectStreak,
        totalCorrect: previous.totalCorrect + (isCorrect ? 1 : 0),
        totalAnswered: previous.totalAnswered + 1,
      );

      allProgress[topicId] = updated;

      final encoded = jsonEncode(
        allProgress.map(
          (key, value) => MapEntry(key, value.toJson()),
        ),
      );

      await preferences.setString(_activeStorageKey, encoded);

      if (!StorageScope.isGuest) {
        unawaited(SyncCoordinator.instance.syncCurrentUserProgress());
      }

      return updated;
    });
  }

  static Future<void> replaceAllForCurrentScope(
    Map<String, AdaptiveProgress> allProgress,
  ) {
    return _enqueueWrite(() async {
      final preferences = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        allProgress.map(
          (key, value) => MapEntry(key, value.toJson()),
        ),
      );
      await preferences.setString(_activeStorageKey, encoded);
    });
  }

  static Future<void> resetTopic(String topicId) {
    return _enqueueWrite(() async {
      final preferences = await SharedPreferences.getInstance();
      final allProgress = await getAllProgress();

      allProgress.remove(topicId);

      final encoded = jsonEncode(
        allProgress.map(
          (key, value) => MapEntry(key, value.toJson()),
        ),
      );

      await preferences.setString(_activeStorageKey, encoded);

      if (!StorageScope.isGuest) {
        unawaited(SyncCoordinator.instance.syncCurrentUserProgress());
      }
    });
  }

  static Future<void> clearAll({bool syncToCloud = true}) {
    return _enqueueWrite(() async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_activeStorageKey);
      if (StorageScope.isGuest) {
        await preferences.remove(_storageKey);
      } else if (syncToCloud) {
        unawaited(SyncCoordinator.instance.syncCurrentUserProgress());
      }
    });
  }
}
