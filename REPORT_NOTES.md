# REPORT_NOTES - ClassTrack v2 (Assignment 2)

Factual notes for the individual report. Rewrite them in your own words. Every number in R6 and R8 comes from a
command that was really run (`flutter analyze`, `flutter test`, `flutter test --coverage`) in this project.
Nothing in R4 was measured: those are the steps you must do yourself.

---------------------------------------------------------------------

## R1. Requirements, architecture, data

### R1.1 Requirements table

The FR numbers follow the order in CLAUDE.md A1 (FR1 to FR8 = auth, classes, sessions, punch-in, quiz, records,
backend rules, dashboard). Check them against your assignment sheet.

| Req | Meaning | How it is met | Main files |
|-----|---------|---------------|------------|
| FR1 | Auth with roles | Email/password sign-up and login with a Teacher/Student toggle. The role is stored in `users/{uid}` and checked at login (role mismatch signs out). | `repositories/auth_repository.dart`, `viewmodels/auth_view_model.dart`, `screens/auth/login_screen.dart`, `screens/auth/register_screen.dart`, `providers/user_provider.dart` |
| FR2 | Classes and join code | Teacher creates a class, a unique 6-character code is generated. Student joins with the code. | `repositories/class_repository.dart`, `viewmodels/class_view_model.dart`, `screens/teacher/create_class_screen.dart`, `screens/student/join_class_screen.dart`, `screens/teacher/teacher_home_screen.dart` |
| FR3 | Attendance sessions | Teacher starts a 2-minute session (punch-in or quiz) with a radius and the captured GPS position. | `repositories/session_repository.dart`, `viewmodels/session_view_model.dart`, `screens/teacher/start_session_screen.dart`, `screens/teacher/quiz_builder_screen.dart` |
| FR4 | Punch-in | Student sees the distance to the teacher BEFORE tapping, then taps PUNCH IN. A fresh location is read on tap. | `viewmodels/attempt_view_model.dart`, `viewmodels/punch_in_view_model.dart`, `repositories/location_repository.dart`, `screens/student/punch_in_screen.dart` |
| FR5 | Quiz mode | 5 multiple-choice questions, score saved in the record. | `viewmodels/quiz_view_model.dart`, `screens/student/quiz_screen.dart`, `utils/attendance_rules.dart` (`calculateQuizScore`, `allAnswered`) |
| FR6 | Attendance records | One record per student per session (id `sessionId_uid`), status present or rejected; absent is computed. | `repositories/attendance_repository.dart`, `screens/student/attempt_result_screen.dart`, `screens/teacher/session_results_screen.dart` |
| FR7 | Backend validation | Firestore Rules re-check time, enrollment, distance, status and score. | `firestore.rules` |
| FR8 | Real-time teacher dashboard | Streams of records and enrollments drive the live counters and the latest attempts list. | `screens/teacher/live_session_screen.dart`, `viewmodels/session_view_model.dart`, `repositories/attendance_repository.dart` |
| FR9 | MVVM + Repository | Screens call ViewModels only; ViewModels get repositories through the constructor; Firebase, Geolocator and AI code exist only in `lib/repositories/`. | whole `lib/` structure, see class diagram |
| NFR1 | Smooth UI, no freezing | Countdown ring animated with `AnimationController` (no `setState` per tick). Every awaited network call in a ViewModel has `.timeout(10 s)`, the AI call 20 s, the GPS read 15 s. Spinners show while waiting. | `widgets/countdown_card.dart`, `viewmodels/*.dart`, `repositories/quiz_ai_repository.dart`, `repositories/location_repository.dart` |
| NFR2 | No secret key, HTTPS, least permissions | See R7. | `repositories/quiz_ai_repository.dart`, `AndroidManifest.xml`, `.gitignore` |
| NFR3 | Clear errors, no crash | Repositories translate Firebase errors to `AppException` with a friendly text; ViewModels catch everything (`messageFromError`); screens show a SnackBar. | `utils/app_exception.dart`, `utils/auth_errors.dart`, `viewmodels/*.dart` |
| NFR4 | Clear status colors and messages, countdown always visible | Status chips with icon plus word, green/red button states, countdown card on punch-in, quiz and live session. | `widgets/status_chip.dart`, `widgets/countdown_card.dart`, `screens/student/punch_in_screen.dart` |

### R1.2 Class diagram (Mermaid)

```mermaid
classDiagram
  class ChangeNotifier
  class AuthViewModel
  class ClassViewModel
  class SessionViewModel
  class AttemptViewModel
  class PunchInViewModel
  class QuizViewModel
  class QuizBuilderViewModel
  ChangeNotifier <|-- AuthViewModel
  ChangeNotifier <|-- ClassViewModel
  ChangeNotifier <|-- SessionViewModel
  ChangeNotifier <|-- AttemptViewModel
  ChangeNotifier <|-- QuizBuilderViewModel
  AttemptViewModel <|-- PunchInViewModel
  AttemptViewModel <|-- QuizViewModel

  class AuthRepository {
    <<abstract>>
  }
  class ClassRepository {
    <<abstract>>
  }
  class SessionRepository {
    <<abstract>>
  }
  class AttendanceRepository {
    <<abstract>>
  }
  class LocationRepository {
    <<abstract>>
  }
  class QuizAiRepository {
    <<abstract>>
  }
  AuthRepository <|.. FirebaseAuthRepository
  ClassRepository <|.. FirebaseClassRepository
  SessionRepository <|.. FirebaseSessionRepository
  AttendanceRepository <|.. FirebaseAttendanceRepository
  LocationRepository <|.. GeolocatorLocationRepository
  QuizAiRepository <|.. FirebaseAiQuizRepository

  AuthViewModel --> AuthRepository
  ClassViewModel --> ClassRepository
  SessionViewModel --> SessionRepository
  SessionViewModel --> AttendanceRepository
  SessionViewModel --> LocationRepository
  AttemptViewModel --> SessionRepository
  AttemptViewModel --> AttendanceRepository
  AttemptViewModel --> LocationRepository
  QuizBuilderViewModel --> QuizAiRepository

  LoginScreen --> AuthViewModel
  RegisterScreen --> AuthViewModel
  LogoutButton --> AuthViewModel
  StartScreen --> AuthViewModel
  TeacherHomeScreen --> ClassViewModel
  CreateClassScreen --> ClassViewModel
  JoinClassScreen --> ClassViewModel
  StudentHomeScreen --> ClassViewModel
  StudentHomeScreen --> SessionViewModel
  ClassDetailsScreen --> ClassViewModel
  ClassDetailsScreen --> SessionViewModel
  StartSessionScreen --> SessionViewModel
  QuizBuilderScreen --> QuizBuilderViewModel
  QuizBuilderScreen --> SessionViewModel
  LiveSessionScreen --> SessionViewModel
  LiveSessionScreen --> ClassViewModel
  SessionResultsScreen --> SessionViewModel
  SessionResultsScreen --> ClassViewModel
  PunchInScreen --> PunchInViewModel
  QuizScreen --> QuizViewModel
```

