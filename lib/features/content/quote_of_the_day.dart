import 'package:amarislam/app/routes.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The saying shown for [day]: the same one all day, a new one tomorrow.
ContentItem? quoteFor(List<ContentItem> items, DateTime day) {
  if (items.isEmpty) return null;
  final daysSinceEpoch =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return items[daysSinceEpoch % items.length];
}

/// A card on Home with the saying of the day. It is absent while there is no
/// reviewed saying to show, so release builds show nothing until approval.
class QuoteOfTheDay extends StatefulWidget {
  const QuoteOfTheDay({super.key, required this.today});

  final DateTime today;

  @override
  State<QuoteOfTheDay> createState() => _QuoteOfTheDayState();
}

class _QuoteOfTheDayState extends State<QuoteOfTheDay> {
  late final Future<ContentItem?> _quote = _load();

  Future<ContentItem?> _load() async {
    if (!Get.isRegistered<ContentRepository>()) return null;
    try {
      final module = await Get.find<ContentRepository>().module('quotes');
      return quoteFor(module.items, widget.today);
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ContentItem?>(
    future: _quote,
    builder: (context, snapshot) {
      final item = snapshot.data;
      if (item == null) return const SizedBox.shrink();
      final language = Localizations.localeOf(context).languageCode;
      final colors = context.colors;
      final text = pick(item.text, language);
      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Get.toNamed(Routes.contentItemPath('quotes', item.id)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'quote_of_the_day'.tr,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: colors.primary),
                ),
                const SizedBox(height: 8),
                Text(
                  text,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  pick(item.references.first.label, language),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
