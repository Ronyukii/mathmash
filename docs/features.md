# Features

This document walks through all implemented features and screen flows in MathMash, followed by known limitations and in-progress items.

For technical details on models, storage keys, and backend sync, see [Architecture](architecture.md). For tests and contributor workflows, see [Testing & Contributing](testing-and-contributing.md).

## Welcome & Authentication

- **Session-aware launch (`MathMashApp`)**: Opens directly to `HomeScreen` (`AppRoutes.home`) when `AuthStore.instance.isAuthenticated` is `true`, or `WelcomeScreen` (`AppRoutes.welcome`) otherwise.
- **`WelcomeScreen`** (`lib/screens/auth/welcome_screen.dart`): Displays the `IRSS TEAM` / `MATH MASH` branding with `LightbulbIllustration` on `MathMashBackground`. Offers:
  - **Sign In** → navigates to `SignInScreen` (`AppRoutes.signIn`).
  - **Don’t have an account? Sign Up** → navigates to `SignUpScreen` (`AppRoutes.signUp`).
  - **Continue as Guest** → clears the navigation stack and opens `HomeScreen` (`AppRoutes.home`) in offline Guest Mode (`guest_*` storage scope).
- **`SignInScreen`** (`lib/screens/auth/sign_in_screen.dart`): Email/password form with validation and password visibility toggle. Calls `AuthStore.instance.signIn(...)`, which switches to `user_<uid>_*` storage, hydrates account data from Supabase (automatically moving local Guest progress if the cloud account is empty), and routes to `HomeScreen`, or shows a `SnackBar` with `AuthStore.instance.lastError`.
- **`SignUpScreen`** (`lib/screens/auth/sign_up_screen.dart`): Display name, email, and password (`>= 8` characters) form. Calls `AuthStore.instance.signUp(...)`, migrates local Guest progress into the new account and cloud on success, and routes to `HomeScreen`.
- **Sign Out vs. Log Off** (`ProfileTab`):
  - When signed in, **Sign Out / Switch Account** prompts for confirmation, calls `AuthStore.instance.signOut()` (switching `StorageScope` back to Guest), and routes to `WelcomeScreen`.
  - In Guest Mode, **Log Off** prompts for confirmation and returns to `WelcomeScreen` while keeping Guest progress saved locally on the device.

## Home Shell & Dashboard

`HomeScreen` (`lib/screens/home/home_screen.dart`) provides a shared `AppBar` (dynamic tab title + placeholder Notifications button) and an `IndexedStack` backed by a 5-tab `NavigationBar`:

1. **Home** (`_DashboardTab`): Greeting hero card (`HELLO, ${profile.greetingName}!` and active `SchoolForm`), live `ProgressSummaryCard` (completed exercise count and average accuracy from `ProgressService`), 3 snapshot cards (`Lessons`, `Stars`, `Day streak`), a `Start with algebra` card, and quick-navigation tiles for Learn, Challenge, and Progress.
2. **Learn** (`LearningMapScreen`): Topic map and entry point for intro lesson and exercises.
3. **Challenge** (`ChallengesTab`): Form-scoped challenge modes and session launcher.
4. **Progress** (`ProgressTab`): Analytics dashboard across exercises, adaptive practice, and challenges.
5. **Profile** (`ProfileTab`): Rank, badges, profile editor, settings, and account actions.

## Learning Map, Lessons & Exercises

- **`LearningMapScreen`** (`lib/screens/learning/learning_map_screen.dart`): Displays the 5 algebra topics (`meet_algebra`, `algebraic_terms`, `algebraic_expressions`, `simplifying_expressions`, `linear_equations`). Tapping a topic opens a bottom sheet with:
  - **Explore Topic**: Launches `ExerciseScreen` (currently passing `algebraBasicsQuestions` for every topic).
  - **Start Intro Lesson** (shown for `meet_algebra` only): Launches `AlgebraIntroScreen`.
- **`AlgebraIntroScreen`** (`lib/screens/lessons/algebra_intro_screen.dart`): Presents 4 static learning sections, a 5-question inline knowledge check quiz, and a completion summary screen.
- **`ExerciseScreen`** (`lib/screens/exercises/exercise_screen.dart`): Loads the topic's persisted difficulty level via `AdaptiveLearningService.getDifficultyLevel`, records each answer via `AdaptiveLearningService.recordAnswer`, supports hints and explanations, and saves completion via `ProgressService.saveExerciseResult`.

## Challenges & Adaptive Engine

### Challenge Screens (`lib/screens/challenges/`)

- **`ChallengesTab`** (`challenges_tab.dart`):
  - `SchoolForm` segmented selector (`Form 1`, `Form 2`, `Form 3`), synced with `ProfileStore` updates.
  - Summary bar (shown after at least 1 completed session) displaying total sessions and best streak.
  - Three mode cards showing best score/accuracy tags once played:
    - **Quick practice**: Launches `ChallengeSessionScreen` immediately (`5` questions, adaptive, timer off). Uses `AdaptiveQuestionGenerator` when no custom `questionBank` is injected.
    - **Topic challenge**: Opens `ChallengeSetupSheet` (default `15` questions, options `5`/`10`/`15`), then launches `ChallengeSessionScreen`.
    - **Mixed challenge**: Opens `ChallengeSetupSheet` (default `20` questions, options `10`/`15`/`20`), then launches `ChallengeSessionScreen`.
