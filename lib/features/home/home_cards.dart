import 'package:amarislam/app/routes.dart';
import 'package:amarislam/features/calendar/event_sheet.dart';
import 'package:amarislam/features/calendar/hijri_date.dart';
import 'package:amarislam/features/calendar/islamic_events.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/daily_hadith.dart';
import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:amarislam/features/explore/videos.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/quran/quran_controller.dart';
import 'package:amarislam/features/quran/reading_store.dart';
import 'package:amarislam/features/quran/surah_name.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Shared look of the small Home cards. Each card below loads on its own from
/// data already on the phone, so none waits for another.
class _HomeCardFrame extends StatelessWidget {
  const _HomeCardFrame({
    required this.icon,
    required this.title,
    required this.body,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 6),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title, style: theme.textTheme.labelLarge),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(body, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (subtitle != null) Text(subtitle!),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// Last read ayah, or an invitation to start.
class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<ReadingStore>()) return const SizedBox.shrink();
    if (!Get.isRegistered<QuranController>()) return const SizedBox.shrink();
    final store = Get.find<ReadingStore>();
    final quran = Get.find<QuranController>();
    return Obx(() {
      store.revision.value; // rebuild when reading moves
      final last = store.lastRead;
      final surah = last == null ? null : quran.surah(last.$1);
      if (last == null || surah == null) {
        return _HomeCardFrame(
          icon: Icons.menu_book,
          title: 'home_card_continueReading'.tr,
          body: 'home_start_reading'.tr,
          onTap: () => Get.toNamed(Routes.quranScreen),
        );
      }
      return _HomeCardFrame(
        icon: Icons.menu_book,
        title: 'home_card_continueReading'.tr,
        body: 'surah_ayah'.trParams({
          'surah': surah.localName,
          'ayah': l10n.number(last.$2),
        }),
        onTap: () => Get.toNamed(Routes.surahPath(surah.number, ayah: last.$2)),
      );
    });
  }
}

/// Today's hadith from the cache; the server is only asked by [DailyHadith].
class DailyHadithHomeCard extends StatefulWidget {
  const DailyHadithHomeCard({super.key});

  @override
  State<DailyHadithHomeCard> createState() => _DailyHadithHomeCardState();
}

class _DailyHadithHomeCardState extends State<DailyHadithHomeCard> {
  final DailyHadith? _daily = Get.isRegistered<DailyHadith>()
      ? Get.find<DailyHadith>()
      : null;

  @override
  void initState() {
    super.initState();
    _daily?.load();
  }

  @override
  Widget build(BuildContext context) {
    final daily = _daily;
    if (daily == null) return const SizedBox.shrink();
    return Obx(() {
      final item = daily.current.value;
      final language = Localizations.localeOf(context).languageCode;
      if (item == null) {
        return _HomeCardFrame(
          icon: Icons.star_rounded,
          title: 'todays_hadith'.tr,
          body: 'home_hadith_empty'.tr,
          onTap: () => Get.toNamed(Routes.hadithScreen),
        );
      }
      return _HomeCardFrame(
        icon: Icons.star_rounded,
        title: 'todays_hadith'.tr,
        body: pick(item.title, language),
        subtitle: item.references.isEmpty
            ? null
            : pick(item.references.first.label, language),
        onTap: () =>
            Get.toNamed(Routes.contentItemPath(SyncedHadiths.module, item.id)),
      );
    });
  }
}

/// The video watched most recently and not finished. Hidden when there is none.
class ContinueWatchingCard extends StatelessWidget {
  const ContinueWatchingCard({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<VideoProgress>() ||
        !Get.isRegistered<VideoRepository>()) {
      return const SizedBox.shrink();
    }
    final progress = Get.find<VideoProgress>();
    final repo = Get.find<VideoRepository>();
    return Obx(() {
      final language = Localizations.localeOf(context).languageCode;
      final byId = {for (final v in repo.read()) v.id: v};
      for (final id in progress.unfinished) {
        final video = byId[id];
        if (video == null) continue;
        return _HomeCardFrame(
          icon: Icons.play_circle_outline,
          title: 'home_card_continueWatching'.tr,
          body: pick(video.title, language),
          subtitle: video.channel,
          onTap: () => Get.toNamed(Routes.videoPath(video.id)),
        );
      }
      return const SizedBox.shrink();
    });
  }
}

/// The next important Islamic date and how far away it is.
class UpcomingDateCard extends StatefulWidget {
  const UpcomingDateCard({super.key});

  @override
  State<UpcomingDateCard> createState() => _UpcomingDateCardState();
}

class _UpcomingDateCardState extends State<UpcomingDateCard> {
  late final Future<List<IslamicEvent>> _events = IslamicEvent.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<List<IslamicEvent>>(
    future: _events,
    builder: (context, snapshot) {
      final events = snapshot.data;
      // Nothing to show while loading or if the list cannot be read.
      if (events == null || events.isEmpty) return const SizedBox.shrink();
      final settings = Get.find<SettingsController>();
      final prayer = Get.find<PrayerController>();
      return Obx(() {
        final offset = settings.hijriOffset.value;
        final now = prayer.schedule.wallClock(prayer.clock());
        final today = HijriDate.of(now, offset: offset);
        final upcoming = [
          for (final e in events) (event: e, date: e.nextAfter(today)),
        ]..sort((a, b) => _order(a.date).compareTo(_order(b.date)));
        final next = upcoming.first;
        final gregorian = next.date.toGregorian(offset: offset);
        final startDay = DateTime(now.year, now.month, now.day);
        final days = DateTime(
          gregorian.year,
          gregorian.month,
          gregorian.day,
        ).difference(startDay).inDays;
        return _HomeCardFrame(
          icon: Icons.event,
          title: 'home_card_upcomingDate'.tr,
          body: eventText(next.event.title),
          subtitle: days <= 0
              ? 'home_today'.tr
              : 'home_in_days'.trParams({'days': l10n.number(days)}),
          onTap: () => Get.toNamed(Routes.calendar),
        );
      });
    },
  );

  static int _order(HijriDate d) => d.year * 10000 + d.month * 100 + d.day;
}
