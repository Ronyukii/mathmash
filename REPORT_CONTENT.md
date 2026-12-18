# MathMash Google Doc Report Content (Copy-and-Paste Guide)

**Target Google Doc:** [Report MathMash](https://docs.google.com/document/d/1Pe0QrMpCO5r6ZnhT8dl8qNvS7sevqY1X86BzeXj0Zr8/edit)  
**Course:** CDCS253 Multimedia Instructional Design (Group Project: Interactive Learning Media Report)  
**Group:** CDCS253 6A | **Prepared for:** Dr. Nurul Hijja Binti Mazlan | **Submission Date:** 20 December 2026

## Paste Guide and Remaining Action Items

1. Copy each section below into the matching heading or table in the Google Doc (`Report MathMash`).
2. **Heading Numbering Note:** In the existing Google Doc template, Section `4.1 User Interface` jumps directly to `4.2.1 Main Menu`, `4.2.2 [Module 1]`, and `4.2.3 [Module 2]`, and the manual Table of Contents omits `4.2`. The headings in this file follow that template numbering so you can paste directly without breaking the existing outline. Update the Google Doc manual Table of Contents page numbers after pasting.
3. **Remaining `[INSERT ...]` Items Requiring Manual Input:**
   - **Section 3.3.1:** Redraw the Mermaid or text flowchart as a clean flowchart graphic in Google Docs or Draw.io if required by the lecturer, then replace or accompany the text flow.
   - **Section 3.6:** Confirm member roles, confirm git/non-git contributions (especially for Sohazizan Bin Suhaili and the `Kyran-Git` commits under `niklauscareer@gmail.com`), and insert proof screenshots for all four team members.
   - **Section 4.2.1 to 4.2.3:** Capture and insert actual device or emulator screenshots for every `[INSERT SCREENSHOT: ...]` callout.
   - **Section 4.4:** Confirm manual device checks on a physical Android or emulator build if you want every row marked after live device sign-off.
   - **Section 4.5:** Conduct the 10-item System Usability Scale (SUS) survey with real participants, fill in the `[INSERT COUNT]` tallies under scores 1 to 5, and compute the final SUS score.
   - **Appendix:** Attach the exported test output, folder map, blank/completed SUS form, and UI screenshot set.

---

## 1.0 INTRODUCTION

### 1.1 Background of Study

Algebra is one of the core foundations of lower secondary mathematics in Malaysia, spanning Form 1, Form 2, and Form 3. At this stage, students transition from concrete arithmetic numbers to abstract symbols such as variables, constants, coefficients, algebraic expressions, and linear equations. Many learners find this transition difficult because traditional textbook exercises often present static problems without immediate feedback, step-by-step hints, or difficulty adjustment tailored to individual mastery.

Mobile learning applications offer a practical way to support self-paced revision outside the classroom. However, general-purpose quiz tools rarely combine structured introductory lessons, topic-based practice, timed and untimed challenge modes, and adaptive difficulty scaling within a single lightweight application.

MathMash is a cross-platform interactive mathematics learning application built with Flutter and Dart by the IRSS Team (CDCS253 6A, UiTM Shah Alam). The application introduces secondary school students to algebraic concepts through an interactive Algebra Foundations lesson, guided multiple-choice exercises, an adaptive Challenge mode covering Form 1 to Form 3 topics, a unified Progress tracker, and a customizable learner Profile with rank and badge motivation. MathMash works offline by default using local device storage (`SharedPreferences`) and supports optional Supabase cloud authentication and progress synchronization when configured.

### 1.2 Problem Statements

1. **Difficulty Transitioning to Abstract Algebra:** Form 1 to Form 3 students often struggle to grasp abstract algebraic notation, including distinguishing variables from constants, identifying coefficients, simplifying like terms, and balancing linear equations, when learning solely from static worksheets.
2. **Lack of Immediate, Non-Punitive Feedback and Scaffolding:** Traditional homework and paper quizzes delay error correction. Without immediate explanations and optional hints, learners repeat misconceptions or feel discouraged when stuck on unfamiliar problems.
3. **Static One-Size-Fits-All Question Difficulty:** Fixed question sets either bore advanced students with repetitive basic items or overwhelm beginners with advanced problems, rather than adapting difficulty dynamically to learner competence.
4. **Fragmented Motivation and Progress Visibility:** Learners need clear indicators of topic mastery, accuracy, streaks, and reachable milestones to sustain regular mathematics practice without requiring a constant internet connection.

### 1.3 Project Objectives

1. To design and develop **MathMash**, a Flutter-based interactive multimedia learning application focused on Form 1 to Form 3 algebra concepts.
2. To implement structured instructional scaffolding through an interactive introductory lesson (`AlgebraIntroScreen`), a five-topic Learning Map (`LearningMapScreen`), and hint-supported exercises (`ExerciseScreen`).
3. To integrate adaptive difficulty logic (`AdaptiveLearningService`, `AdaptiveTracker`, and `AdaptiveQuestionGenerator`) that scales questions across three difficulty levels based on learner accuracy, streaks, and hint usage.
4. To evaluate the functional reliability of the application through automated unit and widget tests, static code analysis, and structured functionality and usability testing.

### 1.4 Scope and Limitations

#### 1.4.1 Scope

- **Target Users:** Malaysian lower secondary school students across Form 1, Form 2, and Form 3 learning foundational and intermediate algebra.
- **Subject Coverage:** Five core algebra topics represented across the Learning Map and Challenge engine:
  1. Meet Algebra (variables and constants)
  2. Algebraic Terms (coefficients and terms)
  3. Algebraic Expressions (writing and evaluating expressions)
  4. Simplifying Expressions (combining like terms)
  5. Linear Equations (equality and solving equations)
- **Application Modules:**
  1. Welcome and Authentication (`WelcomeScreen`, `SignInScreen`, `SignUpScreen`, plus instant Guest Mode)
  2. Home Dashboard (`HomeScreen` with five-tab bottom navigation)
  3. Learning Module (`LearningMapScreen`, `AlgebraIntroScreen`, `ExerciseScreen`)
  4. Challenges Module (`ChallengesTab`, `ChallengeSetupSheet`, `ChallengeSessionScreen`, `ChallengeResultView`, 225-question curated bank across Form 1 to Form 3, and `AdaptiveQuestionGenerator`)
  5. Progress Module (`ProgressTab` combining exercise, adaptive, and challenge statistics)
  6. Profile and Settings Module (`ProfileTab`, `EditProfileSheet`, `SettingsScreen`, six avatar presets, five `LearnerRank` tiers, six `LearnerBadge` achievements, and `1.15x` large-text accessibility toggle)
- **Technical Scope:** Cross-platform Flutter codebase targeting Android, iOS, Web, Windows, macOS, and Linux, with local `SharedPreferences` persistence and optional Supabase authentication and progress synchronization.

#### 1.4.2 Limitation

- The introductory interactive lesson module (`AlgebraIntroScreen`) is currently implemented for the first topic (`Meet Algebra`) only, while the remaining four topics route directly to practice exercises.
- In `LearningMapScreen`, all five topic cards currently launch `ExerciseScreen` using the five-item `algebraBasicsQuestions` starter set rather than separate topic-specific exercise banks.
- Several summary counters in the current UI prototype remain static, specifically the `Lessons`, `Stars`, and `Day streak` cards on `_DashboardTab` (displayed as `0`) and the `0 / 5 topics` overall progress bar on `LearningMapScreen`.
- Supabase cloud authentication and sync (`profiles`, `exercise_progress`, and `adaptive_progress`) require `--dart-define` credentials (`SUPABASE_URL` and `SUPABASE_ANON_KEY`) at build time. Without those keys, the app runs in local Guest Mode, and challenge session history (`ChallengeSessionStore`) is stored locally only.
- Formal empirical usability testing with target secondary school participants has not yet been completed and remains pending data collection.

### 1.5 Project Significant

- **For Students:** Provides an accessible, zero-barrier offline-ready study companion where students can start learning immediately as guests, explore concepts step by step, request hints before guessing, and practice at an adaptive difficulty suited to their current competence.
- **For Educators and Instructional Designers:** Demonstrates how multimedia instructional principles, including scaffolded guided discovery, immediate explanatory feedback, mastery-based adaptive progression, and lightweight gamification, can be translated into clean mobile software architecture.
- **For Developers and Researchers:** Offers a modular, well-tested Flutter reference implementation (59 automated tests and zero static analysis warnings) showing how local-first learning analytics and optional cloud synchronization can coexist in an educational app.

---

## 2.0 LITERATURE REVIEW

### 2.1 Theories Related to Learning

The instructional design of MathMash draws on four established educational and human-computer interaction frameworks, each mapped directly to concrete features in the application:

1. **Scaffolded Guided Discovery (Wood, Bruner, & Ross, 1976):** Instructional scaffolding provides structured temporary support while learners build new mental models, then gradually removes support as competence grows. In MathMash, `LearningMapScreen` sequences five algebra topics from Beginner (`Meet Algebra`, `Algebraic Terms`) through Intermediate (`Algebraic Expressions`, `Simplifying Expressions`) to Advanced (`Linear Equations`). Within `AlgebraIntroScreen`, learners move through four bite-sized instructional stages (`What is Algebra?`, `Variables and Constants`, `Understanding Coefficients`, and `Worked Example` covering parts of `3x + 7` and substituting `x = 2`) before attempting a five-question knowledge check.
2. **Zone of Proximal Development (Vygotsky, 1978) and Mastery Learning (Bloom, 1968):** Vygotsky's Zone of Proximal Development (ZPD) describes the optimal instructional range between what a learner can solve independently and what they can solve with guidance. Bloom's mastery learning model emphasizes adjusting instructional pace and challenge so learners achieve foundational mastery before advancing. MathMash operationalizes both ideas using a three-tier adaptive difficulty system (Level 1 Easy, Level 2 Medium, Level 3 Hard):
   - In `AdaptiveLearningService` (used by `ExerciseScreen`), per-topic difficulty increases by one level after **3 consecutive unhinted correct answers** and decreases by one level after **2 consecutive incorrect answers**.
   - In `AdaptiveTracker` (used inside `ChallengeSessionScreen`), in-session difficulty increases after **2 consecutive unhinted correct answers** and decreases after **2 consecutive incorrect answers**.
   - In Quick Practice sessions, `AdaptiveQuestionGenerator` dynamically generates fresh problems scaled numerically to the learner's active competence level, ensuring students stay inside an appropriately challenging band.
3. **Immediate Explanatory Feedback (Hattie & Timperley, 2007):** Timely, specific feedback helps learners identify misconceptions immediately rather than reinforcing errors. Both `ExerciseScreen` and `ChallengeSessionScreen` evaluate multiple-choice selections instantly, highlight correct and incorrect choices, display a topic explanation after every answer, and allow learners to toggle hints before answering. Crucially, MathMash separates formative support from mastery credit: hinted answers still count toward accuracy, but reset or pause the level-up streak so learners only advance difficulty after independent mastery.
4. **Gamification and Self-Regulated Motivation (Deterding et al., 2011):** Game-inspired elements can sustain engagement in non-game educational contexts when tied to meaningful effort rather than superficial points. MathMash avoids cluttered point inflation and instead uses a five-tier `LearnerRank` progression (`Algebra Explorer`, `Variable Scout`, `Term Tamer`, `Equation Pro`, `MathMash Master`), six goal-oriented `LearnerBadge` milestones (`First Step`, `Challenger`, `Hot Streak`, `Sharp Mind`, `Level Up`, `Math Regular`), streak counters, selectable daily question goals (`5`, `10`, `15`, or `20` in the UI, clamped to `5` to `50` in `ProfileStore`), and optional countdown timers (`30s`, `45s`, or `60s` configured in `SettingsScreen`).

### 2.2 Conceptual Model

MathMash's conceptual model connects **Instructional Theory**, **Interactive Learning Modules**, **Adaptive Engine & Analytics**, and **Persistence & Sync** into a continuous learning loop:

```text
+-----------------------------------------------------------------------+
|                    PEDAGOGICAL FOUNDATIONS                            |
|  Scaffolded Discovery | ZPD & Mastery | Immediate Feedback | Gamify   |
+-----------------------------------+-----------------------------------+
                                    |
                                    v
+-----------------------------------------------------------------------+
|                     MATHMASH USER INTERFACE                           |
|  1. Auth & Onboarding: Welcome / Sign In / Sign Up / Guest Mode       |
|  2. Learn Tab: Learning Map (5 Topics) -> Intro Lesson & Exercises    |
|  3. Challenge Tab: Quick Practice / Topic Challenge / Mixed Challenge |
|  4. Progress Tab: Accuracy, Adaptive Levels, Recommendations, History |
|  5. Profile Tab: Ranks (5), Badges (6), Daily Goal, Accessibility     |
+-----------------------------------+-----------------------------------+
                                    |
                                    v
+-----------------------------------------------------------------------+
|                   ADAPTIVE & INSTRUCTIONAL ENGINE                     |
|  - AdaptiveLearningService: +1 level (3 unhinted) / -1 (2 wrong)      |
|  - AdaptiveTracker: +1 level (2 unhinted) / -1 (2 wrong) in session   |
|  - AdaptiveQuestionGenerator: dynamic L1 to L3 items across 5 topics  |
|  - ChallengeQuestionBank: 225 curated MCQs (Form 1 to Form 3)         |
+-----------------------------------+-----------------------------------+
                                    |
                                    v
+-----------------------------------------------------------------------+
|                  LOCAL-FIRST STORAGE & CLOUD SYNC                     |
|  - SharedPreferences: profile, exercises, adaptive levels, challenges |
|  - Optional Supabase SyncCoordinator: merges guest data on sign-in    |
+-----------------------------------------------------------------------+
```

Through this model, every learner interaction in the Learn or Challenge modules updates the adaptive state and local progress stores, which immediately feed personalized recommendations, rank progression, and badge unlocks in the Progress and Profile tabs.

### 2.3 Similar Applications

#### 2.3.1 Khan Academy

Khan Academy is a widely adopted, free cross-platform educational application covering mathematics from early arithmetic to university calculus. It delivers concept instruction primarily through recorded video lessons paired with mastery-based practice exercises, step-by-step hints, and mastery points. While Khan Academy provides broad curriculum coverage and detailed teacher dashboards, its heavy reliance on streaming video and broad multi-subject structure requires consistent internet bandwidth for full video playback and is not tailored specifically to the Malaysian Form 1 to Form 3 algebra progression.

#### 2.3.2 Photomath

Photomath is a mobile mathematics solver application known for camera-based equation recognition (OCR) and automated step-by-step solution breakdowns. Learners point their device camera at handwritten or printed algebraic expressions and receive multiple solution methods with animated explanations. Although Photomath is strong at explaining how a specific problem is solved, it functions primarily as an on-demand reference and homework-checking tool rather than a structured instructional curriculum with adaptive practice sessions, timed challenges, or mastery tracking.

#### 2.3.3 Duolingo Math

Duolingo Math adapts Duolingo's bite-sized gamified lesson design to mathematics learning through short interactive exercises, visual manipulatives, streaks, XP, and daily goals. It excels at lowering learner anxiety and encouraging daily habit formation through micro-lessons and playful feedback. However, its primary focus is foundational arithmetic, geometry, and general numeracy rather than structured secondary-level Malaysian Form 1 to Form 3 algebra with configurable timed challenges and dual-mode (static bank plus dynamic generator) adaptive questioning.

#### 2.3.4 Comparison of Similar Applications

| Criteria | Khan Academy | Photomath | Duolingo Math | MathMash |
|---|---|---|---|---|
| **Primary Instructional Approach** | Video lectures paired with mastery practice exercises | Camera OCR problem scanning with step-by-step solutions | Gamified micro-lessons and interactive visual drills | Scaffolded intro lesson, hint-supported exercises, and adaptive challenges |
| **Target Algebra Scope** | Broad global K-12 and university curriculum | Any scanned arithmetic, algebra, or calculus problem | General numeracy and introductory math skills | Focused Form 1 to Form 3 algebra across 5 core topics |
| **Adaptive Difficulty Mechanism** | Mastery levels (Familiar, Proficient, Mastered) across skill units | None (solves user-submitted problems on demand) | Lesson path pacing based on exercise completion | 3-tier adaptive engine (`AdaptiveLearningService`, `AdaptiveTracker`, dynamic generator) |
| **Offline Usability** | Limited (requires downloads for offline videos, internet for full sync) | Partial (basic solver offline, advanced explanations often online) | Limited offline caching for active lessons | Full core learning, 225-question bank, generator, and progress work offline locally |
| **Practice Modes & Timer Options** | Untimed unit quizzes and course challenges | No quiz or challenge modes | Short untimed drills and timed XP ramps | Quick Practice (5Q), Topic Challenge (15Q), Mixed Challenge (20Q) with optional 30s, 45s, 60s timer |
| **Motivation & Progress Tracking** | Mastery percentages, energy points, and badges | Solution history and bookmarks | Streaks, XP, hearts, and leaderboards | 5 `LearnerRank` tiers, 6 `LearnerBadge` milestones, daily goals, and topic mastery breakdown |
| **Cost & Access Barrier** | Free, account optional for browsing but encouraged for tracking | Freemium (step explanations and animated tutorials behind subscription) | Freemium (ads and subscription tiers) | Free, zero-ads, instant Guest Mode with optional Supabase account sync |

---

## 3.0 METHODOLOGY

### 3.1 Prototype Development Model

MathMash was developed using an **Iterative Prototyping Model** structured around the **ADDIE** (Analysis, Design, Development, Implementation, Evaluation) instructional design lifecycle. Rather than deferring integration until the end of the project, the team built and verified working vertical slices across four development iterations recorded in the repository history:

1. **Iteration 1, Analysis and Foundation Setup (2 November 2026):** Analyzed Form 1 to Form 3 algebra learning needs and initialized the Flutter application shell, routing table (`AppRoutes`), custom color palette (`AppColors`), and Material 3 theme (`AppTheme`).
2. **Iteration 2, Design and Core Learning Flow (9 November 2026):** Implemented onboarding and authentication screens (`WelcomeScreen`, `SignInScreen`, `SignUpScreen`), the five-tab `HomeScreen` shell, `LearningMapScreen`, the four-section `AlgebraIntroScreen`, and `ExerciseScreen` with `AdaptiveLearningService` and `ProgressService`.
3. **Iteration 3, Challenge Engine, Question Bank, and Profile Modules (8 to 9 December 2026):** Added `ChallengeQuestion` models, `ChallengeEngine`, `AdaptiveTracker`, the 225-question Form 1 to Form 3 bank, `ChallengesTab`, `ChallengeSetupSheet`, `ChallengeSessionScreen`, `ChallengeResultView`, `ProfileTab`, `EditProfileSheet`, `SettingsScreen`, local `ChallengeSessionStore`, `ProgressTab`, and optional Supabase `SyncCoordinator`.
4. **Iteration 4, Dynamic Adaptive Generation and Verification (15 December 2026):** Integrated `AdaptiveQuestionGenerator` into Quick Practice sessions, resolved adaptive branch consistency across `ExerciseScreen` and `ChallengeSessionScreen`, and expanded automated test coverage to 59 passing tests.

### 3.2 Requirement Analysis

#### Target Users
- **Primary Users:** Lower secondary students (Form 1, Form 2, and Form 3, typically aged 13 to 15) studying algebra concepts aligned with introductory variable, term, expression, simplification, and linear equation skills.
- **Secondary Users:** Mathematics teachers or tutors recommending self-paced digital revision tools for independent study.

#### Functional Requirements
- **FR1 Onboarding and Access:** Allow learners to sign in, register an account, or enter immediately via Guest Mode without mandatory registration.
- **FR2 Structured Learning Path:** Provide a five-topic Learning Map with an interactive introductory lesson for `Meet Algebra` and hint-supported multiple-choice exercises.
- **FR3 Multi-Mode Challenges:** Support Quick Practice (5 questions), Topic Challenge (5, 10, or 15 questions), and Mixed Challenge (10, 15, or 20 questions) filtered by Form 1, Form 2, or Form 3, with an optional per-question countdown timer (toggleable in `ChallengeSetupSheet`, using the default `30s`, `45s`, or `60s` duration set in `SettingsScreen`).
- **FR4 Adaptive Difficulty Scaling:** Adjust question difficulty between Levels 1, 2, and 3 based on unhinted correct streaks and wrong-answer streaks, and generate dynamic Quick Practice questions matching the active level.
- **FR5 Progress and Analytics:** Persist exercise scores, adaptive levels, and challenge history locally, and aggregate them into topic mastery cards, study recommendations, and recent session logs in `ProgressTab`.
- **FR6 Personalization and Accessibility:** Let learners customize display name, avatar preset, school form, daily goal (`5`, `10`, `15`, or `20` in the UI, clamped to `5` to `50` in `ProfileStore`), default timer preference (`30s`, `45s`, or `60s`), `1.15x` large-text scaling, and progress or profile resets.
- **FR7 Optional Cloud Synchronization:** Synchronize profile, exercise progress, and adaptive progress to Supabase when build-time credentials are provided, merging local guest data on sign-in.

#### Non-Functional Requirements
- **NFR1 Offline Reliability:** All core lessons, exercises, 225 challenge questions, dynamic generation, and progress tracking must operate offline without network dependency.
- **NFR2 Usability and Accessibility:** Clear Material 3 hierarchy, consistent color feedback (`success`, `warning`, `error`), safe exit confirmation dialogs during active challenge sessions, and a `1.15x` text scaler option.
- **NFR3 Maintainability and Quality:** Modular separation across `models/`, `services/`, `data/`, `screens/`, and `widgets/`, verified with zero `flutter_lints` warnings and automated unit/widget tests.
- **NFR4 Cross-Platform Compatibility:** Single Flutter codebase structured for Android, iOS, Web, Windows, macOS, and Linux targets.

#### Hardware and Software Specifications
- **Development Hardware:** Standard Windows/macOS development workstation (x64 or Apple Silicon, minimum 8 GB RAM recommended) and USB-connected Android test device or emulator.
- **Target End-User Hardware:** Android or iOS smartphone/tablet (or desktop/web browser) capable of running Flutter applications with local storage for `SharedPreferences`.
- **Software Stack:** Flutter SDK `3.47.9` (stable), Dart SDK `^3.10.4` (verified on `3.13.7`), `shared_preferences: ^2.5.3`, `supabase_flutter: ^2.18.4`, `cupertino_icons: ^1.0.8`, `flutter_lints: ^6.0.0`, and `flutter_test`.

### 3.3 Design

#### 3.3.1 System Flowchart

*Paste note: You can paste the plain text flow directly or redraw the Mermaid diagram below in Draw.io or Google Drawings and insert it under Section 3.3.1.*

```mermaid
flowchart TD
    A[Launch MathMash App] --> B{BackendConfig Configured?}
    B -->|Yes| C[Initialize Supabase Client]
    B -->|No / Error| D[Fallback to Local Offline Mode]
    C --> E[Load ProfileStore from SharedPreferences]
    D --> E
    E --> F[WelcomeScreen]
    F -->|Sign In / Sign Up| G[AuthStore + SyncCoordinator Merge]
    F -->|Continue as Guest| H[HomeScreen 5-Tab Navigation]
    G --> H

    H --> T1[Tab 1: Home Dashboard]
    H --> T2[Tab 2: Learn - LearningMapScreen]
    H --> T3[Tab 3: Challenge - ChallengesTab]
    H --> T4[Tab 4: Progress - ProgressTab]
    H --> T5[Tab 5: Profile - ProfileTab]

    T2 --> L1{Topic Action}
    L1 -->|Meet Algebra Intro| L2[AlgebraIntroScreen: 4 Sections + 5Q Check]
    L1 -->|Practice Exercise| L3[ExerciseScreen + AdaptiveLearningService]
    L3 -->|Save Score & Level| S1[(SharedPreferences + Optional Supabase)]

    T3 --> C1[Quick Practice / ChallengeSetupSheet]
    C1 --> C2[ChallengeSessionScreen + AdaptiveTracker]
    C2 -->|Quick Practice| C3[AdaptiveQuestionGenerator L1 to L3]
    C2 -->|Topic / Mixed| C4[225-Question Bank Form 1 to 3]
    C3 --> C5[ChallengeResultView]
    C4 --> C5
    C5 -->|Record Result| S2[(ChallengeSessionStore Local)]

    T4 --> P1[Aggregate Progress, Adaptive Levels, Recommendations, Recent Sessions]
    T5 --> PR1[EditProfileSheet / SettingsScreen / Ranks & Badges / Log Off]
    PR1 --> S1
```

**Plain Text End-to-End System Flow:**
1. **App Startup:** `main.dart` checks `BackendConfig.isConfigured`. If Supabase keys are present, it initializes Supabase (falling back safely to offline mode on error), loads `ProfileStore`, applies any `1.15x` large-text preference in `MathMashApp`, and opens `WelcomeScreen`.
2. **Authentication or Guest Entry:** From `WelcomeScreen`, the user chooses `Sign In`, `Sign Up`, or `Continue as Guest`. Authenticated sign-in or sign-up runs `SyncCoordinator.migrateGuestDataToAccount` to merge local guest records with cloud records before navigating to `HomeScreen`.
3. **Five-Tab Navigation (`HomeScreen`):** An `IndexedStack` manages five tabs: `Home`, `Learn`, `Challenge`, `Progress`, and `Profile`. Switching to `Home`, `Progress`, or `Profile` increments a refresh tick so displayed statistics stay current.
4. **Learning Flow (`Learn` Tab):** `LearningMapScreen` displays five ordered algebra topics. Selecting `Meet Algebra` provides access to `AlgebraIntroScreen` (four interactive sections plus a five-question check). Selecting practice on any topic opens `ExerciseScreen`, which loads the topic's adaptive level (`1` to `3`), offers optional hints and explanations, updates `AdaptiveLearningService` (`+1` after 3 unhinted correct answers, `-1` after 2 wrong answers), and saves scores in `ProgressService`.
5. **Challenge Flow (`Challenge` Tab):** `ChallengesTab` allows selecting Form 1, Form 2, or Form 3 and starting Quick Practice (5 questions, untimed, using `AdaptiveQuestionGenerator`), Topic Challenge (up to 15 questions), or Mixed Challenge (up to 20 questions) via `ChallengeSetupSheet`. During `ChallengeSessionScreen`, `AdaptiveTracker` tracks streaks (`+1` after 2 unhinted correct answers, `-1` after 2 wrong answers), manages optional countdown timers, and passes final metrics to `ChallengeResultView` and `ChallengeSessionStore`.
6. **Progress and Profile Flow (`Progress` and `Profile` Tabs):** `ProgressTab` combines exercise, adaptive, and challenge stores into an overview grid, up to two weak-topic recommendations, five topic mastery cards, and the latest five sessions. `ProfileTab` displays the learner's `LearnerRank` and six `LearnerBadge` achievements, and opens `EditProfileSheet` or `SettingsScreen` (default Form, daily goal, timer defaults, `1.15x` large text, reset actions, and log off).

### 3.4 Implementation

| Tools and Software | Description |
|---|---|
| **Flutter SDK (`3.47.9`) & Dart SDK (`3.13.7`)** | Cross-platform UI framework and strongly typed language used to build MathMash's Material 3 interface, adaptive challenge engine, dynamic question generator, and state stores from a single codebase. |
| **`shared_preferences` (`^2.5.3`)** | Lightweight key-value local persistence plugin used by `ProfileStore`, `ProgressService`, `AdaptiveLearningService`, `ChallengeSessionStore`, and `SyncCoordinator` for offline-first data storage. |
| **`supabase_flutter` (`^2.18.4`)** | Optional backend SDK integrated in `SupabaseAuthService` and `SupabaseProgressRepository` to handle email authentication and synchronization of `profiles`, `exercise_progress`, and `adaptive_progress` tables when `--dart-define` keys are configured. |
| **`flutter_test` & `flutter_lints` (`^6.0.0`)** | Built-in testing framework and recommended Dart/Flutter lint ruleset used to maintain code quality (`flutter analyze --no-pub`) and run 59 unit and widget tests across 9 test files. |
| **Visual Studio Code / Android Studio** | Primary integrated development environments used for Dart coding, widget inspection, debugging, and running builds on Android USB devices, emulators, and Windows desktop. |
| **Git & GitHub** | Version control system and remote repository used by the team across 23 commits and feature branch pull requests to coordinate modules and track implementation history. |

### 3.5 Testing

Quality verification for MathMash combined three complementary testing layers:

1. **Automated Unit and Widget Testing (`flutter test`):**
   A suite of **59 automated tests across 9 test files** in `test/` was executed after the final adaptive integration commit (`558d0b2`). All **59 tests passed** (`00:12 +59: All tests passed!`) using mocked `SharedPreferences` initial values where persistence was involved:
   - `challenge_question_bank_test.dart`: Verifies exact counts (225 total questions, 75 per Form, 15 per topic, 5 per difficulty level), unique IDs, unique prompts, four distinct options, valid answer indices, hints, and explanations.
   - `challenge_engine_test.dart`: Verifies session building across Quick Practice, Topic Challenge, and Mixed Challenge, as well as `AdaptiveTracker` level-up and level-down behavior.
   - `adaptive_flow_test.dart`: Verifies `AdaptiveQuestionGenerator` output validity across all five topics and Levels 1 to 3, level clamping, exact integer solutions for linear equations, and live `ChallengeSessionScreen` difficulty scaling banners.
   - `challenges_tab_test.dart`, `challenge_setup_sheet_test.dart`, and `challenge_session_screen_test.dart`: Verify Form filtering, mode selection, setup bottom sheet configuration, timers, hints, streak badges, exit confirmation dialogs, and result screens.
   - `profile_store_test.dart` and `profile_tab_test.dart`: Verify profile persistence, rank calculation, badge unlocking, daily goal bounds (`5` to `50`), preferences, and Profile UI interactions.
   - `widget_test.dart`: Verifies initial app smoke rendering of `WelcomeScreen`.
2. **Static Code Analysis (`flutter analyze --no-pub`):**
   Static analysis against `analysis_options.yaml` (`package:flutter_lints/flutter.yaml`) completed in 40.9 seconds with **0 issues found**. (Note: plain `flutter analyze` without `--no-pub` encountered a Windows Developer Mode symlink restriction during implicit `pub get`, so `--no-pub` was used after packages were already resolved.)
3. **Manual Functional Walkthrough:**
   Interactive screens, navigation transitions, snackbars, dialogs, and accessibility toggles (`1.15x` large text) were checked against source behavior and widget tests. Full live-device sign-off items are documented in Section 4.4.

### 3.6 Team Members Contributions

*Paste note: The Google Doc template includes one `5x3` member block. Duplicate that table structure three times so each of the four CDCS253 6A members has a dedicated block. Git-verified commits are pre-filled below, while unverified roles, non-git work, and proof screenshots retain `[INSERT ...]` placeholders.*

#### Member 1

| Field | Details |
|---|---|
| **Name** | Ronald Gallet Anak Jenika (`2025161885`) |
| **Role** | [INSERT ROLE, e.g., Lead Developer / System Architect] |

| No | Description of Contribution | Screenshot of Proof |
|---|---|---|
| 1 | Initialized the MathMash Flutter repository (`0b55fac`), built authentication screens and routing (`e884741`), five-tab `HomeScreen` shell (`f32d476`), `LearningMapScreen` (`eda518a`), `AlgebraIntroScreen` (`d73797d`), and `ExerciseScreen` with `AdaptiveLearningService` (`c6f3af5`). (Git author: `Ronyukii`) | [INSERT SCREENSHOT: Git commits / Learning & Exercise UI] |
| 2 | Fixed UI imports, `ExerciseScreen` bugs, and stale tab stats (`264d731`), initialized optional Supabase auth and sync backend with local offline fallback via `AuthStore`, `SupabaseAuthService`, and `SyncCoordinator` (`03ad7e4`), persisted `ChallengeSessionStore` in `SharedPreferences` (`cf846e1`), integrated `ProgressTab` (`e36f9da`), added `AdaptiveQuestionGenerator` and adaptive flow tests (`956201f`), and resolved adaptive branch inconsistencies (`558d0b2`). (Git author: `Ronyukii`) | [INSERT SCREENSHOT: ProgressTab / Adaptive Flow Test Output] |

#### Member 2

| Field | Details |
|---|---|
| **Name** | Abdullah Ikhwan Bin Mohd Yunus (`2025167881`) |
| **Role** | [INSERT ROLE, e.g., UI/UX & Profile Module Developer] |

| No | Description of Contribution | Screenshot of Proof |
|---|---|---|
| 1 | Implemented `ProfileTab`, `EditProfileSheet`, `SettingsScreen`, `LearnerRank` and `LearnerBadge` UI, Log Off flow, and dynamic learner greeting on `HomeScreen` (`f8e96be`). (Git author: `IkhGitHub`) | [INSERT SCREENSHOT: Commit `f8e96be` / Profile & Settings UI] |
| 2 | [INSERT ANY ADDITIONAL INSTRUCTIONAL DESIGN, TESTING, OR DOCUMENTATION CONTRIBUTION] | [INSERT SCREENSHOT: Proof of additional work] |

#### Member 3

| Field | Details |
|---|---|
| **Name** | Sean Muhammad Mikhail Bin Shuhaimi (`2025159049`) |
| **Role** | [INSERT ROLE, e.g., Challenge Module Developer / Repository Maintainer] |

| No | Description of Contribution | Screenshot of Proof |
|---|---|---|
| 1 | Reviewed and merged Pull Request #1 (`a0b4948`, `Merge pull request #1 from Ronyukii/challenges_tab_implementation`). (Git author: `SeanGit`, email `niklauscareer@gmail.com`. Note: commits `604869c` to `1186e5c` for the Challenge models, 225-question bank, `ChallengeSetupSheet`, `ChallengeSessionScreen`, `ChallengeResultView`, and `ChallengesTab` were also pushed from email `niklauscareer@gmail.com` under author `Kyran-Git`, so confirm ownership before finalizing.) | [INSERT SCREENSHOT: GitHub PR #1 / Challenges Module] |
| 2 | [INSERT ANY ADDITIONAL DOCUMENTATION, UI DESIGN, OR TESTING CONTRIBUTION] | [INSERT SCREENSHOT: Proof of additional work] |

#### Member 4

| Field | Details |
|---|---|
| **Name** | Sohazizan Bin Suhaili (`2025300567`) |
| **Role** | [INSERT ROLE, e.g., Instructional Content Designer / QA & Report Coordinator] |

| No | Description of Contribution | Screenshot of Proof |
|---|---|---|
| 1 | [INSERT CONTRIBUTION 1, e.g., Question bank review, instructional script, wireframe design, or report compilation. No separate commit author was found in git history.] | [INSERT SCREENSHOT: Design, document, or testing proof] |
| 2 | [INSERT CONTRIBUTION 2, e.g., Manual UI testing / SUS survey administration / presentation slides] | [INSERT SCREENSHOT: Testing or survey proof] |

---

## 4.0 RESULT AND ANALYSIS

### 4.1 User Interface

#### 4.2.1 Main Menu

The entry and navigation layer guides learners cleanly from onboarding into the five-tab workspace:

- **Welcome Screen (`WelcomeScreen`, `/`):** Displays the `IRSS TEAM` header, bold `MATH MASH` title, custom `LightbulbIllustration` graphic over the `MathMashBackground`, and three entry paths: `Sign In`, `Don't have an account? Sign Up`, and `Continue as Guest`.
- **Sign In & Sign Up Screens (`SignInScreen` `/sign-in`, `SignUpScreen` `/sign-up`):** Provide email and password authentication connected to `AuthStore`. When Supabase credentials are not supplied at build time, the UI informs the learner and directs them smoothly to Guest Mode without crashing.
- **Home Dashboard (`HomeScreen` `/home`):** Uses an `IndexedStack` with a five-destination Material 3 `NavigationBar` (`Home`, `Learn`, `Challenge`, `Progress`, `Profile`). The Home tab displays a personalized greeting banner (`HELLO, <NAME>!`), current school form, `ProgressSummaryCard`, three snapshot cards (`Lessons`, `Stars`, `Day streak`), and quick-launch shortcuts into the Learning Map and Challenges.

[INSERT SCREENSHOT: WelcomeScreen, SignInScreen, and Home Dashboard with 5-tab NavigationBar]

#### 4.2.2 Learning Module

The Learning Module (`Learn` tab) provides scaffolded topic discovery and hint-supported practice:

- **Learning Map (`LearningMapScreen`):** Presents an `Overall progress` card and five sequential algebra topic cards (`Meet Algebra`, `Algebraic Terms`, `Algebraic Expressions`, `Simplifying Expressions`, and `Linear Equations`), tagged from Beginner to Advanced. Tapping a topic opens a detail sheet to launch practice, while `Meet Algebra` also offers `Start Intro Lesson`.
- **Algebra Intro Lesson (`AlgebraIntroScreen`):** Guides learners through four structured concept sections (`What is Algebra?`, `Variables and Constants`, `Understanding Coefficients`, and `Worked Example` identifying parts of `3x + 7` and substituting `x = 2`), followed by a five-question knowledge check with instant explanations and a completion summary.
- **Adaptive Exercise Screen (`ExerciseScreen`):** Displays multiple-choice practice items with a toggleable `Hint` panel, instant correctness feedback, step-by-step explanations, and persistent adaptive difficulty adjustments via `AdaptiveLearningService`.

[INSERT SCREENSHOT: LearningMapScreen, AlgebraIntroScreen, and ExerciseScreen showing hint and explanation feedback]

#### 4.2.3 Challenge, Progress, and Profile Modules

- **Challenges Module (`ChallengesTab`, `ChallengeSetupSheet`, `ChallengeSessionScreen`, `ChallengeResultView`):** Allows learners to switch between `Form 1`, `Form 2`, and `Form 3` and launch **Quick Practice** (5 questions, adaptive generator), **Topic Challenge** (5, 10, or 15 questions), or **Mixed Challenge** (10, 15, or 20 questions). `ChallengeSetupSheet` lets users customize topic (for Topic Challenge), question count, and toggle timed mode on or off (using the default `30s`, `45s`, or `60s` timer duration configured in `SettingsScreen`). During `ChallengeSessionScreen`, learners see progress, streak counters, adaptive level-up/level-down banners, hints, explanations, and an exit confirmation dialog before reaching `ChallengeResultView`.
- **Progress Module (`ProgressTab`):** Aggregates data from `ProgressService`, `AdaptiveLearningService`, `ChallengeSessionStore`, and `ProfileStore` into a 2x2 overview grid, up to two personalized weak-topic recommendations, five per-topic mastery cards, and the five most recent challenge sessions.
- **Profile and Settings Module (`ProfileTab`, `EditProfileSheet`, `SettingsScreen`):** Displays the learner's current `LearnerRank` (five levels from `Algebra Explorer` to `MathMash Master`), six `LearnerBadge` cards, and options to edit profile details (display name, six avatar presets, Form 1 to Form 3, daily goal options `5`, `10`, `15`, or `20` in the UI, clamped to `5` to `50` in `ProfileStore`), adjust default timer toggle and duration (`30s`, `45s`, or `60s`) and `1.15x` large-text accessibility settings, reset progress or profile data, or log off back to `WelcomeScreen`.

[INSERT SCREENSHOT: ChallengesTab, ChallengeSessionScreen with adaptive banner, ChallengeResultView, ProgressTab, and ProfileTab/SettingsScreen]

### 4.3 Result

The final implemented prototype satisfies the functional learning objectives defined in Section 1.3 and demonstrates complete local-first operation backed by automated verification:

1. **Curated and Dynamic Algebra Content:** MathMash ships with **225 unique curated multiple-choice challenge questions** (`75` per form across Form 1, Form 2, and Form 3, with `15` questions per topic split evenly into `5` Easy, `5` Medium, and `5` Hard items), plus a four-section interactive intro lesson, a five-question starter exercise bank, and `AdaptiveQuestionGenerator` for infinite dynamically parameterized Quick Practice items across all five topics and three difficulty levels.
2. **Dual Adaptive Competence Adjustment:** Both the Learn (`AdaptiveLearningService`: `+1` after 3 unhinted correct answers, `-1` after 2 incorrect answers) and Challenge (`AdaptiveTracker`: `+1` after 2 unhinted correct answers, `-1` after 2 incorrect answers) flows adapt difficulty between Levels 1 and 3 while preventing hints from inflating mastery streaks.
3. **Offline Persistence with Optional Cloud Sync:** Learner profile, preferences, exercise progress, adaptive progress, and challenge history persist locally in `SharedPreferences`. When Supabase credentials are configured via `--dart-define`, `SyncCoordinator` merges guest progress with cloud tables on sign-in.
4. **Verified Build Quality:** All **59 unit and widget tests across 9 test files** passed in `flutter test`, and `flutter analyze --no-pub` reported **0 lint or static analysis issues**.

### 4.4 Functionality Test

*Note: Status reflects automated verification (`flutter test`) observed in the codebase, alongside `[PENDING LIVE CHECK]` where physical device interaction should be confirmed by the team before submission.*

| Test ID | Feature/Function | Test Case | Test Steps | Expected Result | Status | Remarks |
|---|---|---|---|---|---|---|
| **FT-01** | App Launch & Guest Entry | Launch app and continue as Guest | 1. Open MathMash (`WelcomeScreen`). 2. Tap `Continue as Guest`. | App routes to `HomeScreen` with five bottom navigation tabs and default `HELLO, LEARNER!` greeting. | Passed (Partial Automated) / [INSERT DEVICE CHECK] | `widget_test.dart` verifies `WelcomeScreen` launch rendering, `profile_tab_test.dart` verifies `HELLO, LEARNER!` on `HomeScreen`, live tap navigation from `WelcomeScreen` to `HomeScreen` requires manual check. |
| **FT-02** | Learning Map & Intro Lesson | Open `Meet Algebra` intro lesson and complete check | 1. Open `Learn` tab. 2. Tap `Meet Algebra` then `Start Intro Lesson`. 3. Step through 4 sections and answer 5 questions. | Explanations display after each answer and completion summary shows score out of 5. | [INSERT PASS AFTER DEVICE CHECK] | Logic implemented in `AlgebraIntroScreen`, manual UI walkthrough recommended. |
| **FT-03** | Exercise Hints & Adaptive Leveling | Practice exercise with and without hints | 1. Open an exercise from `LearningMapScreen`. 2. Toggle hint on an item, then answer 3 unhinted items correctly. | Hint expands before submission, hinted correct answer resets level-up streak, and 3 unhinted correct answers raise level (`1` to `2`). | Passed (Service Logic) / [INSERT DEVICE CHECK] | Verified in `AdaptiveLearningService` and `ExerciseScreen`. |
| **FT-04** | Question Bank Integrity | Validate 225 challenge questions | 1. Run `challenge_question_bank_test.dart` against `allChallengeQuestions`. | Exactly 75 questions per Form, 15 per topic, 5 per level, unique IDs and prompts, 4 distinct options, valid answers, hints, and explanations. | Passed (Automated) | Verified by 2 tests in `challenge_question_bank_test.dart`. |
| **FT-05** | Adaptive Quick Practice & Session Flow | Scale difficulty up and down in live session | 1. Start Quick Practice on `ChallengesTab`. 2. Answer 2 questions correctly without hints, or 2 incorrectly. | `AdaptiveQuestionGenerator` serves valid L1 to L3 items and displays `Level up! Difficulty increased to Level ...` or `Adjusted to Level ... to reinforce fundamentals` banners, then records result on finish. | Passed (Automated) | Verified by `adaptive_flow_test.dart`, `challenge_engine_test.dart`, and `challenge_session_screen_test.dart`. |
| **FT-06** | Progress Aggregation | View updated mastery and recent sessions | 1. Complete an exercise or challenge. 2. Open `Progress` tab. | 2x2 summary grid, weak-topic recommendations, 5 topic cards, and recent 5 sessions update automatically. | [INSERT PASS AFTER DEVICE CHECK] | Refresh tick and store listeners implemented in `HomeScreen` and `ProgressTab`. |
| **FT-07** | Profile, Ranks, Badges & Accessibility | Edit profile and toggle `1.15x` large text | 1. Open `Profile` tab and tap `Edit profile`. 2. Change name, avatar, Form, and daily goal. 3. Open `Settings` and toggle `Larger text`. | Profile saves to `SharedPreferences`, `ChallengesTab` syncs default Form, and app scales text by `1.15x`. | Passed (Automated) | Verified by `profile_store_test.dart` and `profile_tab_test.dart`. |
| **FT-08** | Challenge Setup & Timer | Configure Topic/Mixed Challenge with optional countdown timer | 1. Open `Challenge` tab. 2. Select Form 1, 2, or 3 and tap Topic or Mixed Challenge. 3. Choose topic (for Topic Challenge), question count, and toggle timed mode on or off (using the default `30s`, `45s`, or `60s` duration from `SettingsScreen`), then start session. | Session launches with selected configuration, counts down the configured timer per question when enabled, prompts on back exit, and summarizes accuracy on `ChallengeResultView`. | Passed (Automated) | Verified by `challenges_tab_test.dart`, `challenge_setup_sheet_test.dart`, and `challenge_session_screen_test.dart`. |

### 4.5 Usability Test

The usability evaluation uses the standard 10-item **System Usability Scale (SUS)** (Brooke, 1996) rated on a 5-point Likert scale from **1 (Strongly Disagree)** to **5 (Strongly Agree)**.

*Paste note: Participant counts and scores are intentionally left as `[INSERT COUNT]` placeholders because user testing has not yet been conducted. Replace each `[INSERT COUNT]` with the number of respondents who selected that rating, then compute the final SUS score.*

| No | Statement | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| 1 | I think that I would like to use MathMash frequently. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |
| 2 | I found MathMash unnecessarily complex. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |
| 3 | I thought MathMash was easy to use. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |
| 4 | I think that I would need the support of a technical person to be able to use MathMash. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |
| 5 | I found the various functions in MathMash were well integrated. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |
| 6 | I thought there was too much inconsistency in MathMash. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |
| 7 | I would imagine that most people would learn to use MathMash very quickly. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |
| 8 | I found MathMash very cumbersome to use. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |
| 9 | I felt very confident using MathMash. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |
| 10 | I needed to learn a lot of things before I could get going with MathMash. | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] | [INSERT COUNT] |