- **`ChallengeSetupSheet`** (`challenge_setup_sheet.dart`): Modal bottom sheet configuring `SchoolForm`, topic (for Topic challenge, showing per-topic best badges), question count, and timer toggle (seeded from `AppPreferences.defaultTimerEnabled` and `defaultSecondsPerQuestion`).
- **`ChallengeSessionScreen`** (`challenge_session_screen.dart`): Runs the active session with optional per-question countdown timer (pauses while the Leave confirmation dialog is open), hint toggle, explanations, adaptive level-up/down banners in Quick Practice, and persists each answer to `AdaptiveLearningService.recordAnswer`.
- **`ChallengeResultView`** (`challenge_result_view.dart`): Displays accuracy hero card (with encouraging tier message), score / best streak / time taken cards, adaptive final level (Quick Practice), breakdown card, **Try Again** (restarts without double-recording the previous run), and **Back to Challenges**.

### Challenge Engine (`lib/services/challenge_engine.dart`)

- **`ChallengeEngine.buildSessionQuestions(...)`**:
  - `topicChallenge`: Filters by `form` and `topic`, linearly scales difficulty `1 → 2 → 3` (with nearest-bucket fallback and recycling if `count` exceeds pool size).
  - `mixedChallenge`: Balances picks across all 5 topics and difficulties `1..3`, then shuffles.
  - `quickPractice`: Follows target difficulty sequence `[1, 1, 2, 2, 3]` across shuffled topics.
- **`ChallengeEngine.pickNextAdaptiveQuestion(...)`**: Picks the next unused question matching `form`, `topic`, and `targetDifficulty` (with nearest-difficulty fallback) from `bank` by default (`useGenerator: false`). When `useGenerator: true`, delegates to `AdaptiveQuestionGenerator`.

### Adaptive Rules: `AdaptiveTracker` vs `AdaptiveLearningService`

MathMash maintains two adaptive trackers with intentionally different level-up thresholds:

| Rule | `AdaptiveTracker` (In-Session Quick Practice) | `AdaptiveLearningService` (Persisted Per-Topic) |
| --- | --- | --- |
| Level range | `1..3` | `1..3` |
| Unhinted correct streak to level up | **2** (`correctStreakToLevelUp = 2`) | **3** (`correctAnswersToIncrease = 3`) |
| Wrong streak to level down | **2** (`wrongStreakToLevelDown = 2`) | **2** (`incorrectAnswersToDecrease = 2`) |
| Correct answer with hint | Keeps `currentStreak`, resets `_consecutiveCorrectNoHint` to `0`, does not level up | Counts toward accuracy, resets `correctStreak` to `0`, does not level up |
| Storage | In-memory for the session | `SharedPreferences` (`StorageScope`-prefixed `mathmash_adaptive_progress`; synced to Supabase when signed in) |

### Procedural Question Generator (`lib/services/adaptive_question_generator.dart`)

`AdaptiveQuestionGenerator` generates 4-option MCQs across all 5 `ChallengeTopic` values for levels `1..3` (clamped), building distractors from common algebra mistakes:

| Topic | Template | Level 1–3 Scaling |
| --- | --- | --- |
| `meetAlgebra` | `If x = [xVal], find the value of x + [offset].` | L1 small positives → L2 larger positives → L3 signed non-zero integers |
| `algebraicTerms` | `Identify the coefficient of x in the expression [coeff]x + [constant].` | L1 `coeff` 2..6 → L2 `coeff` 6..15 → L3 negative `coeff` (`-14..-2`) |
| `algebraicExpressions` | `Evaluate [a]x + [b]y when x = [xVal] and y = [yVal].` | L1 small positives → L2 medium positives → L3 signed coefficients/values |
| `simplifyingExpressions` | `Simplify: [a]x + [b]x + [c]` | L1/L2 positive terms → L3 signed terms (guards against `a + b == 0`) |
| `linearEquations` | `Solve for x: [a]x + [b] = [c]` | Reverse-computes `c = a * xSolution + b` for a guaranteed clean integer `x` |

## Progress Analytics

`ProgressTab` (`lib/screens/progress/progress_tab.dart`) supports pull-to-refresh and reacts to `ChallengeSessionStore`, `ProfileStore`, and `refreshTick`:

