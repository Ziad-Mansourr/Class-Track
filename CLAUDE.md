# CLAUDE.md - ClassTrack v2 (Assignment 2: MVVM, animation, AI, tests, security)

Read this whole file before changing any code. It is the single source of truth for this work.
If this file and a chat message disagree, the chat message wins. If something is unclear, choose the
simplest option that follows this file, write it in your "Decisions" list for the final report, and keep going.

This file has two parts:
- PART A (this part, sections A0 to A17): what changes now. It OVERRIDES Part B where they disagree.
- PART B (at the end): the v1 specification (design, data model, flows, validation, Firestore rules, errors).
  It is still valid unless Part A says otherwise. "v1-7.6" means section 7.6 of Part B.

The app already exists and works (Assignment 1 version, 37 files in lib/, `flutter analyze` is clean).
This job is to CHANGE the existing code, not to rewrite it from zero. Keep every screen, text, color and
behavior of v1 unless Part A says to change it.

---------------------------------------------------------------------
## A0. How we work
---------------------------------------------------------------------
- Environment: Linux, shell is zsh. Test on Chrome (`flutter run -d chrome`). Do NOT use `-d linux`. The Android SDK
  is not installed, so do not try to build for Android.
- The project is already a Flutter project with Firebase configured. Do NOT run `flutter create`. Do NOT touch
  `lib/firebase_options.dart` or `android/app/google-services.json`.
- I (the user) made a git commit before you start. Do NOT run git commands that change anything
  (no commit, no push, no reset, no checkout). `git status` and `git diff` are fine.
- Work in ALL the PHASES of section A12, in order, WITHOUT stopping between them. After each phase run
  `flutter analyze` (and `flutter test` from Phase 6), fix every issue, write a SHORT summary (5 lines max) in chat,
  and start the next phase. We review everything together at the end.
- Stop ONLY for a hard blocker: Flutter not installed, or the project does not exist or does not pass
  `flutter analyze` at the start. Anything else: decide, note it in your "Decisions" list, and continue.
- At the start of each phase, write 3 lines: what you will change and which files you will touch.
- Before you refactor a screen, read it fully. After you refactor it, read it again and check that every v1
  behavior is still there (messages, validation, loading states, navigation, `mounted` checks, timers cancelled).
- The one-line-per-file explanation (what it does and why it exists) is written ONCE, in the final report, NOT in the code.
  I will study this code and explain it in a report, so be clear.
- Never claim something works unless you actually ran it. If you could not run it (no emulator, no device,
  no Firebase access, no AI call), say so plainly.
- Do not create files, folders, or packages that this file does not mention.
  If you think something is missing, do NOT build it: list it for me and keep going.

---------------------------------------------------------------------
## A1. What Assignment 2 asks (the checklist behind this work)
---------------------------------------------------------------------
Requirements the app must meet (the report maps each one to code, so keep the mapping easy to show):
- FR1 to FR8: already built in v1 (auth with roles, classes and join code, sessions, punch-in, quiz,
  records, backend validation by Firestore Rules, real-time teacher dashboard).
  Change for FR4: the student must SEE the distance to the teacher BEFORE tapping PUNCH IN (A5.1).
- FR9: MVVM + Repository. No Firestore, FirebaseAuth, Geolocator or AI code inside widgets.
  ViewModels receive their repositories through their constructors (A5).
- NFR1: smooth animations (60 fps target), the UI never freezes while waiting for the network or the AI (A9, A5.3).
- NFR2: no secret key in the source or in a .env file, HTTPS only, only the permissions the app needs (A7).
- NFR3: errors (no internet, location off, permission denied, session expired) show a clear message, never a crash.
- NFR4: clear status colors and messages; the countdown is always visible during a session.
New work for this assignment: animations (P5), one AI feature (P6), unit and widget tests (P7),
security protections (P8). The written report (R1 to R10) is mine; you prepare notes for it (A10).

---------------------------------------------------------------------
## A2. Golden rules (replace v1-2)
---------------------------------------------------------------------
1. Build ONLY what is written here. No extra features, screens, settings, packages or helper layers.
2. Simple code a student can study (section A11). I must be able to explain every file in a report.
3. Match the design (Part B v1-4). New small UI pieces follow the same style and AppColors.
4. Widgets contain NO Firestore, FirebaseAuth, Geolocator or AI code. They call ViewModels only.
   ViewModels and Repositories never import `package:flutter/material.dart` and never use `BuildContext`.
5. Streams and futures are created in `initState` (or inside the ViewModel), stored in a field, and NEVER created inside `build()`.
6. Do not use `DateTime.now()` to decide anything that matters for security. Rules use `request.time`.
   (The app uses `DateTime.now()` only for friendly messages and countdowns.)
7. Avoid Firestore queries that need a composite index (filter on one field, sort in Dart).
8. No emojis anywhere (code, UI, comments).

---------------------------------------------------------------------
## A3. Packages
---------------------------------------------------------------------
Existing (keep): firebase_core, firebase_auth, cloud_firestore, provider, geolocator. Dev: flutter_test, flutter_lints.
Add ONLY this one: `flutter pub add firebase_ai`  (Firebase AI Logic, used in A6).
Nothing else. No mockito (write fakes by hand), no flutter_secure_storage (the app stores nothing locally, see A7),
no ML Kit, no http package.
After adding, read the package README in the pub cache to get the CURRENT API. Never guess class or method names.

---------------------------------------------------------------------
## A4. Fix these bugs first (found by the audit of the v1 code)
---------------------------------------------------------------------
Do these in Phase 1, while you touch those files:
1. "Previous" button is almost invisible: `quiz_screen.dart` and `quiz_builder_screen.dart` give "Previous" and "Next"
   very different flex values (14 next to the default 1). Make the ratio 10 (Previous) to 14 (Next).
2. `teacher_home_screen.dart` creates the Firestore stream inside `build()` (and logout rebuilds it with an empty uid).
   Create the stream once in `initState`.
3. GPS errors: only `AppException` and `FirebaseException` are caught in punch-in and quiz. Any other error
   goes uncaught. The ViewModels must catch everything and show a message ("Could not get your location. Try again.").
4. `submitAttempt` re-reads the record after saving; if that read fails the student sees an error although the record was saved.
   After a successful write, do NOT re-read. Build the result from the data you just wrote.
5. `segment_toggle` has one hardcoded shadow color: move it into AppColors.
6. `SessionModel.isOpen` reads `DateTime.now()` inside the model. Replace it with `isOpenAt(DateTime now)` so it can be tested.
7. Models import Firebase types: `Timestamp` may stay (it is a plain Dart class and works in unit tests), but
   `FieldValue.serverTimestamp()` must move out of the models into the repository that writes the record.

