# MathMash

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

## Technology Stack

- **Framework:** Flutter
- **Language:** Dart (`^3.10.4`)
- **Packages:**
  - `shared_preferences: ^2.5.3` — local offline-first persistence
  - `supabase_flutter: ^2.18.4` — optional authentication and cloud sync
  - `cupertino_icons: ^1.0.8` — iOS-style icon set
- **Dev & Quality:** `flutter_test` (SDK), `flutter_lints: ^6.0.0` (configured in `analysis_options.yaml`)
- **Tooling:** Git & GitHub, Visual Studio Code and/or Android Studio

## Getting Started

### Prerequisites

- Flutter SDK (with Dart `^3.10.4`)
- Android Studio or Visual Studio Code
- An Android emulator, physical Android device, or supported desktop/web target

Verify your setup:

```bash
flutter doctor
```

### Setup

1. Clone the repository:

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

## Development Team

Add the project members and their roles here.

## License

To be decided.