Where each ViewModel is created (`main.dart` and the place where the screen is opened):
- `AuthViewModel`, `ClassViewModel`, `SessionViewModel`: one instance each in the `MultiProvider` of `main.dart`
  (many screens, the logout button and the app start use them, and they are pushed as separate routes).
- `PunchInViewModel`, `QuizViewModel`: created in `student_home_screen.dart` (`_SessionBannersState.onOpenPressed`) when the screen opens.
- `QuizBuilderViewModel`: created in `start_session_screen.dart` (`onNextToQuizPressed`) when the builder opens.

### R1.3 Firestore collections and fields used

| Collection | Document id | Fields |
|------------|-------------|--------|
| users | uid | name, email, role, studentID (students only) |
| classes | auto | name, teacherID, teacherName, semester, joinCode, createdAt |
| enrollments | classID_studentUid | classID, studentID, studentName, studentNumber, className, teacherName, semester, joinedAt |
| attendance_sessions | auto | classID, className, teacherID, mode, latitude, longitude, radius, startTime, expiryTime, status, questions (quiz only) |
| attendance_records | sessionID_studentUid | sessionID, classID, studentID, studentName, timestamp (server time), latitude, longitude, distance, status, locationVerified, quizSubmitted, quizScore (quiz only) |

---------------------------------------------------------------------

## R2. Animations

### Implicit animation 1: PUNCH IN button states
- File: `lib/screens/student/punch_in_screen.dart`, private widget `_PunchButton` (about lines 203-300), enum `_PunchState`.
- Code (colour, 300 ms):
```dart
return AnimatedContainer(
  duration: const Duration(milliseconds: 300),
  width: 164,
  height: 164,
  decoration: BoxDecoration(color: color, shape: BoxShape.circle, ...),
  child: ... AnimatedSwitcher(
    duration: const Duration(milliseconds: 300),
    child: buildContent(),
  ) ...
```
- What it does: the button changes colour and its icon/label fade between four states.
- Start state: blue (`AppColors.primary`) with the pin icon and the text "PUNCH IN".
- Loading: blue with a white spinner.
- End state accepted: dark green (`AppColors.presentText`), check icon, "Marked present".
- End state rejected: dark red (`AppColors.rejectedText`), x icon, "Outside allowed area".
- After the result, `Future.delayed(700 ms)` and then the result screen opens (`punch_in_screen.dart` line 44). After "Try again" the ViewModel `reset()` returns the button to idle.

### Implicit animation 2: student home banner
- File: `lib/screens/student/student_home_screen.dart`, `_SessionBannersState.build` (about line 206).
- Code:
```dart
return AnimatedSwitcher(
  duration: const Duration(milliseconds: 300),
  child: sessions.isEmpty
      ? const SizedBox.shrink(key: ValueKey('no-banner'))
      : Column(key: const ValueKey('banners'), children: [...]),
);
```
- What it does: the blue "Attendance session active" banner fades in when a session starts and fades out when it ends.
- Start state: nothing (empty `SizedBox.shrink`). End state: banner visible (and the reverse when the session ends).

### Explicit animation: countdown ring
- File: `lib/widgets/countdown_card.dart`, class `_CountdownCardState` (`SingleTickerProviderStateMixin`).
- Code (lines 38-46 and 88):
```dart
controller = AnimationController(vsync: this, duration: timeLeft);
ringValue = Tween<double>(begin: startValue, end: 0).animate(controller);
...
controller.addStatusListener(onStatusChanged);
controller.forward();
...
child: AnimatedBuilder(animation: controller, builder: (context, child) => _buildRing()),
```
- What it does: the controller duration is the time left when the card is built; the tween goes from `remaining / totalSeconds` to 0;
  `CircularProgressIndicator(value: ringValue.value)` draws the ring (`AppColors.primary` on `AppColors.track`).
  The mm:ss text is computed in the builder as `expiryTime - DateTime.now()`, never from a counter.
  `setState` is not called on ticks. `dispose()` disposes the controller. `onFinished` is called once.
- Start state: ring full (for a fresh 2-minute session). End state: ring empty, text 00:00, `onFinished` called.
- Used on: punch-in screen, quiz screen, live session screen. In the live session `onFinished` closes the session; in the quiz it pops with "Time is up.".

---------------------------------------------------------------------

## R3. The AI feature

- Package: `firebase_ai` 5.3.0 (Firebase AI Logic), Gemini Developer API backend: `FirebaseAI.googleAI()`.
- Model constant: `const String quizAiModel = 'gemini-3.5-flash-lite';` in `lib/repositories/quiz_ai_repository.dart` line 9.
  The name was taken from the Firebase AI Logic models page (stable, no billing required, supports structured output).
  Check it again in the Firebase documentation before your final run because model names change.
- Where the call is: `FirebaseAiQuizRepository.generateQuestions` in `lib/repositories/quiz_ai_repository.dart` (the `generateContent` call, about line 88).
- Prompt (only the lecture title is sent, no student data):
  "Write exactly 5 multiple-choice questions for university students about this lecture title: "<title>". Each question has exactly 4 short options and one correct option. Give the index of the correct option (0 to 3) in correctIndex."
- Request settings: `responseMimeType: 'application/json'` and a `responseSchema` (object with `questions`: array of exactly 5 objects, each with `question`, `options` (array of 4 strings) and `correctIndex` (integer 0 to 3)).
- Timeout: 20 seconds. Messages: timeout "The AI took too long. You can write the questions yourself."; any other failure (no internet, service off, quota)
  "No internet or AI error. You can write the questions yourself."; bad content "The AI answer was not valid. Try again."
- Validation: `parseQuestions(text)` (same file, line 15) throws `AppException("The AI answer was not valid. Try again.")` unless the JSON has a `questions` list of exactly 5 maps, each with a non-empty question text, exactly 4 non-empty option strings and an integer `correctIndex` from 0 to 3. Covered by 5 unit tests.
- Flow: `QuizBuilderScreen` (step 1 card) -> `QuizBuilderViewModel.generateDraft(title)` (measures time with a `Stopwatch`, sets `lastLatencyMs`, `draft`, `errorMessage`) -> the screen copies the 5 draft questions into its text controllers (the same state as manual typing) and stays on step 1.
  The line "Generated in N s" comes from `lastLatencyMs`. On failure a SnackBar shows the message and the teacher keeps typing.