---------------------------------------------------------------------
## A5. Architecture: MVVM + Repository (FR9)
---------------------------------------------------------------------
### A5.0 Layers
View (screens and widgets) -> ViewModel (ChangeNotifier) -> Repository (abstract class + Firebase implementation) -> Firebase / GPS / AI.
Models are plain classes passed between layers. Direction: user events go down, data comes back up,
the ViewModel calls `notifyListeners()` and the View rebuilds.

### A5.1 Folder structure (this REPLACES the folder list in v1-5; `lib/firebase/` is deleted at the end of Phase 2)
```
lib/
  main.dart
  firebase_options.dart            (do not touch)
  models/        user_model, class_model, enrollment_model, session_model, record_model, question_model,
                 location_model                                   (location_model is new)
  repositories/  auth_repository, class_repository, session_repository, attendance_repository,
                 location_repository, quiz_ai_repository
                 (each file = one abstract class + its Firebase/Geolocator/AI implementation, same file)
  viewmodels/    attempt_view_model, punch_in_view_model, quiz_view_model, auth_view_model,
                 class_view_model, session_view_model, quiz_builder_view_model
  providers/     user_provider
  utils/         app_colors, validators, auth_errors, date_format, app_exception, attendance_rules
  screens/       (same files as v1)
  widgets/       (same files as v1; countdown_card changes, see A5.2)
test/
  fakes/         fake_repositories.dart
  unit/          attendance_rules_test, punch_in_view_model_test, quiz_view_model_test, auth_view_model_test,
                 class_view_model_test, quiz_builder_view_model_test, models_and_validators_test
  widget/        punch_in_screen_test, quiz_screen_test, login_screen_test, join_class_screen_test,
                 countdown_card_test
firestore.rules, README.md, REPORT_NOTES.md   (project root)
```
Navigation stays plain `Navigator.push` with `MaterialPageRoute`. No routers.

### A5.2 Repositories (all methods are Future/Stream; no BuildContext; no UI text except in AppException messages)
Each repository is an `abstract class` with the methods below, plus one implementation class
(`FirebaseAuthRepository`, `FirebaseClassRepository`, `FirebaseSessionRepository`, `FirebaseAttendanceRepository`,
`GeolocatorLocationRepository`, `FirebaseAiQuizRepository`). The implementation takes its Firebase object in the
constructor with a default (for example `FirebaseFirestore? firestore` then `firestore ?? FirebaseFirestore.instance`).
There are no static Firebase calls anywhere.
- AuthRepository: `Stream<String?> authStateChanges()` (the uid or null), `Future<UserModel?> getUser(uid)`,
  `Future<UserModel> register({name,email,password,role,studentID})`, `Future<UserModel> login(email, password)`,
  `Future<void> signOut()`. Keep v1 behavior: if writing users/{uid} fails after the Auth user is created, delete the Auth user.
- ClassRepository: `createClass({name, semester, teacher})`, `teacherClassesStream(teacherUid)`, `countStudents(classId)`,
  `classEnrollmentsStream(classId)`, `studentEnrollmentsStream(studentUid)`, `joinClass(code, student)`
  (throws `AppException("Class not found")` or `AppException("You already joined this class")`; returns nothing).
- SessionRepository: `createSession({classModel, mode, latitude, longitude, radius, questions})` returns SessionModel,
  `getSession(id)`, `closeSession(id)`, `classSessionsStream(classId)`, `openSessionsStream(classIds)`.
- AttendanceRepository: `sessionRecordsStream(sessionId)`, `isEnrolled(classId, studentUid)`,
  `getRecord(sessionId, studentUid)`, `saveRecord(RecordModel)` (the repository adds `FieldValue.serverTimestamp()`).
- LocationRepository: `Future<LocationModel> getLocation()` (high accuracy; throws `AppException` with the v1-10 messages:
  permission denied, denied forever, service off, timeout), `double distanceBetween(lat1, lon1, lat2, lon2)`.
- QuizAiRepository: `Future<List<QuestionModel>> generateQuestions(String lectureTitle)` (see A6).
- Firebase errors are translated INSIDE the repository: `FirebaseAuthException` -> `AppException(authErrorMessage(e))`,
  `FirebaseException` -> `AppException` with the v1-10 friendly text. `saveRecord` maps permission-denied to
  "The server could not verify your attendance. Try again." So ViewModels and screens only know `AppException`.
- `utils/app_exception.dart` holds `AppException(String message)` (moved out of firebase_utils).
- `LocationModel`: latitude, longitude, accuracy, isMocked (from the Geolocator position; always false on web).

### A5.3 ViewModels (all `extends ChangeNotifier`, constructor receives repositories, see example)
```dart
class SessionViewModel extends ChangeNotifier {
  final SessionRepository _sessions;
  SessionViewModel(this._sessions);
}
```
Rules for every ViewModel:
- State is public and simple: `bool isLoading`, `String? errorMessage`, plus its own fields.
- Methods are `Future`s. They set `isLoading = true; notifyListeners();` before the work and
  `isLoading = false; notifyListeners();` in a `finally`. They catch `AppException` (use its message) and any other
  error (use a short generic message). They never throw to the screen.
- A ViewModel never navigates, never shows a SnackBar, never touches a widget. The screen does: it awaits the method,
  checks `mounted`, then reads the result or `errorMessage` and shows the SnackBar or navigates.
- Every network call that the flow waits for has `.timeout(const Duration(seconds: 10))`, mapped to
  "No internet connection. Try again." (NFR1, NFR3). A queued offline write must never leave a spinner forever.
- Streams are exposed by methods that the screen calls ONCE in `initState`.

The ViewModels:
- `AuthViewModel(AuthRepository)`: `login(email, password, selectedRole)` (role check from v1-7.1 lives here),
  `register(...)`, `signOut()`, `authStateChanges()`, `loadUser(uid)`.
- `ClassViewModel(ClassRepository)`: `createClass`, `joinClass`, the three streams, `countStudents`.
- `SessionViewModel(SessionRepository, AttendanceRepository, LocationRepository)`: captures the teacher location
  (`captureLocation()`, with `location`, `locationError`), `startSession(...)`, `closeSession(id)`, session streams,
  the live counters (present, rejected, waiting) and the results rows (absent = enrolled without a record, average score,
  filters). The counting and row-building code are plain methods that take lists, so they can be unit tested.
- `AttemptViewModel(SessionRepository, AttendanceRepository, LocationRepository)`: the ONE shared base class for the two
  student attempt screens. It holds `isLoading`, `errorMessage`, `distance`, `locationReady`, `result` (RecordModel?),
  `loadDistance(session)` (reads the location and the distance to the teacher, used on screen open and by Retry), and
  the protected `runAttempt(session, student, {quizScore})` that runs the v1-7.6 checks IN ORDER:
  session open (`isSessionOpen` from attendance_rules) -> enrolled -> already present (`canAttempt`) -> GPS available
  (and not mocked, see A7) -> distance -> status (`isWithinRadius`) -> `saveRecord` -> result. No re-read after the write.
  This is the only place where the attempt order is written.
