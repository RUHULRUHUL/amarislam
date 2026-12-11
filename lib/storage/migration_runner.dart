import 'package:hive/hive.dart';

/// One forward-only step that brings stored data up to [version].
class Migration {
  const Migration(this.version, this.run);

  final int version;
  final Future<void> Function() run;
}

class MigrationRunner {
  MigrationRunner({required this.meta, required this.migrations});

  static const versionKey = 'schemaVersion';

  final Box<dynamic> meta;
  final List<Migration> migrations;

  /// Applies every migration newer than the stored version, oldest first.
  /// The version is saved after each step, so a failed step is retried on the
  /// next start without repeating the ones that succeeded.
  Future<int> run() async {
    var current = meta.get(versionKey, defaultValue: 0) as int;
    final pending = migrations.where((m) => m.version > current).toList()
      ..sort((a, b) => a.version.compareTo(b.version));
    for (final migration in pending) {
      await migration.run();
      current = migration.version;
      await meta.put(versionKey, current);
    }
    return current;
  }
}