- Nothing is saved to Firestore by the AI step. The session is created only after the teacher goes through all 5 steps and presses "Start quiz session".
- Files: `lib/repositories/quiz_ai_repository.dart`, `lib/viewmodels/quiz_builder_view_model.dart`, `lib/screens/teacher/quiz_builder_screen.dart` (`_buildAiCard`, `onGeneratePressed`), `lib/main.dart` (provider), `lib/screens/teacher/start_session_screen.dart` (creates the ViewModel).
- Not verified: the AI call was never executed from this environment. Firebase AI Logic must be enabled in the Firebase Console first (see the final checklist).

---------------------------------------------------------------------

## R4. Measurements you must do yourself (method only, nothing measured here)

### R4.1 Frame rate and jank (DevTools)
1. `flutter run -d chrome --profile`
2. Open DevTools (the link printed in the terminal), tab "Performance".
3. Start recording, open the punch-in screen (the ring animates), wait 20 seconds, stop recording.
4. Write down: average frame time (ms), number of frames over 16 ms, worst frame, and the screenshot of the timeline.

| Screen | Avg frame time (ms) | Frames over 16 ms | Worst frame (ms) | Notes |
|--------|--------------------|-------------------|------------------|-------|
| Punch-in (ring) |  |  |  |  |
| Quiz (ring) |  |  |  |  |
| Live session (ring) |  |  |  |  |

### R4.2 AI latency over 10 runs
Use the "Generated in N s" line in the quiz builder. Use the same lecture title or 10 different ones (say which).

| Run | Lecture title | Latency (s) | Valid (5 questions)? |
|-----|---------------|-------------|----------------------|
| 1 |  |  |  |
| 2 |  |  |  |
| 3 |  |  |  |
| 4 |  |  |  |
| 5 |  |  |  |
| 6 |  |  |  |
| 7 |  |  |  |
| 8 |  |  |  |
| 9 |  |  |  |
| 10 |  |  |  |
| Average / Min / Max |  |  |  |

### R4.3 Offline behaviour
Chrome DevTools -> Network tab -> throttling "Offline". What the code does (read from the code, then confirm by testing):

| Case | What the code does | Message shown | Your observation |
|------|--------------------|---------------|------------------|
| Punch-in tap while offline | `runAttempt` calls `getSession` with `.timeout(10 s)`. Firestore `get()` offline may answer from the cache or fail; a stuck call ends after 10 s. The spinner stops in a `finally` block. | "No internet connection. Try again." (timeout) or the Firebase message | |
| Distance on punch-in screen opening (GPS) | `loadDistance` needs only GPS, not the network. It needs only GPS, not the network (confirm by testing). GPS has its own 15 s limit. | distance, or the location message | |
| Quiz builder, Generate (AI) offline | `generateContent` fails or hits the 20 s timeout. | "No internet or AI error. You can write the questions yourself." or "The AI took too long. ..." | |
| Start session offline | `startSession` -> `createSession(...).timeout(10 s)`. A write may be queued by Firestore and complete later (known weakness, R8). | "No internet connection. Try again." | |
| Login offline | Firebase Auth throws `network-request-failed`. | "No internet connection." | |
| Join class offline | The class lookup `get()` fails or times out after 10 s. | "No internet connection." or "No internet connection. Try again." | |

---------------------------------------------------------------------

## R5. Facts for the on-device vs cloud AI comparison (ClassTrack)

Neutral facts. Write the evaluation yourself.

| Topic | Cloud AI (Firebase AI Logic, Gemini) | On-device AI (for example ML Kit / local model) |
|-------|--------------------------------------|--------------------------------------------------|
| Accuracy / quality | A large model can write 5 questions with 4 options on a free-text lecture title. Output can still be wrong or too easy; the teacher must review it. | Small local models generally have less general knowledge. ML Kit offers fixed tasks (text recognition, translation, labelling), not free question writing. |
| Privacy | The lecture title leaves the device and goes to Google. ClassTrack sends no student data. | Data stays on the device. |
| Cost | Gemini Developer API has a free tier with limits; the model page marks the chosen model as not requiring billing. Heavy use may need a paid plan. | No per-request cost, but a bigger app or model download. |
| Offline | Does not work offline (the app shows a message; the teacher types by hand). | Works offline. |
| UX | Takes seconds per request (measure in R4.2); needs a spinner. Works on Chrome, so it can be tested in this project. | Usually faster, but ML Kit needs Android or iOS (camera and device); it cannot be tested on Chrome or with the Linux setup used here. |
| Secrets | The API key is held by Firebase AI Logic (Google side), not in the app. | No key needed. |

Choice made (CLAUDE.md A6): cloud AI with Firebase AI Logic. Reasons: it runs on Chrome (the only target that can be tested here),
the API key is not in the app, no Cloud Function is needed, and the feature (free-text question drafting) fits a large model.
On-device ML Kit was not used because it needs Android/iOS hardware that cannot be tested in this environment and has no
free-text question generation.

---------------------------------------------------------------------

## R6. Tests

- Fake repositories: `test/fakes/fake_repositories.dart` (`FakeAuthRepository`, `FakeClassRepository`, `FakeSessionRepository`,
  `FakeAttendanceRepository`, `FakeLocationRepository`, `FakeQuizAiRepository`, plus small builders `makeSession`, `makeRecord`, `makeStudent`).
- Why fakes: the ViewModels take repositories through the constructor, so tests can pass in-memory fakes. No test needs Firebase,
  the network, a GPS or a real clock. Sessions are built with an expiry one hour in the future (open) or one hour in the past (expired).
- Result: 83 tests, 69 unit and 14 widget, all pass.

### R6.1 Table of all tests