- `PunchInViewModel extends AttemptViewModel`: `punchIn(session, student)`.
- `QuizViewModel extends AttemptViewModel`: `submitQuiz(session, student, answers)`: if not all 5 answered set
  `errorMessage = "Answer all 5 questions."`, otherwise compute `calculateQuizScore` and call `runAttempt`.
- `QuizBuilderViewModel(QuizAiRepository)`: `generateDraft(lectureTitle)` (A6), `isGenerating`, `lastLatencyMs`,
  and the question completeness check used by the builder's Next button.
This is the only place where inheritance is allowed (one concrete base class). No other base classes.

### A5.4 Pure rules (file `utils/attendance_rules.dart`)
Top-level functions, no Flutter, no Firebase. These are the functions the unit tests cover:
- `bool isWithinRadius(double distance, double radius)`  (`distance <= radius`, the boundary is inside)
- `bool isSessionOpen(SessionModel session, DateTime now)`  (status active AND now before expiryTime)
- `bool canAttempt(RecordModel? existing)`  (false only when `existing` is "present"; a rejected record may retry)
- `int calculateQuizScore(List<QuestionModel> questions, List<int?> answers)`  (unanswered counts as wrong)
- `bool allAnswered(List<int?> answers)`  (5 answers, none null)
- `String decideStatus(double distance, double radius)`  ("present" or "rejected")

### A5.5 Wiring with Provider (main.dart and screens)
- `main.dart`: `MultiProvider` with `ChangeNotifierProvider(UserProvider)` and one `Provider<...Repository>` per repository
  (created once, the Firebase implementations). The theme and the 480 px width cap from v1 stay.
- A screen gets its ViewModel from the context: `context.watch<PunchInViewModel>()` / `context.read<...>()`.
  The ViewModel is created where the screen is opened:
  `ChangeNotifierProvider(create: (c) => PunchInViewModel(c.read<SessionRepository>(), c.read<AttendanceRepository>(), c.read<LocationRepository>()), child: PunchInScreen(...))`.
  Long-lived screens (home screens) get their ViewModel the same way when they are opened after login.
- Widget tests provide a ViewModel built with fake repositories in exactly the same way (A13).

### A5.6 Timers and navigation
- A countdown display is a UI concern and stays in the widget layer (A9.2). When a countdown reaches zero the
  screen reacts (live session: call `closeSession` then go to results; quiz: pop with "Time is up."), not the ViewModel.
- Live session and quiz no longer need their own `Timer.periodic` for this: `countdown_card` calls `onFinished` once (A8.3).
  The student home banner keeps its `Timer.periodic` for "Valid for mm:ss". Cancel timers and subscriptions in `dispose()`.

