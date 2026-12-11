import 'dart:io';

import 'package:amarislam/core/result.dart';
import 'package:amarislam/data/cache_first_repository.dart';
import 'package:amarislam/domain/repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _Local implements LocalDataSource<String> {
  _Local([this.value]);
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;
}

class _Remote implements RemoteDataSource<String> {
  _Remote(this.answer);
  final Future<String> Function() answer;
  int calls = 0;

  @override
  Future<String> fetch() {
    calls++;
    return answer();
  }
}

Future<FailureType> _typeOf(Object error) async {
  final result = await Result.guard<int>(() async => throw error);
  return (result as Err<int>).failure.type;
}

void main() {
  test('guard returns the value', () async {
    final result = await Result.guard(() async => 7);
    expect((result as Ok<int>).value, 7);
  });

  test('guard maps errors to failure types', () async {
    expect(await _typeOf(const SocketException('x')), FailureType.offline);
    expect(await _typeOf(const FormatException('x')), FailureType.parse);
    expect(await _typeOf(const FileSystemException('x')), FailureType.storage);
    expect(await _typeOf(StateError('x')), FailureType.unknown);
  });

  test('repository uses the cache without calling the server', () async {
    final remote = _Remote(() async => 'new');
    final repo = CacheFirstRepository(local: _Local('old'), remote: remote);
    expect((await repo.load() as Ok<String>).value, 'old');
    expect(remote.calls, 0);
  });

  test('repository fetches and stores when the cache is empty', () async {
    final local = _Local();
    final repo = CacheFirstRepository(
      local: local,
      remote: _Remote(() async => 'new'),
    );
    expect((await repo.load() as Ok<String>).value, 'new');
    expect(local.value, 'new');
  });

  test('repository reports offline and leaves the cache empty', () async {
    final local = _Local();
    final repo = CacheFirstRepository(
      local: local,
      remote: _Remote(() async => throw const SocketException('x')),
    );
    expect(
      (await repo.load() as Err<String>).failure.type,
      FailureType.offline,
    );
    expect(local.value, isNull);
  });
}