| # | Type | File | Test name | What it tests | Expected result |
|---|------|------|-----------|---------------|-----------------|
| 1 | unit | attendance_rules_test.dart | isWithinRadius: is true when the distance is inside the radius | isWithinRadius (attendance_rules.dart) | Pass |
| 2 | unit | attendance_rules_test.dart | isWithinRadius: is true when the distance is exactly on the radius | isWithinRadius (attendance_rules.dart) | Pass |
| 3 | unit | attendance_rules_test.dart | isWithinRadius: is false when the distance is outside the radius | isWithinRadius (attendance_rules.dart) | Pass |
| 4 | unit | attendance_rules_test.dart | isSessionOpen: is true for an active session before its expiry time | isSessionOpen (attendance_rules.dart) | Pass |
| 5 | unit | attendance_rules_test.dart | isSessionOpen: is false exactly at the expiry time | isSessionOpen (attendance_rules.dart) | Pass |
| 6 | unit | attendance_rules_test.dart | isSessionOpen: is false for a closed session even before the expiry time | isSessionOpen (attendance_rules.dart) | Pass |
| 7 | unit | attendance_rules_test.dart | canAttempt: is true when there is no record yet | canAttempt (attendance_rules.dart) | Pass |
| 8 | unit | attendance_rules_test.dart | canAttempt: is false when the student is already present | canAttempt (attendance_rules.dart) | Pass |
| 9 | unit | attendance_rules_test.dart | canAttempt: is true when the old record was rejected | canAttempt (attendance_rules.dart) | Pass |
| 10 | unit | attendance_rules_test.dart | calculateQuizScore: gives 5 when every answer is correct | calculateQuizScore (attendance_rules.dart) | Pass |
| 11 | unit | attendance_rules_test.dart | calculateQuizScore: gives 0 when every answer is wrong | calculateQuizScore (attendance_rules.dart) | Pass |
| 12 | unit | attendance_rules_test.dart | calculateQuizScore: counts only the correct answers in a mixed list | calculateQuizScore (attendance_rules.dart) | Pass |
| 13 | unit | attendance_rules_test.dart | calculateQuizScore: counts an unanswered question as wrong | calculateQuizScore (attendance_rules.dart) | Pass |
| 14 | unit | attendance_rules_test.dart | allAnswered: is true when all 5 questions have an answer | allAnswered (attendance_rules.dart) | Pass |
| 15 | unit | attendance_rules_test.dart | allAnswered: is false when one answer is missing | allAnswered (attendance_rules.dart) | Pass |
| 16 | unit | attendance_rules_test.dart | allAnswered: is false when the list is shorter than 5 | allAnswered (attendance_rules.dart) | Pass |
| 17 | unit | attendance_rules_test.dart | decideStatus: is present inside the radius | decideStatus (attendance_rules.dart) | Pass |
| 18 | unit | attendance_rules_test.dart | decideStatus: is rejected outside the radius | decideStatus (attendance_rules.dart) | Pass |
| 19 | unit | auth_view_model_test.dart | signs out and shows a message when the role does not match | AuthViewModel with FakeAuthRepository | Pass |
| 20 | unit | auth_view_model_test.dart | returns the user when the role matches | AuthViewModel with FakeAuthRepository | Pass |
| 21 | unit | auth_view_model_test.dart | shows the repository message when the login fails | AuthViewModel with FakeAuthRepository | Pass |
| 22 | unit | auth_view_model_test.dart | registers a new user and returns it | AuthViewModel with FakeAuthRepository | Pass |
| 23 | unit | auth_view_model_test.dart | loadUser signs out when the users document is missing | AuthViewModel with FakeAuthRepository | Pass |
| 24 | unit | class_view_model_test.dart | joinClass shows Class not found when the code does not exist | ClassViewModel with FakeClassRepository | Pass |
| 25 | unit | class_view_model_test.dart | joinClass succeeds when the repository accepts the code | ClassViewModel with FakeClassRepository | Pass |
| 26 | unit | class_view_model_test.dart | createClass shows a generic message for an unknown error | ClassViewModel with FakeClassRepository | Pass |
| 27 | unit | models_and_validators_test.dart | SessionModel: isOpenAt is true before the expiry time | SessionModel (session_model.dart) | Pass |
| 28 | unit | models_and_validators_test.dart | SessionModel: isOpenAt is false after the expiry time | SessionModel (session_model.dart) | Pass |
| 29 | unit | models_and_validators_test.dart | SessionModel: toMap and fromMap keep every field of a quiz session | SessionModel (session_model.dart) | Pass |
| 30 | unit | models_and_validators_test.dart | SessionModel: toMap leaves out the questions in punch-in mode | SessionModel (session_model.dart) | Pass |
| 31 | unit | models_and_validators_test.dart | RecordModel: toMap does not contain the timestamp, the repository adds it | RecordModel (record_model.dart) | Pass |
| 32 | unit | models_and_validators_test.dart | RecordModel: fromMap reads the status and the score | RecordModel (record_model.dart) | Pass |
| 33 | unit | models_and_validators_test.dart | Validators: email accepts a normal address | Validators (validators.dart) | Pass |
| 34 | unit | models_and_validators_test.dart | Validators: email rejects text without an at sign | Validators (validators.dart) | Pass |
| 35 | unit | models_and_validators_test.dart | Validators: password needs at least 6 characters | Validators (validators.dart) | Pass |
| 36 | unit | models_and_validators_test.dart | Validators: rePassword must match the password | Validators (validators.dart) | Pass |
| 37 | unit | models_and_validators_test.dart | Validators: name and student ID are required | Validators (validators.dart) | Pass |
| 38 | unit | models_and_validators_test.dart | SessionViewModel counting and rows: counts present, rejected and waiting students | SessionViewModel counters and rows | Pass |
| 39 | unit | models_and_validators_test.dart | SessionViewModel counting and rows: lists an enrolled student without a record as absent | SessionViewModel counters and rows | Pass |
| 40 | unit | models_and_validators_test.dart | SessionViewModel counting and rows: filterRows keeps only the chosen status | SessionViewModel counters and rows | Pass |
| 41 | unit | models_and_validators_test.dart | SessionViewModel counting and rows: averageScore is a dash when nobody submitted a quiz | SessionViewModel counters and rows | Pass |
| 42 | unit | punch_in_view_model_test.dart | saves a present record when the student is inside the radius | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 43 | unit | punch_in_view_model_test.dart | saves a rejected record when the student is outside the radius | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 44 | unit | punch_in_view_model_test.dart | does not write when the session has expired | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 45 | unit | punch_in_view_model_test.dart | does not write when the session was closed by the teacher | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 46 | unit | punch_in_view_model_test.dart | does not write when the student is already present | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 47 | unit | punch_in_view_model_test.dart | lets a student with a rejected record try again | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 48 | unit | punch_in_view_model_test.dart | does not write when the student is not enrolled | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 49 | unit | punch_in_view_model_test.dart | does not write when the location is mocked | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 50 | unit | punch_in_view_model_test.dart | shows the location message when the GPS fails with a known error | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 51 | unit | punch_in_view_model_test.dart | shows a generic location message when the GPS fails with an unknown error | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 52 | unit | punch_in_view_model_test.dart | shows the server message when saving the record is refused | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 53 | unit | punch_in_view_model_test.dart | loadDistance stores the distance to the teacher | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 54 | unit | punch_in_view_model_test.dart | loadDistance stores the error message when the location fails | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 55 | unit | punch_in_view_model_test.dart | reset clears the result and the message | PunchInViewModel / AttemptViewModel with fake repositories | Pass |
| 56 | unit | quiz_builder_view_model_test.dart | generateDraft fills 5 questions and sets the latency | QuizBuilderViewModel with FakeQuizAiRepository | Pass |
| 57 | unit | quiz_builder_view_model_test.dart | generateDraft sets a message when the AI fails | QuizBuilderViewModel with FakeQuizAiRepository | Pass |
| 58 | unit | quiz_builder_view_model_test.dart | generateDraft asks for a title and does not call the AI when it is empty | QuizBuilderViewModel with FakeQuizAiRepository | Pass |
| 59 | unit | quiz_builder_view_model_test.dart | isQuestionComplete is true when text, 4 options and the answer are set | QuizBuilderViewModel with FakeQuizAiRepository | Pass |
| 60 | unit | quiz_builder_view_model_test.dart | isQuestionComplete is false when an option is empty | QuizBuilderViewModel with FakeQuizAiRepository | Pass |
| 61 | unit | quiz_builder_view_model_test.dart | isQuestionComplete is false when no correct option is chosen | QuizBuilderViewModel with FakeQuizAiRepository | Pass |
| 62 | unit | quiz_builder_view_model_test.dart | parseQuestions: parses exactly 5 valid questions | parseQuestions (quiz_ai_repository.dart) | Pass |
| 63 | unit | quiz_builder_view_model_test.dart | parseQuestions: rejects an answer that is not JSON | parseQuestions (quiz_ai_repository.dart) | Pass |
| 64 | unit | quiz_builder_view_model_test.dart | parseQuestions: rejects fewer than 5 questions | parseQuestions (quiz_ai_repository.dart) | Pass |
| 65 | unit | quiz_builder_view_model_test.dart | parseQuestions: rejects a correct index outside 0 to 3 | parseQuestions (quiz_ai_repository.dart) | Pass |
| 66 | unit | quiz_builder_view_model_test.dart | parseQuestions: rejects a question with 3 options | parseQuestions (quiz_ai_repository.dart) | Pass |
| 67 | unit | quiz_view_model_test.dart | asks for all 5 answers and writes nothing when one is missing | QuizViewModel with fake repositories | Pass |
| 68 | unit | quiz_view_model_test.dart | saves the quiz score in the record | QuizViewModel with fake repositories | Pass |
| 69 | unit | quiz_view_model_test.dart | keeps the score when the student is outside the radius | QuizViewModel with fake repositories | Pass |
| 70 | widget | countdown_card_test.dart | shows the time left as mm:ss | CountdownCard widget | Pass |
| 71 | widget | countdown_card_test.dart | does not call onFinished while time is left | CountdownCard widget | Pass |
| 72 | widget | countdown_card_test.dart | calls onFinished once when the time is up | CountdownCard widget | Pass |
| 73 | widget | countdown_card_test.dart | shows 00:00 and calls onFinished when the session already ended | CountdownCard widget | Pass |
| 74 | widget | join_class_screen_test.dart | shows Class not found when the code does not exist | JoinClassScreen with a fake-backed ClassViewModel | Pass |
| 75 | widget | join_class_screen_test.dart | asks for the code when the field is empty | JoinClassScreen with a fake-backed ClassViewModel | Pass |
| 76 | widget | login_screen_test.dart | shows the validation messages for an empty form | LoginScreen with a fake-backed AuthViewModel | Pass |
| 77 | widget | login_screen_test.dart | shows the role message when the account has another role | LoginScreen with a fake-backed AuthViewModel | Pass |
| 78 | widget | punch_in_screen_test.dart | shows the distance to the teacher before the tap | PunchInScreen with a fake-backed PunchInViewModel | Pass |
| 79 | widget | punch_in_screen_test.dart | shows Outside allowed area after tapping when the student is too far | PunchInScreen with a fake-backed PunchInViewModel | Pass |
| 80 | widget | punch_in_screen_test.dart | shows Marked present after tapping when the student is inside the radius | PunchInScreen with a fake-backed PunchInViewModel | Pass |
| 81 | widget | punch_in_screen_test.dart | opens the result screen after the 700 ms wait | PunchInScreen with a fake-backed PunchInViewModel | Pass |
| 82 | widget | quiz_screen_test.dart | cannot submit before all 5 questions are answered | QuizScreen with a fake-backed QuizViewModel | Pass |
| 83 | widget | quiz_screen_test.dart | shows the first question and the countdown | QuizScreen with a fake-backed QuizViewModel | Pass |

