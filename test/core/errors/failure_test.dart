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

  test('auth and backend unavailable failures preserve message and cause', () {
    final Exception authCause = Exception('anon disabled');
    final Failure authFailure = AuthFailure('Auth failed', cause: authCause);
    const Failure unavailableFailure = BackendUnavailableFailure(
      'Missing config',
    );

    expect(authFailure, isA<AuthFailure>());
    expect(authFailure.message, 'Auth failed');
    expect(authFailure.cause, same(authCause));

    expect(unavailableFailure, isA<BackendUnavailableFailure>());
    expect(unavailableFailure.message, 'Missing config');
    expect(unavailableFailure.cause, isNull);
  });
}
