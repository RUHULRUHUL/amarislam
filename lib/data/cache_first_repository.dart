import 'package:amarislam/core/result.dart';
import 'package:amarislam/domain/repository.dart';

/// Returns the local copy when there is one, otherwise fetches and stores it.
/// Version checks and delta sync are added in Phase 8.
class CacheFirstRepository<T> implements Repository<T> {
  CacheFirstRepository({required this.local, required this.remote});

  final LocalDataSource<T> local;
  final RemoteDataSource<T> remote;

  @override
  Future<Result<T>> load() => Result.guard(() async {
    final cached = await local.read();
    if (cached != null) return cached;
    final fresh = await remote.fetch();
    await local.write(fresh);
    return fresh;
  });
}