### R6.2 Real output of `flutter test --reporter expanded` (paths shortened by removing the project folder prefix)

```
00:00 +0: loading test/unit/punch_in_view_model_test.dart
00:00 +0: test/unit/punch_in_view_model_test.dart: saves a present record when the student is inside the radius
00:00 +1: test/unit/punch_in_view_model_test.dart: saves a rejected record when the student is outside the radius
00:00 +2: test/unit/punch_in_view_model_test.dart: does not write when the session has expired
00:00 +3: test/unit/punch_in_view_model_test.dart: does not write when the session was closed by the teacher
00:00 +4: test/unit/auth_view_model_test.dart: signs out and shows a message when the role does not match
00:00 +5: test/unit/auth_view_model_test.dart: signs out and shows a message when the role does not match
00:00 +6: test/unit/auth_view_model_test.dart: signs out and shows a message when the role does not match
00:00 +7: test/unit/auth_view_model_test.dart: signs out and shows a message when the role does not match
00:00 +8: test/unit/auth_view_model_test.dart: signs out and shows a message when the role does not match
00:00 +9: test/unit/punch_in_view_model_test.dart: shows the location message when the GPS fails with a known error
00:00 +10: test/unit/auth_view_model_test.dart: returns the user when the role matches
00:00 +11: test/unit/auth_view_model_test.dart: returns the user when the role matches
00:00 +12: test/unit/punch_in_view_model_test.dart: shows the server message when saving the record is refused
00:00 +13: test/unit/auth_view_model_test.dart: shows the repository message when the login fails
00:00 +14: test/unit/auth_view_model_test.dart: shows the repository message when the login fails
00:00 +15: test/unit/auth_view_model_test.dart: registers a new user and returns it
00:00 +16: test/unit/punch_in_view_model_test.dart: loadDistance stores the error message when the location fails
00:00 +17: test/unit/auth_view_model_test.dart: loadUser signs out when the users document is missing
00:00 +18: test/unit/punch_in_view_model_test.dart: reset clears the result and the message
00:00 +19: test/unit/attendance_rules_test.dart: isWithinRadius is true when the distance is inside the radius
00:00 +20: test/unit/attendance_rules_test.dart: isWithinRadius is true when the distance is exactly on the radius
00:00 +21: test/unit/attendance_rules_test.dart: isWithinRadius is false when the distance is outside the radius
00:00 +22: test/unit/attendance_rules_test.dart: isSessionOpen is true for an active session before its expiry time
00:00 +23: test/unit/attendance_rules_test.dart: isSessionOpen is false exactly at the expiry time
00:00 +24: test/unit/attendance_rules_test.dart: isSessionOpen is false for a closed session even before the expiry time
00:00 +25: test/unit/attendance_rules_test.dart: canAttempt is true when there is no record yet
00:00 +26: test/unit/attendance_rules_test.dart: canAttempt is false when the student is already present
00:00 +27: test/unit/attendance_rules_test.dart: canAttempt is true when the old record was rejected
00:00 +28: test/unit/attendance_rules_test.dart: calculateQuizScore gives 5 when every answer is correct
00:00 +29: test/unit/attendance_rules_test.dart: calculateQuizScore gives 0 when every answer is wrong
00:00 +30: test/unit/attendance_rules_test.dart: calculateQuizScore counts only the correct answers in a mixed list
00:00 +31: test/unit/attendance_rules_test.dart: calculateQuizScore counts an unanswered question as wrong
00:00 +32: test/unit/attendance_rules_test.dart: allAnswered is true when all 5 questions have an answer
00:00 +33: test/unit/attendance_rules_test.dart: allAnswered is false when one answer is missing
00:00 +34: test/unit/attendance_rules_test.dart: allAnswered is false when the list is shorter than 5
00:00 +35: test/unit/attendance_rules_test.dart: decideStatus is present inside the radius
00:00 +36: test/unit/attendance_rules_test.dart: decideStatus is rejected outside the radius
00:01 +37: test/unit/class_view_model_test.dart: joinClass shows Class not found when the code does not exist
00:01 +38: test/unit/class_view_model_test.dart: joinClass succeeds when the repository accepts the code
00:01 +39: test/unit/class_view_model_test.dart: createClass shows a generic message for an unknown error
00:01 +40: test/unit/quiz_view_model_test.dart: asks for all 5 answers and writes nothing when one is missing
00:01 +41: test/unit/quiz_view_model_test.dart: saves the quiz score in the record
00:01 +42: test/unit/quiz_view_model_test.dart: keeps the score when the student is outside the radius
00:01 +43: test/unit/quiz_builder_view_model_test.dart: generateDraft fills 5 questions and sets the latency
00:01 +44: test/unit/quiz_builder_view_model_test.dart: generateDraft sets a message when the AI fails
00:01 +45: test/unit/quiz_builder_view_model_test.dart: generateDraft asks for a title and does not call the AI when it is empty
00:01 +46: test/unit/quiz_builder_view_model_test.dart: isQuestionComplete is true when text, 4 options and the answer are set
00:01 +47: test/unit/quiz_builder_view_model_test.dart: isQuestionComplete is false when an option is empty
00:01 +48: test/unit/quiz_builder_view_model_test.dart: isQuestionComplete is false when no correct option is chosen
00:01 +49: test/unit/quiz_builder_view_model_test.dart: parseQuestions parses exactly 5 valid questions
00:01 +50: test/unit/quiz_builder_view_model_test.dart: parseQuestions rejects an answer that is not JSON
00:01 +51: test/unit/quiz_builder_view_model_test.dart: parseQuestions rejects fewer than 5 questions
00:01 +52: test/unit/quiz_builder_view_model_test.dart: parseQuestions rejects a correct index outside 0 to 3
00:01 +53: test/unit/quiz_builder_view_model_test.dart: parseQuestions rejects a question with 3 options
00:01 +54: test/unit/models_and_validators_test.dart: SessionModel isOpenAt is true before the expiry time
00:02 +55: test/unit/models_and_validators_test.dart: SessionModel isOpenAt is false after the expiry time
00:02 +56: test/unit/models_and_validators_test.dart: SessionModel toMap and fromMap keep every field of a quiz session
00:02 +57: test/unit/models_and_validators_test.dart: SessionModel toMap leaves out the questions in punch-in mode
00:02 +58: test/unit/models_and_validators_test.dart: RecordModel toMap does not contain the timestamp, the repository adds it
00:02 +59: test/unit/models_and_validators_test.dart: RecordModel fromMap reads the status and the score
00:02 +60: test/unit/models_and_validators_test.dart: Validators email accepts a normal address
00:02 +61: test/unit/models_and_validators_test.dart: Validators email rejects text without an at sign
00:02 +62: test/unit/models_and_validators_test.dart: Validators password needs at least 6 characters
00:02 +63: test/unit/models_and_validators_test.dart: Validators rePassword must match the password
00:02 +64: test/unit/models_and_validators_test.dart: Validators name and student ID are required
00:02 +65: test/unit/models_and_validators_test.dart: SessionViewModel counting and rows counts present, rejected and waiting students
00:02 +66: test/unit/models_and_validators_test.dart: SessionViewModel counting and rows lists an enrolled student without a record as absent
00:02 +67: test/unit/models_and_validators_test.dart: SessionViewModel counting and rows filterRows keeps only the chosen status
00:02 +68: test/unit/models_and_validators_test.dart: SessionViewModel counting and rows averageScore is a dash when nobody submitted a quiz
00:02 +69: test/widget/join_class_screen_test.dart: shows Class not found when the code does not exist
00:04 +70: test/widget/join_class_screen_test.dart: shows Class not found when the code does not exist
00:04 +71: test/widget/join_class_screen_test.dart: shows Class not found when the code does not exist
00:04 +72: test/widget/join_class_screen_test.dart: shows Class not found when the code does not exist
00:04 +73: test/widget/join_class_screen_test.dart: shows Class not found when the code does not exist
00:05 +74: test/widget/punch_in_screen_test.dart: shows the distance to the teacher before the tap
00:05 +75: test/widget/login_screen_test.dart: shows the validation messages for an empty form
00:05 +76: test/widget/login_screen_test.dart: shows the validation messages for an empty form
00:05 +77: test/widget/login_screen_test.dart: shows the validation messages for an empty form
00:05 +78: test/widget/login_screen_test.dart: shows the validation messages for an empty form
00:05 +79: test/widget/quiz_screen_test.dart: cannot submit before all 5 questions are answered
00:05 +80: test/widget/quiz_screen_test.dart: cannot submit before all 5 questions are answered
00:06 +81: test/widget/quiz_screen_test.dart: cannot submit before all 5 questions are answered
00:07 +82: test/widget/quiz_screen_test.dart: shows the first question and the countdown
00:07 +83: All tests passed!
```