**SUS Scoring Note (for data analysis after survey collection):**
- **Total Participants (`N`):** `[INSERT N]`
- **Calculation Method:** For odd-numbered positive items (1, 3, 5, 7, 9), subtract 1 from each participant's rating (`score - 1`). For even-numbered negative items (2, 4, 6, 8, 10), subtract each participant's rating from 5 (`5 - score`). Sum the ten adjusted values and multiply by `2.5` to obtain each participant's SUS score on a `0` to `100` scale, then report the mean SUS score (`[INSERT MEAN SUS SCORE]`). A score above `68` is commonly interpreted as above-average usability.

---

## 5.0 CONCLUSION AND RECOMMENDATION

### 5.1 Summary

MathMash was designed and built to address common obstacles faced by Malaysian lower secondary students learning Form 1 to Form 3 algebra, namely abstract notation difficulty, delayed feedback, static question difficulty, and fragmented progress tracking. Guided by scaffolding, Zone of Proximal Development, mastery learning, immediate explanatory feedback, and gamification principles, the team produced a working cross-platform Flutter prototype featuring Guest and optional Supabase authentication, a five-tab workspace, an interactive Algebra Foundations lesson, a 225-question curated challenge bank, a dynamic `AdaptiveQuestionGenerator`, unified local progress analytics, and customizable accessibility settings. Automated verification confirmed 59 passing unit and widget tests across 9 test files and 0 static analysis issues.

