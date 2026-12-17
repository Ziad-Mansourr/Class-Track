import 'package:class_track/utils/app_exception.dart';
import 'package:class_track/viewmodels/class_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_repositories.dart';

void main() {
  late FakeClassRepository classes;
  late ClassViewModel viewModel;

  setUp(() {
    classes = FakeClassRepository();
    viewModel = ClassViewModel(classes);
  });

  test('joinClass shows Class not found when the code does not exist', () async {
    classes.failure = AppException('Class not found');
    final joined = await viewModel.joinClass('ZZZZZZ', makeStudent());
    expect(joined, isFalse);
    expect(viewModel.errorMessage, 'Class not found');
    expect(viewModel.isLoading, isFalse);
  });

  test('joinClass succeeds when the repository accepts the code', () async {
    final joined = await viewModel.joinClass('ABC234', makeStudent());
    expect(joined, isTrue);
    expect(viewModel.errorMessage, isNull);
    expect(classes.joinCalls, 1);
  });

  test('createClass shows a generic message for an unknown error', () async {
    classes.failure = StateError('boom');
    final created = await viewModel.createClass(
      name: 'Math',
      semester: 'Fall 2026',
      teacher: makeTeacher(),
    );
    expect(created, isFalse);
    expect(viewModel.errorMessage, 'Something went wrong. Try again.');
  });
}
