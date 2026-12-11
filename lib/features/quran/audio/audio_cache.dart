import 'dart:io';

/// Recitation files kept on the phone, with a size limit. The files used
/// longest ago are deleted first.
class AudioCache {
  AudioCache(this._directory);

  final Future<Directory> Function() _directory;
  Directory? _dir;

  Future<Directory> directory() async {
    if (_dir != null) return _dir!;
    final dir = await _directory();
    await dir.create(recursive: true);
    return _dir = dir;
  }

  Future<File> fileFor(int ayah) async =>
      File('${(await directory()).path}/$ayah.mp3');

  /// Marks a file as just used.
  Future<void> touch(File file, [DateTime? at]) async {
    if (await file.exists()) await file.setLastModified(at ?? DateTime.now());
  }

  Future<List<(File, FileStat)>> _files() async {
    final dir = await directory();
    return [
      await for (final entity in dir.list())
        if (entity is File) (entity, await entity.stat()),
    ];
  }

  Future<int> sizeBytes() async =>
      (await _files()).fold<int>(0, (sum, f) => sum + f.$2.size);

  /// Deletes the oldest recitations until the total is within [maxBytes].
  /// [keep] protects the verse being played. Unfinished downloads are left
  /// alone.
  Future<void> trim(int maxBytes, {int? keep}) async {
    final files = await _files();
    var total = files.fold<int>(0, (sum, f) => sum + f.$2.size);
    final complete = files.where((f) => f.$1.path.endsWith('.mp3')).toList()
      ..sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
    for (final (file, stat) in complete) {
      if (total <= maxBytes) break;
      if (keep != null && file.uri.pathSegments.last == '$keep.mp3') continue;
      await file.delete();
      total -= stat.size;
      // The player stores the file type next to each recitation.
      final mime = File('${file.path}.mime');
      if (await mime.exists()) {
        total -= await mime.length();
        await mime.delete();
      }
    }
  }

  Future<void> clear() async {
    for (final (file, _) in await _files()) {
      await file.delete();
    }
  }
}
