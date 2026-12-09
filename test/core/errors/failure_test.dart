import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/core/errors/failure.dart';

void main() {
  test('typed failures preserve diagnostic message and cause', () {
    final Exception rootCause = Exception('disk full');
    final Failure failure = StorageFailure(
      'Queue write failed',
      cause: rootCause,
    );

    expect(failure, isA<StorageFailure>());
    expect(failure.message, 'Queue write failed');
    expect(failure.cause, same(rootCause));
  });
}