---------------------------------------------------------------------
## A6. The AI feature (P6): draft quiz questions with Firebase AI Logic (cloud AI)
---------------------------------------------------------------------
Why this choice (put it in the README): it works on Chrome, the API key is NOT in the app (Firebase AI Logic keeps it on
Google's side), and no Cloud Function is needed. On-device ML Kit needs a camera and Android, which we cannot test.
- Package: `firebase_ai`. Use the Gemini Developer API through Firebase AI Logic. Choose a currently supported fast Gemini model
  (verify the name in the package docs or Firebase docs; keep it in ONE constant in `quiz_ai_repository.dart`).
- `FirebaseAiQuizRepository.generateQuestions(title)`: ask the model for exactly 5 multiple-choice questions about the lecture
  title, each with 4 options and the correct index (0 to 3), as JSON (use the SDK's JSON response mode / schema if it offers one).
  Parse it into `QuestionModel`s. If the result is not exactly 5 valid questions throw
  `AppException("The AI answer was not valid. Try again.")`. Timeout 20 seconds. No internet or any other failure ->
  `AppException("No internet or AI error. You can write the questions yourself.")` (use two clear messages if easy).
- UI: in `quiz_builder_screen.dart`, step 1 only, add a small card above the question: field "Lecture title",
  button "Generate 5 draft questions (AI)" (spinner inside while running), and a line
  "AI draft - read and edit every question before you start." After success the 5 questions are written into the builder
  (the same state as manual typing), the builder stays on step 1, and the line "Generated in 2.4 s" appears (from `lastLatencyMs`;
  I need it to measure latency over 10 runs). On failure show the message in a SnackBar and the teacher keeps typing by hand.
- Nothing is saved to Firestore by the AI step. The teacher must go through the steps (Next is disabled until each question
  is complete) and press "Start quiz session". The AI never sees student data, only the lecture title.
- You cannot call the AI from here. Say so in the final report. I must enable Firebase AI Logic in the Firebase Console (A14).

---------------------------------------------------------------------
## A7. Security protections (P8) - apply each one and keep the evidence
---------------------------------------------------------------------
The report needs at least five risks with protections. Make sure these exist in the code, and write the evidence
(file and line) in REPORT_NOTES.md:
1. Client-only validation -> the Firestore Rules of v1-9 (already built). Extra rule fix: on `enrollments` create,
   `studentName` and `studentNumber` must equal the values in the student's `users` document; on `attendance_records`,
   `studentName` must equal the users document name. (Audit gap: it could be faked.) Keep the total document reads per
   request under the limit (10); count them.
2. Fake (mock) GPS -> `LocationModel.isMocked` from Geolocator. If true, the attempt stops with
   "Fake location detected. Turn off mock locations." This only works on Android (on web it is always false), and
   Rules cannot detect it. Say this honestly in the README and in REPORT_NOTES.md (limitation). Do NOT add accuracy gating:
   desktop Chrome locations are often 100 m or worse and would block every test.
3. Exposed API keys -> no secret key in the source and no .env. The AI key is held by Firebase AI Logic, not by the app.
   Re-scan the project for keys and secrets and report. Firebase client keys in `firebase_options.dart` and
   `google-services.json` are identifiers, not secrets; I will restrict them in Google Cloud (A14). Make sure `.gitignore`
   covers `.env`, `*.jks`, `*.keystore`, `key.properties`. Do not add the two Firebase config files to `.gitignore`.
4. Insecure network traffic -> HTTPS only. Set `android:usesCleartextTraffic="false"` explicitly in AndroidManifest.xml
   (the application tag). Confirm there is no `http://` network call. Leave iOS App Transport Security at its default.
5. Insecure storage -> the app stores nothing locally (no SharedPreferences, no files); the login token is handled by the
   Firebase Auth SDK. Confirm this by searching the code, and write it as the protection ("store nothing sensitive").
6. Least-privilege permissions -> only INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION on Android and
   `NSLocationWhenInUseUsageDescription` on iOS (when in use only). No camera. Confirm and report.
Weaknesses that stay (do NOT fix them, only report them in REPORT_NOTES.md R8 and R9): quiz correct answers are readable in the session
document; any signed-in user can read class join codes; a queued offline write may land after the timeout; distance in Rules is an approximation;
mock GPS cannot be detected on web or by Rules.

---------------------------------------------------------------------
## A8. Behavior changes to the v1 flows (Part B v1-7 stays valid except for these)
---------------------------------------------------------------------
### A8.1 Punch-in screen (FR4, NFR4)
- When the screen opens it calls `loadDistance(session)` once. The location card shows "Location access: Granted" and a row
  "Distance to teacher: N m" with a small refresh icon button (44 px) that calls it again. While loading show a small spinner.
  On failure show the message (permission, service off, timeout) and the same retry button.
- The PUNCH IN button is enabled when the session is open (it does not wait for the distance). On tap it reads a FRESH location
  (the record uses the fresh one, not the one shown before).
- Button states (this is the implicit animation, A9.1): idle blue "PUNCH IN"; loading spinner; accepted green "Marked present" with a check;
  rejected red "Outside allowed area" with an x. After the result appears, wait 700 ms then open the result screen as in v1.
  When the user comes back with "Try again", the button returns to idle (`reset`).
- Messages stay as in v1-7.6. "This session has ended." is the session expired message. The hint line stays.
- Rejected result screen: keep the v1 texts and ADD the line "Outside allowed area" under the title.
### A8.2 Quiz screen
- Same checks and messages as v1-7.7. Submit with fewer than 5 answers shows "Answer all 5 questions."
  (from `QuizViewModel`). When the countdown finishes the screen pops and shows "Time is up." and writes nothing.
### A8.3 Countdown card (explicit animation, A9.2)
- `widgets/countdown_card.dart` becomes a `StatefulWidget` with `SingleTickerProviderStateMixin`.
  It takes `expiryTime`, `totalSeconds` (120) and `onFinished`. It shows the mm:ss text and a circular ring.
  The ring REPLACES the linear bar in this card (deliberate change from the design, write it in Decisions).
  The text must always be computed as `expiryTime - DateTime.now()` (never a decremented counter).
### A8.4 Student home
- The "Attendance session active" banner appears and disappears with an implicit animation (A9.1).
### A8.5 Other v1 flows
- Everything else in v1-7 is unchanged, except that the code moves to ViewModels (A5) and that UserProvider is no longer the only provider. The behavior must be identical.
  Remove `hasLocationPermission` (the card now shows the real result of `loadDistance`).

---------------------------------------------------------------------
## A9. Animations (P5)
---------------------------------------------------------------------
### A9.1 Implicit (at least two)
1. PUNCH IN button: `AnimatedContainer` (color, duration 300 ms) with `AnimatedSwitcher` for the icon and label (A8.1).
2. Student home banner: `AnimatedSwitcher` (or `AnimatedOpacity`) with duration 300 ms; the child has a stable key when the
   banner shows, and an empty `SizedBox.shrink` when there is no open session.
### A9.2 Explicit (at least one)
- Circular countdown ring in `countdown_card.dart`: `AnimationController` + `Tween<double>` + `AnimatedBuilder`.
  The controller `duration` = the time left when the card is built; the tween goes from `remaining / totalSeconds` down to 0;
  `vsync: this`; started in `initState` with `forward()`; `dispose()` disposes the controller. When it completes
  call `onFinished` once. The ring color is `AppColors.primary` on a `track` background.
  Never create the controller in `build()`. Do not call `setState` on every tick (use `AnimatedBuilder`).
- No other animations. No page transitions, no Hero.

---------------------------------------------------------------------
## A10. Report notes (file `REPORT_NOTES.md`, project root, written in the last phase)
---------------------------------------------------------------------
The report is mine and individual. You write FACTUAL NOTES that I will study and rewrite in my own words. Plain English, short.
One heading per output, in this order:
- R1: table FR1-FR9 and NFR1-NFR4 -> how met and which files; the MVVM + Repository class diagram as Mermaid text (classes,
  inheritance, which repository each ViewModel uses, which screens use which ViewModel); the Firestore collections and fields used.
- R2: list of each animation: file, widget/class, the code lines (paste the short code), what it does, start and end state.
- R3: the AI feature: package, model constant, where the call is, the prompt, how the result is validated and shown, files.
- R4: ONLY the method and what I must measure myself (you cannot measure). Steps for: frame rate/jank with Flutter DevTools
  (`flutter run -d chrome --profile`, Performance tab, record while the ring animates), AI latency over 10 runs
  (use the "Generated in ..." line; table with average, min, max), offline behavior (Chrome DevTools Network: Offline) and what the
  code does in each case (read it and describe: timeouts, messages). Leave empty tables for my numbers.
- R5: neutral facts for the on-device vs cloud AI comparison for ClassTrack (accuracy, privacy, cost, offline, UX) and the choice made
  in A6 with its reasons. I write the evaluation myself.
- R6: table of ALL tests (file, test name, what it tests, expected result), the path of the fake repositories file
  and why fakes are used, and the REAL output of `flutter test` (paste it).
- R7: table of the risks in A7 (risk, where in ClassTrack, threat, protection applied, evidence = file and line).
- R8: REAL output of `flutter test --coverage` as a table: coverage % per main file (compute it from `coverage/lcov.info` with a
  one-time shell or awk command; do not add a package and do not leave scripts in the project), the paths that are still untested,
  the attack surface (inputs, network calls, stored data, permissions) and the weaknesses found (A7).
- R9: a DRAFT prioritised improvement plan table (priority, problem, impact, effort, proposed action, justification), at least 6 rows
  (for example: quiz answers readable, App Check, rate limit on AI, join code exposure, offline write after timeout, mock GPS).
- R10: placeholders: Git repository link, demo video link (Mode 1, Mode 2, animations, AI), my personal contribution.
- A final section "What the student must still do or measure" with a checklist (screenshots must show my name or student ID,
  GIF or screenshots of animations start and end, 10 AI runs, offline test, DevTools numbers, demo video, Git link).
Every number in R6 and R8 must come from a command you actually ran. Do not invent measurements.

---------------------------------------------------------------------
## A11. Code style (replaces v1-11)
---------------------------------------------------------------------
Write it like a junior Flutter developer after a Flutter course. NOT enterprise code.
- Short methods, clear names (`emailController`, `onPunchInPressed`, `loadDistance`).
- Screens: `StatefulWidget` + `setState` only for UI state (text controllers, selected tab, current question). Live data:
  `StreamBuilder` over a stream stored in a field. Business logic and loading flags live in the ViewModels.
- Models: plain classes with `fromMap` / `toMap`. No code generation.
- ALLOWED now: abstract classes for repositories only (A5.2), constructor injection, one concrete base ViewModel (AttemptViewModel),
  `SingleTickerProviderStateMixin` (required by Flutter for AnimationController).
- STILL FORBIDDEN: use cases, service locators, get_it, bloc, riverpod, routers, generics written by us, sealed classes,
  extensions, our own mixins, freezed, json_serializable, mockito, mocks generated by code.
- Comments: write NONE by default (also in tests). No `///`, no section separators, no TODO. A one-line comment is allowed only
  where something is really not obvious (and in firestore.rules).
- A widget used in 2+ places gets its own file in `widgets/`. A widget used by one screen stays in that screen's file as `_Name`.
- `const` constructors where possible. No hardcoded colors in widgets, use AppColors.
- If a block repeats 3+ times, make a small widget or method.

---------------------------------------------------------------------
## A12. Phases (run all in order, without stopping)
---------------------------------------------------------------------
Phase 1 - Architecture part 1 (auth, classes)
  Fix bugs A4 (items 1, 2, 5, 6, 7 where those files are touched). Create `utils/app_exception.dart`, `utils/attendance_rules.dart`,
  `models/location_model.dart`. Create AuthRepository, ClassRepository, AuthViewModel, ClassViewModel. Wire Provider in main.dart.
  Refactor: _StartScreen (main), Login, Register, LogoutButton, TeacherHome, CreateClass, ClassDetails (students tab), JoinClass,
  and the enrolled list of StudentHome. FirebaseUtils still exists for the parts not moved yet.
Phase 2 - Architecture part 2 (sessions, attempts, location)
  Create SessionRepository, AttendanceRepository, LocationRepository, SessionViewModel, AttemptViewModel, PunchInViewModel,
  QuizViewModel, QuizBuilderViewModel (without AI yet). Refactor StartSession, QuizBuilder, LiveSession, SessionResults,
  StudentHome banner, ClassDetails (sessions tab), PunchIn (with distance before the tap, A8.1 behavior but without animation yet),
  Quiz, AttemptResult. Fix bugs A4 items 3 and 4. DELETE `lib/firebase/firebase_utils.dart` and the folder.
  At the end: `grep` shows no Firestore/FirebaseAuth/Geolocator/firebase_ai import in `lib/screens` or `lib/widgets`
  (type-only imports are not allowed either: use AppException and models).
Phase 3 - Animations (A8.3, A9)
  countdown_card ring (explicit), PUNCH IN button states (implicit), student home banner (implicit). Remove the screens' own
  countdown Timers where `onFinished` replaces them (live session, quiz, punch-in).
Phase 4 - AI feature (A6)
  `flutter pub add firebase_ai`, QuizAiRepository + FirebaseAiQuizRepository, QuizBuilderViewModel.generateDraft, the card in the
  quiz builder, latency line, error messages.
Phase 5 - Security (A7)
  Rules additions, mock-location check, manifest cleartext setting, secret scan, .gitignore check.
  Update `firestore.rules` and keep comments above each block. Tell me honestly the rules are not tested.
Phase 6 - Tests (section A13)
  Write `test/fakes`, the unit tests and the widget tests. Run `flutter test` until all pass. Run `flutter test --coverage`.
Phase 7 - Finish
  Update README.md (architecture, how the layers connect, AI setup, tests, security table, limitations, group members
  placeholder). Write REPORT_NOTES.md (A10). Remove anything unused. Final `flutter analyze` and `flutter test`.
  Then give me ONE final report with: (1) one line per NEW or CHANGED file (what it does and why), (2) your "Decisions" list,
  (3) the manual test checklist (A15), (4) what I must do manually (A14), (5) a clear list of what you could NOT verify
  (running the app, the AI call, the Rules, Android).

---------------------------------------------------------------------
## A13. Tests (Phase 6) - P7
- No new packages. Handwritten fakes in `test/fakes/fake_repositories.dart`: `FakeAuthRepository`, `FakeClassRepository`,
  `FakeSessionRepository`, `FakeAttendanceRepository` (in-memory records, counts writes), `FakeLocationRepository`
  (set the location, the distance, or a failure), `FakeQuizAiRepository` (set the questions or a failure).
- Unit tests (at least 14, so the minimum of 8 is safe):
  `isWithinRadius` inside / exactly on the boundary / outside; `isSessionOpen` before expiry / at expiry / status closed;
  `canAttempt` no record / present record / rejected record; `calculateQuizScore` all correct / none / mixed / unanswered;
  `allAnswered`; `PunchInViewModel` accepted (record saved with status present), rejected (outside radius), session expired (no write),
  already present (no write), not enrolled (no write), mock location (no write), GPS failure (message);
  `QuizViewModel` fewer than 5 answers (message, no write) and score saved; `AuthViewModel` role mismatch signs out and gives the message;
  `ClassViewModel` joinClass "Class not found"; `QuizBuilderViewModel` AI success fills 5 questions and sets the latency, AI failure sets a message;
  `SessionModel.isOpenAt` and fromMap/toMap round trip; validators.
- Widget tests (at least 6, minimum is 4): PUNCH IN screen shows "Outside allowed area" after tapping when the fake rejects;
  PUNCH IN screen shows "Marked present" when the fake accepts; quiz screen cannot submit before 5 answers ("Answer all 5 questions.");
  login screen shows the validation messages for an empty form; join class screen shows "Class not found" when the fake throws;
  countdown card shows the mm:ss text and calls `onFinished` when time is up.
- Widget tests wrap the screen in `MaterialApp` and `MultiProvider`/`ChangeNotifierProvider` with the fake-backed ViewModel, no Firebase.
  Use `pump` / `pumpAndSettle` correctly (the 700 ms wait after a result, animations).
- Test names are clear English sentences. Each test checks one thing.
- Delete nothing in `test/` that is not yours. There is no `widget_test.dart`.

---------------------------------------------------------------------
## A14. Manual steps for me (list them in the final report)
---------------------------------------------------------------------
- Publish the updated `firestore.rules` (Firebase Console, Firestore, Rules, Publish) and test the three denied cases in the Playground.
- Firebase Console: enable Firebase AI Logic (Gemini Developer API) for the project. If the console asks for a billing plan, I decide.
- Google Cloud Console, APIs and Services, Credentials: restrict the Firebase web API key to my HTTP referrers and the Android key to the
  app package and SHA-1. (Evidence for R7.)
- Optional: Firebase App Check (not built in code; it goes into the R9 plan).
- Commit to Git and put the repository link in the report.
- Measure R4 myself (DevTools, 10 AI runs, offline).

---------------------------------------------------------------------
## A15. Manual test checklist (give it to me once, in the final report)
---------------------------------------------------------------------
Run the whole v1 checklist (v1-14, 10 steps) again, because the code moved. Then also:
1. Punch-in screen shows "Distance to teacher: N m" before the tap, and the refresh icon updates it.
2. PUNCH IN turns green ("Marked present") or red ("Outside allowed area") and then opens the result screen.
3. The countdown ring shrinks smoothly on punch-in, quiz and live session; the live session closes itself at 00:00.
4. The student home banner fades in when a session starts and fades out when it ends.
5. Quiz builder: enter a lecture title, tap Generate: 5 questions appear, "Generated in N s" shows, I can edit them, and the session starts normally.
6. Quiz builder offline (DevTools, Network, Offline): a clear message, I can still type the questions.
7. Punch-in while offline: a clear message after at most 10 seconds, no endless spinner.
8. Rules Playground: a record after expiry, a record for a non-enrolled student, a far location marked "present",
   and an enrollment with a fake studentName. All four must be denied.
9. `flutter test` all green; `flutter analyze` no issues.

---------------------------------------------------------------------
## A16. Out of scope (replaces v1-12): do NOT build
---------------------------------------------------------------------
Push notifications, Google Forms quiz, CSV/PDF export, QR codes, ML Kit, OCR, Google sign-in, background location, facial recognition,
fingerprint, Bluetooth, Wi-Fi fingerprinting, complex geofencing, AI cheating detection, admin portal, multi-university support, dark mode,
localization, attendance history for students, Cloud Functions, Firebase Storage, App Check code, flutter_secure_storage, mockito,
integration tests, golden tests, new screens, new settings, extra animations, new navigation, a profile screen.

---------------------------------------------------------------------
## A17. Common mistakes - check yourself before every reply
---------------------------------------------------------------------
- A Firestore, Auth, Geolocator or AI call in a widget; a stream or future created inside `build()`.
- A ViewModel that imports material.dart, uses BuildContext, navigates, or shows a SnackBar.
- A Timer, stream subscription or AnimationController not cancelled/disposed in `dispose()`; `setState` after dispose; no `mounted` check.
- A ViewModel that creates its own repository instead of receiving it in the constructor.
- A test that needs Firebase.initializeApp, the network or a real clock.
- Using `DateTime.now()` for security decisions instead of rules + `request.time`.
- Hiding a session from students outside the radius (forbidden: they must see it and be rejected on submit).
- Creating the quiz session before the questions are finished (the 2 minutes start at creation).
- Saving AI output to Firestore before the teacher reviews it.
- Re-reading the record after a successful write (A4 item 4).
- Using `abs(...)` in firestore.rules instead of `math.abs(...)`.
- Adding a package, a file, a feature or a comment block that this file does not ask for.
- Pasting measurements you did not make.

---------------------------------------------------------------------
# PART B - v1 specification (still valid unless Part A says otherwise)
---------------------------------------------------------------------

---------------------------------------------------------------------
## v1-4. Design reference
---------------------------------------------------------------------
The design (a link in chat, or screenshots in `design/`) has 12 screens: login, teacher home, class details, start session,
quiz builder, live session, session results, student home, punch in, punch in rejected, quiz,
quiz result. Open ALL of them before writing UI code. Match layout, spacing, radius, icons and texts.
Phone width 390. Buttons and tap targets are at least 44 px high.

Screens that are NOT in the design (build them in the same style, as simple as possible):
Register, Create Class, Join Class.

All colors live in ONE file, `lib/utils/app_colors.dart`, as `static const Color`:

| Name            | Value                                   |
|-----------------|-----------------------------------------|
| primary         | #2563EB (buttons, banner, selected)     |
| primaryDark     | #1D4ED8                                 |
| blueText        | #1E3A8A (text on light blue)            |
| lightBlue       | #DBEAFE                                 |
| paleBlue        | #EFF6FF (selected option background)    |
| background      | #F3F6FB                                 |
| card            | #FFFFFF                                 |
| border          | #DDE4F0                                 |
| inputBorder     | #7A889F                                 |
| text            | #0F172A                                 |
| textSoft        | #334155                                 |
| muted           | #475569                                 |
| neutralChip     | #E5EAF4                                 |
| track           | #D3DBEA                                 |
| presentText/Bg  | #166534 / #DCFCE7                       |
| rejectedText/Bg | #991B1B / #FEE2E2                       |
| timerText/Bg    | #92400E / #FEF3C7                       |

Absent chip: text #334155 on #E5EAF4.
Status chips always show an icon plus a word (check = Present, x = Rejected, dash = Absent).
The theme (`ThemeData`) is built once in `main.dart` from AppColors: scaffold background,
primary color, input decoration, elevated button style.

The design shows FAKE data (names, numbers, codes). Real data always comes from Firestore.

Deliberate differences from the design (do exactly this, do not "improve" it):
- Subtitles show the semester only (no "Level 2").
- Student class cards show class name and "teacher name - semester" only. No progress bar.
- No session ID. Where the design shows it, show the session start date and time.
- The "View all N students" link is removed; the Students tab just lists everybody.
- The logo is the pin-with-check icon on a blue rounded square (draw it with an Icon, no image files).
- No assets, no images, no extra fonts. Use Material icons.

---------------------------------------------------------------------
## v1-6. Firestore data model
---------------------------------------------------------------------
Keep every field below (the course assumes them). Extra fields are allowed; these extras are
planned so the screens never need extra lookups. Times are Firestore `Timestamp`.

users/{uid}
- name, email, role ("teacher" or "student"), studentID (university ID, students only)

classes/{classId}
- name, teacherID, semester, joinCode
- extras: teacherName, createdAt

enrollments/{classId}_{studentUid}      (document id = classId + "_" + studentUid)
- classID, studentID (the student's uid)
- extras: studentName, studentNumber (the university ID), className, teacherName, semester, joinedAt

attendance_sessions/{sessionId}         (auto id)
- classID, teacherID, mode ("punch_in" or "quiz"), latitude, longitude, radius (meters),
  startTime, expiryTime, status ("active" or "closed")
- extras: className
- questions (quiz mode only): list of exactly 5 maps {question, options (4 strings), correctIndex (0-3)}

attendance_records/{sessionId}_{studentUid}   (document id = sessionId + "_" + studentUid)
- sessionID, studentID (uid), timestamp, latitude, longitude, distance (meters),
  status ("present" or "rejected"), quizScore (quiz mode only, 0 to 5)
- extras: classID, studentName, locationVerified (true only when status is "present"),
  quizSubmitted (true in quiz mode, false in punch_in mode)

Notes:
- The record id makes "at most one record per student per session" automatic.
- "absent" is NOT stored. A student is absent when enrolled in the class but has no record for that
  session. The results screen calculates it. (The schema lists "absent", we compute it on purpose.
  Mention this in the README.)
- A session is OPEN only when status == "active" AND now < expiryTime. A session whose time passed is
  treated as closed even if the teacher app never wrote status = "closed".
- startTime is the device time when the teacher starts (see rules). expiryTime = startTime + exactly 2 minutes.
- Models are plain classes with `fromMap` and `toMap`. Models contain no Firebase calls.

---------------------------------------------------------------------
## v1-7. Behavior and flows
---------------------------------------------------------------------
### 7.1 App start and auth
- `main.dart`: `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`, then
  `MultiProvider` with `UserProvider` only, then `MaterialApp`.
- First screen: a small loading screen waits for the FIRST event of `authStateChanges()`
  (on web `currentUser` is briefly null at startup, so do not read it directly).
  No user -> LoginScreen. User -> load users/{uid} into UserProvider -> teacher or student home by role.
  If the users document is missing -> sign out -> LoginScreen.
- Login and Register navigate by themselves after their work is done (`pushAndRemoveUntil`).
  Do not route through authStateChanges after login/register (this avoids a race where the
  user exists but the users document is not written yet).
- Register: fields name, email, role (Teacher/Student toggle), student ID (students only), password,
  re-password. Order: create the Auth user -> write users/{uid} (await) -> set UserProvider -> go home.
- Login: Teacher/Student toggle (as in the design), email, password. After sign-in read users/{uid}.
  If its role differs from the toggle: sign out and show "This account is registered as a student."
  (or "...as a teacher.").
- Logout (icon on both home screens): signOut, clear UserProvider, go to LoginScreen and clear the stack.
- UserProvider (ChangeNotifier) holds uid, name, email, role, studentID. (Part A: repositories and ViewModels are provided too, see A5.5.)
- Validation: name required; email format; password at least 6 characters; re-password equals password;
  student ID required for students. Show errors under the fields. While a request runs, disable the button
  and show a small CircularProgressIndicator inside it.

### 7.2 Teacher: classes
- Teacher home: title "My classes", subtitle "{name} - {n} classes", logout icon, list of the teacher's classes
  (stream of classes where teacherID == uid, sorted in Dart), button "Create class".
  Each card: class name, semester, student count (use a Firestore `count()` query on enrollments),
  join code chip.
- Create class: fields class name and semester (example "Fall 2026"). Generate a 6-character join code
  from letters A-Z and digits 2-9 (no 0, O, 1, I). Check that no class already has this code
  (query joinCode ==); generate again if it does.
- Class details: back button, class name, semester, join code card with a copy button (Clipboard),
  big "Start attendance" button, and two tabs: "Students (n)" and "Sessions (n)".
  Students: stream of enrollments for the class (avatar initials, name, "ID {studentNumber}").
  Sessions: sessions of the class sorted by startTime (newest first). Each row: date and time, mode, state.
  Tapping a row opens the live screen if the session is open, otherwise the results screen.

### 7.3 Student: classes
- Student home: title "My classes", subtitle "{name} - ID {studentID}", logout icon,
  active-session banner (7.5), the list "Enrolled classes" (stream of enrollments where studentID == uid),
  button "Join a class with code".
- Join class: one field for the code (trim and uppercase it), button "Join".
  Messages: "Class not found" / "You already joined this class". Check if the enrollment document exists
  BEFORE writing (the rules allow create only). On success write the enrollment and go back.

### 7.4 Teacher: start a session
- Start session screen: mode selector (Punch-in / Quiz), radius slider from 10 to 200 m
  (default 50), location card, yellow note "The session stays open for exactly 2 minutes".
- The location card reads the teacher's GPS once when the screen opens (Geolocator.getCurrentPosition,
  high accuracy). Show coordinates and accuracy with a "Captured" chip. The Start button stays disabled until
  captured. On failure show the reason and a retry button (permission denied, service off, timeout).
- Punch-in: the button "Start 2-minute session" creates the session now.
  Quiz: the button becomes "Next: write 5 questions" and opens the quiz builder. The session is created ONLY
  at the end of the builder, and the 2 minutes start THEN, not before.
- Creating a session: startTime = Timestamp.now(), expiryTime = startTime + 2 minutes (exactly),
  status "active", className copied from the class.
- After creating, open the live session screen.

### 7.5 Student: seeing sessions (mode independent)
- All enrolled students see an open session of their classes from anywhere. Location does NOT hide it.
  Use a stream of attendance_sessions where classID is in the student's class ids (whereIn, up to 30 ids)
  and status == "active". Keep only the ones with now < expiryTime in Dart.
- The banner shows the class name, "Valid for mm:ss", and an Open button.
  Open goes to the punch-in screen (mode punch_in) or the quiz screen (mode quiz).
- Countdowns: a `Timer.periodic` every second, value = expiryTime - DateTime.now(). Never decrement a counter.
  Cancel timers and stream subscriptions in `dispose()`. Check `mounted` before `setState` after an await.

### 7.6 Mode 1 - Punch-in (student)
Screen shows the countdown card, a location-access card (granted or not), the big PUNCH IN button.
On tap, run these checks IN ORDER and stop at the first failure with a clear message:
1. Is the session open? (status active and now < expiryTime) else "This session has ended."
2. Is the student enrolled? (enrollment document exists) else "You are not enrolled in this class."
3. Did the student already attend? Read own record. If status is "present" -> "You are already marked present."
4. Is GPS available? (permission granted, service on, position found) else a message that says which one failed.
5. Compute distance with `Geolocator.distanceBetween` against the session coordinates.
6. Write the record (`set` on the id sessionId_uid):
   - distance <= radius -> status "present", locationVerified true
   - distance >  radius -> status "rejected", locationVerified false
   fields: sessionID, classID, studentID, studentName, timestamp = FieldValue.serverTimestamp(),
   latitude, longitude, distance, quizSubmitted false.
7. If Firestore refuses the write (permission-denied), show "The server could not verify your attendance. Try again."
Result screen (`attempt_result_screen`) has two variants: accepted (green, "You are marked present") and
rejected (red, "Attendance rejected", distance, allowed radius, "Try again" while the session is still open).
A rejected student may try again: the second `set` overwrites the rejected record (the rules allow it).
Accepted records can never be overwritten.

### 7.7 Mode 2 - Quiz
Teacher quiz builder: 5 steps (1 to 5 as in the design). Each question: question text, 4 options (A-D),
one correct option (radio). Next is disabled until the question text, all 4 options and the correct option
are filled. Keep all 5 questions in memory; Previous/Next keeps what was typed. On question 5 the button is
"Start quiz session" and creates the session with `questions` inside the session document.
Student quiz screen:
- Shows "Question n of 5", progress bars, the session countdown (time left on the SESSION, not 2 minutes
  from opening), the question, 4 radio options, Previous / Next, and "Submit" on question 5.
- Submit is only possible when all 5 are answered, otherwise show "Answer all 5 questions."
- When the countdown reaches zero, leave the screen with "Time is up." and write nothing (the student is absent).
- On Submit run the same checks as 7.6 (steps 1 to 5), then compute quizScore (number of correct answers),
  then write the record exactly like 7.6 but with quizSubmitted true and quizScore.
  Outside the radius -> status "rejected" (the score is still saved).
- Result screen: same `attempt_result_screen`, variants accepted (shows "Your score 4/5", distance, submitted time)
  and rejected.
- Known limitation (write it in the README): the correct answers are inside the session document, so a technical
  student could read them. Only time, enrollment and radius are enforced by the backend, as the assignment asks.

### 7.8 Teacher: live session
- Countdown card (mm:ss, progress bar), "Radius N m", "Active" chip, three counters
  Present / Rejected / Waiting, list "Latest attempts" (newest 10, from a stream of records where sessionID == id,
  sorted in Dart), and the red "End session now" button.
- Waiting = number of enrolled students - records count.
- When the countdown reaches zero, or End session now is pressed, update status to "closed" and go to the results screen.

### 7.9 Teacher: session results
- Header: "Session results", subtitle "{class} - {mode} - Closed", summary card with the start date/time,
  counts Present / Rejected / Absent, and "Avg. score" in quiz mode only (average of quizScore over records
  with quizSubmitted).
- Filter chips: All, Present, Rejected, Absent.
- Rows: name, meta, status chip.
  - meta: "18 m - Submitted 09:01:12" (quiz) or "18 m - Punched in 09:00:14" (punch-in);
    rejected: "124 m - Outside radius"; absent: "Not submitted" (quiz) or "No attempt" (punch-in).
  - quiz mode also shows the score ("4/5") on the right; absent shows a dash.
- Data: stream of records for the session + enrollments of the class; absent students = enrolled without a record.
- Footer text "Showing n of N students" and a "Back to class" button.

---------------------------------------------------------------------
## v1-8. The attendance validation algorithm
---------------------------------------------------------------------
An attempt is accepted ONLY if ALL are true:
  current time < expiry time
  AND the student is enrolled in the class
  AND distance <= allowed radius
  AND the student has not already attended this session
Decision order shown to the student: session active? -> enrolled? -> GPS available? -> within radius? -> accept.
The app checks first (to show friendly messages). Firestore Rules check again (v1-9).

---------------------------------------------------------------------
## v1-9. Firestore Security Rules (file: firestore.rules)
---------------------------------------------------------------------
You cannot deploy them. Write the file, and I paste it in Firebase Console -> Firestore -> Rules -> Publish.
Keep helper functions small, and add a one-line comment above each rule block (comments ARE allowed here).
The rules language has no `abs`; use `math.abs`, `math.sqrt` (the `math` library is built in).

Helpers:
- isSignedIn(); userData() = get(users/{request.auth.uid}).data; isTeacher(); isStudent().
- cosApprox and distanceMeters (Firestore Rules have no sin/cos, use this flat-earth approximation,
  accurate to well under a meter for classroom distances):
```
function cosApprox(latDeg) {
  let x = latDeg * 3.14159265 / 180;
  let x2 = x * x;
  return 1 - x2 / 2 + x2 * x2 / 24 - x2 * x2 * x2 / 720;
}
function distanceMeters(lat1, lon1, lat2, lon2) {
  let dy = (lat2 - lat1) * 111195;
  let dx = (lon2 - lon1) * 111195 * cosApprox((lat1 + lat2) / 2);
  return math.sqrt(dx * dx + dy * dy);
}
```
Rules per collection:
- users/{id}: read, create: only the owner (id == uid); create requires role to be "teacher" or "student".
  update: owner only and role must not change. No delete.
- classes/{id}: read: signed in. create: isTeacher and teacherID == uid. update/delete: not allowed.
- enrollments/{id}: create: isStudent, studentID == uid, id == classID + "_" + uid, and the class exists.
  read: the student who owns it or any teacher. No update, no delete.
- attendance_sessions/{id}:
  - read: signed in.
  - create: isTeacher; teacherID == uid; the class (get classes/classID) has teacherID == uid;
    status == "active"; mode is "punch_in" or "quiz"; radius is a number from 10 to 200;
    latitude and longitude are numbers;
    startTime is within 60 seconds of request.time (the device clock can differ a little);
    expiryTime == startTime + duration.value(2, 'm');
    quiz mode: questions.size() == 5. punch_in mode: no questions field.
  - update: only the owner teacher, only the field "status", only to "closed"
    (use `request.resource.data.diff(resource.data).affectedKeys().hasOnly(['status'])`).
  - delete: not allowed.
- attendance_records/{id}:
  - read: isTeacher, or resource.data.studentID == uid.
  - create and update use the same function `validRecord()`; update is allowed only when
    resource.data.status == "rejected" (so a present record can never change). No delete.
  - validRecord() must check ALL of these:
    1. isStudent; studentID == uid; id == sessionID + "_" + uid; timestamp == request.time
    2. the session exists, status == "active", classID matches the record's classID,
       and request.time < session.expiryTime
    3. the student is enrolled: exists(enrollments/{session.classID + "_" + uid})
    4. d = distanceMeters(record.latitude, record.longitude, session.latitude, session.longitude);
       the stored distance must be close to d: math.abs(record.distance - d) <= 5 + 0.01 * d
    5. status == "present" only when d <= session.radius, otherwise status must be "rejected";
       locationVerified == (status == "present")
    6. punch_in session: quizSubmitted == false and no quizScore.
       quiz session: quizSubmitted == true and quizScore is an integer from 0 to 5.
- Anything not listed is denied.
- Document in the README that the distance is an approximation inside the rules and that
  GPS spoofing / mock-location is out of scope.
- Tell me honestly that you could not test the rules. I will test them in the Rules Playground.

---------------------------------------------------------------------
## v1-10. Errors and messages
---------------------------------------------------------------------
- `utils/auth_errors.dart`: one function that maps FirebaseAuthException codes to English messages:
  invalid-credential and wrong-password -> "Wrong email or password."; user-not-found -> "No account with this email.";
  email-already-in-use -> "This email is already registered."; weak-password -> "Password is too weak.";
  invalid-email -> "Invalid email."; network-request-failed -> "No internet connection.";
  too-many-requests -> "Too many attempts. Try again later."; anything else -> "Something went wrong. Try again."
- Show messages with a SnackBar. Always stop the loading state in a `finally` block.
- Firestore errors: catch `FirebaseException` and show a short friendly message
  (permission-denied -> "You are not allowed to do this.").
- GPS errors: separate clear messages for permission denied, permission denied forever, location service off, timeout.
