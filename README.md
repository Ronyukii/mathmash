# MathMash

**MathMash** is an interactive Flutter e-learning application for Malaysian **KSSM Modern Mathematics** (**Form 1–3**), developed as a group project for **CDCS253 Multimedia Instructional Design** (Group **CDCS253 6A**) at Universiti Teknologi MARA (UiTM) Shah Alam.

The app works offline-first out of the box in **Guest Mode** using scoped local persistence (`SharedPreferences`), and supports optional **Supabase** email authentication, per-user local storage isolation, and cloud progress sync.

## Implemented Features

| Area | Status | Summary |
|---|---|---|
| **Auth, Guest Mode & Cloud Sync** | Implemented | `WelcomeScreen`, `SignInScreen`, and `SignUpScreen` backed by `AuthStore`, `SupabaseAuthService`, `StorageScope`, and `SyncCoordinator`. Offline Guest Mode works immediately; signed-in accounts isolate local caches (`user_<uid>_*`) from Guest data (`guest_*`), auto-sync changes to Supabase (`user_progress`), and support manual Guest-to-account merging via **Sync Progress Now**. |
| **Home Dashboard** | Implemented (partial live data) | 5-tab Material 3 `NavigationBar` (`Home`, `Learn`, `Challenge`, `Progress`, `Profile`), greeting hero card bound to `ProfileStore`, live `ProgressSummaryCard` backed by `ProgressService`, quick-start algebra card, and tab shortcut tiles. |
| **Learning Map, Lesson & Exercises** | Implemented (partial content) | `LearningMapScreen` with 5 ordered algebra topics, `AlgebraIntroScreen` (4 Algebra Foundations sections + 5-question inline knowledge check), and `ExerciseScreen` with hints, explanations, and persistent adaptive difficulty (`AdaptiveLearningService`). |
| **Challenges & Adaptive Engine** | Implemented | `ChallengesTab`, `ChallengeSetupSheet`, `ChallengeSessionScreen`, and `ChallengeResultView` with 3 modes (**Quick Practice**, **Topic Challenge**, **Mixed Challenge**) across **Form 1–3**. Backed by **225 curated MCQs** (75 per Form, 15 per topic, 5 per difficulty) plus dynamic procedural generation via `AdaptiveQuestionGenerator` for Quick Practice. |
| **Progress Dashboard** | Implemented | `ProgressTab` aggregates `ProgressService`, `AdaptiveLearningService`, `ChallengeSessionStore`, and `ProfileStore` into a 2x2 overview grid, dynamic study recommendations, 5 per-topic mastery cards, and the 5 most recent challenge sessions. |
| **Profile, Ranks, Badges & Settings** | Implemented | `ProfileTab` displays 6 `AvatarPreset` options, 5 `LearnerRank` tiers, 6 `LearnerBadge` achievements, live auth status (`Local Profile` vs. `Cloud Synced`), **Sign In / Create Account**, **Sync Progress Now**, and **Sign Out / Switch Account**. `EditProfileSheet` and `SettingsScreen` manage display name, `SchoolForm`, daily goal, default timer (`30`/`45`/`60` s), `1.15x` larger text scaling, and separate progress/profile resets. |

## Current Status & Known Limitations

MathMash is an actively developed application with a working offline-first core and optional Supabase cloud sync. The following areas remain partial or placeholder:

