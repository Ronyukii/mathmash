# Architecture

MathMash is an offline-first Flutter application targeting Malaysian secondary school algebra (Form 1–3). Local persistence runs on `shared_preferences` so every learning flow works without network connectivity, with an optional Supabase backend for authentication and cloud progress sync.

For screen-by-screen user flows, see [Features](features.md). For running tests and contributing changes, see [Testing & Contributing](testing-and-contributing.md). For project setup, see [README](../README.md).

## Tech Stack & Project Metadata

- **Package**: `mathmash` (`version: 1.0.0+1`, Dart SDK `^3.10.4`)
- **Runtime dependencies** (`pubspec.yaml`): `flutter`, `cupertino_icons: ^1.0.8`, `shared_preferences: ^2.5.3`, `supabase_flutter: ^2.18.4`
- **Dev dependencies**: `flutter_test`, `flutter_lints: ^6.0.0`
- **Assets & fonts**: None declared in `pubspec.yaml` (`uses-material-design: true` only). Illustrations such as `LightbulbIllustration` use `CustomPaint`.
- **Linting** (`analysis_options.yaml`): Includes `package:flutter_lints/flutter.yaml` and excludes build/platform directories (`build/**`, `android/**`, `ios/**`, `web/**`, `windows/**`, `macos/**`, `linux/**`).

## Bootstrap, Routing & Theme

### Entry Point (`lib/main.dart`)

1. Calls `WidgetsFlutterBinding.ensureInitialized()`.
2. If `BackendConfig.isConfigured` is `true`, calls `Supabase.initialize(url: BackendConfig.supabaseUrl, publishableKey: BackendConfig.supabasePublishableKey)`. Any initialization error is caught so the app falls back safely to Guest / offline `SharedPreferences` mode.
3. Launches `MathMashApp` (`lib/app/app.dart`).

### Application Shell (`lib/app/app.dart`)

`MathMashApp` is a `StatefulWidget` that triggers `ProfileStore.instance.load()` in `initState` if not already loaded. Its `_initialRoute` getter checks `AuthStore.instance.isAuthenticated`, routing directly to `AppRoutes.home` when a persisted Supabase session is active or `AppRoutes.welcome` otherwise. It wraps `MaterialApp` in a `ListenableBuilder` listening to `ProfileStore.instance` so toggling `AppPreferences.largeTextEnabled` immediately applies `TextScaler.linear(1.15)` across the app.

### Named Routes (`lib/app/routes.dart`)

| Constant | Route Path | Target Widget |
| --- | --- | --- |
| `AppRoutes.welcome` | `'/'` | `WelcomeScreen` (initial route when signed out / Guest) |
| `AppRoutes.signIn` | `'/sign-in'` | `SignInScreen` |
| `AppRoutes.signUp` | `'/sign-up'` | `SignUpScreen` |
| `AppRoutes.home` | `'/home'` | `HomeScreen` (initial route when authenticated) |

All other screens and sheets (`AlgebraIntroScreen`, `ExerciseScreen`, `ChallengeSessionScreen`, `ChallengeSetupSheet`, `EditProfileSheet`, `SettingsScreen`) are pushed directly with `MaterialPageRoute` or `showModalBottomSheet`.

### Theme (`lib/theme/`)

- `AppColors` (`lib/theme/app_colors.dart`): `primary` (`#2F2777`), `secondary` (`#7D75FF`), `peach` (`#F9CCAB`), `purple` (`#563792`), `blue` (`#85A0FF`), `white`, `dark` (`#282938`), `background` (`#F8F7FF`), `surface`, `success` (`#55B88A`), `warning` (`#E6A64C`), `error` (`#E57373`).
- `AppTheme.lightTheme` (`lib/theme/app_theme.dart`): Material 3 light theme built with `ColorScheme.fromSeed`, primary-colored `AppBarTheme`, rounded white filled inputs, and pill-shaped peach `ElevatedButtonThemeData` (height `56`, radius `32`).

## Directory Overview (`lib/`)

