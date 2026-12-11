import 'package:amarislam/core/result.dart';

/// On-device copy of some content (Hive box or bundled asset).
abstract interface class LocalDataSource<T> {
  Future<T?> read();
  Future<void> write(T value);
}

/// Server copy of some content. Firestore implementations arrive in Phase 8.
abstract interface class RemoteDataSource<T> {
  Future<T> fetch();
}

/// What controllers depend on. Caching decisions stay inside the repository.
abstract interface class Repository<T> {
  Future<Result<T>> load();
}
