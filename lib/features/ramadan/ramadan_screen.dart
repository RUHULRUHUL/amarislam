import 'package:amarislam/app/routes.dart';
import 'package:amarislam/features/calendar/hijri_date.dart';
import 'package:amarislam/features/prayer/place_label.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/features/ramadan/fasting_store.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Today's Sehri and Iftar, the month's timetable and the user's fasts.
class RamadanScreen extends StatefulWidget {
  const RamadanScreen({super.key});

  @override
  State<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends State<RamadanScreen> {
  final PrayerController prayer = Get.find<PrayerController>();
  final SettingsController settings = Get.find<SettingsController>();
  final FastingStore store = Get.find<FastingStore>();

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: Text('cat_ramadan'.tr),
        bottom: TabBar(
          tabs: [
            Tab(text: 'tab_today'.tr),
            Tab(text: 'tab_timetable'.tr),
            Tab(text: 'tab_fasts'.tr),
          ],
        ),
      ),
      body: Obx(() {
        final season = _Season(
          prayer.schedule,
          prayer.schedule.wallClock(prayer.clock()),
          settings.hijriOffset.value,
          placeLabel(prayer.place.value),
        );
        return TabBarView(
          children: [_today(season), _timetable(season), _fasts(season)],
        );
      }),
    ),
  );

  Widget _today(_Season season) {
    final times = season.schedule.forDay(season.today);
    final done = store.done(season.today);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          season.inRamadan
              ? 'ramadan_day'.trParams({'day': l10n.number(season.hijri.day)})
              : 'ramadan_in'.trParams({
                  'year': l10n.number(season.year),
                  'days': l10n.number(season.daysUntil),
                }),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.free_breakfast_outlined),
                title: Text('sehri_ends'.tr),
                subtitle: Text(l10n.time(times.fajr)),
              ),
              ListTile(
                leading: const Icon(Icons.wb_twilight_rounded),
                title: Text('iftar'.tr),
                subtitle: Text(l10n.time(times.maghrib)),
              ),
            ],
          ),
        ),
        _note(season),
        const SizedBox(height: 8),
        Card(
          child: _FastEditor(
            record: store.record(season.today),
            onSave: (status, note) => _save(season.today, status, note),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          child: Text(
            'checklist'.tr,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Card(
          child: Column(
            children: [
              for (final item in FastingStore.checklist)
                if (item != 'check_taraweeh' || season.inRamadan)
                  CheckboxListTile(
                    title: Text(item.tr),
                    value: done.contains(item),
                    onChanged: (_) async {
                      await store.toggle(season.today, item);
                      if (mounted) setState(() {});
                    },
                  ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.menu_book_rounded),
            title: Text('ramadan_reading'.tr),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Get.toNamed(Routes.contentPath('ramadan')),
          ),
        ),
      ],
    );
  }

  Widget _timetable(_Season season) => ListView.builder(
    padding: const EdgeInsets.all(12),
    itemCount: season.days.length + 1,
    itemBuilder: (context, index) {
      if (index == 0) return _note(season);
      final date = season.days[index - 1];
      final times = season.schedule.forDay(date);
      return Card(
        color: date == season.today ? context.colors.primaryContainer : null,
        child: ListTile(
          title: Text(
            '${'ramadan_day'.trParams({'day': l10n.number(index)})}'
            '  •  ${l10n.longDate(date)}',
          ),
          subtitle: Text(
            '${'sehri_ends'.tr}: ${l10n.time(times.fajr)}\n'
            '${'iftar'.tr}: ${l10n.time(times.maghrib)}',
          ),
        ),
      );
    },
  );

  Widget _fasts(_Season season) {
    final records = store.records;
    final inSeason = records.where((r) => season.days.contains(r.date));
    int count(Iterable<FastRecord> list, FastStatus status) =>
        list.where((r) => r.status == status).length;
    final others = records.where((r) => !season.days.contains(r.date));

    Widget row(FastRecord record, String title) => Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(
          [
            if (record.status != FastStatus.none) record.status.name.tr,
            if (record.note.isNotEmpty) record.note,
          ].join(' • '),
        ),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () => _edit(record.date),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          'fast_summary'.trParams({
            'fasted': l10n.number(count(inSeason, FastStatus.fasted)),
            'missed': l10n.number(count(inSeason, FastStatus.missed)),
          }),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          'missed_total'.trParams({
            'count': l10n.number(count(records, FastStatus.missed)),
          }),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        // Days to come cannot be marked yet.
        for (final (index, date) in season.days.indexed)
          if (!date.isAfter(season.today))
            row(
              store.record(date),
              'ramadan_day'.trParams({'day': l10n.number(index + 1)}),
            ),
        if (others.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
            child: Text(
              'optional_fasts'.tr,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          for (final record in others) row(record, l10n.longDate(record.date)),
        ],
      ],
    );
  }

  Widget _note(_Season season) => Padding(
    padding: const EdgeInsets.all(8),
    child: Text(
      'estimate_note'.trParams({
        'place': season.place,
        'method': 'method_${season.schedule.method.name}'.tr,
      }),
      textAlign: TextAlign.center,
      style: TextStyle(color: context.colors.onSurfaceVariant, fontSize: 12),
    ),
  );

  Future<void> _save(DateTime day, FastStatus status, String note) async {
    await store.save(day, status, note);
    if (mounted) setState(() {});
  }

  Future<void> _edit(DateTime day) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: _FastEditor(
            record: store.record(day),
            onSave: (status, note) async {
              await _save(day, status, note);
              if (context.mounted) Navigator.pop(context);
            },
            saveOnChoice: false,
          ),
        ),
      ),
    ),
  );
}