### 5.2 Limitations

1. **Static Dashboard and Learning Map Counters:** The `Lessons`, `Stars`, and `Day streak` snapshot cards on `HomeScreen` and the `0 / 5 topics` progress bar on `LearningMapScreen` currently display hardcoded placeholder values rather than live data from `ProgressService` or `ChallengeSessionStore`.
2. **Shared Exercise Set Across Learning Map Topics:** All five topic cards in `LearningMapScreen` currently launch `ExerciseScreen` with the same five-question `algebraBasicsQuestions` starter list instead of distinct topic-specific practice sets.
3. **Single Introductory Lesson:** Only the first topic (`Meet Algebra`) currently has a full multi-section interactive lesson (`AlgebraIntroScreen`), while topics 2 through 5 offer practice exercises only.
4. **Local-Only Challenge History and Unconfigured Cloud Credentials:** `ChallengeSessionStore` persists challenge history only on the local device and is not synced by `SyncCoordinator`. In addition, Supabase cloud sync requires `--dart-define` credentials (`SUPABASE_URL` and `SUPABASE_ANON_KEY`) that are not bundled in the repository.
5. **Pending Live Usability Data:** While internal functional and automated widget testing passed, empirical SUS testing with external Form 1 to Form 3 student participants has not yet been carried out.

