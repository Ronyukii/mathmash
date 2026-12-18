# MathMash

<<<<<<< HEAD
**MathMash** is a Flutter e-learning application for Malaysian **KSSM Modern Mathematics**, built offline-first with local persistence (`SharedPreferences`) and optional Supabase authentication and cloud sync.

The **Learning Map** and **Algebra Intro Lesson** currently focus on **Form 1** algebra, while **Challenges**, **Profile**, and **Settings** support **Form 1–3** (`SchoolForm`).

## Implemented Features

| Area | Status | Summary |
|---|---|---|
| **Auth & Guest Mode** | Implemented (partial wiring) | `WelcomeScreen`, `SignInScreen`, and `SignUpScreen` with email/password validation and `AuthStore` / `SupabaseAuthService`. Guest mode enters the app immediately with local storage. |
| **Home Dashboard** | Implemented (partial live data) | Greeting hero card bound to `ProfileStore`, `ProgressSummaryCard` showing exercise completion and accuracy, a quick start card for algebra, and navigation tiles for Learn, Challenge, and Progress. |
| **Learning Map, Lesson & Exercises** | Implemented (partial content) | `LearningMapScreen` with 5 algebra topics, `AlgebraIntroScreen` (4 learning sections + 5-question inline quiz), and `ExerciseScreen` with hints, explanations, and persistent adaptive difficulty (`AdaptiveLearningService`). |
| **Challenges** | Implemented | `ChallengesTab`, `ChallengeSetupSheet`, `ChallengeSessionScreen`, and `ChallengeResultView` with 3 modes (**Quick Practice**, **Topic Challenge**, **Mixed Challenge**) across Forms 1–3. Backed by **225 curated MCQs** (75 per Form, 15 per topic, 5 per difficulty level) plus procedural generation via `AdaptiveQuestionGenerator` for Quick Practice. |
| **Progress Dashboard** | Implemented | `ProgressTab` displays completed exercises, average accuracy, per-topic adaptive difficulty levels, and recent challenge sessions from `ProgressService`, `AdaptiveLearningService`, and `ChallengeSessionStore`. |
| **Profile, Ranks, Badges & Settings** | Implemented | `ProfileTab` shows 6 `AvatarPreset` options, 5 `LearnerRank` levels, 6 `LearnerBadge` achievements, and summary stats. `EditProfileSheet` and `SettingsScreen` manage display name, `SchoolForm`, daily goal, default challenge timer (`30`/`45`/`60` s), larger text scaling (`1.15x`), progress reset, and profile reset. |

## Current Status & Known Limitations

MathMash is an actively developed application with a working offline-first core. The following areas are still partial or use placeholder behavior:

- **Learning Map scope & progress:** `LearningMapScreen` currently lists 5 algebra topics without a `SchoolForm` selector, its `Overall progress` card is hardcoded to `0 / 5 topics` (`value: 0`), and launching `ExerciseScreen` passes the same 5-question `algebraBasicsQuestions` list for every topic.
- **Intro lesson persistence:** The 5-question knowledge check inside `AlgebraIntroScreen` shows a completion summary but does not save results to `ProgressService`.
- **Home snapshot cards:** The `Lessons`, `Stars`, and `Day streak` summary cards on the Home tab are hardcoded to `0`.
- **Notifications button:** The AppBar notifications icon displays a placeholder `SnackBar` message.
- **Auth & sync wiring:** `AuthStore` and `SyncCoordinator` implement Supabase authentication and guest-to-account migration, and `lib/main.dart` conditionally initializes Supabase when configured. However, `AuthStore`/`SyncCoordinator` are not yet initialized at app startup, `ProfileTab`'s **Create an account** subtitle still contains placeholder copy, and **Log Off** navigates back to `WelcomeScreen` without calling `AuthStore.instance.signOut()`.
- **Placeholder files:** Several early scaffold files remain empty or comment-only (`lib/models/lesson.dart`, `lib/models/question.dart`, `lib/models/student_progress.dart`, `lib/models/topic.dart`, `lib/data/lessons_data.dart`, `lib/data/topics_data.dart`, and `lib/services/local_storage_service.dart`). `lib/utils/`, `lib/widgets/common/`, and `lib/widgets/navigation/` contain `.gitkeep` markers.
- **Assets & fonts:** No `assets/` directory exists in the repository; `pubspec.yaml` uses Material icons (`uses-material-design: true`) and illustrations are drawn with `CustomPaint`.
=======
MathMash is an interactive Flutter algebra learning application built for Malaysian Form 1 to Form 3 Modern Mathematics students. It was developed as a group project for **CDCS253 Multimedia Instructional Design** (Group **CDCS253 6A**) at Universiti Teknologi MARA (UiTM) Shah Alam.

