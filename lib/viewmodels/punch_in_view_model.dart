import '../models/session_model.dart';
import '../models/user_model.dart';
import 'attempt_view_model.dart';

class PunchInViewModel extends AttemptViewModel {
  PunchInViewModel(super.sessions, super.attendance, super.locations);

  Future<void> punchIn(SessionModel session, UserModel student) {
    return runAttempt(session, student);
  }
}