`flutter analyze` output at the end of the work: `No issues found!`

One real bug was found by the widget tests while writing them: `loadDistance` (punch-in) and `captureLocation` (start session) called
`notifyListeners()` synchronously inside `initState`, which Flutter reports as "markNeedsBuild called during build". Both calls now run in
`WidgetsBinding.instance.addPostFrameCallback`. The tests also exposed a text overflow in the result screen `_DetailRow` for long values; the value is now `Flexible`.

---------------------------------------------------------------------

## R7. Security risks and protections

| # | Risk | Where in ClassTrack | Threat | Protection applied | Evidence |
|---|------|---------------------|--------|--------------------|----------|
| 1 | Client-only validation | Punch-in, quiz, enrollment | A modified client writes "present" from far away, after expiry, or for a class it is not in; or fakes a name. | Firestore Rules re-check everything (`validRecord`, `validDistance`). New in v2: `studentName` and `studentNumber` must equal the users document. Reads per request: record 3, enrollment 2 (limit 10). | `firestore.rules` lines 52-77 (`validRecord`, `validDistance`), line 59 (record name), lines 105-106 (enrollment name and number), lines 143-144 (create/update) |
| 2 | Fake (mock) GPS | Attempt flow | A student fakes the location. | `LocationModel.isMocked` from Geolocator; the attempt stops with "Fake location detected. Turn off mock locations." Limitation: only works on Android, always false on web, and Rules cannot detect it. No accuracy gating on purpose (desktop Chrome locations are often 100 m or worse). | `lib/repositories/location_repository.dart` line 44; `lib/viewmodels/attempt_view_model.dart` lines 104-106; unit test "does not write when the location is mocked" |
| 3 | Exposed API keys | Source code, AI | A key in the source or a .env file is stolen. | No secret key and no .env in the project. The AI key is held by Firebase AI Logic, not by the app. `.gitignore` covers `.env`, `*.jks`, `*.keystore`, `key.properties`. The Firebase client keys in `firebase_options.dart` and `google-services.json` are identifiers, not secrets (restrict them in Google Cloud, see final checklist). | Scan result below; `.gitignore` lines 51-54; `lib/repositories/quiz_ai_repository.dart` (no key anywhere) |
| 4 | Insecure network traffic | All network calls | Plain HTTP can be read or changed. | HTTPS only: cleartext explicitly disabled on Android; no `http://` call in the code (scan). iOS App Transport Security left at default. | `android/app/src/main/AndroidManifest.xml` line 9 (`usesCleartextTraffic="false"`); scan below |
| 5 | Insecure storage | Whole app | Data stolen from the device. | The app stores nothing locally (no SharedPreferences, no files, no database). The login token is managed by the Firebase Auth SDK. | Scan below (no storage package or `dart:io` file use in `lib/` or `pubspec.yaml`) |
| 6 | Too many permissions | Android and iOS config | An app with extra permissions is a bigger target. | Only INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION on Android; `NSLocationWhenInUseUsageDescription` on iOS (when in use only); no camera. | `android/app/src/main/AndroidManifest.xml` lines 2-4; `ios/Runner/Info.plist` line 5 |

