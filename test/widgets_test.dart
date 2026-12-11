import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/localization/app_translations.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, Widget child) => tester.pumpWidget(
  GetMaterialApp(
    translations: AppTranslations(),
    locale: const Locale('en'),
    home: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('loading shows a spinner', (tester) async {
    await _show(tester, const LoadingView());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('empty shows its message', (tester) async {
    await _show(tester, const EmptyView(message: 'No bookmarks'));
    expect(find.text('No bookmarks'), findsOneWidget);
  });

  testWidgets('error offers retry only when it can', (tester) async {
    await _show(tester, const ErrorStateView());
    expect(find.text('Retry'), findsNothing);

    var retries = 0;
    await _show(tester, ErrorStateView(onRetry: () => retries++));
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('offline banner and stale badge render', (tester) async {
    await _show(
      tester,
      const Column(children: [OfflineBanner(), StaleContentBadge()]),
    );
    expect(find.text('You are offline'), findsOneWidget);
    expect(find.text('May be out of date'), findsOneWidget);
  });
}
