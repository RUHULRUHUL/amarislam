import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/features/quran/audio/quran_audio.dart';
import 'package:amarislam/features/quran/quran_repository.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

/// Identifiers and names that are the same in every language.
const _sourceKeys = ['arabic', 'bn', 'en'];
const _audioCredit = '${QuranAudio.reciter}\ncdn.islamic.network';

/// Saved recitation: on/off, size limit, space used and a clear button.
class AudioStorageTiles extends StatefulWidget {
  const AudioStorageTiles({super.key});

  @override
  State<AudioStorageTiles> createState() => _AudioStorageTilesState();
}

class _AudioStorageTilesState extends State<AudioStorageTiles> {
  final _settings = Get.find<SettingsController>();
  final _audio = Get.find<QuranAudio>();
  int? _bytes;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  Future<void> _measure() async {
    try {
      final bytes = await _audio.cache.sizeBytes();
      if (mounted) setState(() => _bytes = bytes);
    } catch (e) {
      AppLog.error('audio_storage', e);
    }
  }

  Future<void> _setLimit(int mb) async {
    await _settings.setAudioCacheMb(mb);
    await _audio.cache.trim(mb * 1024 * 1024);
    await _measure();
  }

  Future<void> _clear() async {
    try {
      await _audio.stop();
      await _audio.cache.clear();
      await _measure();
    } catch (e) {
      AppLog.error('audio_storage', e);
    }
  }

  String _megabytes(num mb) => 'megabytes'.trParams({'n': l10n.number(mb)});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Obx(
        () => SwitchListTile(
          secondary: const Icon(Icons.download_for_offline_outlined),
          title: Text('keep_audio'.tr),
          subtitle: Text('keep_audio_hint'.tr),
          value: _settings.keepAudio.value,
          onChanged: _settings.setKeepAudio,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Obx(
          () => Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('cache_limit'.tr),
              for (final mb in Preferences.audioCacheSizes)
                ChoiceChip(
                  label: Text(_megabytes(mb)),
                  selected: _settings.audioCacheMb.value == mb,
                  onSelected: (_) => _setLimit(mb),
                ),
            ],
          ),
        ),
      ),
      Obx(() {
        l10n.digitStyle.value;
        final bytes = _bytes;
        return ListTile(
          leading: const Icon(Icons.delete_outline_rounded),
          title: Text('clear_audio'.tr),
          subtitle: bytes == null
              ? null
              : Text(
                  'cache_used'.trParams({
                    'size': _megabytes((bytes / (1024 * 1024)).round()),
                  }),
                ),
          onTap: _clear,
        );
      }),
    ],
  );
}

/// Names the publishers of the Quran text and translations, with versions and
/// links, as their licences require.
Future<void> showQuranSources(BuildContext context) async {
  final meta = await Get.find<QuranRepository>().meta();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text('quran_sources'.tr),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final key in _sourceKeys)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('source_$key'.tr),
              subtitle: Text(
                [
                  meta.sources[key]!.name,
                  if (meta.sources[key]!.version case final v?)
                    'version_n'.trParams({'v': v}),
                  ...[meta.sources[key]!.license].nonNulls,
                  meta.sources[key]!.url,
                ].join('\n'),
              ),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => launchUrl(
                Uri.parse(meta.sources[key]!.url),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('source_audio'.tr),
            subtitle: const Text(_audioCredit),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('ok'.tr),
        ),
      ],
    ),
  );
}