Real scan output (commands run in the project root):

```
Secret scan (AIza keys, private keys, "api_key", "secret", hard-coded passwords) in lib, android/app, ios/Runner, web, pubspec.yaml, firebase.json:
  lib/firebase_options.dart: three apiKey values starting with AIza (Firebase client keys)
  android/app/google-services.json: one "current_key" starting with AIza (Firebase client key)
  No private key, no AWS key, no other secret found.
Env and key files (.env*, *.jks, *.keystore, key.properties): none found.
Local storage scan (shared_preferences, path_provider, flutter_secure_storage, dart:io, sqflite, hive, File( ): no use in lib/. The only hit was a URL inside a comment in pubspec.yaml.
http:// scan in lib, android/app/src, ios/Runner, web (excluding XML namespaces): no match.
Permissions: INTERNET (main, debug, profile manifests); ACCESS_FINE_LOCATION and ACCESS_COARSE_LOCATION (main manifest only).
```

Note: the merged Android manifest (after plugins add their own entries) was not inspected, because the Android SDK is not installed here.

---------------------------------------------------------------------

## R8. Coverage, attack surface, weaknesses

### R8.1 Real output of `flutter test --coverage`

The command finished with `+83: All tests passed!`. The table below was computed from `coverage/lcov.info` with a one-time awk command
(sum of `LH` / `LF` per `SF` file). Only files that a test loads appear in `lcov.info`; `main.dart` and `firebase_options.dart` are not loaded by any test.

| File | Lines hit | Lines total | Coverage |
|------|-----------|-------------|----------|
| lib/models/class_model.dart | 0 | 16 | 0.0% |
| lib/models/enrollment_model.dart | 1 | 20 | 5.0% |
| lib/models/location_model.dart | 1 | 1 | 100.0% |
| lib/models/question_model.dart | 11 | 11 | 100.0% |
| lib/models/record_model.dart | 29 | 29 | 100.0% |
| lib/models/session_model.dart | 33 | 33 | 100.0% |
| lib/models/user_model.dart | 1 | 10 | 10.0% |
| lib/providers/user_provider.dart | 14 | 21 | 66.7% |
| lib/repositories/attendance_repository.dart | 0 | 40 | 0.0% |
| lib/repositories/auth_repository.dart | 0 | 32 | 0.0% |
| lib/repositories/class_repository.dart | 0 | 90 | 0.0% |
| lib/repositories/location_repository.dart | 0 | 22 | 0.0% |
| lib/repositories/quiz_ai_repository.dart | 20 | 45 | 44.4% |
| lib/repositories/session_repository.dart | 0 | 49 | 0.0% |
| lib/screens/auth/login_screen.dart | 41 | 51 | 80.4% |
| lib/screens/auth/register_screen.dart | 1 | 63 | 1.6% |
| lib/screens/student/attempt_result_screen.dart | 102 | 125 | 81.6% |
| lib/screens/student/join_class_screen.dart | 28 | 30 | 93.3% |
| lib/screens/student/punch_in_screen.dart | 105 | 109 | 96.3% |
| lib/screens/student/quiz_screen.dart | 83 | 94 | 88.3% |
| lib/screens/student/student_home_screen.dart | 1 | 123 | 0.8% |
| lib/screens/teacher/class_details_screen.dart | 0 | 138 | 0.0% |
| lib/screens/teacher/create_class_screen.dart | 1 | 36 | 2.8% |
| lib/screens/teacher/live_session_screen.dart | 0 | 107 | 0.0% |
| lib/screens/teacher/quiz_builder_screen.dart | 0 | 143 | 0.0% |
| lib/screens/teacher/session_results_screen.dart | 0 | 113 | 0.0% |
| lib/screens/teacher/start_session_screen.dart | 0 | 137 | 0.0% |
| lib/screens/teacher/teacher_home_screen.dart | 1 | 90 | 1.1% |
| lib/utils/app_exception.dart | 4 | 4 | 100.0% |
| lib/utils/attendance_rules.dart | 13 | 13 | 100.0% |
| lib/utils/auth_errors.dart | 0 | 13 | 0.0% |
| lib/utils/date_format.dart | 6 | 8 | 75.0% |
| lib/utils/validators.dart | 14 | 14 | 100.0% |
| lib/viewmodels/attempt_view_model.dart | 74 | 74 | 100.0% |
| lib/viewmodels/auth_view_model.dart | 26 | 33 | 78.8% |
| lib/viewmodels/class_view_model.dart | 19 | 29 | 65.5% |
| lib/viewmodels/punch_in_view_model.dart | 3 | 3 | 100.0% |
| lib/viewmodels/quiz_builder_view_model.dart | 22 | 25 | 88.0% |
| lib/viewmodels/quiz_view_model.dart | 7 | 7 | 100.0% |
| lib/viewmodels/session_view_model.dart | 32 | 67 | 47.8% |
| lib/widgets/app_logo.dart | 7 | 7 | 100.0% |
| lib/widgets/countdown_card.dart | 50 | 51 | 98.0% |
| lib/widgets/custom_text_field.dart | 21 | 22 | 95.5% |
| lib/widgets/loading_button.dart | 10 | 10 | 100.0% |
| lib/widgets/logout_button.dart | 1 | 13 | 7.7% |
| lib/widgets/screen_header.dart | 13 | 14 | 92.9% |
| lib/widgets/segment_toggle.dart | 19 | 19 | 100.0% |
| lib/widgets/show_message.dart | 4 | 4 | 100.0% |
| lib/widgets/square_icon_button.dart | 12 | 12 | 100.0% |
| lib/widgets/status_chip.dart | 12 | 12 | 100.0% |
| TOTAL (files loaded by tests) | 842 | 2232 | 37.7% |