/// The Ramadan in progress, or the next one.
class _Season {
  _Season(this.schedule, DateTime now, int offset, this.place)
    : today = DateTime(now.year, now.month, now.day),
      hijri = HijriDate.of(now, offset: offset) {
    year = hijri.month > 9 ? hijri.year + 1 : hijri.year;
    final first = HijriDate(year, 9, 1).toGregorian(offset: offset);
    days = [
      for (var i = 0; i < HijriDate.daysIn(year, 9); i++)
        DateTime(first.year, first.month, first.day + i),
    ];
  }

  final PrayerSchedule schedule;
  final String place;
  final DateTime today;
  final HijriDate hijri;
  late final int year;
  late final List<DateTime> days;

  bool get inRamadan => hijri.month == 9;

  int get daysUntil => days.first.difference(today).inHours ~/ 24;
}

/// Fasted or missed, with a note. With [saveOnChoice] a tap on a choice saves
/// at once.
class _FastEditor extends StatefulWidget {
  const _FastEditor({
    required this.record,
    required this.onSave,
    this.saveOnChoice = true,
  });

  final FastRecord record;
  final Future<void> Function(FastStatus, String) onSave;
  final bool saveOnChoice;

  @override
  State<_FastEditor> createState() => _FastEditorState();
}

class _FastEditorState extends State<_FastEditor> {
  late FastStatus _status = widget.record.status;
  late final _note = TextEditingController(text: widget.record.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() => widget.onSave(_status, _note.text.trim());

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final status in [FastStatus.fasted, FastStatus.missed])
              ChoiceChip(
                label: Text(status.name.tr),
                selected: _status == status,
                onSelected: (on) {
                  setState(() => _status = on ? status : FastStatus.none);
                  if (widget.saveOnChoice) _save();
                },
              ),
          ],
        ),
        TextField(
          controller: _note,
          decoration: InputDecoration(labelText: 'fast_note'.tr),
          maxLength: 200,
          onSubmitted: (_) => _save(),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(onPressed: _save, child: Text('save'.tr)),
        ),
      ],
    ),
  );
}
