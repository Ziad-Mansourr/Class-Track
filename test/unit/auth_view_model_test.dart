import 'package:class_track/utils/app_exception.dart';
import 'package:class_track/viewmodels/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_repositories.dart';

void main() {
  late FakeAuthRepository auth;
  late AuthViewModel viewModel;

  setUp(() {
    auth = FakeAuthRepository();
    viewModel = AuthViewModel(auth);
  });

  test('signs out and shows a message when the role does not match', () async {
    auth.user = makeStudent();
    final user = await viewModel.login('sara@uni.edu', 'secret1', 'teacher');
    expect(user, isNull);
    expect(viewModel.errorMessage, 'This account is registered as a student.');
    expect(auth.signOutCalls, 1);
  });

  test('returns the user when the role matches', () async {
    auth.user = makeTeacher();
    final user = await viewModel.login('omar@uni.edu', 'secret1', 'teacher');
    expect(user!.name, 'Dr Omar');
    expect(viewModel.errorMessage, isNull);
    expect(auth.signOutCalls, 0);
  });

  test('shows the repository message when the login fails', () async {
    auth.failure = AppException('Wrong email or password.');
    final user = await viewModel.login('a@b.co', 'secret1', 'student');
    expect(user, isNull);
    expect(viewModel.errorMessage, 'Wrong email or password.');
    expect(viewModel.isLoading, isFalse);
  });

  test('registers a new user and returns it', () async {
    final user = await viewModel.register(
      name: 'New Student',
      email: 'new@uni.edu',
      password: 'secret1',
      role: 'student',
      studentID: '123',
    );
    expect(user!.role, 'student');
    expect(user.studentID, '123');
  });

  test('loadUser signs out when the users document is missing', () async {
    auth.user = null;
    final user = await viewModel.loadUser('ghost');
    expect(user, isNull);
    expect(auth.signOutCalls, 1);
  });
}