- **Home snapshot cards:** The `Lessons`, `Stars`, and `Day streak` summary cards on the Home tab (`lib/screens/home/home_screen.dart`) are hardcoded to `'0'`.
- **Learning Map scope & progress:** `LearningMapScreen` (`lib/screens/learning/learning_map_screen.dart`) lists 5 algebra topics without a `SchoolForm` selector, its `Overall progress` card is hardcoded to `0 / 5 topics` (`value: 0`), and all 5 topics launch `ExerciseScreen` with the same 5-question `algebraBasicsQuestions` list. Only `Meet Algebra` has a dedicated interactive lesson (`AlgebraIntroScreen`).
- **Intro lesson persistence:** The 5-question knowledge check inside `AlgebraIntroScreen` shows a completion summary but does not persist results to `ProgressService`.
- **Notifications button:** The AppBar bell icon in `HomeScreen` displays a placeholder `SnackBar` message.
- **Form 1 copy:** While Challenges, Profile, and Settings support Form 1–3, copy in `ProgressTab` recommendations, `How MathMash works`, and `About MathMash` still references Form 1 algebra, and the `SettingsScreen` footer still notes local-only storage.
- **Placeholder files:** Early scaffold files remain empty or comment-only (`lib/models/lesson.dart`, `lib/models/question.dart`, `lib/models/student_progress.dart`, `lib/models/topic.dart`, `lib/data/lessons_data.dart`, `lib/data/topics_data.dart`, and `lib/services/local_storage_service.dart`). `lib/utils/`, `lib/widgets/common/`, and `lib/widgets/navigation/` include `.gitkeep` markers.
- **Assets & fonts:** No `assets/` directory exists in the repository; `pubspec.yaml` uses Material icons (`uses-material-design: true`) and illustrations are drawn with `CustomPaint`.

## Technology Stack

- **Framework:** Flutter (Material 3)
- **Language:** Dart (`^3.10.4`)
- **Packages (`pubspec.yaml`):**
  - `shared_preferences: ^2.5.3` — scoped offline-first local persistence
  - `supabase_flutter: ^2.18.4` — optional email authentication and cloud sync
  - `cupertino_icons: ^1.0.8` — iOS-style icon set
- **Dev & Quality:** `flutter_test` (SDK), `flutter_lints: ^6.0.0` (configured in `analysis_options.yaml`)
- **Platforms:** Standard Flutter platform targets (`android/`, `ios/`, `web/`, `windows/`, `linux/`, `macos/`)

## Getting Started

### Prerequisites

- Flutter SDK (with Dart SDK `^3.10.4`)
- Android Studio or Visual Studio Code
- An Android emulator, physical Android device (with USB debugging enabled), or supported desktop/web target

Verify your setup:

```bash
flutter doctor
```

### Installation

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

### Running in Offline / Guest Mode (Default)

No backend credentials are required. If Supabase defines are omitted, MathMash runs in Guest Mode with local `SharedPreferences` persistence:

```bash
flutter run
```

### Running with Optional Supabase Cloud Sync

`BackendConfig` reads `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` (with a legacy fallback to `SUPABASE_ANON_KEY`) at compile time.

**Option A — Using `supabase.env.json` (recommended for local dev):**

1. Copy `supabase.env.example.json` to `supabase.env.json` (already listed in `.gitignore`) and fill in your Supabase URL and publishable key.
2. Run with `--dart-define-from-file`:

   ```bash
   flutter run --dart-define-from-file=supabase.env.json
   ```

**Option B — Passing inline `--dart-define` flags:**

