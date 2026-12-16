import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/features/calendar/islamic_events.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

String eventText(Map<String, String> text) =>
    text[l10n.language.value.name] ?? text['en'] ?? '';

/// What an important date is, and its sources.
Future<void> showEvent(BuildContext context, IslamicEvent event) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                eventText(event.title),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(eventText(event.text)),
              const SizedBox(height: 16),
              Text(
                'references'.tr,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final reference in event.references)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(eventText(reference.label)),
                  trailing: const Icon(Icons.open_in_new_rounded),
                  onTap: () async {
                    try {
                      await launchUrl(
                        Uri.parse(reference.url),
                        mode: LaunchMode.externalApplication,
                      );
                    } catch (e) {
                      AppLog.error('event_reference', e);
                    }
                  },
                ),
              Text('hijri_caveat'.tr, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
