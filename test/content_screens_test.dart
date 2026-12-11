import 'dart:convert';
import 'dart:io';

import 'package:amarislam/app/coming_soon_screen.dart';
import 'package:amarislam/app/routes.dart';
import 'package:amarislam/features/content/content_item_screen.dart';
import 'package:amarislam/features/content/content_list_screen.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/prayer_pose.dart';
import 'package:amarislam/features/content/quote_of_the_day.dart';
import 'package:amarislam/features/learn/learn_screen.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/app_harness.dart';

void main() {
  useAppStorage();

  testWidgets('Learn opens a list, and a name opens its page', (tester) async {
    await pumpScreen(tester, const LearnScreen());
    await tester.tap(find.text('99 Names of Allah'));
    await settle(tester);
    expect(find.text('ar-Raḥīm'), findsOneWidget);

    await tester.tap(find.text('ar-Raḥīm'));
    await settle(tester);
    expect(find.byType(ContentItemScreen), findsOneWidget);
    expect(find.text('Draft: not yet checked by a scholar.'), findsOneWidget);
    expect(find.text('References'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('the Arabic names list shows each name once', (tester) async {
    await pumpScreen(
      tester,
      const ContentListScreen(module: 'names'),
      language: AppLanguage.ar,
    );
    expect(find.text('الرحيم'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('the last button clears the system navigation bar', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(bottom: 48);
    await pumpScreen(
      tester,
      const ContentItemScreen(module: 'kalimas', id: 'kalima-1'),
    );
    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.padding, const EdgeInsets.fromLTRB(16, 16, 16, 64));
    await closeApp(tester);
  });

  testWidgets('a guide steps forward and keeps the learned ticks', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const ContentItemScreen(module: 'salah', id: 'salah-takbir'),
      size: const Size(360, 3000),
    );
    expect(find.text('Method: Hanafi'), findsOneWidget);
    expect(find.text('Where scholars differ'), findsOneWidget);
    expect(find.byType(PrayerPose), findsOneWidget);
    expect(find.text('Previous'), findsNothing);

    await tester.tap(find.text('I have learned this'));
    await tester.pump();
    expect(Get.find<ContentFavourites>().learned, {'salah-takbir'});

    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Fold the hands and praise Allah'), findsOneWidget);
    expect(find.text('Previous'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('with reduced motion the figure is still', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpScreen(
      tester,
      const ContentItemScreen(module: 'salah', id: 'salah-ruku'),
    );
    expect(find.bySemanticsLabel('Figure: bowing'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    await closeApp(tester);
  });

  testWidgets('the Hajj guide states its basis and quotes the Talbiyah', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const ContentItemScreen(module: 'hajj', id: 'hajj-talbiyah'),
      size: const Size(360, 3000),
    );
    expect(
      find.text('Follows the Prophet’s Hajj as reported in the sources'),
      findsOneWidget,
    );
    expect(find.text('Method: Hanafi'), findsNothing);
    final talbiyah =
        (jsonDecode(File('content/hajj.json').readAsStringSync())['items']
                    as List)
                .firstWhere((i) => i['id'] == 'hajj-talbiyah')['arabic']
            as String;
    expect(find.textContaining(talbiyah), findsOneWidget);
    await closeApp(tester);
  });

  test('the saying of the day stays for the day and changes the next', () {
    final items = [
      for (var i = 0; i < 5; i++)
        ContentItem.fromJson({
          'id': 'quote-$i',
          'category': 'virtues',
          'source': 'hadeethenc',
          'title': {'en': 'T$i'},
          'references': <Object>[],
          'reviewStatus': 'approved',
        }),
    ];
    final morning = quoteFor(items, DateTime(2026, 12, 12, 6));
    final night = quoteFor(items, DateTime(2026, 12, 12, 23, 59));
    final tomorrow = quoteFor(items, DateTime(2026, 12, 13, 6));
    expect(morning!.id, night!.id);
    expect(tomorrow!.id, isNot(morning.id));
    expect(quoteFor(const [], DateTime(2026, 12, 12)), isNull);
  });

  testWidgets('Home shows the saying of the day and opens it', (tester) async {
    await pumpScreen(
      tester,
      QuoteOfTheDay(today: DateTime(2026, 12, 12)),
      size: const Size(360, 800),
    );
    expect(find.text('Saying of the day'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('every guide opens from Learn', (tester) async {
    for (final title in [
      'Salah (Prayer)',
      'Wudu (Ablution)',
      'Ghusl (Full bath)',
    ]) {
      await pumpScreen(tester, const LearnScreen());
      await tester.tap(find.text(title));
      await settle(tester);
      expect(find.text('Method: Hanafi'), findsOneWidget, reason: title);
      expect(find.byType(Checkbox), findsWidgets, reason: title);
      await closeApp(tester);
    }
  });

  testWidgets('search narrows the list', (tester) async {
    await pumpScreen(tester, const ContentListScreen(module: 'kalimas'));
    expect(find.text('Kalima Tamjid'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Tayyibah');
    await tester.pump();
    expect(find.text('Kalima Tayyibah'), findsOneWidget);
    expect(find.text('Kalima Tamjid'), findsNothing);

    await tester.enterText(find.byType(TextField), 'qqqq');
    await tester.pump();
    expect(find.text('Nothing found.'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a saved item appears under Saved', (tester) async {
    await pumpScreen(tester, const ContentListScreen(module: 'kalimas'));
    final favourites = Get.find<ContentFavourites>();

    await tester.tap(find.text('Saved'));
    await tester.pump();
    expect(find.text('Nothing found.'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pump();
    await tester.tap(find.text('Kalima Shahadah'));
    await settle(tester);
    await tester.tap(find.byTooltip('Add to favourites'));
    await tester.pump();
    expect(favourites.ids, {'kalima-2'});

    Get.back<void>();
    await settle(tester);
    await tester.tap(find.text('Saved'));
    await tester.pump();
    expect(find.text('Kalima Shahadah'), findsOneWidget);
    expect(find.text('Kalima Tayyibah'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('a Quran dua shows the bundled verse', (tester) async {
    await pumpScreen(
      tester,
      const ContentItemScreen(module: 'duas', id: 'quran-2-127'),
    );
    expect(find.text('Acceptance of our deeds'), findsOneWidget);
    // The Arabic exactly as the Quran file stores it.
    final rows = json.decode(File('assets/quran/2.json').readAsStringSync());
    expect(find.text(rows[126]['a'] as String), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a release build says content is awaiting review', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const ContentListScreen(module: 'duas'),
      showPending: false,
    );
    expect(find.textContaining('waiting for scholarly review'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('an unknown link does not crash', (tester) async {
    await pumpScreen(tester, const LearnScreen());
    Get.toNamed<void>(Routes.contentPath('nothing'));
    await settle(tester);
    expect(find.byType(ComingSoonScreen), findsOneWidget);
    await closeApp(tester);
  });

  for (final language in AppLanguage.values) {
    testWidgets('content fits at double text size in ${language.name}', (
      tester,
    ) async {
      for (final screen in const [
        ContentListScreen(module: 'duas'),
        ContentListScreen(module: 'names'),
        ContentItemScreen(module: 'duas', id: 'hadeeth-3504'),
        ContentItemScreen(module: 'kalimas', id: 'kalima-3'),
        ContentListScreen(module: 'salah'),
        ContentItemScreen(module: 'salah', id: 'salah-tashahhud'),
        ContentItemScreen(module: 'salah', id: 'salah-fatihah'),
        ContentItemScreen(module: 'ghusl', id: 'ghusl-fard'),
        ContentListScreen(module: 'hajj'),
        ContentListScreen(module: 'manners'),
        ContentListScreen(module: 'quotes'),
        ContentItemScreen(module: 'hajj', id: 'hajj-umrah-sai'),
      ]) {
        await pumpScreen(
          tester,
          screen,
          language: language,
          systemTextScale: 2,
        );
        expect(tester.takeException(), isNull, reason: '$screen');
        await closeApp(tester);
      }
    });
  }
}