- **Header card**: Active `SchoolForm` label and count of active topics out of 5.
- **2×2 Summary grid**: `Exercise Sets` (completed sets), `Answer Accuracy` (overall adaptive accuracy), `Challenges Done` (total completed & saved runs), and `Best Streak`.
- **Recommended Next Steps**: Up to 2 dynamic tips (starter prompts when empty, weakest topic under 75% combined accuracy, topics at a 2-answer streak one away from leveling up, or unstarted topics).
- **Algebra Topic Mastery**: Card per topic showing current level (`Lv 1..3`), progress bar, combined accuracy (adaptive + challenge best, falling back to matching exercise accuracy), answered count, streak, and challenge best score if played.
- **Recent Challenge Sessions**: Lists up to the 5 most recent runs from `ChallengeSessionStore.history`.

## Profile, Gamification & Settings

### Profile (`lib/screens/profile/profile_tab.dart`)

- **Hero card**: Avatar (`AvatarPreset`), display name (and email when signed in), active `SchoolForm` pill, reactive status pill (**`Cloud Synced`** when authenticated vs. **`Local Profile`** in Guest Mode), edit button, and `LearnerRank` progress bar.
- **Stats & goal strip**: Completed exercises, challenges, best streak, daily goal, accuracy, and highest adaptive level.
- **Achievements grid**: 2-column grid of the 6 `LearnerBadge` items (tap for details in a `SnackBar`).
- **Account & Preferences tiles**:
  - `Edit profile`, `Settings`, `How MathMash works` (bottom sheet), and `About MathMash` (`showAboutDialog`, version `1.0.0`).
  - **When signed in**: **`Sync Progress Now`** (triggers `SyncCoordinator.syncCurrentUserProgress(includeLocalGuestData: true)` to merge local Guest progress into the account and upload to Supabase) and **`Sign Out / Switch Account`** button.
  - **When in Guest Mode**: **`Sign In / Create Account`** tile (opens `WelcomeScreen`), a prominent **`Sign In`** button (opens `SignInScreen` directly without logging off first), and **`Log Off`** button.

### Learner Ranks (`LearnerRank` in `lib/models/user_profile.dart`)

| Level | Title | Activity Threshold (`exercises + challenges`) |
| --- | --- | --- |
| 1 | `Algebra Explorer` | `0` |
| 2 | `Variable Scout` | `1` |
| 3 | `Term Tamer` | `3` |
| 4 | `Equation Pro` | `6` |
| 5 | `MathMash Master` | `10` |

### Learner Badges (`LearnerBadge.evaluate` in `lib/models/user_profile.dart`)

| Badge ID | Title | Unlock Condition |
| --- | --- | --- |
| `first_step` | `First Step` | `exercisesCompleted + challengesCompleted >= 1` |
| `challenger` | `Challenger` | `challengesCompleted >= 1` |
| `hot_streak` | `Hot Streak` | `bestStreak >= 3` |
| `sharp_mind` | `Sharp Mind` | `exercisesCompleted >= 1 && averageAccuracyPercent >= 80` |
| `level_up` | `Level Up` | `highestAdaptiveLevel >= 2` |
| `math_regular` | `Math Regular` | `exercisesCompleted + challengesCompleted >= 5` |

### Edit Profile & Settings

- **`EditProfileSheet`** (`lib/screens/profile/edit_profile_sheet.dart`): Edit display name, choose among 6 `AvatarPreset` options, switch `SchoolForm`, and set daily goal (`UserProfile.dailyGoalOptions`: `5`, `10`, `15`, `20`).
- **`SettingsScreen`** (`lib/screens/profile/settings_screen.dart`): Configure default `SchoolForm`, daily goal, default challenge timer toggle and duration (`30`, `45`, `60` seconds), **`Larger text`** accessibility switch (applies `1.15x` `TextScaler` globally via `MathMashApp`), **Reset learning progress**, and **Reset profile to default**.

## Known Limitations & In-Progress Items

- **Hardcoded dashboard & learning map counters**: On `_DashboardTab`, the `Lessons`, `Stars`, and `Day streak` cards are hardcoded to `'0'`. On `LearningMapScreen`, the `Overall progress` bar is hardcoded to `0 / 5 topics` (`value: 0`).
- **Shared exercise set across topics**: `LearningMapScreen` passes `algebraBasicsQuestions` to `ExerciseScreen` for all 5 topics instead of topic-specific exercise lists.
- **Intro lesson quiz not persisted**: `AlgebraIntroScreen` displays a completion summary for its 5-question check, but does not save results to `ProgressService`.
- **Placeholder notifications & settings footer copy**: The Home `AppBar` notifications button shows a `'Notifications will be available in a future update.'` `SnackBar`, and the `SettingsScreen` footer still states all settings and progress are stored locally on the device.
- **Form 1 copy vs Form 1–3 support**: Challenges, Edit Profile, and Settings support `SchoolForm` 1–3, while `LearningMapScreen` lacks a `SchoolForm` selector, and `ProgressTab` recommendations, `How MathMash works`, and `About MathMash` still reference Form 1 algebra.
- **Placeholder files**: `lib/models/lesson.dart`, `lib/models/question.dart`, `lib/models/student_progress.dart`, `lib/models/topic.dart`, `lib/data/lessons_data.dart`, `lib/data/topics_data.dart`, and `lib/services/local_storage_service.dart` are empty or comment-only placeholders.
