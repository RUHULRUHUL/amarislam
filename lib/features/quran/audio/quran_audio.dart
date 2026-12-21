import 'dart:async';

import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/features/quran/audio/audio_cache.dart';
import 'package:amarislam/features/quran/models/ayah_model.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

enum RepeatSetting {
  off(LoopMode.off),
  ayah(LoopMode.one),
  surah(LoopMode.all);

  const RepeatSetting(this.loopMode);
  final LoopMode loopMode;

  RepeatSetting get next => values[(index + 1) % values.length];
}

const playbackSpeeds = [0.75, 1.0, 1.25, 1.5];

/// The one audio player of the app. Plays a surah verse by verse; keeps
/// playing in the background with a media notification. Audio focus, phone
/// calls and unplugged headphones are handled by the player and the audio
/// session set up in `main`.
class QuranAudio extends GetxService {
  QuranAudio(this._prefs, this.cache);

  final Preferences _prefs;
  final AudioCache cache;

  static const reciter = 'Mishary Rashid Alafasy';
  static Uri urlFor(int ayah) => Uri.parse(
    'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$ayah.mp3',
  );

  AudioPlayer? _player;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  List<Ayah> _ayahs = const [];

  /// Surah being played, or null.
  final surah = RxnInt();

  /// Position in that surah, from 0, or null.
  final index = RxnInt();
  final playing = false.obs;

  /// Goes up each time recitation stops because a verse could not be loaded.
  final failures = 0.obs;

  /// Surah of the last such failure.
  int? failedSurah;
  final repeat = RepeatSetting.off.obs;
  late final speed = _prefs.playbackSpeed.obs;

  AudioPlayer get player => _player ??= _createPlayer();

  AudioPlayer _createPlayer() {
    final player = AudioPlayer();
    _subscriptions
      ..add(
        player.playerStateStream.listen((state) {
          playing.value = state.playing;
          if (state.processingState == ProcessingState.completed) stop();
        }),
      )
      ..add(
        player.currentIndexStream.listen((i) {
          if (i == null || surah.value == null) return;
          index.value = i;
          _tidyCache(i);
        }),
      )
      // The player stays on a verse it cannot load; it never skips ahead.
      ..add(player.errorStream.listen(fail));
    return player;
  }

  Future<AudioSource> _source(Ayah ayah, String title) async {
    final tag = MediaItem(
      id: '${ayah.number}',
      title: '$title ${ayah.surah}:${ayah.numberInSurah}',
      artist: reciter,
    );
    final file = await cache.fileFor(ayah.number);
    if (_prefs.keepAudio) {
      // Plays from the file if present, otherwise saves while streaming.
      // ignore: experimental_member_use
      return LockCachingAudioSource(
        urlFor(ayah.number),
        cacheFile: file,
        tag: tag,
      );
    }
    return await file.exists()
        ? AudioSource.file(file.path, tag: tag)
        : AudioSource.uri(urlFor(ayah.number), tag: tag);
  }

  /// Starts [ayahs] (one whole surah) at [start].
  Future<void> play(List<Ayah> ayahs, int start, String title) async {
    final number = ayahs.first.surah;
    if (surah.value != number) {
      final sources = [for (final a in ayahs) await _source(a, title)];
      _ayahs = ayahs;
      surah.value = number;
      index.value = start;
      await player.setAudioSources(sources, initialIndex: start);
      await player.setLoopMode(repeat.value.loopMode);
      await player.setSpeed(speed.value);
    } else {
      index.value = start;
      await player.seek(Duration.zero, index: start);
    }
    // Completes only when playback ends, so it is not awaited.
    unawaited(player.play());
  }

  /// Another player is starting. Does nothing if no recitation was opened.
  Future<void> pause() async => _player?.pause();

  Future<void> toggle() => player.playing ? player.pause() : player.play();

  Future<void> seek(Duration position) => player.seek(position);

  /// Moves [step] verses, staying inside the surah.
  Future<void> skip(int step) async {
    final current = index.value;
    if (current == null) return;
    final target = (current + step).clamp(0, _ayahs.length - 1);
    await player.seek(Duration.zero, index: target);
  }

  Future<void> cycleRepeat() async {
    repeat.value = repeat.value.next;
    await _player?.setLoopMode(repeat.value.loopMode);
  }

  Future<void> setSpeed(double value) async {
    speed.value = value;
    await _prefs.setPlaybackSpeed(value);
    await _player?.setSpeed(value);
  }

  Future<void> stop() async {
    surah.value = null;
    index.value = null;
    playing.value = false;
    _ayahs = const [];
    await _player?.stop();
  }

  /// Stops and reports. Safe to call twice for one failure.
  Future<void> fail(Object error) async {
    if (surah.value == null) return;
    AppLog.error('quran_audio', error);
    failedSurah = surah.value;
    final stopped = stop();
    failures.value++;
    await stopped;
  }

  Future<void> _tidyCache(int i) async {
    if (i >= _ayahs.length) return;
    try {
      final current = _ayahs[i].number;
      await cache.touch(await cache.fileFor(current));
      await cache.trim(_prefs.audioCacheMb * 1024 * 1024, keep: current);
    } catch (e) {
      AppLog.error('audio_cache', e);
    }
  }

  @override
  void onClose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _player?.dispose();
    super.onClose();
  }
}
