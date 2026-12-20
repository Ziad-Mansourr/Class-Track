import 'package:class_track/viewmodels/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_repositories.dart';

void main() {
  test('signs out and shows a message when the role does not match', () async {
    final auth = FakeAuthRepository();
    final viewModel = AuthViewModel(auth);
    auth.user = makeStudent();
    final user = await viewModel.login('sara@uni.edu', 'secret1', 'teacher');
    expect(user, isNull);
    expect(viewModel.errorMessage, 'This account is registered as a student.');
    expect(auth.signOutCalls, 1);
  });
}
