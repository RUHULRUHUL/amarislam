import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

enum FailureType { notFound, offline, parse, storage, unknown }

class Failure {
  const Failure(this.type, [this.cause]);

  final FailureType type;
  final Object? cause;

  factory Failure.from(Object error) {
    final type = switch (error) {
      SocketException() || TimeoutException() => FailureType.offline,
      FormatException() || TypeError() => FailureType.parse,
      HiveError() || FileSystemException() => FailureType.storage,
      // rootBundle throws a FlutterError for a missing asset.
      FlutterError() => FailureType.notFound,
      _ => FailureType.unknown,
    };
    return Failure(type, error);
  }
}

sealed class Result<T> {
  const Result();

  /// Runs [body] and turns anything it throws into an [Err].
  static Future<Result<T>> guard<T>(Future<T> Function() body) async {
    try {
      return Ok(await body());
    } catch (e) {
      return Err(Failure.from(e));
    }
  }
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}