```text
lib/
├── main.dart                     # App entry point & optional Supabase init
├── app/
│   ├── app.dart                  # MathMashApp root widget & large-text scaling
│   └── routes.dart               # Named route definitions (AppRoutes)
├── data/
│   ├── algebra_exercises.dart    # algebraBasicsQuestions (5 items)
│   ├── lessons_data.dart         # Placeholder comment
│   ├── topics_data.dart          # Empty placeholder
│   └── challenges/               # 225-question MCQ bank (Form 1–3)
├── models/                       # Core domain models & empty placeholders
├── screens/
│   ├── auth/                     # WelcomeScreen, SignInScreen, SignUpScreen
│   ├── challenges/               # ChallengesTab, setup sheet, session & result views
│   ├── exercises/                # ExerciseScreen & ExerciseQuestion model
│   ├── home/                     # HomeScreen (5-tab NavigationBar shell)
│   ├── learning/                 # LearningMapScreen
│   ├── lessons/                  # AlgebraIntroScreen
│   ├── profile/                  # ProfileTab, EditProfileSheet, SettingsScreen
│   └── progress/                 # ProgressTab
├── services/
│   ├── auth/                     # AuthService, SupabaseAuthService, AuthStore
│   ├── sync/                     # CloudProgressRepository, SupabaseProgressRepository, SyncCoordinator
│   ├── adaptive_learning_service.dart
│   ├── adaptive_question_generator.dart
│   ├── backend_config.dart
│   ├── challenge_engine.dart
│   ├── challenge_session_store.dart
│   ├── local_storage_service.dart # Empty placeholder
│   ├── profile_store.dart
│   ├── progress_service.dart
│   └── storage_scope.dart        # Guest (guest_*) vs user (user_<uid>_*) key isolation
├── theme/                        # AppColors, AppTheme
├── utils/                        # .gitkeep
└── widgets/                      # ProgressSummaryCard, common/ (LightbulbIllustration, MathMashBackground), navigation/.gitkeep
```

## Data Layer

### Models (`lib/models/`)

- **`adaptive_progress.dart`** (`AdaptiveProgress`): Per-topic adaptive state (`topicId`, `difficultyLevel = 1`, `correctStreak`, `incorrectStreak`, `totalCorrect`, `totalAnswered`), `accuracy` getter, JSON serialization.
- **`challenge_models.dart`**:
  - Enums: `ChallengeMode` (`quickPractice`, `topicChallenge`, `mixedChallenge`), `SchoolForm` (`form1`, `form2`, `form3`), `ChallengeTopic` (`meetAlgebra`, `algebraicTerms`, `algebraicExpressions`, `simplifyingExpressions`, `linearEquations`).
  - Data classes: `ChallengeQuestion` (`id`, `form`, `topic`, `difficulty` 1–3, `prompt`, `options` [4], `correctIndex` 0–3, `hint`, `explanation`), `ChallengeConfig` (`mode`, `form`, optional `topic`, `questionCount`, `timerEnabled = false`, `secondsPerQuestion = 45`), `ChallengeQuestionOutcome`, `ChallengeResult` (`accuracyPercent`), `ChallengeModeStats`, plus `difficultyLabel(int)`.
- **`exercise_progress.dart`** (`ExerciseProgress`): `exerciseId`, `latestScore`, `bestScore`, `totalQuestions`, `attempts`, `lastCompleted`, `accuracy` getter, JSON serialization.
- **`user_profile.dart`**: `AvatarPreset` (6 presets: `student`, `bulb`, `rocket`, `solver`, `star`, `flash`), `LearnerRank` (Levels 1–5 at activity counts `0`/`1`/`3`/`6`/`10`), `LearnerBadge` (6 badges via `evaluate(...)`), `AppPreferences` (`defaultTimerEnabled = false`, `defaultSecondsPerQuestion = 45` from `[30, 45, 60]`, `largeTextEnabled = false`), `UserProfile` (`defaultDisplayName = 'Guest Learner'`, `schoolForm = SchoolForm.form1`, `avatarId = 'student'`, `dailyGoal = 10` clamped `5..50`, `preferences`).
- **Placeholder model files**: `lesson.dart`, `question.dart`, and `student_progress.dart` are currently empty (0 bytes); `topic.dart` contains only a placeholder comment.

### Static Content (`lib/data/`)

- **Challenge question bank (`lib/data/challenges/`)**: `challenge_question_bank.dart`, `form1_questions.dart`, and `form2_3_questions.dart` provide **225** four-option MCQ `ChallengeQuestion` items with exact symmetry:
  - **3 Forms** (`form1`, `form2`, `form3`) × **75 questions per Form**
  - **5 topics** per Form × **15 questions per `(Form, topic)`**
  - **3 difficulties** (`1` Easy, `2` Medium, `3` Hard) × **5 questions per difficulty**
  - Helper functions: `allChallengeQuestions`, `questionsForForm(SchoolForm)`, `questionsFor(SchoolForm, ChallengeTopic)`.