### 5.3 Recommendations for Future Work

1. **Bind Dashboard and Learning Map Counters to Live Stores:** Replace hardcoded `0` values on `_DashboardTab` and `0 / 5 topics` in `LearningMapScreen` with live calculations from `ProgressService`, `AdaptiveLearningService`, and `ChallengeSessionStore`.
2. **Author Topic-Specific Intro Lessons and Exercise Sets:** Create dedicated interactive lessons and distinct practice question banks for `Algebraic Terms`, `Algebraic Expressions`, `Simplifying Expressions`, and `Linear Equations`, replacing empty placeholder files (`topics_data.dart`, `lessons_data.dart`).
3. **Extend Cloud Sync to Challenge History:** Add a Supabase table and repository methods for `ChallengeSessionStore` records so authenticated learners retain their full challenge history across devices.
4. **Enable Dynamic Generator Option in Topic and Mixed Challenges:** Extend `AdaptiveQuestionGenerator` integration beyond Quick Practice so learners can opt into unlimited generated drills in Topic Challenge as well.
5. **Conduct Formal SUS and Classroom Pilot Testing:** Administer the 10-item SUS questionnaire and pre-test / post-test algebra quizzes with Form 1 to Form 3 students to measure both usability and learning gains.

### 5.4 Conclusion

