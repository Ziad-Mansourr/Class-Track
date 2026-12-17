# ClassTrack

University assignment (Mobile Programming, Level 2, Dr. Amany). Version 2 (Assignment 2): MVVM architecture,
animations, one AI feature, unit and widget tests, and security protections. A Flutter app with two roles, teacher and
student, in one app (the role is chosen at login), and a Firebase backend (Auth + Firestore).

A teacher opens a 2-minute attendance session. Students enrolled in the class see the session from anywhere,
but only students physically inside the teacher's radius are recorded as present.

- Mode 1 "punch_in": the student taps PUNCH IN.
- Mode 2 "quiz": the student answers 5 multiple-choice questions and submits.

The location, time and enrollment rules are enforced in the backend (Firestore Security Rules), not only in the app.

## Group members

| Name | ID | Contribution |
|------|----|--------------|
| (name) | (ID) | (contribution) |
| (name) | (ID) | (contribution) |
| (name) | (ID) | (contribution) |

## Setup

1. `flutter pub get`
2. Firebase Console: create a project, enable Authentication -> Email/Password, create a Firestore Database
   (test mode is fine until the rules are published).
3. In this folder run `flutterfire configure` (choose android, web, ios). This creates `lib/firebase_options.dart`.
4. Firebase Console -> Firestore Database -> Rules: paste the content of `firestore.rules` and press Publish.
5. Firebase Console -> Build -> AI Logic: enable Firebase AI Logic with the Gemini Developer API (needed only for the
   quiz question generator, see "AI feature").
6. Run on Chrome: `flutter run -d chrome` (Firebase does not support Linux desktop).
7. Tests: `flutter test` (no Firebase needed). Coverage: `flutter test --coverage`.

Android needs INTERNET and location permissions (already in `AndroidManifest.xml`).
iOS needs `NSLocationWhenInUseUsageDescription` (already in `Info.plist`).

## Architecture (MVVM + Repository)

```
View (screens, widgets)  ->  ViewModel (ChangeNotifier)  ->  Repository (abstract class + Firebase/Geolocator/AI class)  ->  Firebase / GPS / AI
```

- Views never call Firestore, FirebaseAuth, Geolocator or the AI. They read state from a ViewModel with `context.watch` / `context.read`
  and call its methods. The screen awaits the method, checks `mounted`, then shows a SnackBar or navigates.
- ViewModels never import `material.dart`, never use `BuildContext`, never navigate. They receive their repositories in the constructor
  and keep simple public state (`isLoading`, `errorMessage`, and their own fields). Every awaited network call has a 10-second timeout
  that becomes "No internet connection. Try again.".
- Repositories are an abstract class plus one implementation per file. Firebase errors are translated to `AppException` with a friendly
  message inside the repository, so the upper layers only know `AppException`.
- Models are plain classes with `fromMap` / `toMap`. Pure rules (radius, session open, quiz score, status) are top-level functions in
  `lib/utils/attendance_rules.dart` so they can be unit tested.
- `main.dart` creates one `Provider` per repository and the app-wide ViewModels (`AuthViewModel`, `ClassViewModel`, `SessionViewModel`).
  `PunchInViewModel` and `QuizViewModel` (both extend `AttemptViewModel`, the only place where the attempt checks are written, in order)
  and `QuizBuilderViewModel` are created where their screen is opened.

```
lib/
  main.dart
  models/        user, class, enrollment, session, record, question, location
  repositories/  auth, class, session, attendance, location, quiz_ai
  viewmodels/    auth, class, session, attempt (base), punch_in, quiz, quiz_builder
  providers/     user_provider
  utils/         app_colors, validators, auth_errors, date_format, app_exception, attendance_rules
  screens/       auth, student, teacher
  widgets/       small shared widgets (countdown_card has the ring animation)
test/
  fakes/         handwritten fake repositories
  unit/          rules, ViewModels, models, validators
  widget/        punch-in, quiz, login, join class, countdown card
```

## AI feature (draft quiz questions)

In the quiz builder (step 1) the teacher can type a lecture title and tap "Generate 5 draft questions (AI)". The 5 questions are
written into the builder; the teacher reads and edits them and starts the session as usual. Nothing is saved before the teacher starts
the session, and the AI only sees the lecture title (no student data).