### R8.2 Paths that are still untested
- All Firebase repositories (`auth`, `class`, `session`, `attendance`, `location`) and the Firebase part of the AI repository: they need a real Firebase or the Firestore emulator; tests use fakes instead.
- Teacher screens: teacher home, create class, class details, start session, quiz builder, live session, session results.
- Student home, register screen, logout button, `main.dart`.
- Firestore Rules (not testable with `flutter test`; test them in the Rules Playground, or with the emulator).
- Real GPS, real AI call, Android build, merged Android manifest.

### R8.3 Attack surface

| Area | Items |
|------|-------|
| Inputs | Login and register forms; class name, semester; join code; lecture title (sent to the AI); quiz questions and options typed by the teacher; radius slider; GPS coordinates (from the device, can be faked); quiz answers |
| Network calls | Firebase Auth (sign up, sign in, sign out); Firestore reads and writes and snapshot listeners; Firebase AI Logic (Gemini) request with the lecture title. All HTTPS through the Firebase SDKs |
| Stored data | Server side: Firestore collections in R1.3. Device: nothing stored by the app (the Firebase Auth SDK keeps its own login token) |
| Permissions | INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION (Android); location when in use (iOS) |

### R8.4 Weaknesses found (not fixed on purpose)
1. Quiz correct answers are inside the session document and readable by any signed-in user.
2. Any signed-in user can read class documents, so join codes are readable.
3. A queued offline write may reach the server after the 10-second timeout showed an error.
4. The distance check in the Rules is an approximation (flat-earth formula), so a student exactly at the radius edge can be refused by the server.
5. Mock GPS cannot be detected on web or by the Rules; `isMocked` is only reliable on Android.
6. The Firestore Rules were written but never run or tested here.
7. The AI feature has no rate limit and no App Check; anyone with the app can call the model within the project quota.
8. If the live-session screen is closed before the countdown ends, the session is not marked "closed" in the database (the app treats it as closed after `expiryTime`).

---------------------------------------------------------------------

## R9. DRAFT improvement plan

| Priority | Problem | Impact | Effort | Proposed action | Justification |
|----------|---------|--------|--------|-----------------|---------------|
| 1 | Quiz answers readable in the session document | A student can read all correct answers and get 5/5 | Medium | Store answers in a separate teacher-only document, or score the quiz on the server (Cloud Function) | Breaks the integrity of quiz mode |
| 2 | No App Check | Anyone can call Firestore and the AI with the project config from a copied client | Medium | Enable Firebase App Check (reCAPTCHA on web, Play Integrity on Android) and enforce it for Firestore and AI Logic | Reduces abuse from non-app clients |
| 3 | No rate limit on the AI feature | A user could burn the quota or cost | Low-Medium | Limit requests per user (App Check plus a daily limit, or a small proxy function) and set a quota alert in Google Cloud | Protects cost and availability |
| 4 | Mock GPS not detectable on web or in Rules | A student can fake the location from a browser | High | Use Android-only attendance with `isMocked`, add Play Integrity, or add a teacher-confirmed second factor (for example a short code shown in class) | The location check is the core of the app |
| 5 | Class join codes readable by any signed-in user | A non-student can join with a leaked code | Low | Restrict class reads, look up codes through a lookup collection or function, add code expiry | Limits enrolment to intended students |
| 6 | Offline write may land after the timeout error | The student sees an error but the record may still be saved later | Medium | After a timeout, check the document on the next screen open and show the real state; or use a transaction with server confirmation | Avoids confusing users and double attempts |
| 7 | Distance in Rules is an approximation | Edge-of-radius disagreements between phone and server | Low | Add a small tolerance in the app (stop 1-2 m before the radius) or document it in the UI | Fewer false "server could not verify" errors |
| 8 | Rules never tested automatically | A rules change can silently open a hole | Medium | Add Firestore emulator tests for the denied cases | Keeps the backend validation trustworthy |
| 9 | Live-session close depends on the teacher app | The database may keep status "active" after expiry | Medium | A scheduled function that closes expired sessions | Cleaner data (the Rules already deny late records) |

---------------------------------------------------------------------

## R10. Placeholders

- Git repository link: (add link)
- Demo video link (Mode 1 punch-in, Mode 2 quiz, animations, AI feature): (add link)
- My personal contribution: (write it)

---------------------------------------------------------------------

## What the student must still do or measure

- [ ] Publish `firestore.rules` (Firebase Console, Firestore, Rules, Publish) and test the denied cases in the Rules Playground.
- [ ] Enable Firebase AI Logic (Gemini Developer API) in the Firebase Console; confirm the model name `gemini-3.5-flash-lite` is still current.
- [ ] Restrict the Firebase web API key (HTTP referrers) and the Android key (package and SHA-1) in Google Cloud Console, Credentials. Take a screenshot as evidence for R7.
- [ ] Run the manual test checklist (v1 checklist plus the new items) and fix anything that fails.
- [ ] Screenshots must show your name or student ID.
- [ ] GIF or screenshots of each animation at its start and end state (button states, banner, countdown ring).
- [ ] 10 AI runs with the latency table (R4.2).
- [ ] Offline test with the Chrome DevTools Network tab set to Offline (R4.3).
- [ ] DevTools frame-rate numbers (R4.1).
- [ ] Demo video (Mode 1, Mode 2, animations, AI).
- [ ] Put the code in Git (nothing was committed by this work) and add the repository link.
- [ ] Fill in the group members table in the README.
- [ ] Write R5 evaluation, R9 final plan and R10 in your own words.