Overall, MathMash achieves its core engineering and instructional design goals as an interactive, adaptive multimedia learning prototype for Form 1 to Form 3 algebra. By combining local-first offline reliability, immediate hints and explanations, dual-tier adaptive difficulty, and clean Flutter architecture verified by 59 automated tests, the application provides a solid foundation for future curriculum expansion and classroom usability evaluation.

---

## REFERENCES

Bloom, B. S. (1968). Learning for mastery. *Evaluation Comment*, 1(2), 1-12.

Brooke, J. (1996). SUS: A quick and dirty usability scale. In P. W. Jordan, B. Thomas, B. A. Weerdmeester, & I. L. McClelland (Eds.), *Usability evaluation in industry* (pp. 189-194). Taylor & Francis.

Deterding, S., Dixon, D., Khaled, R., & Nacke, L. (2011). From game design elements to gamefulness: Defining gamification. *Proceedings of the 15th International Academic MindTrek Conference: Envisioning Future Media Environments*, 9-15.

Hattie, J., & Timperley, H. (2007). The power of feedback. *Review of Educational Research*, 77(1), 81-112.

Vygotsky, L. S. (1978). *Mind in society: The development of higher psychological processes* (M. Cole, V. John-Steiner, S. Scribner, & E. Souberman, Eds.). Harvard University Press.

Wood, D., Bruner, J. S., & Ross, G. (1976). The role of tutoring in problem solving. *Journal of Child Psychology and Psychiatry*, 17(2), 89-100.

---

## APPENDIX

Attach the following supporting items to the Appendix section of the Google Doc:

- **Appendix A: Automated Test and Static Analysis Log** (Screenshot or text transcript of `flutter test` showing 59 passed tests across 9 files and `flutter analyze --no-pub` showing 0 issues).
- **Appendix B: Project Source Structure Summary** (Overview of `lib/` modules: `app/`, `data/`, `models/`, `screens/`, `services/`, `theme/`, `widgets/`, and `test/`).
- **Appendix C: System Usability Scale (SUS) Questionnaire Form** (Printed or Google Form copy of the 10-item 1 to 5 Likert survey used for participant evaluation).
- **Appendix D: Full Application Screenshot Gallery** (High-resolution captures of Welcome, Sign In/Up, Home Dashboard, Learning Map, Algebra Intro Lesson, Exercise Screen, Challenge Setup, Active Challenge Session, Challenge Result, Progress Tab, Profile Tab, Edit Profile, and Settings).
