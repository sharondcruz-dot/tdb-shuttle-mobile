import 'dart:math';

final Random _secure = Random.secure();

/// A random 128-bit key such as `3f9c0a…`, unique for practical purposes.
///
/// Identifies one booking attempt (see `BookingRequest.idempotencyKey`).
String generateIdempotencyKey() => [
      for (var i = 0; i < 16; i++)
        _secure.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