- **Exercises (`lib/data/algebra_exercises.dart`)**: `algebraBasicsQuestions` contains **5** `ExerciseQuestion` items (identifying a variable, constant, coefficient, translating `"3 more than x"`, and evaluating `2x + 3`). `ExerciseQuestion` is currently defined in `lib/screens/exercises/exercise_screen.dart`.
- **Placeholders**: `lessons_data.dart` is a 1-line comment and `topics_data.dart` is empty (0 bytes).

## State & Local Persistence

`lib/services/local_storage_service.dart` is currently an empty placeholder. Local persistence is handled directly via `SharedPreferences` inside each service/store, isolated per identity via **`StorageScope`** (`lib/services/storage_scope.dart`):

- **Guest Mode (`StorageScope.isGuest == true`)**: Keys are prefixed with `guest_` (e.g., `guest_mathmash_user_profile_v1`). Reads fall back to legacy unscoped keys if a scoped Guest key is empty, and Guest resets clear both the scoped and legacy keys.
- **Signed-in Mode (`StorageScope.activeUserId != null`)**: Keys are prefixed with `user_<uid>_` (e.g., `user_abc123_mathmash_user_profile_v1`) so multiple accounts on the same device never collide with each other or with Guest Mode.

| Base `SharedPreferences` Key | Owner | Pattern | Stored Data |
| --- | --- | --- | --- |
| `mathmash_exercise_progress` | `ProgressService` | Static methods | JSON map of `exerciseId -> ExerciseProgress` |
| `mathmash_adaptive_progress` | `AdaptiveLearningService` | Static methods | JSON map of `topicId -> AdaptiveProgress` |
| `mathmash_challenge_sessions_v1` | `ChallengeSessionStore.instance` | `ChangeNotifier` singleton (`autoLoad: true`) | `totalSessionsCompleted`, `bestOverallStreak`, `history`, `byMode`, `byModeAndForm`, `byFormAndTopic` |
| `mathmash_user_profile_v1` | `ProfileStore.instance` | `ChangeNotifier` singleton | `UserProfile` & `AppPreferences` JSON |

Notes on local persistence behavior:
- Whenever a user is signed in (`!StorageScope.isGuest`), writes and resets in `ProfileStore.instance`, `ProgressService`, `AdaptiveLearningService`, and `ChallengeSessionStore.instance` automatically fire `SyncCoordinator.instance.syncCurrentUserProgress()`.
- `ProfileStore.resetAllLearningProgress()` clears `ProgressService`, `AdaptiveLearningService`, and `ChallengeSessionStore` for the active scope.
- `ChallengeSessionStore` does not persist individual `ChallengeQuestionOutcome` lists; reloaded history entries reconstruct `outcomes` as `const []`.
- `ChallengeSessionStore` uses `_mutationEpoch` guards so an in-flight `load()` does not overwrite newer `recordResult()`, `reloadForActiveScope()`, `applySnapshotForCurrentScope()`, or `reset()` calls.

## Backend & Cloud Sync

### Configuration (`lib/services/backend_config.dart`)

Supabase configuration is injected at compile time using `--dart-define` or `--dart-define-from-file=supabase.env.json` (see `supabase.env.example.json`; `supabase.env.json` is listed in `.gitignore`):

- `SUPABASE_URL` (default `''`)
- `SUPABASE_PUBLISHABLE_KEY` (default `''`)
- `SUPABASE_ANON_KEY` (legacy fallback used when `SUPABASE_PUBLISHABLE_KEY` is empty)

`BackendConfig.isConfigured` returns `true` only when `supabaseUrl` and `supabasePublishableKey` are both non-empty.

### Authentication (`lib/services/auth/`)

- `AuthService` (`auth_service.dart`): Abstract interface defining `AuthUser`, `AuthResult`, `currentUser`, `authStateChanges`, `signInWithEmail`, `signUpWithEmail`, and `signOut`.
- `SupabaseAuthService` (`supabase_auth_service.dart`): Wraps `SupabaseClient` (injected or resolved via `Supabase.instance.client`, returning `null` if uninitialized) and maps `userMetadata['display_name']`.
- `AuthStore.instance` (`auth_store.dart`): `ChangeNotifier` singleton wrapping `AuthService` and `SyncCoordinator`. On construction and auth state changes, it updates `StorageScope` and triggers `SyncCoordinator.loadAccountForUser(...)` (for signed-in users) or `switchToGuestScope()` (on sign-out). `signUp()` passes `migrateGuestOnNewAccount: true`; `signIn()` calls `loadAccountForUser(...)` without forcing migration onto an already-populated cloud account. Exposes `@visibleForTesting configureForTesting(...)`.