```bash
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

Do not commit `supabase.env.json` or real credentials to version control.

### Building & Testing on Android Devices

1. Confirm Flutter detects your USB-connected Android device:

   ```bash
   flutter devices
   ```

2. Run directly on the device:

   ```bash
   flutter run
   ```

3. Build a release APK:

   ```bash
   flutter build apk --release
   ```

   Output: `build/app/outputs/flutter-apk/app-release.apk`

4. Install via ADB:

   ```bash
   adb install build/app/outputs/flutter-apk/app-release.apk
   ```

### Tests & Static Analysis

Run static analysis (`--no-pub` avoids symlink permission issues on Windows when Developer Mode is disabled):

```bash
flutter analyze --no-pub
```

Run the automated test suite (10 test files in `test/`):

```bash
flutter test
```

## Project Structure

```text
mathmash/
├── lib/
│   ├── app/
│   │   ├── app.dart                      # MathMashApp root widget, initial auth route & text scaling
│   │   └── routes.dart                   # Named routes (/, /sign-in, /sign-up, /home)
│   ├── data/
│   │   ├── challenges/                   # 225 curated MCQs (Form 1–3) & lookup helpers
│   │   │   ├── challenge_question_bank.dart
│   │   │   ├── form1_questions.dart
│   │   │   └── form2_3_questions.dart
│   │   ├── algebra_exercises.dart        # 5 starter algebra ExerciseQuestion items
│   │   ├── lessons_data.dart             # Placeholder (comment only)
│   │   └── topics_data.dart              # Placeholder (empty)
│   ├── models/
│   │   ├── adaptive_progress.dart        # Per-topic adaptive state
│   │   ├── challenge_models.dart         # Modes, SchoolForm, topics, questions & results
│   │   ├── exercise_progress.dart        # Exercise attempt & accuracy records
│   │   ├── user_profile.dart             # UserProfile, AvatarPreset, LearnerRank, LearnerBadge
│   │   ├── lesson.dart                   # Placeholder (empty)
│   │   ├── question.dart                 # Placeholder (empty)
│   │   ├── student_progress.dart         # Placeholder (empty)
│   │   └── topic.dart                    # Placeholder (comment only)
│   ├── screens/
│   │   ├── auth/                         # WelcomeScreen, SignInScreen, SignUpScreen
│   │   ├── challenges/                   # ChallengesTab, setup sheet, session & result views
│   │   ├── exercises/                    # Interactive adaptive ExerciseScreen
│   │   ├── home/                         # HomeScreen shell (5-tab NavigationBar)
│   │   ├── learning/                     # LearningMapScreen (5 algebra topics)
│   │   ├── lessons/                      # AlgebraIntroScreen + inline quiz
│   │   ├── profile/                      # ProfileTab, EditProfileSheet, SettingsScreen
│   │   └── progress/                     # ProgressTab analytics dashboard
│   ├── services/
│   │   ├── auth/                         # AuthService, SupabaseAuthService, AuthStore
│   │   ├── sync/                         # CloudProgressRepository, SupabaseProgressRepository, SyncCoordinator
│   │   ├── adaptive_learning_service.dart
│   │   ├── adaptive_question_generator.dart
│   │   ├── backend_config.dart           # Compile-time Supabase env configuration
│   │   ├── challenge_engine.dart         # Session builder & in-session AdaptiveTracker
│   │   ├── challenge_session_store.dart  # Scoped challenge history & stats store
│   │   ├── local_storage_service.dart    # Placeholder (empty)
│   │   ├── profile_store.dart            # Scoped profile & preferences store
│   │   ├── progress_service.dart         # Scoped exercise progress persistence
│   │   └── storage_scope.dart            # Guest (guest_*) vs user (user_<uid>_*) key scoping
│   ├── theme/
│   │   ├── app_colors.dart               # Brand & semantic color palette
│   │   └── app_theme.dart                # Material 3 light theme
│   ├── utils/                            # Reserved (.gitkeep)
│   ├── widgets/
│   │   ├── common/                       # LightbulbIllustration, MathMashBackground, .gitkeep
│   │   ├── navigation/                   # Reserved (.gitkeep)
│   │   └── progress_summary_card.dart    # Dashboard exercise progress card
│   └── main.dart                         # App entry point & optional Supabase init
├── test/                                 # 10 unit & widget test files
├── docs/                                 # Detailed technical documentation
├── REPORT_CONTENT.md                     # CDCS253 6A project report content guide
├── supabase.env.example.json             # Template for local --dart-define-from-file config
├── analysis_options.yaml                 # flutter_lints configuration
└── pubspec.yaml                          # Dependencies & SDK constraints
```

## Documentation

- [Architecture](docs/architecture.md) — App bootstrap, routing, models, scoped local storage, Supabase `user_progress` schema, and `SyncCoordinator` flow.
- [Features](docs/features.md) — Screen-by-screen walkthrough of auth, learning flows, challenge engine, adaptive learning, progress analytics, and profile gamification.
- [Testing and Contributing](docs/testing-and-contributing.md) — Overview of all 10 test suites, verification commands, Supabase setup, and contribution guidelines.
- [REPORT_CONTENT.md](REPORT_CONTENT.md) — Copy-and-paste project report content for CDCS253 6A.

## Development Workflow

1. Pull the latest changes from the target branch.
2. Create a branch for your task:

   ```bash
   git checkout -b feature/your-task
   ```

3. Make your changes and run `flutter analyze --no-pub` and `flutter test`.
4. Commit with a descriptive message:

   ```bash
   git add <files>
   git commit -m "Describe your change"
   ```

5. Push your branch and open a Pull Request.

Do not commit generated build artifacts, local machine configuration, `supabase.env.json`, signing keys, API keys, or secrets.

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
