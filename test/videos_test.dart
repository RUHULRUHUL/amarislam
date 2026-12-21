import 'dart:async';

import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/sync_backend.dart';
import 'package:amarislam/features/explore/explore_screen.dart';
import 'package:amarislam/features/explore/video_screen.dart';
import 'package:amarislam/features/explore/videos.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

import 'support/app_harness.dart';

var _boxes = 0;

Finder player(String youtubeId) => find.byKey(ValueKey(youtubeId));

void main() {
  useAppStorage();

  Future<VideoRepository> repository({bool showPending = true}) async {
    final cache = ContentCache(
      await Hive.openBox('v_${_boxes++}', bytes: Uint8List(0)),
    );
    await cache.apply(VideoRepository.module, [
      for (final v in sampleVideos.entries.toList().reversed)
        RemoteRecord(v.key, v.value),
      RemoteRecord('approved', {
        ...videoJson('eeeeeeeeeee', order: 9),
        'reviewStatus': 'approved',
      }),
      RemoteRecord('broken', videoJson('not an id')),
    ]);
    return VideoRepository(cache, null, showPending: showPending);
  }

  test('videos come in order; broken and pending ones are left out', () async {
    expect((await repository()).read().map((v) => v.id), [
      'a',
      'b',
      'c',
      'd',
      'approved',
    ]);
    final release = await repository(showPending: false);
    expect(release.read().map((v) => v.id), ['approved']);
  });

  test('series and related videos do not overlap', () async {
    final all = (await repository()).read();
    expect(seriesOf(all[0], all).map((v) => v.id), ['b']);
    expect(relatedTo(all[0], all).map((v) => v.id), ['c', 'approved']);
    expect(seriesOf(all[2], all), isEmpty);
    expect(relatedTo(all[2], all).map((v) => v.id), ['a', 'b', 'approved']);
  });

  test('progress is kept, and a finished video starts over', () async {
    final box = await Hive.openBox('vp', bytes: Uint8List(0));
    var now = DateTime(2026);
    final progress = VideoProgress(box, now: () => now);
    await progress.record('a', 60, duration: 100);
    now = now.add(const Duration(minutes: 1));
    await progress.record('b', 5);
    await progress.toggleSaved('a');

    final reopened = VideoProgress(box, now: () => now);
    expect(reopened.saved, {'a'});
    expect(reopened.history, ['b', 'a']);
    expect(reopened.unfinished, ['a']);
    expect(reopened.positionOf('a'), 60);

    await reopened.record('a', 96, duration: 100);
    expect(reopened.positionOf('a'), 0);
    expect(reopened.unfinished, isEmpty);
    await reopened.clearHistory();
    expect(VideoProgress(box).history, isEmpty);
    expect(VideoProgress(box).saved, {'a'});
  });

  testWidgets('search, category and saved filters', (tester) async {
    await pumpScreen(tester, const ExploreScreen(), videos: sampleVideos);
    expect(find.text('Video aaaaaaaaaaa'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ccc');
    await tester.pump();
    expect(find.text('Video aaaaaaaaaaa'), findsNothing);
    expect(find.text('Video ccccccccccc'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');

    await tester.tap(find.text('Saved'));
    await tester.pump();
    expect(find.text('Nothing found.'), findsOneWidget);
    unawaited(Get.find<VideoProgress>().toggleSaved('b'));
    await tester.pump();
    expect(find.text('Video bbbbbbbbbbb'), findsOneWidget);

    await tester.ensureVisible(find.text('Category salah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Category salah'));
    await tester.pump();
    expect(find.text('Video ddddddddddd'), findsOneWidget);
    expect(find.text('Video bbbbbbbbbbb'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('a tile opens the video; the series replaces it', (tester) async {
    final gateway = FakeVideos();
    await pumpScreen(
      tester,
      const ExploreScreen(),
      videos: sampleVideos,
      videoGateway: gateway,
    );
    await tester.tap(find.text('Video aaaaaaaaaaa'));
    await settle(tester);
    expect(player('aaaaaaaaaaa'), findsOneWidget);
    gateway.onProgress!(42, 100);

    final next = find.text('Video bbbbbbbbbbb');
    await tester.scrollUntilVisible(
      next,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(next);
    await settle(tester);
    expect(player('bbbbbbbbbbb'), findsOneWidget);
    expect(player('aaaaaaaaaaa'), findsNothing);
    expect(gateway.starts['bbbbbbbbbbb'], 0);
    expect(find.byType(VideoScreen), findsOneWidget);

    Get.back<void>();
    await settle(tester);
    expect(find.byType(VideoScreen), findsNothing);
    await tester.tap(find.text('Video aaaaaaaaaaa'));
    await settle(tester);
    expect(gateway.starts['aaaaaaaaaaa'], 42);
    await closeApp(tester);
  });

  testWidgets('a video YouTube refuses shows a message', (tester) async {
    final gateway = FakeVideos();
    await pumpScreen(
      tester,
      const VideoScreen(id: 'c'),
      videos: sampleVideos,
      videoGateway: gateway,
    );
    gateway.onError!();
    await tester.pump();
    expect(find.textContaining('cannot be played here'), findsOneWidget);
    expect(find.text('Open in YouTube'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('offline shows a message, then the player', (tester) async {
    final network = StreamController<List<ConnectivityResult>>.broadcast();
    addTearDown(network.close);
    final gateway = FakeVideos();
    await pumpScreen(
      tester,
      const ExploreScreen(),
      videos: sampleVideos,
      videoGateway: gateway,
      network: network.stream,
    );
    network.add([ConnectivityResult.none]);
    await tester.pump();
    await tester.tap(find.text('Video ccccccccccc'));
    await settle(tester);
    expect(find.textContaining('Connect to the internet'), findsOneWidget);
    expect(gateway.starts, isEmpty);

    network.add([ConnectivityResult.wifi]);
    await settle(tester);
    expect(player('ccccccccccc'), findsOneWidget);

    // A dropped network leaves the running player alone.
    network.add([ConnectivityResult.none]);
    await settle(tester);
    expect(player('ccccccccccc'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('an unknown video says it is not available', (tester) async {
    await pumpScreen(
      tester,
      const VideoScreen(id: 'gone'),
      videos: sampleVideos,
    );
    expect(find.text('This video is not available.'), findsOneWidget);
    await closeApp(tester);
  });
}