### Cloud Repository (`lib/services/sync/`)

`CloudProgressRepository` (`cloud_progress_repository.dart`) defines `CloudUserProgress`, `isAvailable`, `fetchUserProgress(userId)`, and `upsertUserProgress(progress)`, implemented by `SupabaseProgressRepository` (`supabase_progress_repository.dart`). When Supabase is uninitialized, `isAvailable` is `false` and repository methods safely return `null` / no-op.

All synced user data is stored in a single Supabase table (`user_progress`, conflict key `onConflict: 'user_id'`):

| Column | Type / Shape | Contents |
| --- | --- | --- |
| `user_id` | `text` / `uuid` (unique conflict key) | Supabase Auth user ID |
| `display_name` | `text` | Resolved display name |
| `email` | `text` (nullable) | User email |
| `profile` | JSONB object | `UserProfile.toJson()` (includes `preferences`) |
| `exercise_progress` | JSONB map | `{ exerciseId: ExerciseProgress.toJson() }` |
| `adaptive_progress` | JSONB map | `{ topicId: AdaptiveProgress.toJson() }` |
| `challenge_sessions` | JSONB object | `ChallengeSessionStore.exportSnapshotJson()` |
| `updated_at` | `timestamptz` / ISO-8601 UTC | Last update timestamp |

### Account Loading, Sync & Guest Merge (`lib/services/sync/sync_coordinator.dart`)

`SyncCoordinator.instance` manages switching between `guest_*` and `user_<uid>_*` scopes and syncing with Supabase:

1. **`loadAccountForUser(userId:, email:, preferredDisplayName:, migrateGuestOnNewAccount:)`**:
   - Captures a `_LocalGuestSnapshot` from `guest_*` (or legacy) keys before switching `StorageScope` to `user_<uid>`.
   - If the cloud account already has data (`!cloudIsEmpty`): hydrates the user's local scope from cloud (and merges Guest data only when `migrateGuestOnNewAccount == true`, i.e., new sign-up).
   - If the cloud account is empty (or no row exists yet): automatically moves local Guest progress into the account when Guest has progress, or initializes `CloudUserProgress.freshDefault(...)`, then writes locally and upserts to Supabase.
   - **Offline / unconfigured fallback**: If `!_cloudRepo.isAvailable` or a network call throws, hydrates from the user's local `user_<uid>_*` cache (merging Guest data if migrating or if the local account cache is empty), sets `lastError`, and returns `false` without losing local progress.
2. **`syncCurrentUserProgress(email:, includeLocalGuestData:)`**:
   - Reads the active signed-in user's local profile, exercises, adaptive progress, and challenge snapshot.
   - When `includeLocalGuestData: true` (used by `ProfileTab`'s **Sync Progress Now** tile), non-destructively merges local Guest progress into the account before upserting to `user_progress`:
     - **Exercises**: newer `lastCompleted` wins for `latestScore`/`lastCompleted`; `max(...)` for `bestScore`, `totalQuestions`, and `attempts`.
     - **Adaptive**: `max(...)` for `difficultyLevel` (`1..3`), `totalCorrect`, and `totalAnswered`; streaks prefer whichever side has more `totalAnswered`.
     - **Challenge sessions**: deduplicates and sorts `history` entries by `completedAt`, and takes `max(...)` on totals, streaks, and stats maps.
3. **`switchToGuestScope()`**: Resets `StorageScope` to Guest and reloads `ProfileStore` and `ChallengeSessionStore` from `guest_*` storage.

### Current Wiring Caveats & Default Discrepancies

- `ChallengeSessionStore._tryParseResult()` defaults missing `timerEnabled` to `true` (vs. `false` in `ChallengeConfig`).
- `CloudUserProgress.freshDefault()` and `SupabaseProgressRepository.fetchUserProgress()` fall back to `'Student Learner'` when no display name is present (vs. `'Guest Learner'` in `UserProfile.defaultDisplayName`).