The app works offline out of the box in Guest Mode using local device storage and supports optional Supabase email authentication and cloud progress syncing.

## Table of Contents

- [Implemented Features](#implemented-features)
- [How It Works](#how-it-works)
- [Tech Stack and Dependencies](#tech-stack-and-dependencies)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Current Status and Known Gaps](#current-status-and-known-gaps)
- [Development Team](#development-team)
- [License](#license)

## Implemented Features

### 1. Welcome, Authentication, and Guest Mode
- **Welcome screen (`/`)**: Entry screen offering Sign In, Sign Up, and Continue as Guest.
- **Email authentication (`/sign-in`, `/sign-up`)**: Optional email and password flows backed by Supabase when configured.
- **Offline Guest Mode**: Allows full local use of lessons, exercises, challenges, progress analytics, and profile settings without an account or network connection.

### 2. Home Dashboard and 5-Tab Navigation
- **Navigation shell (`/home`)**: Persistent Material 3 `NavigationBar` with an `IndexedStack` across five tabs: `Home`, `Learn`, `Challenge`, `Progress`, and `Profile`.
- **Dashboard tab**: Displays a personalized learner greeting, a `ProgressSummaryCard` backed by `ProgressService`, quick-navigation cards, and summary stat tiles.
>>>>>>> 470d52affa6d40d3e86bd32a39030fb23d88eebe

### 3. Learning Map and Interactive Algebra Lesson
- **Learning Map (`Learn` tab)**: Displays five ordered algebra topics (`Meet Algebra`, `Algebraic Terms`, `Algebraic Expressions`, `Simplifying Expressions`, and `Linear Equations`) with difficulty labels and lesson counts.
- **Interactive Intro Lesson (`AlgebraIntroScreen`)**: Available under `Meet Algebra`. Guides learners through four structured Algebra Foundations sections, a 5-question knowledge check, and a completion summary.

<<<<<<< HEAD
- **Framework:** Flutter
- **Language:** Dart (`^3.10.4`)
- **Packages:**
  - `shared_preferences: ^2.5.3` — local offline-first persistence
  - `supabase_flutter: ^2.18.4` — optional authentication and cloud sync
  - `cupertino_icons: ^1.0.8` — iOS-style icon set
- **Dev & Quality:** `flutter_test` (SDK), `flutter_lints: ^6.0.0` (configured in `analysis_options.yaml`)
- **Tooling:** Git & GitHub, Visual Studio Code and/or Android Studio
=======
### 4. Adaptive Exercises
- **Exercise runner (`ExerciseScreen`)**: Multiple-choice practice sessions with step-by-step hints, immediate answer explanations, persistent adaptive difficulty tracking, and end-of-session score summaries.

### 5. Challenge Modes
- **Form selector**: Supports switching between Form 1, Form 2, and Form 3 content directly in the `Challenge` tab or inside the setup sheet.
- **Three challenge modes**:
  - **Quick Practice**: 5-question adaptive session with timer disabled by default. Uses the dynamic `AdaptiveQuestionGenerator` in normal app runs.
  - **Topic Challenge**: Configurable 5, 10, or 15 questions focused on a single selected algebra topic.
  - **Mixed Challenge**: Configurable 10, 15, or 20 questions balanced across all five algebra topics and difficulty tiers.
- **225-question curated bank plus dynamic generator**: Includes 75 curated questions per form (15 per topic, split evenly into 5 Easy, 5 Medium, and 5 Hard), alongside `AdaptiveQuestionGenerator` for programmatic question creation across levels 1 to 3.
- **Optional countdown timer**: Timed mode can be toggled on or off per session in `ChallengeSetupSheet`, while the default timer toggle and per-question duration (`30`, `45`, or `60` seconds, defaulting to `45` seconds) are configured in `SettingsScreen`.
- **In-session feedback and results**: Displays hints, live answer streaks, adaptive level-change banners, exit confirmation, and a `ChallengeResultView` breakdown by difficulty and topic.

### 6. Progress Analytics
- **Progress tab (`My Progress`)**: Aggregates data from `ProgressService`, `AdaptiveLearningService`, `ChallengeSessionStore`, and `ProfileStore` to display:
  - A header banner showing the active school form and active topics count out of 5.
  - A 2x2 overview grid (`Exercise Sets`, `Answer Accuracy`, `Challenges Done`, and `Best Streak`).
  - Up to two personalized study recommendations based on topic accuracy and activity.
  - Five per-topic mastery cards showing adaptive difficulty level and accuracy.
  - A list of the five most recent challenge sessions.

### 7. Profile, Ranks, Badges, and Accessibility Settings
- **Learner Profile (`ProfileTab`, `EditProfileSheet`)**: Supports custom display name, 6 avatar presets, school form (Form 1 to Form 3), and daily question goal (clamped from 5 to 50, defaulting to 10).
- **Ranks and Badges**: Tracks five `LearnerRank` tiers based on completed activity count (`0`, `1`, `3`, `6`, and `10+`) and six unlockable `LearnerBadge` achievements (`first_step`, `challenger`, `hot_streak`, `sharp_mind`, `level_up`, and `math_regular`).
- **Settings (`SettingsScreen`)**: Configures default school form, daily goal, default challenge timer toggle and duration (`30`, `45`, or `60` seconds), `1.15x` larger text scaling (`largeTextEnabled`), and separate reset actions for learning progress and profile preferences.

## How It Works

### Entry Point and Routing
1. `lib/main.dart` calls `WidgetsFlutterBinding.ensureInitialized()`, checks `BackendConfig.isConfigured`, and initializes `Supabase` inside a `try/catch` block. If credentials are missing or initialization fails, the app falls back to offline Guest Mode.
2. `MathMashApp` in `lib/app/app.dart` loads `ProfileStore.instance` and wraps `MaterialApp` in a `ListenableBuilder`. When `preferences.largeTextEnabled` is enabled, it applies `TextScaler.linear(1.15)` via `MediaQuery`.
3. Named routes are defined in `lib/app/routes.dart`:
   - `/` (`AppRoutes.welcome`) -> `WelcomeScreen`
   - `/sign-in` (`AppRoutes.signIn`) -> `SignInScreen`
   - `/sign-up` (`AppRoutes.signUp`) -> `SignUpScreen`
   - `/home` (`AppRoutes.home`) -> `HomeScreen`

### State Management and Local Persistence
MathMash uses `ChangeNotifier` stores and static service helpers persisted locally with `shared_preferences` (no SQLite or Hive database is used).

| Store / Service | Responsibility | `shared_preferences` Key |
|---|---|---|
| `ProfileStore` | Display name, form, avatar, daily goal, and app preferences | `mathmash_user_profile_v1` |
| `ProgressService` | Exercise latest score, best score, attempts, and completion time | `mathmash_exercise_progress` |
| `AdaptiveLearningService` | Persistent per-topic adaptive difficulty levels and accuracy stats | `mathmash_adaptive_progress` |
| `ChallengeSessionStore` | Challenge totals, best overall streak, mode/topic stats, and session history | `mathmash_challenge_sessions_v1` |
| `SyncCoordinator` | Cloud migration state flags when syncing guest data to Supabase | `mathmash_pending_migration_v1`, `mathmash_migrated_uid_v1` |

Note that `ChallengeSessionStore` stores aggregate challenge metrics and session summaries in `history`, omitting per-question `outcomes` from serialization.

### Adaptive Difficulty Rules
MathMash uses two distinct adaptive difficulty mechanisms tailored to persistent exercises and live challenge sessions:

1. **`AdaptiveLearningService` (`lib/services/adaptive_learning_service.dart`)**
   - Manages persistent per-topic levels from `1` (Easy) to `3` (Hard) for exercises and progress tracking.
   - **Level up**: Increases difficulty by 1 after **3 consecutive unhinted correct answers** (`correctAnswersToIncrease = 3`).
   - **Level down**: Decreases difficulty by 1 after **2 consecutive incorrect answers** (`incorrectAnswersToDecrease = 2`).
   - **Hint rule**: Correct answers given after viewing a hint still count toward `totalCorrect` and `totalAnswered`, but reset the level-up streak to `0`.

2. **`AdaptiveTracker` (`lib/services/challenge_engine.dart`)**
   - Manages in-session difficulty levels from `1` to `3` during a challenge session.
   - **Level up**: Increases difficulty by 1 after **2 consecutive unhinted correct answers** (`correctStreakToLevelUp = 2`) and emits a positive level-up banner.
   - **Level down**: Decreases difficulty by 1 after **2 consecutive wrong answers** (`wrongStreakToLevelDown = 2`) and emits a reinforcement banner.
   - **Hint rule**: Hinted correct answers count toward the session score and current streak, but reset `_consecutiveCorrectNoHint` to `0`.

### `ChallengeEngine` Selection and Scoring Rules
- **Topic Challenge**: Linearly distributes question difficulties across Levels 1, 2, and 3 for the requested count, pulls from shuffled difficulty buckets with nearest-bucket fallback, and returns questions ordered from Level 1 to Level 3.
- **Mixed Challenge**: Balances question selection evenly across available topics and difficulty levels, then shuffles the final list.
- **Quick Practice**: In `ChallengeEngine.buildSessionQuestions`, targets the difficulty sequence `[1, 1, 2, 2, 3]` across topics. In normal app runs from `ChallengesTab`, `ChallengeSessionScreen` enables `useAdaptiveGenerator: true` so `ChallengeEngine.pickNextAdaptiveQuestion` generates questions dynamically via `AdaptiveQuestionGenerator` (each with 4 unique options) according to the live `AdaptiveTracker` level. When `useGenerator` is `false` (the method default), `pickNextAdaptiveQuestion` selects from the question bank with nearest-difficulty fallback.
- **Scoring**: Sessions record raw correct count, `accuracyPercent`, `bestStreak`, `finalAdaptiveLevel`, and `elapsed` duration. MathMash does not use an XP point currency. Long-term progression is represented by `LearnerRank` and `LearnerBadge` unlocks.

### Optional Supabase Authentication and Cloud Sync
- `BackendConfig` reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` at compile time using `String.fromEnvironment`.
- `AuthStore` wraps `SupabaseAuthService`. Guest Mode corresponds to `currentUser == null`. If Supabase is not configured, sign-in and sign-up return a failure message directing the user to Guest Mode, and `signOut` is a no-op.
- Upon successful sign-in or sign-up, `AuthStore` calls `SyncCoordinator.instance.migrateGuestDataToAccount`, which synchronizes three Supabase tables:
  - `profiles` (keyed by `user_id`)
  - `exercise_progress` (keyed by `user_id,exercise_id`)
  - `adaptive_progress` (keyed by `user_id,topic_id`)
- **Merge behavior**:
  - **Profile**: Prefers a submitted sign-up display name, then a non-guest cloud name, then a non-guest local name, falling back to `'Student Learner'`. Keeps cloud form, avatar, goal, and timer defaults when present, and ORs `largeTextEnabled`.
  - **Exercises**: Takes `max` of `bestScore`, `attempts`, and `totalQuestions`, and keeps `latestScore` from the entry with the newer `lastCompleted` timestamp.
  - **Adaptive progress**: Takes `max` of `difficultyLevel`, `totalCorrect`, and `totalAnswered`, and retains streak counters from whichever side has higher or equal `totalAnswered`.
  - **Challenge sessions**: `ChallengeSessionStore` is local-only and is not uploaded or merged with Supabase.

## Tech Stack and Dependencies

### SDK Requirements
- **Dart SDK**: `^3.10.4` (verified with Flutter `3.47.9` stable and Dart `3.13.7`)
- **UI Framework**: Flutter (Material 3 with `uses-material-design: true`)

### Packages (`pubspec.yaml`)
- **Dependencies**:
  - `flutter` (SDK)
  - `cupertino_icons: ^1.0.8`
  - `shared_preferences: ^2.5.3`
  - `supabase_flutter: ^2.18.4`
- **Dev Dependencies**:
  - `flutter_test` (SDK)
  - `flutter_lints: ^6.0.0`

### Supported Platforms
All six standard Flutter platform directories are present in the repository (`android/`, `ios/`, `web/`, `windows/`, `linux/`, and `macos/`):
- Mobile bundle ID (`com.mathmash.mathmash`) is configured for Android, iOS, and macOS.
- Desktop binary name (`mathmash`) is configured for Windows and Linux.
- No custom native permissions or Supabase deep-link URL schemes are added to `AndroidManifest.xml` or `Info.plist`.

## Project Structure

```text
mathmash/
├── android/                               # Android platform project
├── ios/                                   # iOS platform project
├── linux/                                 # Linux desktop platform project
├── macos/                                 # macOS desktop platform project
├── web/                                   # Web platform project
├── windows/                               # Windows desktop platform project
├── lib/
│   ├── main.dart                          # Entry point and optional Supabase init
│   ├── app/
│   │   ├── app.dart                       # Root MathMashApp widget and text scaling
│   │   └── routes.dart                    # Named route constants
│   ├── data/
│   │   ├── algebra_exercises.dart         # 5-question basic algebra exercise list
│   │   ├── lessons_data.dart              # Placeholder file (comment only)
│   │   ├── topics_data.dart               # Empty stub file
│   │   └── challenges/
│   │       ├── challenge_question_bank.dart # Combines 225 Form 1 to Form 3 questions
│   │       ├── form1_questions.dart       # 75 Form 1 challenge questions
│   │       └── form2_3_questions.dart     # 75 Form 2 + 75 Form 3 challenge questions
│   ├── models/
│   │   ├── adaptive_progress.dart         # AdaptiveProgress model
│   │   ├── challenge_models.dart          # Challenge modes, forms, topics, results
│   │   ├── exercise_progress.dart         # ExerciseProgress model
│   │   ├── lesson.dart                    # Empty stub file
│   │   ├── question.dart                  # Empty stub file
│   │   ├── student_progress.dart          # Placeholder file (comment only)
│   │   ├── topic.dart                     # Empty stub file
│   │   └── user_profile.dart              # UserProfile, ranks, badges, preferences
│   ├── screens/
│   │   ├── auth/
│   │   │   ├── sign_in_screen.dart        # Email sign-in UI
│   │   │   ├── sign_up_screen.dart        # Account registration UI
│   │   │   └── welcome_screen.dart        # Welcome and Guest Mode entry
│   │   ├── challenges/
│   │   │   ├── challenge_result_view.dart # End-of-challenge summary and breakdown
│   │   │   ├── challenge_session_screen.dart # Live challenge runner and timer
│   │   │   ├── challenge_setup_sheet.dart # Modal configuration sheet
│   │   │   └── challenges_tab.dart        # Challenge mode selection tab
│   │   ├── exercises/
│   │   │   └── exercise_screen.dart       # Adaptive exercise session UI
│   │   ├── home/
│   │   │   └── home_screen.dart           # 5-tab navigation shell and dashboard
│   │   ├── learning/
│   │   │   └── learning_map_screen.dart   # 5-topic algebra learning map
│   │   ├── lessons/
│   │   │   └── algebra_intro_screen.dart  # Interactive Algebra Foundations lesson
│   │   ├── profile/
│   │   │   ├── edit_profile_sheet.dart    # Profile editor bottom sheet
│   │   │   ├── profile_tab.dart           # Ranks, badges, and account actions
│   │   │   └── settings_screen.dart       # Preferences, text scale, and reset tools
│   │   └── progress/
│   │       └── progress_tab.dart          # Analytics, topic mastery, recent history
│   ├── services/
│   │   ├── auth/
│   │   │   ├── auth_service.dart          # Auth interface and result types
│   │   │   ├── auth_store.dart            # Reactive auth state wrapper
│   │   │   └── supabase_auth_service.dart # Supabase email auth implementation
│   │   ├── sync/
│   │   │   ├── cloud_progress_repository.dart    # Cloud sync interface
│   │   │   ├── supabase_progress_repository.dart # Supabase table repository
│   │   │   └── sync_coordinator.dart      # Local-to-cloud merge coordinator
│   │   ├── adaptive_learning_service.dart # Persistent per-topic adaptive service
│   │   ├── adaptive_question_generator.dart # Dynamic algebra question generator
│   │   ├── backend_config.dart            # Compile-time Supabase env configuration
│   │   ├── challenge_engine.dart          # AdaptiveTracker and ChallengeEngine
│   │   ├── challenge_session_store.dart   # Local challenge history and stats store
│   │   ├── local_storage_service.dart     # Empty stub file
│   │   ├── profile_store.dart             # Profile persistence and reset store
│   │   └── progress_service.dart          # Exercise progress persistence service
│   ├── theme/
│   │   ├── app_colors.dart                # Brand and semantic color palette
│   │   └── app_theme.dart                 # Material 3 light theme configuration
│   ├── utils/
│   │   └── .gitkeep                       # Empty placeholder directory
│   └── widgets/
│       ├── common/
│       │   ├── .gitkeep                   # Empty placeholder directory
│       │   ├── lightbulb_illustration.dart # CustomPainter lightbulb graphic
│       │   └── mathmash_background.dart   # Decorative background widget
│       ├── navigation/
│       │   └── .gitkeep                   # Empty placeholder directory
│       └── progress_summary_card.dart       # Dashboard progress summary widget
├── test/
│   ├── adaptive_flow_test.dart            # Adaptive progression and generator tests
│   ├── challenge_engine_test.dart         # ChallengeEngine and AdaptiveTracker tests
│   ├── challenge_question_bank_test.dart  # 225-question bank integrity tests
│   ├── challenge_session_screen_test.dart # Challenge session UI and timer tests
│   ├── challenge_setup_sheet_test.dart    # Challenge setup modal tests
│   ├── challenges_tab_test.dart           # Challenges tab widget tests
│   ├── profile_store_test.dart            # Profile persistence and rank/badge tests
│   ├── profile_tab_test.dart              # Profile and settings widget tests
│   └── widget_test.dart                   # App launch smoke test (WelcomeScreen)
├── analysis_options.yaml                  # Linting rules (flutter_lints)
└── pubspec.yaml                           # Dependencies and SDK configuration
```
>>>>>>> 470d52affa6d40d3e86bd32a39030fb23d88eebe

## Getting Started

### Prerequisites
- Flutter SDK (with Dart SDK `^3.10.4`)
- Visual Studio Code or Android Studio
- An Android emulator, physical Android device (with USB debugging enabled), or supported desktop/web target

<<<<<<< HEAD
- Flutter SDK (with Dart `^3.10.4`)
- Android Studio or Visual Studio Code
- An Android emulator, physical Android device, or supported desktop/web target

=======
>>>>>>> 470d52affa6d40d3e86bd32a39030fb23d88eebe
Verify your setup:

```bash
flutter doctor
```

### Installation

1. Clone the repository:

<<<<<<< HEAD
   ```bash
   git clone https://github.com/Ronyukii/mathmash.git
   ```

2. Enter the project directory:

   ```bash
   cd mathmash
   ```

3. Install dependencies:

   ```bash
   flutter pub get
   ```

### Running in Offline / Guest Mode

By default, no backend credentials are required. If Supabase flags are omitted, MathMash falls back to local `SharedPreferences` storage and Guest Mode:

```bash
flutter run
```

### Running with Optional Supabase Backend

To enable Supabase initialization (`BackendConfig`), pass your project URL and publishable/anon key as compile-time Dart defines:

```bash
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

Do not commit real keys or credentials to version control.

### Testing on Android Devices & APK Build

1. Connect your Android device via USB and confirm Flutter detects it:

   ```bash
   flutter devices
   ```

2. Run the app on the connected device:

   ```bash
   flutter run
   ```

3. Build a release APK:

   ```bash
   flutter build apk --release
   ```

   Output: `build/app/outputs/flutter-apk/app-release.apk`

4. Install directly with ADB:

   ```bash
   adb install build/app/outputs/flutter-apk/app-release.apk
   ```

### Tests & Static Analysis

Run the automated test suite (`test/`):

```bash
flutter test
```

Run static analysis (`flutter_lints`):

```bash
flutter analyze
```

## Project Structure

```text
lib/
├── app/
│   ├── app.dart                      # MathMashApp root widget & theme/text scaling
│   └── routes.dart                   # Named routes (/, /sign-in, /sign-up, /home)
├── data/
│   ├── challenges/                   # 225 curated MCQs (Form 1–3) & lookup helpers
│   │   ├── challenge_question_bank.dart
│   │   ├── form1_questions.dart
│   │   └── form2_3_questions.dart
│   ├── algebra_exercises.dart        # 5 starter algebra ExerciseQuestion items
│   ├── lessons_data.dart             # Placeholder (comment only)
│   └── topics_data.dart              # Placeholder (empty)
├── models/
│   ├── adaptive_progress.dart        # Per-topic adaptive state
│   ├── challenge_models.dart         # Modes, SchoolForm, topics, questions & results
│   ├── exercise_progress.dart        # Exercise attempt & accuracy records
│   ├── user_profile.dart             # UserProfile, AvatarPreset, LearnerRank, LearnerBadge
│   ├── lesson.dart                   # Placeholder (empty)
│   ├── question.dart                 # Placeholder (empty)
│   ├── student_progress.dart         # Placeholder (empty)
│   └── topic.dart                    # Placeholder (comment only)
├── screens/
│   ├── auth/                         # Welcome, Sign In, Sign Up screens
│   ├── challenges/                   # Tab, setup sheet, session & result views
│   ├── exercises/                    # Interactive adaptive ExerciseScreen
│   ├── home/                         # HomeScreen shell (5-tab NavigationBar)
│   ├── learning/                     # LearningMapScreen (5 algebra topics)
│   ├── lessons/                      # AlgebraIntroScreen + inline quiz
│   ├── profile/                      # ProfileTab, EditProfileSheet, SettingsScreen
│   └── progress/                     # ProgressTab dashboard
├── services/
│   ├── auth/                         # AuthService, SupabaseAuthService, AuthStore
│   ├── sync/                         # CloudProgressRepository, SupabaseProgressRepository, SyncCoordinator
│   ├── adaptive_learning_service.dart
│   ├── adaptive_question_generator.dart
│   ├── backend_config.dart           # --dart-define Supabase config
│   ├── challenge_engine.dart         # Session builder & in-session AdaptiveTracker
│   ├── challenge_session_store.dart  # Persistent challenge history & stats
│   ├── local_storage_service.dart    # Placeholder (empty)
│   ├── profile_store.dart            # Persistent profile & preferences
│   └── progress_service.dart         # Persistent exercise progress
├── theme/
│   ├── app_colors.dart               # App color palette
│   └── app_theme.dart                # Material 3 light theme
├── utils/                            # Shared helpers (.gitkeep)
├── widgets/
│   ├── common/                       # LightbulbIllustration, MathMashBackground
│   ├── navigation/                   # Reserved (.gitkeep)
│   └── progress_summary_card.dart    # Reusable exercise progress card
└── main.dart                         # App entry point & optional Supabase init

test/                                 # 9 unit & widget test files
docs/                                 # Detailed project documentation
```

## Documentation

- [Architecture](docs/architecture.md) — App structure, routing, state stores, local persistence, and optional Supabase sync.
- [Features](docs/features.md) — Feature-by-feature breakdown of screens, challenge engine, adaptive learning, and profile progression.
- [Testing and Contributing](docs/testing-and-contributing.md) — Test suite overview, verification commands, and contribution guidelines.

## Development Workflow

1. Pull the latest changes from `main`.
2. Create a feature branch:

   ```bash
   git checkout -b feature/your-task
   ```

3. Make your changes and run `flutter analyze` and `flutter test`.
4. Commit with a descriptive message:

   ```bash
   git add <files>
   git commit -m "Describe your change"
   ```

5. Push your branch and open a Pull Request against `main`.

Do not commit generated build artifacts, local machine configuration, signing keys, API keys, or secrets.
=======
```bash
git clone https://github.com/Ronyukii/mathmash.git
```

2. Enter the project folder:

```bash
cd mathmash
```

3. Install dependencies:

```bash
flutter pub get
```

### Running the App

#### Offline Guest Mode (Default)
Run directly without any backend keys:

```bash
flutter run
```

#### With Optional Supabase Cloud Sync
Pass your project URL and anon/publishable key using `--dart-define`:

```bash
flutter run --dart-define=SUPABASE_URL=https://your-project.supabase.co --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

### Building for Android

Check connected devices:

```bash
flutter devices
```

Build a release APK:

```bash
flutter build apk --release
```

The APK is generated at `build/app/outputs/flutter-apk/app-release.apk`. Install it over ADB with:

```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Static Analysis and Tests

Run static analysis (`--no-pub` skips an implicit `pub get`, which avoids symlink permission issues on Windows when Developer Mode is disabled):

```bash
flutter analyze --no-pub
```

Run the automated test suite (59 tests across 9 files in `test/`):

```bash
flutter test
```

## Current Status and Known Gaps

MathMash is an active prototype with working Guest Mode, interactive intro lesson, adaptive exercises, 225-question plus dynamic challenges, local persistence, progress analytics, and optional Supabase sync. The following gaps and incomplete areas exist in the current codebase:

- **Hardcoded dashboard counters**: On the `Home` tab (`lib/screens/home/home_screen.dart`), the three `_StatCard` widgets (`Lessons`, `Stars`, and `Day streak`) display hardcoded `'0'` values rather than reading live user activity.
- **Hardcoded Learning Map progress bar**: On `LearningMapScreen` (`lib/screens/learning/learning_map_screen.dart`), the overall progress card displays `'0 / 5 topics'` with `value: 0` instead of dynamically tracking completed topics.
- **Shared exercise set across Learn topics**: All five topics in `LearningMapScreen` launch `ExerciseScreen` using the same 5-question `algebraBasicsQuestions` list (`lib/data/algebra_exercises.dart`), and only `Meet Algebra` has a dedicated interactive lesson (`AlgebraIntroScreen`).
- **Placeholder notifications button**: Tapping the bell icon in the `HomeScreen` AppBar displays a `"Notifications will be available in a future update."` snackbar.
- **Local-only challenge history**: `ChallengeSessionStore` persists challenge session history and mode/topic statistics only on the local device and is not synced to Supabase.
- **Empty stub and placeholder files**: Several early scaffold files remain empty or comment-only (`lib/models/lesson.dart`, `lib/models/question.dart`, `lib/models/topic.dart`, `lib/models/student_progress.dart`, `lib/data/topics_data.dart`, `lib/data/lessons_data.dart`, `lib/services/local_storage_service.dart`, and `.gitkeep` files under `lib/utils/`, `lib/widgets/common/`, and `lib/widgets/navigation/`).
>>>>>>> 470d52affa6d40d3e86bd32a39030fb23d88eebe

## Development Team

Developed by **Group CDCS253 6A**, Faculty of Computer and Mathematical Science, UiTM Shah Alam (prepared for Dr. Nurul Hijja Binti Mazlan):

| Name | Student ID |
|---|---|
| Sean Muhammad Mikhail Bin Shuhaimi | 2025159049 |
| Abdullah Ikhwan Bin Mohd Yunus | 2025167881 |
| Ronald Gallet Anak Jenika | 2025161885 |
| Sohazizan Bin Suhaili | 2025300567 |

## License

To be decided. The package is currently marked `publish_to: 'none'` in `pubspec.yaml` and does not include a separate license file.
