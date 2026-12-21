import 'dart:math';

import '../../visits/models/visit.dart';

/// Configurable failure modes for testing offline-first sync scenarios.
enum MockApiFailureMode {
  none('Always Succeed'),
  alwaysFail('Simulate Server Outage'),
  failOnKeyword('Fail if Shop Name Contains "fail"'),
  intermittent('Intermittent Failures (50%)');

  const MockApiFailureMode(this.label);

  final String label;
}

/// Exception thrown by [MockVisitApi] when a simulated upload fails.
class MockVisitApiException implements Exception {
  MockVisitApiException(this.message, {this.statusCode = 503});

  final String message;
  final int statusCode;

  @override
  String toString() => 'MockVisitApiException ($statusCode): $message';
}

/// Local mock/stub API that simulates uploading visits to a remote backend.
///
/// Replace this implementation with a real HTTP client when connecting to a
/// production API.
class MockVisitApi {
  MockVisitApi({
    this.networkDelay = const Duration(milliseconds: 650),
    this.failureMode = MockApiFailureMode.none,
    Random? random,
  }) : _random = random ?? Random();

  Duration networkDelay;
  MockApiFailureMode failureMode;
  final Random _random;

  /// Simulates uploading [visit] to a remote endpoint.
  ///
  /// Throws [MockVisitApiException] when configured to fail.
  Future<DateTime> uploadVisit(Visit visit) async {
    if (networkDelay > Duration.zero) {
      await Future<void>.delayed(networkDelay);
    }

    // Build payload to verify serialization integrity during sync.
    final payload = visit.toApiPayload();
    if ((payload['shop_name'] as String?)?.trim().isEmpty ?? true) {
      throw MockVisitApiException(
        'Validation failed: shop_name cannot be empty.',
        statusCode: 400,
      );
    }

    switch (failureMode) {
      case MockApiFailureMode.none:
        return DateTime.now();

      case MockApiFailureMode.alwaysFail:
        throw MockVisitApiException(
          '503 Service Unavailable: Sync server is temporarily unreachable.',
          statusCode: 503,
        );

      case MockApiFailureMode.failOnKeyword:
        final lower = visit.shopName.toLowerCase();
        if (lower.contains('fail') || lower.contains('error')) {
          throw MockVisitApiException(
            '502 Bad Gateway: Simulated upload error for "${visit.shopName}".',
            statusCode: 502,
          );
        }
        return DateTime.now();

      case MockApiFailureMode.intermittent:
        if (_random.nextBool()) {
          throw MockVisitApiException(
            '504 Gateway Timeout: Unstable connection while uploading visit.',
            statusCode: 504,
          );
        }
        return DateTime.now();
    }
  }
}