Why cloud AI with Firebase AI Logic: it works on Chrome (the platform used for testing), the API key is not in the app (Firebase AI Logic
keeps it on Google's side), and no Cloud Function is needed. On-device ML Kit needs a camera / Android device and has no free-text question
generation, so it could not be tested here.

Setup: enable Firebase AI Logic (Gemini Developer API) for the project in the Firebase Console. The model name is one constant
(`quizAiModel`) in `lib/repositories/quiz_ai_repository.dart`. If the model name stops working, change that one line.
The answer is requested as JSON with a schema and checked again in code (`parseQuestions`): exactly 5 questions, 4 options each,
correct index 0 to 3. On any failure the teacher sees a message and types the questions by hand.

## Tests

`flutter test` runs 69 unit tests and 14 widget tests. They use handwritten fake repositories (`test/fakes/fake_repositories.dart`),
so they need no Firebase, no network and no GPS. The Firestore Rules and the Firebase repositories are not covered by these tests.

## Security protections

| Risk | Protection in ClassTrack |
|------|--------------------------|
| Client-only validation | Firestore Rules re-check time, enrollment, distance, status, score and names (`firestore.rules`) |
| Fake (mock) GPS | `isMocked` from Geolocator stops the attempt ("Fake location detected. Turn off mock locations."); only works on Android |
| Exposed API keys | No secret key in the source, no `.env`; the AI key is held by Firebase AI Logic; `.gitignore` covers `.env`, `*.jks`, `*.keystore`, `key.properties`; Firebase client keys are identifiers and should be restricted in Google Cloud |
| Insecure network traffic | HTTPS only; `android:usesCleartextTraffic="false"`; no `http://` calls |
| Insecure storage | The app stores nothing locally; the login token is handled by the Firebase Auth SDK |
| Too many permissions | Only INTERNET and location (fine and coarse) on Android; location when in use on iOS; no camera |

## Firestore schema

Times are Firestore `Timestamp`.

```
users/{uid}
  name, email, role ("teacher" | "student"), studentID (students only)

classes/{classId}
  name, teacherID, semester, joinCode
  extras: teacherName, createdAt

enrollments/{classId}_{studentUid}
  classID, studentID (the student's uid)
  extras: studentName, studentNumber, className, teacherName, semester, joinedAt

attendance_sessions/{sessionId}
  classID, teacherID, mode ("punch_in" | "quiz"), latitude, longitude, radius (meters),
  startTime, expiryTime, status ("active" | "closed")
  extras: className
  questions (quiz only): 5 maps {question, options (4 strings), correctIndex (0-3)}

attendance_records/{sessionId}_{studentUid}
  sessionID, studentID (uid), timestamp, latitude, longitude, distance (meters),
  status ("present" | "rejected"), quizScore (quiz only, 0 to 5)
  extras: classID, studentName, locationVerified, quizSubmitted
```

- The record id (`sessionId_studentUid`) makes "at most one record per student per session" automatic.
- "absent" is NOT stored. A student is absent when enrolled in the class but has no record for the session.
  The results screen calculates it. (The assignment schema lists "absent"; we compute it on purpose.)
- A session is open only when `status == "active"` and the current time is before `expiryTime`.
  A session whose time passed is treated as closed even if the teacher app never wrote `status = "closed"`.

## How the rules enforce the checks

The app checks first (to show friendly messages). `firestore.rules` checks again before any record is written.
An attendance record is accepted only if ALL are true (`validRecord()`):

1. The user is a student, `studentID` is their uid, the record id is `sessionID_uid`, and `timestamp == request.time`
   (the server time, not the phone time).
2. The session exists, is `active`, belongs to the same class, and `request.time < expiryTime`.
3. The student is enrolled (`enrollments/{classID}_{uid}` exists).
4. The stored `distance` matches the distance the rules compute from the record and session coordinates
   (tolerance `5 + 1%` of the distance).
5. `status` is "present" only when that distance is within the session radius; otherwise it must be "rejected";
   `locationVerified` equals `status == "present"`.
6. Punch-in: `quizSubmitted == false` and no `quizScore`. Quiz: `quizSubmitted == true` and `quizScore` is an
   integer from 0 to 5.

Other rules:

- A "present" record can never be changed. A "rejected" record can be overwritten (the student may try again
  while the session is open).
- A session can be created only by the teacher who owns the class, with radius 10-200, `startTime` within
  60 seconds of the server time, `expiryTime == startTime + 2 minutes`, and exactly 5 questions in quiz mode.
- A session can only be updated by its teacher, only the field `status`, only to "closed".
- Students can create only their own enrollment (id `classID_uid`) for a class that exists.
- Anything not listed is denied.

## Known limitations

- The Firestore Rules could not be tested by the author. Test them in the Rules Playground (including an enrollment with a fake
  `studentName`, which must be denied).
- The AI call, the Android build and the real GPS were not run by the author of the code changes; test them manually.
- The distance inside the rules is an approximation (flat-earth formula, no sin/cos in the rules language),
  accurate to well under a meter for classroom distances. A student standing within about a meter of the radius
  edge can be accepted by the phone and refused by the server (the app shows "The server could not verify your
  attendance. Try again.").
- GPS spoofing: the app stops attempts when Geolocator reports a mock location, but this works only on Android (it is always false on
  web) and the Rules cannot detect it. The rules trust the coordinates sent by the phone and only check that they are consistent
  with the radius.
- A write that Firestore queued while offline may reach the server after the 10-second timeout already showed an error.
- Any signed-in user can read class documents, so join codes are readable.
- Quiz answers: the correct answers are stored inside the session document, so a technical student could read
  them. Only time, enrollment and radius are enforced by the backend, as the assignment asks.
- `startTime` comes from the teacher's phone clock. The rules accept it only within 60 seconds of the server time.
- The teacher's screen closes the session (`status = "closed"`) when the countdown ends. If the app is closed
  before that, the session is still treated as closed after `expiryTime`.
- The student-count on the teacher home list is read once per card (and again when you come back from the class).
