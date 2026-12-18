# Testing & Contributing

This guide covers the automated test suite, static analysis commands, and practical workflows for extending MathMash safely.

For system design and data models, see [Architecture](architecture.md). For user-facing behavior and known gaps, see [Features](features.md).

## Test Suite Overview (`test/` — 10 Files)

| File | Coverage |
| --- | --- |
| `test/adaptive_flow_test.dart` | `AdaptiveQuestionGenerator` validity, level clamping, and guaranteed integer linear solutions across levels 1–3; `ChallengeSessionScreen` Quick Practice adaptive `L1 → L2 → L1` flow and persistence. |
| `test/auth_scope_sync_test.dart` | `StorageScope` guest (`guest_*`) vs. per-user (`user_<uid>_*`) isolation, new-account sign-up Guest migration, multi-account switching, empty-account sign-in migration, manual sync Guest merging, offline cloud diagnostics, and `ProfileTab` reactive auth UI (Direct Sign In, Cloud Synced pill, Sync Progress Now, Sign Out / Switch Account). |
| `test/challenge_engine_test.dart` | `ChallengeMode`, `SchoolForm`, `ChallengeTopic`, `ChallengeConfig`, and `ChallengeResult` contracts; `AdaptiveTracker` level transitions and hint handling; `ChallengeEngine` session builders, fallbacks, and error handling; `ChallengeSessionStore` in-memory stats and reset. |
| `test/challenge_question_bank_test.dart` | Bank integrity invariants: exact counts (225 total, 75 per Form, 15 per `(Form, topic)`, 5 per difficulty), unique IDs and prompts, 4 distinct non-empty options, valid `correctIndex`, and non-empty `hint` and `explanation`. |
| `test/challenge_session_screen_test.dart` | Widget tests for Quick Practice adaptive flow and hints, Topic linear scaling banners, timer toggle/timeout/pause-on-Leave-dialog, Try Again reset, Mixed breakdown, empty/small bank handling, and narrow viewport layout. |
| `test/challenge_setup_sheet_test.dart` | Topic and Mixed setup sheet defaults, returned `ChallengeConfig` values, topic best-score badges, Form switching, and compact-screen overflow checks. |
| `test/challenges_tab_test.dart` | Question bank helper counts, `ChallengesTab` banner/Form selector/cards, Form switching status tags, launching Quick/Topic/Mixed flows, narrow `360x640` `HomeScreen` tab layout, and verifying Try Again preserves the first run without double-recording. |
| `test/profile_store_test.dart` | `UserProfile` defaults, JSON round-trip and safe fallbacks, `LearnerRank` and `LearnerBadge` evaluation, and `ProfileStore` persistence and reset methods. |
| `test/profile_tab_test.dart` | `ProfileTab` guest defaults, live stats/rank/badges, editing profile, `SettingsScreen` preferences and progress reset, Log Off confirmation/navigation, and `HomeScreen` greeting integration at `360x640`. |
| `test/widget_test.dart` | Smoke test verifying `MathMashApp` renders `WelcomeScreen` (`MATH\nMASH` and `Continue as Guest`). |

## Running Tests & Static Analysis

Run the full test suite:

```bash
flutter test
```

Run a single test file (for example, after editing the challenge question bank):

```bash
flutter test test/challenge_question_bank_test.dart
```

Run static analysis (`flutter_lints` configured in `analysis_options.yaml`; `--no-pub` avoids Windows symlink permission issues when Developer Mode is disabled):

```bash
flutter analyze --no-pub
```

Before opening a pull request, ensure both `flutter analyze` and `flutter test` complete cleanly with no new warnings or failures.

## Contributor Guides

### Adding Challenge Questions

Challenge questions live in `lib/data/challenges/`:

- `form1_questions.dart` — Form 1 questions
- `form2_3_questions.dart` — Form 2 and Form 3 questions
- `challenge_question_bank.dart` — Aggregates `allChallengeQuestions` and provides `questionsForForm` / `questionsFor`

Every `ChallengeQuestion` must satisfy the invariants enforced by `test/challenge_question_bank_test.dart`:

1. **Exact bank symmetry**: Currently 5 questions per `(Form, topic, difficulty)` cell (3 Forms × 5 topics × 3 difficulties × 5 = 225). Adding or removing questions without updating every cell (or updating the bank test intentionally) will fail the integrity test.
2. **Uniqueness**: Globally unique `id` and `prompt`.
3. **Options**: Exactly 4 distinct, non-empty option strings and a `correctIndex` in `0..3`.
4. **Feedback**: Non-empty `hint` and `explanation` strings.
5. **Valid metadata**: Valid `SchoolForm`, `ChallengeTopic`, and `difficulty` in `1..3`.

Verify with:

```bash
flutter test test/challenge_question_bank_test.dart
```

### Adding Exercises or Topics

- **Adding an exercise set**: Add a new `List<ExerciseQuestion>` in `lib/data/algebra_exercises.dart` (or a new file under `lib/data/`). In `lib/screens/learning/learning_map_screen.dart`, wire the matching topic to launch `ExerciseScreen` with the new list instead of `algebraBasicsQuestions`.
- **Adding a new topic**:
  1. Add the enum value and metadata (`id`, `title`, `subtitle`, `difficultyTag`) to `ChallengeTopic` in `lib/models/challenge_models.dart`.
  2. Add matching topic entries in `LearningMapScreen` (`lib/screens/learning/learning_map_screen.dart`) and `_kAlgebraTopics` in `ProgressTab` (`lib/screens/progress/progress_tab.dart`).
  3. Add corresponding procedural generation logic in `AdaptiveQuestionGenerator` (`lib/services/adaptive_question_generator.dart`).
  4. Add bank questions for all 3 Forms and difficulties `1..3` under `lib/data/challenges/`, and update `test/challenge_question_bank_test.dart` and engine/UI tests as needed.

### Configuring Supabase Locally

`BackendConfig` (`lib/services/backend_config.dart`) reads compile-time environment variables (`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, and legacy fallback `SUPABASE_ANON_KEY`).

**Option A — Using `supabase.env.json`:**
Copy `supabase.env.example.json` to `supabase.env.json` (gitignored in `.gitignore`), populate your credentials, and run:

```bash
flutter run --dart-define-from-file=supabase.env.json
```

**Option B — Inline `--dart-define` flags:**

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your-supabase-publishable-key
```

If either `SUPABASE_URL` or the key is omitted, `BackendConfig.isConfigured` evaluates to `false` and the app runs cleanly in Guest / offline `SharedPreferences` mode. Do **not** commit `supabase.env.json` or real project keys to source control.

The required Supabase table (`user_progress`, conflict key `user_id`) and JSONB columns are documented in [Architecture](architecture.md#cloud-repository-libservicessync).

### Coding & Git Hygiene

- Follow `package:flutter_lints/flutter.yaml` conventions; keep code formatted with `dart format`.
- Keep changes tightly scoped—do not mix unrelated refactors or empty placeholder cleanups into feature/doc commits.
- Prefer offline-safe behavior: catch persistence or network errors gracefully in UI paths and keep guest mode working without Supabase configured.
- Reuse existing singleton stores (`ProfileStore`, `ChallengeSessionStore`, `AuthStore`, `SyncCoordinator`) and pass optional test doubles where constructors support dependency injection (for example, `ChallengesTab`, `ProgressTab`, `ChallengeSetupSheet`, and `configureForTesting(...)` on `AuthStore`/`SyncCoordinator`).
- Stage only the files you intend to commit (`git add <paths>`) and verify `git status` and `git diff --cached` before committing.
